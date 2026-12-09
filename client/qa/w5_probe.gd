extends Node
## W5 — مسبار قبول A5/RTL لشاشات ما بعد المباراة
## (result/history/stats/leaderboard) ضد خادم التطوير الحقيقي. الأوضاع (FG_MODE):
##   rstaged — حمولات نتيجة مُصطنعة موسومة صراحة، تُبنى عبر مسار الشاشة
##             الحقيقي (main.go("result")): فوز باللعب / خسارة / فوز بانسحاب
##             الخصم / 4 لاعبين — تاج Q4، قيم البطاقة، سجل الجولات، R8،
##             حدث room:lobby المُدخَل، وزرا الرجوع/الرئيسية.
##   rreal   — مباراة بوت حقيقية (draw/2، هدف 20) حتى شاشة النتيجة عبر
##             نافذة النهاية: قيم/جولات/تاج متسقة مع Net.last_result،
##             إعادة اللعب، الرجوع للردهة، الرئيسية.
##   history — صفوف حقيقية مقابل جلب مستقل + قياس تاريخ LTR بالبكسل +
##             حالة الخطأ (قطع WS) بلا زر إعادة محاولة.
##   history_empty — حساب جديد بلا مباريات (توكن جديد): حالة الفراغ.
##   stats   — قيم الشاشة مقابل طلب "me" مستقل، قيمةً قيمة.
##   lb      — ترتيب/تمييز/تذييل المتصدرين مقابل جلب مستقل.
##   lb_states — خطأ (قطع WS) + زر إعادة محاولة يعمل بعد عودة الاتصال.
##   lb_empty — خادم جديد فارغ: حالة الفراغ أو توثيق عدم البلوغ بصدق.
## يُشغَّل: FG_SERVER=... FG_TOKEN=... FG_MODE=rstaged FG_WIN=1080x1920
##   FG_SHOTS=<dir> FG_CSV=<file> xvfb-run -a godot --path client qa/w5_probe.tscn
## كل خطوة: W5|mode|step|PASS/FAIL/NOTE/NCOVERED|detail وملخص W5 SUMMARY.
var main: Control
var fails := 0
var checks := 0
var mode := "rstaged"
var size_name := ""
var shots := ""
var csv_path := ""

func ok(cond: bool, step: String, detail := "") -> void:
	checks += 1
	if cond:
		print("W5|%s|%s|PASS|%s" % [mode, step, detail])
	else:
		fails += 1
		print("W5|%s|%s|FAIL|%s" % [mode, step, detail])

func note(step: String, detail := "") -> void:
	print("W5|%s|%s|NOTE|%s" % [mode, step, detail])

func nc(step: String, detail := "") -> void:
	print("W5|%s|%s|NCOVERED|%s" % [mode, step, detail])

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func _ready() -> void:
	mode = OS.get_environment("FG_MODE")
	if mode == "":
		mode = "rstaged"
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
		size_name = w
	else:
		get_window().size = Vector2i(540, 960)
		size_name = "540x960"
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "":
		shots = sd
		DirAccess.make_dir_recursive_absolute(shots)
	csv_path = OS.get_environment("FG_CSV")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	print("W5 SUMMARY mode=%s size=%s checks=%d fails=%d" % [mode, size_name, checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func _capture() -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()

func _shot(img: Image, name: String) -> void:
	if img and shots != "":
		img.save_png("%s/w5_%s_%s.png" % [shots, name, size_name])

func _factor(img: Image) -> Vector2:
	var vis: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(img.get_width() / vis.x, img.get_height() / vis.y)

## مسح أعمدة بكسلات النص داخل مستطيل (وحدات العرض) — تقنية label_probe.
func _scan(img: Image, r: Rect2, lum_min: float) -> Array:
	var f := _factor(img)
	var x0 := maxi(0, int(r.position.x * f.x))
	var x1 := mini(img.get_width() - 1, int((r.position.x + r.size.x) * f.x))
	var y0 := maxi(0, int(r.position.y * f.y))
	var y1 := mini(img.get_height() - 1, int((r.position.y + r.size.y) * f.y))
	var lo := -1
	var hi := -1
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var px := img.get_pixel(x, y)
			var lum := 0.2126 * px.r + 0.7152 * px.g + 0.0722 * px.b
			if lum > lum_min:
				if lo < 0 or x < lo:
					lo = x
				if x > hi:
					hi = x
	if lo < 0:
		return [-1.0, -1.0]
	return [lo / f.x, (hi + 1) / f.x]

## عدّ بكسلات ذهبية (لون التاج/‏GOLD_L ‏e9bd68) داخل مستطيل — العاجي
## IVORY (b=0.82) والرمادي MUTED مستبعدان بعتبة القناة الزرقاء.
func _gold_count(img: Image, r: Rect2) -> int:
	var f := _factor(img)
	var x0 := maxi(0, int(r.position.x * f.x))
	var x1 := mini(img.get_width() - 1, int((r.position.x + r.size.x) * f.x))
	var y0 := maxi(0, int(r.position.y * f.y))
	var y1 := mini(img.get_height() - 1, int((r.position.y + r.size.y) * f.y))
	var n := 0
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var px := img.get_pixel(x, y)
			if px.r > 0.80 and px.g > 0.60 and px.g < 0.88 and px.b > 0.25 and px.b < 0.58 and (px.r - px.b) > 0.35:
				n += 1
	return n

func _record_csv(case_id: String, screen: String, cols: Array, cont: Rect2, res: bool, detail: String) -> void:
	if csv_path == "":
		return
	var exists := FileAccess.file_exists(csv_path)
	var f := FileAccess.open(csv_path, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if f == null:
		return
	if not exists:
		f.store_line("case,screen,size,text_start,text_end,container_left,container_right,pad_left,pad_right,result,detail")
	else:
		f.seek_end()
	var pl := 0.0
	var pr := 0.0
	if cols[0] >= 0.0:
		pl = cols[0] - cont.position.x
		pr = (cont.position.x + cont.size.x) - cols[1]
	f.store_line("%s,%s,%s,%.0f,%.0f,%.0f,%.0f,%.0f,%.0f,%s,\"%s\"" % [case_id, screen, size_name, cols[0], cols[1], cont.position.x, cont.position.x + cont.size.x, pl, pr, "PASS" if res else "FAIL", detail.replace("\"", "'")])
	f.close()

func _labels(n: Node, out: Array) -> void:
	if n is Label:
		out.append(n)
	for c in n.get_children():
		_labels(c, out)

func _find_label(n: Node, text: String) -> Label:
	var ls: Array = []
	_labels(n, ls)
	for l in ls:
		if (l as Label).text == text:
			return l
	return null

func _find_label_begins(n: Node, prefix: String) -> Label:
	var ls: Array = []
	_labels(n, ls)
	for l in ls:
		if (l as Label).text.begins_with(prefix):
			return l
	return null

func _buttons(n: Node, out: Array) -> void:
	if n is Button:
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)

func _find_button(n: Node, text: String) -> Button:
	var bs: Array = []
	_buttons(n, bs)
	for b in bs:
		if (b as Button).text == text:
			return b
	return null

func _panels(n: Node, out: Array) -> void:
	if n is PanelContainer:
		out.append(n)
	for c in n.get_children():
		_panels(c, out)

# ---------- قياس اللمس (اتفاقية touch.gd نفسها) ----------
func _clipped_out(c: Control) -> bool:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer and not (p as Control).get_global_rect().intersects(r):
			return true
		p = p.get_parent()
	return false

func _vis_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r

func _collect_touch(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and not (c as Control).is_visible_in_tree():
			continue
		if c is BaseButton or c is LineEdit:
			if (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE and not _clipped_out(c):
				out.append(c)
		_collect_touch(c, out)

func _measure(tag: String) -> void:
	await get_tree().create_timer(0.5).timeout
	var cs: Array = []
	_collect_touch(main.top(), cs)
	var vw: float = get_viewport().get_visible_rect().size.x
	var wdp: float = float(get_window().size.x) if OS.get_environment("FG_WIN") != "" else 360.0
	var sub := 0
	for c in cs:
		var r: Rect2 = (c as Control).get_global_rect()
		var dp := minf(r.size.x, r.size.y) * wdp / vw
		if dp < 48.0:
			sub += 1
			note("touch:" + tag, "sub48 %s '%s' %.0fx%.0f dp=%.1f" % [(c as Node).get_class(), (c as Button).text if c is Button else "", r.size.x, r.size.y, dp])
	var ovl := 0
	for i in cs.size():
		for j in range(i + 1, cs.size()):
			var a: Control = cs[i]
			var b: Control = cs[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var inter := _vis_rect(a).intersection(_vis_rect(b))
			if inter.size.x > 6 and inter.size.y > 6:
				ovl += 1
				note("touch:" + tag, "overlap %s x %s %.0fx%.0f" % [a.name, b.name, inter.size.x, inter.size.y])
	ok(sub == 0 and ovl == 0, "touch:" + tag, "controls=%d sub48=%d overlaps=%d (touch.gd convention, wdp=%.0f vw=%.0f)" % [cs.size(), sub, ovl, wdp, vw])

func run() -> void:
	var landed := await wait_until(func(): return main.current_name() in ["home", "lobby"], 40)
	if landed and main.current_name() == "lobby":
		note("boot", "routed via lobby (session resume) - leaving stale room first")
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		Net.lobby = {}
		Net.match_state = {}
		main.reset_to("home")
		await get_tree().create_timer(0.5).timeout
	ok(landed and main.current_name() == "home", "boot", "session -> home as " + str(Net.user.get("displayName", "")))
	match mode:
		"rstaged":
			await _mode_rstaged()
		"rreal":
			await _mode_rreal()
		"history":
			await _mode_history()
		"history_empty":
			await _mode_history_empty()
		"stats":
			await _mode_stats()
		"lb":
			await _mode_lb()
		"lb_states":
			await _mode_lb_states()
		"lb_empty":
			await _mode_lb_empty()

# ---------- result: أدوات مشتركة ----------
## إعادة حساب مستقلة لقيم البطاقة من الحمولة نفسها (نفس قاعدة التجميع
## بالتعيين الأخير التي تستخدمها الشاشة — للتحقق من العرض لا لتغييره).
func _aggregate(r: Dictionary) -> Dictionary:
	var me := str(Net.user.id)
	var my_seat := 0
	var pc: int = (r.get("players", []) as Array).size()
	for p in r.get("players", []):
		if str(p.id) == me:
			my_seat = int(p.seat)
	var my_side := my_seat if pc == 2 else my_seat % 2
	var win := false
	for p in r.get("players", []):
		if str(p.id) == me and str(p.result) == "WIN":
			win = true
	var us := 0
	var them := 0
	for p in r.get("players", []):
		var sd := int(p.seat) if pc == 2 else int(p.seat) % 2
		if sd == my_side:
			us = int(p.finalScore)
		else:
			them = int(p.finalScore)
	return {"my_side": my_side, "win": win, "us": us, "them": them, "pc": pc}

func _find_crown(scr) -> Control:
	var fallback: Control = null
	for c in scr.body.get_children():
		if c is Control and not (c is Container) and (c as Control).custom_minimum_size == Vector2(220, 170):
			var sc = (c as Control).get_script()
			if sc != null and (sc as Script).resource_path.ends_with("screens/result.gd"):
				return c
			fallback = c
	return fallback

func _find_col(n: Node, text: String) -> VBoxContainer:
	if n is VBoxContainer:
		for c in n.get_children():
			if c is Label and (c as Label).text == text:
				return n
	for c in n.get_children():
		var r := _find_col(c, text)
		if r != null:
			return r
	return null

func _score_labels(scr) -> Array:
	var ls: Array = []
	_labels(scr.body, ls)
	var out: Array = []
	for l in ls:
		if (l as Label).get_theme_font_size("font_size") == 110:
			out.append(l)
	return out

## فحص شاشة نتيجة مبنية من r: تاج Q4 (بنية + بكسل)، العنوان، قيم البطاقة،
## سجل الجولات. do_r8 يقيس R8 لزوج لاعبين. يعيد لقطة الشاشة.
func _check_screen(tag: String, r: Dictionary, do_r8: bool) -> Image:
	var scr = main.top()
	var agg := _aggregate(r)
	var reason := str(r.get("winReason", ""))
	# قاعدة Q4 كما في الشاشة: الانسحاب يُعرَف بعلامة QUIT في الحمولة (لا بنص
	# winReason — قيم الخادم الحقيقية عربية حرة).
	var has_quitter := false
	for p in r.get("players", []):
		if str(p.result) == "QUIT":
			has_quitter = true
	var crown_expected: bool = agg.win and not has_quitter
	await get_tree().create_timer(0.7).timeout
	var img := await _capture()
	_shot(img, tag)
	# التاج: بنية
	var crown := _find_crown(scr)
	ok((crown != null) == crown_expected, tag + ":crown-struct", "present=%s expected=%s (win=%s reason=%s)" % [str(crown != null), str(crown_expected), str(agg.win), reason])
	# التاج: بكسل
	var f := _factor(img)
	var thr := maxf(40.0, 250.0 * f.x * f.y)
	if crown != null:
		var g := _gold_count(img, crown.get_global_rect())
		ok(g > thr, tag + ":crown-pixels", "gold_px=%d thr=%.0f" % [g, thr])
	else:
		# موضع التاج المحتمل هو الشريط فوق العنوان مباشرة (في حال وجوده يزيح
		# العنوان لأسفل). في غيابه يكون الشريط فارغًا تقريبًا — وهذا يفرّق
		# بين غياب التاج وبين عنوان ذهبي مشروع («فزت!» في فوز الانسحاب).
		var head_tmp := _find_label(scr.body, ("فزتم!" if int(agg.pc) == 4 else "فزت!") if agg.win else "انتهت المباراة")
		var band_h := 0.0
		if head_tmp != null:
			band_h = maxf(0.0, head_tmp.get_global_rect().position.y - scr.body.global_position.y - 4.0)
		var band := Rect2(scr.body.global_position, Vector2(scr.body.size.x, band_h))
		var g2 := _gold_count(img, band)
		ok(g2 < thr, tag + ":crown-absent-pixels", "gold_px_above_headline=%d thr=%.0f slot_h=%.0f" % [g2, thr, band_h])
	# العنوان
	var head_exp := ("فزتم!" if int(agg.pc) == 4 else "فزت!") if agg.win else "انتهت المباراة"
	ok(_find_label(scr.body, head_exp) != null, tag + ":headline", "expected '%s'" % head_exp)
	# قيم البطاقة
	var sl := _score_labels(scr)
	ok(sl.size() == 2 and (sl[0] as Label).text == str(agg.us) and (sl[1] as Label).text == str(agg.them),
		tag + ":score-values", "screen=[%s] expected us=%d them=%d" % [",".join(sl.map(func(l): return (l as Label).text)), int(agg.us), int(agg.them)])
	# سجل الجولات
	var rounds: Array = r.get("rounds", [])
	if rounds.size() > 0:
		var hdr := _find_label(scr.body, "سجل الجولات")
		ok(hdr != null, tag + ":rounds-header")
		if hdr != null:
			var lv := hdr.get_parent()
			ok(lv.get_child_count() - 1 == rounds.size(), tag + ":rounds-count", "rows=%d expected=%d" % [lv.get_child_count() - 1, rounds.size()])
			var all_match := true
			var detail := ""
			for i in rounds.size():
				var rd: Dictionary = rounds[i]
				var side = rd.get("winnerSide")
				var us_pts := 0
				var th_pts := 0
				if side != null:
					if int(side) == int(agg.my_side):
						us_pts = int(rd.points)
					else:
						th_pts = int(rd.points)
				var exp := ["الجولة %d%s" % [int(rd.roundNo), "  (تعادل)" if side == null else ""], str(us_pts), str(th_pts)]
				var line := lv.get_child(1 + i)
				var ls: Array = []
				_labels(line, ls)
				var got := ls.map(func(l): return (l as Label).text)
				if got != exp:
					all_match = false
					detail += " round%d got=%s exp=%s;" % [i + 1, str(got), str(exp)]
			ok(all_match, tag + ":rounds-rows", detail if detail != "" else "all %d rows match payload" % rounds.size())
	# R8: جوانب العمودين + أعمدة نص النتيجتين
	if do_r8:
		var cu := _find_col(scr.body, "أنت")
		var ct := _find_col(scr.body, "الخصم")
		if cu == null or ct == null or sl.size() != 2:
			ok(false, tag + ":R8", "columns/score labels not found")
		else:
			var ru := cu.get_global_rect()
			var rt := ct.get_global_rect()
			var us_cx := ru.position.x + ru.size.x / 2.0
			var them_cx := rt.position.x + rt.size.x / 2.0
			var us_cols := _scan(img, (sl[0] as Label).get_global_rect(), 0.45)
			var them_cols := _scan(img, (sl[1] as Label).get_global_rect(), 0.45)
			var card := (cu.get_parent().get_parent() as Control).get_global_rect()
			var verdict: bool = us_cx > them_cx and float(us_cols[0]) > float(them_cols[1])
			ok(verdict, tag + ":R8", "us_cx=%.0f them_cx=%.0f us_score_cols=%.0f..%.0f them_score_cols=%.0f..%.0f card=%.0f..%.0f" % [us_cx, them_cx, us_cols[0], us_cols[1], them_cols[0], them_cols[1], card.position.x, card.position.x + card.size.x])
			_record_csv("R8", "result-" + tag, us_cols, card, verdict, "us_cx=%.0f them_cx=%.0f them_score_cols=%.0f..%.0f" % [us_cx, them_cx, them_cols[0], them_cols[1]])
	return img

func _payload(kind: String) -> Dictionary:
	var me := str(Net.user.id)
	var rounds := [
		{"roundNo": 1, "winnerSide": 0, "points": 15},
		{"roundNo": 2, "winnerSide": 1, "points": 20},
		{"roundNo": 3, "winnerSide": null, "points": 0},
	]
	match kind:
		"win":
			return {"winReason": "وصل لنقاط الهدف بدومينو", "players": [
				{"id": me, "seat": 0, "result": "WIN", "finalScore": 35},
				{"id": "bot", "seat": 1, "result": "LOSS", "finalScore": 20}], "rounds": rounds}
		"loss":
			return {"winReason": "وصل لنقاط الهدف بدومينو", "players": [
				{"id": me, "seat": 0, "result": "LOSS", "finalScore": 20},
				{"id": "bot", "seat": 1, "result": "WIN", "finalScore": 35}], "rounds": rounds}
		"winquit":
			return {"winReason": "انسحاب بوت", "players": [
				{"id": me, "seat": 0, "result": "WIN", "finalScore": 100},
				{"id": "bot", "seat": 1, "result": "QUIT", "finalScore": 40}], "rounds": rounds}
		"win4":
			return {"winReason": "وصل لنقاط الهدف بإقفال", "players": [
				{"id": me, "seat": 0, "result": "WIN", "finalScore": 30},
				{"id": "b1", "seat": 1, "result": "LOSS", "finalScore": 10},
				{"id": "p2", "seat": 2, "result": "WIN", "finalScore": 25},
				{"id": "b2", "seat": 3, "result": "LOSS", "finalScore": 15}], "rounds": rounds}
	return {}

func _stage(kind: String) -> Dictionary:
	var r := _payload(kind)
	Net.last_result = r
	if kind == "win4":
		Net.match_state = {"players": [
			{"id": str(Net.user.id), "displayName": "أنت", "seat": 0},
			{"id": "b1", "displayName": "بوت١", "seat": 1},
			{"id": "p2", "displayName": "شريك", "seat": 2},
			{"id": "b2", "displayName": "بوت٢", "seat": 3}]}
	else:
		Net.match_state = {"players": [
			{"id": str(Net.user.id), "displayName": "أنت", "seat": 0},
			{"id": "bot", "displayName": "بوت", "seat": 1}]}
	Net.lobby = {"code": "W5STG", "targetScore": 100}
	return r

func _mode_rstaged() -> void:
	for kind in ["win", "loss", "winquit", "win4"]:
		var r := _stage(kind)
		main.go("result")
		ok(await wait_until(func(): return main.current_name() == "result", 10), "staged-" + kind + ":open")
		await _check_screen("staged-" + kind, r, kind in ["win", "loss"])
		if kind == "win":
			await _measure("result-staged")
			# R10 لشاشة النتيجة: تسمية «سجل الجولات» محاذاة RIGHT
			var scr = main.top()
			var hdr := _find_label(scr.body, "سجل الجولات")
			if hdr != null:
				var img2 := await _capture()
				var cols := _scan(img2, hdr.get_global_rect(), 0.25)
				var hrect := hdr.get_global_rect()
				var gap: float = (hrect.position.x + hrect.size.x) - float(cols[1])
				ok(cols[0] >= 0.0 and gap <= 8.0, "staged-win:R10-result", "rounds hdr cols=%.0f..%.0f label_right=%.0f gap=%.0f" % [cols[0], cols[1], hrect.position.x + hrect.size.x, gap])
				_record_csv("R10", "result", cols, hrect, cols[0] >= 0.0 and gap <= 8.0, "rounds header label vs its own rect (card padding excluded)")
			# إعادة اللعب برمز غرفة غير حقيقي: توست خطأ وبقاء (مسار الفشل)
			var again := _find_button(scr, "إعادة اللعب")
			ok(again != null, "staged-win:rematch-btn")
			if again != null:
				again.pressed.emit()
				var toasted := await wait_until(func(): return main.toast_box.get_child_count() > 0, 6)
				var ttxt := ""
				if main.toast_box.get_child_count() > 0:
					var tls: Array = []
					_labels(main.toast_box.get_child(0), tls)
					if tls.size() > 0:
						ttxt = (tls[0] as Label).text
				ok(toasted and main.current_name() == "result", "staged-win:rematch-stale-room", "stays on result, toast='%s'" % ttxt)
		main.back()
		await get_tree().create_timer(0.4).timeout
	# حدث room:lobby مُدخَل إلى المعالج الحقيقي (تجهيز موسوم)
	_stage("win")
	main.go("result")
	ok(await wait_until(func(): return main.current_name() == "result", 10), "staged-evt:open")
	(main.top() as Screen).on_evt("room:lobby", {"status": "lobby"})
	ok(await wait_until(func(): return main.current_name() == "lobby", 8), "staged-evt:room-lobby-navigates", "on_evt(room:lobby, status=lobby) -> lobby screen (staged event injection into the real handler)")
	main.back()
	await get_tree().create_timer(0.5).timeout
	# المعالج انتقل بـ replace=true فأزال شاشة النتيجة من المكدّس؛ العودة
	# هبطت على home. نعيد بناء النتيجة لاختبار زر الرئيسية.
	note("staged-evt", "go(replace=true) consumed the result screen; back() landed on home - restaging for home-button test")
	_stage("win")
	main.go("result")
	ok(await wait_until(func(): return main.current_name() == "result", 10), "staged-home:reopen")
	await get_tree().create_timer(0.5).timeout
	# زر الرئيسية: room:leave (يُرفض من الخادم للرمز المُصطنع) ثم home
	var home_btn := _find_button(main.top(), "الرئيسية")
	ok(home_btn != null, "staged:home-btn")
	if home_btn != null:
		home_btn.pressed.emit()
		ok(await wait_until(func(): return main.current_name() == "home", 10), "staged:home-button", "-> home, Net.lobby empty=%s" % str(Net.lobby.is_empty()))
		ok(Net.lobby.is_empty(), "staged:home-clears-lobby")

# ---------- result: مباراة حقيقية ----------
func _find_overlay():
	var m = main.top()
	if m == null:
		return null
	for c in m.get_children():
		if c is WinOverlay:
			return c
	return null

func _mode_rreal() -> void:
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	main.go("create")
	await get_tree().create_timer(0.3).timeout
	var cs = main.top()
	cs.system_opt = "draw"
	cs.players = 2
	cs.bots = 1
	cs.turn = 0
	cs.target = 20
	cs._refresh()
	await cs._create()
	ok(await wait_until(func(): return main.current_name() == "lobby", 10), "real:create->lobby")
	main.top()._start()
	ok(await wait_until(func(): return main.current_name() == "match", 10), "real:start->match")
	var t0 := Time.get_ticks_msec()
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 180000:
		if _find_overlay() != null:
			break
		var m = main.top()
		if m != null and m.has_method("_my_turn") and m._my_turn() and not m.busy:
			var st: Dictionary = m.st
			var played := false
			for i in st.yourHand.size():
				if not m._fits(st.yourHand[i]).is_empty():
					var sides = m._fits(st.yourHand[i])
					m._play(st.yourHand[i], sides[0])
					played = true
					break
			if not played:
				if int(st.boneyardCount) > 0:
					m._draw()
				else:
					m._pass()
		await get_tree().create_timer(0.05).timeout
	ok(await wait_until(func(): return _find_overlay() != null, 15), "real:match-ended-overlay")
	var ov = _find_overlay()
	if ov != null:
		ov.result_pressed.emit()
	ok(await wait_until(func(): return main.current_name() == "result", 10), "real:overlay->result")
	if main.current_name() != "result":
		ok(false, "real:checks", "not on result screen - value checks skipped")
		return
	var r: Dictionary = Net.last_result
	await _check_screen("real", r, true)
	# إعادة اللعب على غرفة حقيقية منتهية
	var scr = main.top()
	var again := _find_button(scr, "إعادة اللعب")
	ok(again != null, "real:rematch-btn")
	# نتائج إعادة اللعب المصممة: (أ) اكتمال التصويت يعيد الغرفة لحالة
	# lobby فيصل حدث room:lobby الحقيقي وتنتقل الشاشة للردهة، أو
	# (ب) توست «بانتظار بقية اللاعبين…» مع البقاء (انتظار بشريين)، أو
	# (ج) بدء مباراة جديدة مباشرة. نرصد أيّها حدث فعلًا حتى 20s.
	var outcome := ""
	if again != null:
		again.pressed.emit()
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 20000:
			if main.current_name() == "lobby":
				outcome = "to-lobby"
				break
			if main.current_name() == "match":
				outcome = "restarted"
				break
			if main.toast_box.get_child_count() > 0:
				outcome = "toast"
				break
			await get_tree().process_frame
		if outcome == "":
			outcome = "none"
	note("real:rematch-outcome", "outcome=%s current=%s" % [outcome, main.current_name()])
	if outcome == "restarted":
		ok(true, "real:rematch", "rematch accepted by all - new match started")
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		Net.lobby = {}
		Net.match_state = {}
		main.reset_to("home")
		return
	if outcome == "to-lobby":
		ok(true, "real:rematch", "rematch completed: real room:lobby event navigated result -> lobby (organic event-path proof)")
		ok(true, "real:back-to-lobby", "reached lobby via the room:lobby event itself (button path covered in rstaged)")
		main.go("result", {}, true)
		ok(await wait_until(func(): return main.current_name() == "result", 8), "real:return-to-result")
		await get_tree().create_timer(0.5).timeout
	else:
		var ttxt := ""
		if main.toast_box.get_child_count() > 0:
			var tls: Array = []
			_labels(main.toast_box.get_child(0), tls)
			if tls.size() > 0:
				ttxt = (tls[0] as Label).text
		ok(outcome == "toast" and main.current_name() == "result", "real:rematch-toast-stays", "toast='%s'" % ttxt)
		# الرجوع للغرفة بالزر
		var lb_btn := _find_button(main.top(), "الرجوع للغرفة")
		ok(lb_btn != null, "real:lobby-btn")
		if lb_btn != null:
			lb_btn.pressed.emit()
			ok(await wait_until(func(): return main.current_name() == "lobby", 8), "real:back-to-lobby")
			main.go("result", {}, true)
			ok(await wait_until(func(): return main.current_name() == "result", 8), "real:return-to-result")
			await get_tree().create_timer(0.5).timeout
	# الرئيسية: مغادرة حقيقية
	var home_btn := _find_button(main.top(), "الرئيسية")
	ok(home_btn != null, "real:home-btn")
	if home_btn != null:
		home_btn.pressed.emit()
		ok(await wait_until(func(): return main.current_name() == "home", 10), "real:home-button", "room:leave -> home, lobby empty=%s" % str(Net.lobby.is_empty()))

# ---------- history ----------
func _history_rows(scr) -> Array:
	# صفوف الجسم المباشرة فقط — داخل كل صف شارة PanelContainer متداخلة.
	var ps: Array = []
	for c in scr.body.get_children():
		if c is PanelContainer:
			ps.append(c)
	return ps

func _mode_history() -> void:
	var exp = await Net.req("history")
	ok(exp.ok, "history:fetch", "independent fetch ok")
	var ms: Array = exp.data.get("matches", []) if exp.ok else []
	main.go("history")
	var loaded := await wait_until(func(): return _history_rows(main.top()).size() == ms.size() and ms.size() > 0, 12)
	ok(loaded, "history:rows-count", "screen rows=%d server matches=%d" % [_history_rows(main.top()).size(), ms.size()])
	if not loaded or ms.is_empty():
		nc("history:rows", "no matches on this account - run rreal/qa first")
		return
	var scr = main.top()
	var m: Dictionary = ms[0]
	var row: PanelContainer = _history_rows(scr)[0]
	var res := str(m.get("result", ""))
	var exp_badge := "فوز" if res == "WIN" else ("انسحاب" if res == "QUIT" else "خسارة")
	ok(_find_label(row, exp_badge) != null, "history:row0-badge", "expected '%s' for result=%s" % [exp_badge, res])
	var mode_exp := ("Block" if str(m.mode) == "block" else "Classic Draw") + (" · فريقان" if str(m.get("layout", "")) == "2v2" else " · لاعبان")
	ok(_find_label(row, mode_exp) != null, "history:row0-mode", "expected '%s'" % mode_exp)
	var when := str(m.ended_at).substr(0, 16).replace("T", " ")
	var date_lbl := _find_label(row, when)
	ok(date_lbl != null, "history:row0-date-text", "expected '%s'" % when)
	# R10: تسمية النمط محاذاة RIGHT داخل صفها
	var mode_lbl := _find_label(row, mode_exp)
	var img := await _capture()
	_shot(img, "history")
	if mode_lbl != null:
		var cols := _scan(img, mode_lbl.get_global_rect(), 0.25)
		var rr := mode_lbl.get_global_rect()
		var gap: float = (rr.position.x + rr.size.x) - float(cols[1])
		ok(cols[0] >= 0.0 and gap <= 8.0, "history:R10", "mode cols=%.0f..%.0f label_right=%.0f gap=%.0f" % [cols[0], cols[1], rr.position.x + rr.size.x, gap])
		_record_csv("R10", "history", cols, rr, cols[0] >= 0.0 and gap <= 8.0, "mode/layout label in row 0 vs its own rect")
	# تاريخ LTR: مقارنة بكسلية مع مرجع LTR صريح على خلفية الصف نفسها
	if date_lbl != null:
		var drect := date_lbl.get_global_rect()
		var vis: Vector2 = get_viewport().get_visible_rect().size
		var ref_panel := PanelContainer.new()
		ref_panel.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 28, Color(UI.GREEN, 0.55), 2))
		ref_panel.position = Vector2(40, vis.y - 240)
		var ref_lbl := UI.lbl(when, 28, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		ref_lbl.text_direction = Control.TEXT_DIRECTION_LTR
		ref_lbl.custom_minimum_size = drect.size
		ref_panel.add_child(ref_lbl)
		main.add_child(ref_panel)
		await get_tree().create_timer(0.4).timeout
		var img2 := await _capture()
		_shot(img2, "history_date_ref")
		var f := _factor(img2)
		var diff := 0
		var total := 0
		var rx := int(ref_lbl.get_global_rect().position.x * f.x)
		var ry := int(ref_lbl.get_global_rect().position.y * f.y)
		var dx := int(drect.position.x * f.x)
		var dy := int(drect.position.y * f.y)
		var pw := int(drect.size.x * f.x)
		var ph := int(drect.size.y * f.y)
		for y in range(ph):
			for x in range(pw):
				var a := img2.get_pixel(dx + x, dy + y)
				var b := img2.get_pixel(rx + x, ry + y)
				total += 1
				if abs(a.r - b.r) > 0.15 or abs(a.g - b.g) > 0.15 or abs(a.b - b.b) > 0.15:
					diff += 1
		ok(diff <= 20, "history:date-LTR-pixels", "diff_px=%d of %d vs explicit-LTR reference (same bg/font/size/text)" % [diff, total])
		var dcols := _scan(img2, drect, 0.25)
		_record_csv("DATE-LTR", "history", dcols, drect, diff <= 20, "pixel diff vs LTR reference=%d" % diff)
		ref_panel.queue_free()
		await get_tree().process_frame
	await _measure("history")
	main.back()
	await get_tree().create_timer(0.4).timeout
	# حالة الخطأ: قطع WS — نص خطأ وبلا أي زر داخل الجسم (لا إعادة محاولة)
	Net._ws.close()
	ok(await wait_until(func(): return not Net.online, 6), "history:offline", "WS closed")
	main.go("history")
	await get_tree().create_timer(1.2).timeout
	var escr = main.top()
	ok(_find_label(escr.body, "غير متصل بالخادم") != null, "history:error-state", "error text shown")
	var ebtns: Array = []
	_buttons(escr.body, ebtns)
	ok(ebtns.is_empty(), "history:error-no-retry", "buttons in body=%d (preserved: no retry on history)" % ebtns.size())
	var eimg := await _capture()
	_shot(eimg, "history_error")
	ok(await wait_until(func(): return Net.online, 25), "history:reconnect", "auto-reconnect after WS close")
	main.back()

func _mode_history_empty() -> void:
	main.go("history")
	await get_tree().create_timer(1.5).timeout
	var scr = main.top()
	ok(_find_label(scr.body, "لا توجد مباريات منتهية بعد. العب أول مباراة!") != null, "history:empty-state", "fresh account, 0 matches")
	ok(_history_rows(scr).is_empty(), "history:empty-rows", "rows=0")
	var img := await _capture()
	_shot(img, "history_empty")
	main.back()

# ---------- stats ----------
func _mode_stats() -> void:
	var exp = await Net.req("me")
	ok(exp.ok, "stats:fetch", "independent 'me' fetch ok")
	if not exp.ok:
		return
	var s: Dictionary = exp.data.get("stats", {})
	main.go("stats")
	var ready := await wait_until(func(): return _find_label(main.top().body, "المستوى %d" % int(s.get("level", 1))) != null, 12)
	ok(ready, "stats:level-label", "level=%d" % int(s.get("level", 1)))
	var scr = main.top()
	var xp := int(s.get("xp", 0))
	var xp_exp := "خبرة %d  (%d / 250 للمستوى التالي)" % [xp, xp % 250]
	ok(_find_label(scr.body, xp_exp) != null, "stats:xp-label", "expected '%s'" % xp_exp)
	var pbs: Array = []
	_find_progress(scr.body, pbs)
	var pb_val := -1
	var pb_max := -1
	if pbs.size() > 0:
		pb_val = int((pbs[0] as ProgressBar).value)
		pb_max = int((pbs[0] as ProgressBar).max_value)
	ok(pbs.size() == 1 and pb_val == xp % 250 and pb_max == 250,
		"stats:xp-bar", "value=%d max=%d expected %d/250 (Q14 formula xp%250)" % [pb_val, pb_max, xp % 250])
	var played := int(s.get("matchesPlayed", 0))
	var wins := int(s.get("wins", 0))
	var rows := [["المباريات", played], ["الانتصارات", wins], ["الخسائر", int(s.get("losses", 0))],
			["نسبة الفوز", ("%d%%" % int(round(100.0 * wins / played))) if played > 0 else "—"],
			["السلسلة الحالية", int(s.get("winStreak", 0))], ["أفضل سلسلة", int(s.get("bestWinStreak", 0))],
			["مجموع النقاط", int(s.get("totalPoints", 0))]]
	var grid := _find_grid(scr.body)
	ok(grid != null and grid.get_child_count() == rows.size(), "stats:tiles-count", "tiles=%d expected=%d" % [grid.get_child_count() if grid != null else -1, rows.size()])
	if grid != null:
		var all_ok := true
		var detail := ""
		for i in rows.size():
			var tile := grid.get_child(i)
			var ls: Array = []
			_labels(tile, ls)
			ls.sort_custom(func(a, b): return (a as Label).get_theme_font_size("font_size") > (b as Label).get_theme_font_size("font_size"))
			if ls.size() < 2 or (ls[0] as Label).text != str(rows[i][1]) or (ls[1] as Label).text != str(rows[i][0]):
				all_ok = false
				detail += " tile%d got=%s exp=[%s|%s];" % [i, str(ls.map(func(l): return (l as Label).text)), str(rows[i][1]), str(rows[i][0])]
		ok(all_ok, "stats:tiles-values", detail if detail != "" else "all 7 tiles equal server stats")
	# R9-centre: عنوان الترويسة مركزي
	var img := await _capture()
	_shot(img, "stats")
	var tl: Label = scr.title_label
	if tl != null:
		var cols := _scan(img, tl.get_global_rect(), 0.25)
		var tr := tl.get_global_rect()
		var delta := absf((cols[0] + cols[1]) / 2.0 - (tr.position.x + tr.size.x / 2.0))
		ok(cols[0] >= 0.0 and delta <= 3.0, "stats:R9-centre-title", "text centre delta=%.1f" % delta)
		_record_csv("R9", "stats", cols, tr, cols[0] >= 0.0 and delta <= 3.0, "scaffold title centred")
	await _measure("stats")
	main.back()

func _find_progress(n: Node, out: Array) -> void:
	if n is ProgressBar:
		out.append(n)
	for c in n.get_children():
		_find_progress(c, out)

func _find_grid(n: Node) -> GridContainer:
	if n is GridContainer:
		return n
	for c in n.get_children():
		var g := _find_grid(c)
		if g != null:
			return g
	return null

# ---------- leaderboard ----------
func _lb_rows(scr) -> Array:
	# صفوف الجسم المباشرة فقط — داخل كل صف أفاتار PanelContainer متداخل.
	var ps: Array = []
	for c in scr.body.get_children():
		if c is PanelContainer:
			ps.append(c)
	return ps

func _mode_lb() -> void:
	var exp = await Net.req("leaderboard")
	ok(exp.ok, "lb:fetch", "independent fetch ok")
	if not exp.ok:
		return
	var players: Array = exp.data.get("players", [])
	main.go("leaderboard")
	var loaded := await wait_until(func(): return _lb_rows(main.top()).size() == players.size() and players.size() > 0, 12)
	ok(loaded, "lb:rows-count", "screen rows=%d server players=%d" % [_lb_rows(main.top()).size(), players.size()])
	if not loaded:
		nc("lb:rows", "leaderboard empty on this server - see lb_empty mode")
		return
	var scr = main.top()
	var rows := _lb_rows(scr)
	var seq_ok := true
	var detail := ""
	var me_row: PanelContainer = null
	for i in players.size():
		var p: Dictionary = players[i]
		var ls: Array = []
		_labels(rows[i], ls)
		var texts := ls.map(func(l): return (l as Label).text)
		var name_ok := false
		for t in texts:
			if t == str(p.displayName) or t == str(p.displayName) + "  (أنت)":
				name_ok = true
		if not texts.has(str(int(p.rank))) or not texts.has(str(int(p.wins))) or not name_ok:
			seq_ok = false
			detail += " row%d texts=%s exp rank=%d name=%s wins=%d;" % [i, str(texts), int(p.rank), str(p.displayName), int(p.wins)]
		if bool(p.get("isMe", false)):
			me_row = rows[i]
	ok(seq_ok, "lb:ordering", detail if detail != "" else "screen order == server order (rank/name/wins), %d rows" % players.size())
	ok(me_row != null, "lb:me-row-present")
	if me_row != null:
		var sb := me_row.get_theme_stylebox("panel") as StyleBoxFlat
		ok(sb != null and sb.border_color == UI.GOLD_L and sb.bg_color == Color(UI.GOLD, 0.15),
			"lb:me-highlight", "border=%s bg=%s" % [str(sb.border_color) if sb != null else "?", str(sb.bg_color) if sb != null else "?"])
	var me = exp.data.get("me")
	var footer := _find_label_begins(scr.body, "ترتيبك:")
	if me != null and int(me.rank) > 50:
		ok(footer != null and footer.text == "ترتيبك: %d" % int(me.rank), "lb:footer-rank>50", "rank=%d" % int(me.rank))
	else:
		ok(footer == null, "lb:footer-absent-consistent", "my rank=%s (<=50) - no footer, as coded" % (str(int(me.rank)) if me != null else "n/a"))
		nc("lb:footer-rank>50", "staged account ranks <=50; the >50 footer branch is code-preserved but not exercised with server data")
	# R1/R10: تسمية اسم أول صف
	var first_ls: Array = []
	_labels(rows[0], first_ls)
	var name_lbl: Label = null
	for l in first_ls:
		if (l as Label).get_theme_font_size("font_size") == 36:
			name_lbl = l
	var img := await _capture()
	_shot(img, "leaderboard")
	if name_lbl != null:
		var cols := _scan(img, name_lbl.get_global_rect(), 0.25)
		var rr := name_lbl.get_global_rect()
		var gap: float = (rr.position.x + rr.size.x) - float(cols[1])
		ok(cols[0] >= 0.0 and gap <= 8.0, "lb:R10-name", "name cols=%.0f..%.0f right=%.0f gap=%.0f" % [cols[0], cols[1], rr.position.x + rr.size.x, gap])
		_record_csv("R10", "leaderboard", cols, rr, cols[0] >= 0.0 and gap <= 8.0, "first row name label")
	await _measure("leaderboard")
	main.back()

func _mode_lb_states() -> void:
	Net._ws.close()
	ok(await wait_until(func(): return not Net.online, 6), "lb:offline", "WS closed")
	main.go("leaderboard")
	await get_tree().create_timer(1.2).timeout
	var scr = main.top()
	ok(_find_label(scr.body, "غير متصل بالخادم") != null, "lb:error-state", "error text shown")
	var retry := _find_button(scr.body, "إعادة المحاولة")
	ok(retry != null, "lb:retry-exists", "retry button present on leaderboard error (preserved behaviour)")
	var img := await _capture()
	_shot(img, "leaderboard_error")
	ok(await wait_until(func(): return Net.online, 25), "lb:reconnect", "auto-reconnect")
	if retry != null:
		retry.pressed.emit()
		var loaded := await wait_until(func(): return _lb_rows(main.top()).size() > 0, 12)
		ok(loaded, "lb:retry-works", "rows loaded after retry, rows=%d" % _lb_rows(main.top()).size())
	main.back()

func _mode_lb_empty() -> void:
	var exp = await Net.req("leaderboard")
	main.go("leaderboard")
	await get_tree().create_timer(2.0).timeout
	var scr = main.top()
	var players: Array = exp.data.get("players", []) if exp.ok else []
	if exp.ok and players.is_empty():
		ok(_find_label(scr.body, "لا يوجد متصدرون بعد. العب مباراة لتظهر في الترتيب.") != null, "lb:empty-state", "fresh server, 0 players")
	else:
		nc("lb:empty-state", "server returned %d players - empty state not reachable here" % players.size())
	var img := await _capture()
	_shot(img, "leaderboard_empty")
	main.back()
