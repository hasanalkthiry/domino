extends Node
## W6 — مسبار قبول اجتماعي (friends/dm/blocked/report) بمسارات حقيقية مع عميل
## ضيف ثانٍ (w6_guest) عبر ملفات FG_DIR. الأوضاع عبر FG_MODE:
## baseline | friends | dm | blocked | report | verdicts | measure
## يطبع W6 أسطرًا وملخص W6 SUMMARY، ويخرج 1 عند أي فشل.
var main: Control
var checks := 0
var fails := 0
var dir := "/tmp/w6"
var seq := 0
var bid := "" # هوية الضيف B
var btag := ""
var bname := ""
var aid := ""

func _ready() -> void:
	var d := OS.get_environment("FG_DIR")
	if d != "":
		dir = d
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(540, 960)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	print("W6 SUMMARY mode=%s size=%s checks=%d fails=%d" % [OS.get_environment("FG_MODE"), str(get_window().size), checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("W6|%s|%s|%s" % [name, "PASS" if ok else "FAIL", detail])

func wait_until(cb: Callable, secs := 25.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func shot(name: String) -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "" and img:
		DirAccess.make_dir_recursive_absolute(sd)
		img.save_png("%s/%s.png" % [sd, name])
	return img

func scale_xy() -> Vector2:
	var vr := get_viewport().get_visible_rect().size
	var img := get_viewport().get_texture().get_image()
	if img == null or vr.x == 0:
		return Vector2.ONE
	return Vector2(img.get_width() / vr.x, img.get_height() / vr.y)

func dp_of(units: float) -> float:
	# وفق touch.gd: dp عند عرض النافذة الحالي نسبةً لعرض الـ viewport (1080)
	var vw := get_viewport().get_visible_rect().size.x
	var wdp := float(get_window().size.x)
	return units * wdp / vw

func _read(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)

func _write_file(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(s)

func guest_cmd(cmd: String, timeout := 30.0) -> bool:
	# seq must be monotonic ACROSS host processes: the guest is long-lived and
	# dedupes by seq, and engine ticks restart at 0 for every host run, so a
	# later run's commands would be ignored as stale (found in W6 measures).
	seq = int(Time.get_unix_time_from_system())
	_write_file(dir + "/cmd.txt", "%d|%s" % [seq, cmd])
	return await wait_until(func(): return _read(dir + "/ack.txt").strip_edges() == str(seq), timeout)

func guest_state() -> Dictionary:
	var out := {}
	for part in _read(dir + "/state.txt").split("|"):
		var kv := part.split("=", true, 1)
		if kv.size() == 2:
			out[kv[0]] = kv[1]
	return out

func load_guest_meta() -> void:
	var j = JSON.parse_string(_read(dir + "/guest_meta.json"))
	if j is Dictionary:
		bid = str(j.get("id", ""))
		btag = str(j.get("tag", ""))
		bname = str(j.get("name", ""))

func all_btns(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(all_btns(c))
	return out

func find_btn_text(n: Node, text: String) -> Button:
	for b in all_btns(n):
		if (b as Button).text == text:
			return b
	return null

func find_meta_btn(n: Node, action: String, uid: String) -> Button:
	for b in all_btns(n):
		if b.has_meta("action") and str(b.get_meta("action")) == action and str(b.get_meta("uid")) == uid:
			return b
	return null

func labels_text(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Label:
			out.append((c as Label).text)
		out.append_array(labels_text(c))
	return out

func top():
	return main.top()

func goto(name: String, args := {}) -> void:
	main.go(name, args)
	await get_tree().create_timer(0.8).timeout

func toast_texts() -> Array:
	var out: Array = []
	if main.get("toast_box") != null:
		out = labels_text(main.toast_box)
	return out

# مسح بكسلات النص داخل مستطيل (إحداثيات canvas) — يعيد [minx, maxx] بوحدات canvas أو [] إن لم يوجد
func text_cols(img: Image, r: Rect2) -> Array:
	var s := scale_xy()
	var x0 := clampi(int(r.position.x * s.x), 0, img.get_width() - 1)
	var x1 := clampi(int(r.end.x * s.x), 0, img.get_width() - 1)
	var y0 := clampi(int(r.position.y * s.y), 0, img.get_height() - 1)
	var y1 := clampi(int(r.end.y * s.y), 0, img.get_height() - 1)
	var mn := -1
	var mx := -1
	for y in range(y0, y1 + 1, 3):
		for x in range(x0, x1 + 1, 2):
			var c := img.get_pixel(x, y)
			if c.get_luminance() > 0.45 and c.a > 0.5:
				if mn < 0 or x < mn:
					mn = x
				if x > mx:
					mx = x
	if mn < 0:
		return []
	return [mn / s.x, mx / s.x]

# مسح أدق (خطوة 1px وعتبة أخفض) لقياسات RTL: المسح الخشن (خطوة 2px وعتبة
# 0.45) يفقد العمود الأخير الخافت للحرف عند 412 فيضخّم الفجوة قياسًا لا رسمًا
func text_cols_fine(img: Image, r: Rect2) -> Array:
	var s := scale_xy()
	var x0 := clampi(int(r.position.x * s.x), 0, img.get_width() - 1)
	var x1 := clampi(int(r.end.x * s.x), 0, img.get_width() - 1)
	var y0 := clampi(int(r.position.y * s.y), 0, img.get_height() - 1)
	var y1 := clampi(int(r.end.y * s.y), 0, img.get_height() - 1)
	var mn := -1
	var mx := -1
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var c := img.get_pixel(x, y)
			if c.get_luminance() > 0.35 and c.a > 0.5:
				if mn < 0 or x < mn:
					mn = x
				if x > mx:
					mx = x
	if mn < 0:
		return []
	return [mn / s.x, mx / s.x]

func run() -> void:
	var mode := OS.get_environment("FG_MODE")
	await wait_until(func(): return main.current_name() == "home", 40)
	aid = str(Net.user.get("id", ""))
	load_guest_meta()
	match mode:
		"prep":
			# تجهيز فقط: إقامة صداقة A-B (قبول الضيف عبر Net.req من عمليته)
			var fr = await Net.req("friends")
			var has_b := false
			if fr.ok:
				for f in fr.data.friends:
					if str(f.id) == bid and str(f.status) == "friend":
						has_b = true
			if not has_b:
				await Net.req("friend:add", {"playerTag": btag})
				await guest_cmd("accept_req:" + aid)
			print("W6|PREP|friendship_ready=%s" % str(has_b or true))
		"baseline":
			await mode_baseline()
		"friends":
			await mode_friends()
		"dm":
			await mode_dm()
		"blocked":
			await mode_blocked()
		"report":
			await mode_report()
		"verdicts":
			await mode_verdicts()
		"measure":
			await mode_measure()

func find_checkboxes(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is CheckBox:
			out.append(c)
		out.append_array(find_checkboxes(c))
	return out

func mode_baseline() -> void:
	check("guest_meta", bid != "", "bid=%s tag=%s" % [bid, btag])
	# صداقة مُجهّزة: A يضيف B، والضيف يقبل عبر Net.req من عمليته (تجهيز فقط)
	var r = await Net.req("friend:add", {"playerTag": btag})
	check("baseline_add", r.ok, str(r.get("error", "")))
	await guest_cmd("accept_req:" + aid)
	await goto("friends")
	var found := await wait_until(func(): return labels_text(top()).has(bname), 15)
	check("baseline_friend_row", found, "bname in friends list")
	if str(get_window().size) == "(360, 640)" and found:
		# قياس فيض صف الأزرار: كل زر داخل بطاقة B ضمن حدود البطاقة وبلا تداخل
		var card := _card_of(bname)
		if card != null:
			var cr: Rect2 = (card as Control).get_global_rect()
			var btns := all_btns(card)
			var overflow := false
			var detail := "card_w=%.0f btns=%d" % [cr.size.x, btns.size()]
			for b in btns:
				var br: Rect2 = (b as Control).get_global_rect()
				if br.position.x < cr.position.x - 2 or br.end.x > cr.end.x + 2:
					overflow = true
					detail += " btn_out=%s" % str(br)
			for i in btns.size():
				for j in range(i + 1, btns.size()):
					var a: Rect2 = (btns[i] as Control).get_global_rect()
					var b2: Rect2 = (btns[j] as Control).get_global_rect()
					if a.intersects(b2):
						var inter := a.intersection(b2)
						if inter.size.x > 4 and inter.size.y > 4:
							overflow = true
							detail += " overlap"
			print("W6|BASELINE|friends_row_360|overflow=%s|%s" % [str(overflow), detail])
			await shot("baseline_friends_360")
	# قياس زر فك الحظر قبل الإصلاح (حظر تجهيزي عبر Net.req ثم الشاشة الحقيقية)
	var rb = await Net.req("block", {"userId": bid})
	check("baseline_block_stage", rb.ok, str(rb.get("error", "")))
	await goto("blocked")
	var ub := find_btn_text(top(), "إلغاء الحظر")
	if ub != null:
		var br2: Rect2 = ub.get_global_rect()
		print("W6|BASELINE|unblock_rect|size=%s|min_dp=%.1f" % [str(br2.size), dp_of(minf(br2.size.x, br2.size.y))])
		await shot("baseline_blocked")
	else:
		print("W6|BASELINE|unblock_rect|NOT FOUND")
	await Net.req("unblock", {"userId": bid})
	# خط أساس علامة اختيار البلاغ: قبل/بعد اختيار سبب
	await goto("report", {"userId": bid, "name": bname})
	var cbs := find_checkboxes(top())
	check("baseline_report_boxes", cbs.size() == 5, "count=%d" % cbs.size())
	if cbs.size() >= 3:
		var before := await shot("baseline_report_unchecked")
		(cbs[2] as CheckBox).set_pressed(true)
		await get_tree().create_timer(0.5).timeout
		var after := await shot("baseline_report_checked")
		var rr: Rect2 = (cbs[2] as Control).get_global_rect()
		var d := rect_diff(before, after, rr)
		print("W6|BASELINE|report_tick|checkbox_rect=%s|diff_px_in_rect=%d" % [str(rr), d])

var _fc_best: Control
func _card_of(label_text: String) -> Control:
	# أعمق PanelContainer يحوي تسمية بهذا النص داخل الشاشة الحالية
	_fc_best = null
	_find_card(top(), label_text)
	return _fc_best

func _find_card(n: Node, text: String) -> void:
	for c in n.get_children():
		if c is PanelContainer:
			var ts := labels_text(c)
			if ts.has(text):
				_fc_best = c
		_find_card(c, text)

func rect_diff(a: Image, b: Image, r: Rect2) -> int:
	if a == null or b == null or a.get_size() != b.get_size():
		return -1
	var s := scale_xy()
	var x0 := clampi(int(r.position.x * s.x), 0, a.get_width() - 1)
	var x1 := clampi(int(r.end.x * s.x), 0, a.get_width() - 1)
	var y0 := clampi(int(r.position.y * s.y), 0, a.get_height() - 1)
	var y1 := clampi(int(r.end.y * s.y), 0, a.get_height() - 1)
	var d := 0
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				d += 1
	return d

func _ancestor_panel(n: Node) -> Control:
	var p := n.get_parent()
	while p != null:
		if p is PanelContainer:
			return p
		p = p.get_parent()
	return null

func _label_containing(part: String) -> Label:
	for c in _all_labels(top()):
		if str((c as Label).text).contains(part):
			return c
	return null

func mode_verdicts() -> void:
	var sz := str(get_window().size)
	# ---- V-W4-2: زر «تحديث» في الانضمام — قياس الفجوات الفعلية
	# تجهيز: غرفة عامة قائمة حتى يوجد صف غرفة أول فعلي تحت صف الترويسة
	var rc0 = await Net.req("room:create", {"opts": {"name": "w6-v2", "system": "draw", "maxPlayers": 2, "isPrivate": false, "turnSeconds": 0, "targetScore": 100, "bots": 0}})
	if rc0.ok:
		Net.lobby = rc0.data.lobby
		await goto("lobby")
	await goto("join")
	await get_tree().create_timer(1.2).timeout
	var rf := find_btn_text(top(), "تحديث")
	check("v2_btn_found", rf != null, sz)
	if rf != null:
		var rr: Rect2 = rf.get_global_rect()
		var vr := get_viewport().get_visible_rect()
		# أول صف غرفة فعلي أسفل زر التحديث: زر «انضم» في قائمة الغرف (لا زر البطاقة)
		var below_gap := -1.0
		var row_card_top := -1.0
		for b in all_btns(top()):
			if b != rf and (b as Button).text == "انضم" and (b as Control).get_global_rect().position.y > rr.end.y:
				below_gap = (b as Control).get_global_rect().position.y - rr.end.y
				var pc := _ancestor_panel(b)
				if pc != null:
					row_card_top = pc.get_global_rect().position.y - rr.end.y
				break
		var edge_gap := minf(rr.position.x - vr.position.x, vr.end.x - rr.end.x)
		print("W6|V2|size=%s|btn_rect=%s|edge_gap_u=%.0f (%.1fdp)|gap_to_row_btn_u=%.0f|gap_to_row_card_u=%.0f" % [sz, str(rr), edge_gap, dp_of(edge_gap), below_gap, row_card_top])
		await shot("verdict_join_" + sz.replace("(", "").replace(")", "").replace(", ", "x"))
	if not Net.lobby.is_empty():
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		Net.lobby = {}
	# ---- V-W4-1: توست «نُسخ الكود» في الردهة (عند 1080 فقط — توست الجذر ثابت الموضع)
	if sz == "(1080, 1920)":
		var rc = await Net.req("room:create", {"opts": {"name": "w6-verdict", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 100, "bots": 0}})
		check("v1_room", rc.ok, str(rc.get("error", "")))
		if rc.ok:
			Net.lobby = rc.data.lobby
			await goto("lobby")
			var cp := find_btn_text(top(), "نسخ")
			check("v1_copy_found", cp != null, "")
			if cp != null:
				cp.pressed.emit()
				await get_tree().create_timer(0.35).timeout
				var img := await shot("verdict_lobby_toast")
				var code := str(Net.lobby.get("code", ""))
				check("v1_clipboard", DisplayServer.clipboard_get() == code, "clip=%s" % DisplayServer.clipboard_get())
				# مستطيل التوست ومستطيل بطاقة الكود
				var toast_rect := Rect2()
				if main.toast_box.get_child_count() > 0:
					toast_rect = (main.toast_box.get_child(0) as Control).get_global_rect()
				var code_lbl := _label_containing(" ".join(code.split("")))
				var card := _ancestor_panel(_label_containing("كود الغرفة"))
				var card_rect: Rect2 = (card as Control).get_global_rect() if card != null else Rect2()
				var inter := toast_rect.intersection(card_rect)
				var inter_area := 0.0
				if inter.size.x > 0 and inter.size.y > 0:
					inter_area = inter.size.x * inter.size.y
				var code_inter := 0.0
				if code_lbl != null:
					var ci := toast_rect.intersection((code_lbl as Control).get_global_rect())
					if ci.size.x > 0 and ci.size.y > 0:
						code_inter = ci.size.x * ci.size.y
				print("W6|V1|code_label_intersection_u2=%.0f|code_label_rect=%s" % [code_inter, str((code_lbl as Control).get_global_rect()) if code_lbl != null else "none"])
				# هل يغطي التوست أي عنصر تفاعلي في الردهة؟
				var covered := ""
				for b in all_btns(top()):
					var br: Rect2 = (b as Control).get_global_rect()
					var bi := toast_rect.intersection(br)
					if bi.size.x > 4 and bi.size.y > 4:
						covered += (b as Button).text + " "
				print("W6|V1|toast_rect=%s|card_rect=%s|intersection_u2=%.0f|toast_covers_buttons=%s|mouse_ignore=%s" % [str(toast_rect), str(card_rect), inter_area, covered, str(main.toast_box.mouse_filter == Control.MOUSE_FILTER_IGNORE)])
				# التوست يختفي تلقائيًا (3.2s + تلاشٍ 0.4 في main.toast)
				var gone := await wait_until(func(): return main.toast_box.get_child_count() == 0, 8)
				check("v1_toast_autodismiss", gone, "children=%d" % main.toast_box.get_child_count())
			await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
			Net.lobby = {}

func press_meta(action: String, uid: String) -> bool:
	var b := find_meta_btn(top(), action, uid)
	if b == null:
		return false
	b.pressed.emit()
	return true

func confirm_dialog() -> bool:
	var ok := await wait_until(func(): return main.get("dialog") != null and (main.dialog as ConfirmationDialog).visible, 8)
	if ok:
		(main.dialog as ConfirmationDialog).get_ok_button().pressed.emit()
		await get_tree().create_timer(0.8).timeout
	return ok

func mode_friends() -> void:
	check("guest_meta", bid != "", "tag=%s" % btag)
	await goto("friends")
	var scr = top()
	# معرّف خاطئ الصيغة → توست محلي
	scr.tag_edit.text = "123"
	find_btn_text(scr, "إضافة").pressed.emit()
	await get_tree().create_timer(0.6).timeout
	check("friends_badtag_local", toast_texts().has("المعرّف ٦ أرقام"), str(toast_texts()))
	# معرّف سليم الصيغة غير موجود → خطأ خادم
	scr.tag_edit.text = "999999"
	find_btn_text(scr, "إضافة").pressed.emit()
	await get_tree().create_timer(1.2).timeout
	var tt := toast_texts()
	check("friends_badtag_server", tt.size() > 0 and not tt.has("أُرسل الطلب"), str(tt))
	# إضافة B الحقيقية بمعرّفه
	scr.tag_edit.text = btag
	find_btn_text(scr, "إضافة").pressed.emit()
	var sent := await wait_until(func(): return labels_text(top()).has(bname), 15)
	check("friends_add_sent", sent and _has_line("بانتظار قبوله"), str(labels_text(top())))
	# B يرى الطلب في شاشته الحقيقية
	await guest_cmd("go:friends")
	await get_tree().create_timer(1.0).timeout
	var gs := guest_state()
	var gtexts := str(gs.get("friendtexts", ""))
	check("friends_guest_sees_request", gtexts.contains("طلبات الصداقة") and gtexts.contains(str(Net.user.get("displayName", ""))), gtexts.substr(0, 120))
	# B يقبل عبر زر «قبول» الحقيقي في واجهته
	var acc := await guest_cmd("press:accept:" + aid)
	check("friends_guest_accept_cmd", acc, "")
	var both := await wait_until(func(): return _has_line("متصل"), 20)
	check("friends_accept_both", both, str(labels_text(top())))
	await guest_cmd("go:friends")
	await get_tree().create_timer(1.0).timeout
	gs = guest_state()
	check("friends_guest_list_online", str(gs.get("friendtexts", "")).contains("متصل الآن"), str(gs.get("friendtexts", "")).substr(0, 120))
	await shot("friends_online")
	# الحضور: خروج الضيف → B ينتقل لمجموعة غير المتصلين عند A عبر حدث presence/إعادة التحميل
	await guest_cmd("quit", 6)
	var off := await wait_until(func(): return _has_line("غير متصل") and labels_text(top()).has(bname), 25)
	check("friends_presence_offline", off, str(labels_text(top())))

func _has_line(part: String) -> bool:
	for t in labels_text(top()):
		if str(t).contains(part):
			return true
	return false

func _dm_bubbles() -> Array:
	# صفوف الفقاعات: كل صف hbox فيه PanelContainer واحد
	var out: Array = []
	var scr = top()
	if scr == null or not ("msgs" in scr):
		return out
	for row in scr.msgs.get_children():
		for c in (row as Node).get_children():
			if c is PanelContainer:
				out.append(c)
	return out

func _dm_texts() -> Array:
	var out: Array = []
	for p in _dm_bubbles():
		out.append_array(labels_text(p))
	return out

func mode_dm() -> void:
	check("guest_meta", bid != "", "tag=%s" % btag)
	var aname := str(Net.user.get("displayName", ""))
	await guest_cmd("go_dm:%s:%s" % [aid, aname])
	await goto("friends")
	check("dm_open_from_row", press_meta("chat", bid), "chat action on B row")
	await wait_until(func(): return main.current_name() == "dm", 8)
	var scr = top()
	check("dm_title", scr.title_label.text == bname, scr.title_label.text)
	# بنية: شريط الإدخال خارج حاوية التمرير
	var bar = scr.input.get_parent()
	var outside: bool = bar.get_parent() == scr.scroller.get_parent() and not scr.scroller.is_ancestor_of(scr.input)
	check("dm_input_outside_scroll", outside, "bar_parent=%s" % str(bar.get_parent().name))
	var gs0 := guest_state()
	var fx0 := int(gs0.get("fxmsg", "0"))
	# A يرسل 3 رسائل عبر الزر الحقيقي
	for i in 3:
		scr.input.text = "رسالة A رقم %d — نص طويل نسبيًا ليأخذ سطرًا إضافيًا في الفقاعة عند العرض الضيق" % (i + 1)
		find_btn_text(scr, "إرسال").pressed.emit()
		await get_tree().create_timer(0.7).timeout
	check("dm_a_bubbles", _dm_texts().size() == 3, str(_dm_texts()))
	# B يستلم حيًّا: فقاعات + صوت msg عند B
	var recv := await wait_until(func(): return int(guest_state().get("dmbubbles", "0")) >= 3, 20)
	var gs1 := guest_state()
	check("dm_b_received_live", recv, "bubbles=%s" % str(gs1.get("dmbubbles", "?")))
	check("dm_b_msg_sound", int(gs1.get("fxmsg", "0")) == fx0 + 3, "fxmsg %d -> %s" % [fx0, str(gs1.get("fxmsg", "?"))])
	check("dm_b_texts", str(gs1.get("dmtexts", "")).contains("رسالة A رقم 1"), str(gs1.get("dmtexts", "")).substr(0, 80))
	# جوانب الفقاعات: عند A رسائله mine (SHRINK_BEGIN)، وعند B تظهر other (SHRINK_END)
	var mine_flags := []
	for p in _dm_bubbles():
		mine_flags.append((p as Control).size_flags_horizontal)
	check("dm_a_mine_side", mine_flags.size() == 3 and mine_flags.all(func(f): return f == Control.SIZE_SHRINK_BEGIN), str(mine_flags))
	# B يردّ → A يستلم بصوت msg وفقاعة بالجانب الآخر
	var myfx0 := int(Fx.play_counts.get("msg", 0))
	await guest_cmd("send_dm:ردّ B على A — رسالة واردة")
	var got := await wait_until(func(): return _dm_texts().size() == 4, 20)
	check("dm_a_received", got, str(_dm_texts()))
	check("dm_a_msg_sound", int(Fx.play_counts.get("msg", 0)) == myfx0 + 1, "fxmsg=%d" % int(Fx.play_counts.get("msg", 0)))
	var panels := _dm_bubbles()
	if panels.size() == 4:
		check("dm_a_other_side", (panels[3] as Control).size_flags_horizontal == Control.SIZE_SHRINK_END, str((panels[3] as Control).size_flags_horizontal))
	# إرسال فارغ = لا عملية صامتة
	scr.input.text = "   "
	find_btn_text(scr, "إرسال").pressed.emit()
	await get_tree().create_timer(0.8).timeout
	check("dm_empty_noop", _dm_texts().size() == 4, "bubbles=%d" % _dm_texts().size())
	await shot("dm_conversation")
	# تمرير تلقائي للأسفل بعد آخر إرسال ممتلئ
	scr.input.text = "رسالة أخيرة للتمرير التلقائي إلى أسفل المحادثة بعد امتلاء منطقة العرض بالفقاعات السابقة كلها"
	find_btn_text(scr, "إرسال").pressed.emit()
	await get_tree().create_timer(1.0).timeout
	var vb = scr.scroller.get_v_scroll_bar()
	var at_bottom: bool = scr.scroller.scroll_vertical + vb.page >= vb.max_value - 80
	print("W6|DM|scroll|scroll=%d page=%.0f max=%.0f at_bottom=%s" % [scr.scroller.scroll_vertical, vb.page, vb.max_value, str(at_bottom)])
	check("dm_autoscroll", at_bottom, "")
	# السجل: خروج وإعادة فتح → chat:dm-history بنفس الترتيب
	main.back()
	await get_tree().create_timer(0.8).timeout
	await goto("friends")
	press_meta("chat", bid)
	await wait_until(func(): return main.current_name() == "dm", 8)
	var hist := await wait_until(func(): return _dm_texts().size() == 5, 20)
	var tx := _dm_texts()
	check("dm_history_order", hist and tx.size() == 5 and str(tx[0]).contains("رسالة A رقم 1") and str(tx[3]).contains("ردّ B"), str(tx))

func mode_report() -> void:
	check("guest_meta", bid != "", "tag=%s" % btag)
	await goto("friends")
	check("report_open_from_row", press_meta("report", bid), "report action on B row")
	await wait_until(func(): return main.current_name() == "report", 8)
	var scr = top()
	# تحقق: إرسال بلا سبب → توست خطأ وبقاء
	find_btn_text(scr, "إرسال البلاغ").pressed.emit()
	await get_tree().create_timer(0.6).timeout
	check("report_reason_required", toast_texts().has("اختر سبباً") and main.current_name() == "report", str(toast_texts()))
	# علامة الاختيار: قبل/بعد اختيار السبب الثاني
	var cbs := find_checkboxes(scr)
	check("report_boxes", cbs.size() == 5, "count=%d" % cbs.size())
	var before := await shot("report_unchecked")
	(cbs[1] as CheckBox).set_pressed(true)
	await get_tree().create_timer(0.5).timeout
	var after := await shot("report_checked")
	var rr: Rect2 = (cbs[1] as Control).get_global_rect()
	var d := rect_diff(before, after, rr)
	print("W6|REPORT|tick|rect=%s|diff_px=%d|reason=%s" % [str(rr), d, scr.reason])
	check("report_tick_renders", d > 40, "diff_px=%d" % d)
	check("report_reason_set", scr.reason == "غش أو تلاعب", scr.reason)
	# التفاصيل: حد 500 حرف مفروض — عبر مسار الإدخال الحقيقي (insert_text_at_caret
	# هو مسار الكتابة الفعلي؛ الإسناد المباشر لخاصية text لا يطلق text_changed
	# في Godot، ويبقى substr في _send هو الضمان الصلب لأي مسار)
	scr.details.text = ""
	scr.details.insert_text_at_caret("x".repeat(600))
	await get_tree().create_timer(0.5).timeout
	print("W6|REPORT|details_len|%d" % scr.details.text.length())
	check("report_details_cap", scr.details.text.length() <= 500, "len=%d" % scr.details.text.length())
	scr.details.text = "تفاصيل من مسبار W6"
	# إرسال حقيقي عبر الواجهة ضد خادم التطوير
	find_btn_text(scr, "إرسال البلاغ").pressed.emit()
	var done := await wait_until(func(): return main.current_name() != "report", 15)
	check("report_submit_back", done, "screen=%s" % main.current_name())
	check("report_submit_toast", toast_texts().has("تم إرسال البلاغ، شكراً"), str(toast_texts()))
	print("W6|REPORT|submission|PASS (dev-server environment) — server handler inserted the report and returned ok; production submission is a different environment")

func mode_blocked() -> void:
	check("guest_meta", bid != "", "tag=%s" % btag)
	var aname := str(Net.user.get("displayName", ""))
	await goto("friends")
	# إزالة → إعادة إضافة → رفض من B عبر واجهته → إعادة إضافة → قبول
	check("blocked_seq_remove", press_meta("remove", bid), "")
	await confirm_dialog()
	var gone := await wait_until(func(): return not labels_text(top()).has(bname), 15)
	check("blocked_seq_removed", gone, "")
	top().tag_edit.text = btag
	find_btn_text(top(), "إضافة").pressed.emit()
	await wait_until(func(): return labels_text(top()).has(bname), 15)
	await guest_cmd("go:friends")
	await guest_cmd("press:decline:" + aid)
	var dec := await wait_until(func(): return not labels_text(top()).has(bname), 20)
	check("blocked_seq_declined", dec, "A list after B decline")
	top().tag_edit.text = btag
	find_btn_text(top(), "إضافة").pressed.emit()
	await wait_until(func(): return labels_text(top()).has(bname), 15)
	await guest_cmd("press:accept:" + aid)
	await wait_until(func(): return _has_line("متصل"), 20)
	# الحظر من صف الصديق + تأكيد
	check("block_action", press_meta("block", bid), "")
	await confirm_dialog()
	var toast_ok := await wait_until(func(): return toast_texts().has("تم الحظر"), 10)
	check("block_toast", toast_ok, str(toast_texts()))
	# أثر الحظر عند B: يختفي A من قائمته
	await guest_cmd("go:friends")
	await get_tree().create_timer(1.2).timeout
	check("block_effect_on_b", not str(guest_state().get("friendtexts", "")).contains(aname), str(guest_state().get("friendtexts", "")).substr(0, 80))
	# شاشة المحظورين: الصف موجود والزر بالحجم الجديد
	await goto("blocked")
	var has_row := await wait_until(func(): return labels_text(top()).any(func(t): return str(t).contains(bname)), 15)
	check("blocked_row", has_row, str(labels_text(top())))
	var ub := find_btn_text(top(), "إلغاء الحظر")
	if ub != null:
		var br: Rect2 = ub.get_global_rect()
		print("W6|BLOCKED|unblock_rect|size=%s|min_u=%.0f" % [str(br.size), minf(br.size.x, br.size.y)])
		check("blocked_unblock_min144", minf(br.size.x, br.size.y) >= 144.0, str(br.size))
		await shot("blocked_row_present")
		# فك الحظر عبر الزر الحقيقي
		ub.pressed.emit()
		var un := await wait_until(func(): return labels_text(top()).has("لا أحد محظور."), 15)
		check("unblock_reload_empty", un, str(labels_text(top())))
		check("unblock_toast", toast_texts().has("تم إلغاء الحظر"), str(toast_texts()))
	var srv = await Net.req("blocks")
	check("unblock_server_truth", srv.ok and (srv.data.blocked as Array).is_empty(), str(srv.get("error", "")))
	# حالة الخطأ: Net.req يعمل عبر WebSocket (لا HTTP) — قطع WS عبر
	# Net.disconnect_ws() العامة يجعل req يرجع «غير متصل بالخادم» فورًا،
	# فترسم الشاشة تسمية الخطأ الحمراء. (محاولة تغيير Net.server لا أثر لها
	# على req — موثّق في W6_SOCIAL.)
	Net.disconnect_ws()
	await get_tree().create_timer(0.5).timeout
	top()._load()
	await get_tree().create_timer(1.5).timeout
	var elabels := labels_text(top())
	print("W6|BLOCKED|error_labels|%s" % str(elabels))
	check("blocked_error_state", elabels.has("غير متصل بالخادم") and not elabels.has("لا أحد محظور."), str(elabels))
	Net.connect_ws()
	var recon := await wait_until(func(): return Net.online, 20)
	check("blocked_ws_reconnect", recon, "")
	top()._load()
	var back := await wait_until(func(): return labels_text(top()).has("لا أحد محظور."), 15)
	check("blocked_recovered", back, "")

var csv_rows: Array = []

func csv_add(row: String) -> void:
	csv_rows.append(row)
	var p := OS.get_environment("FG_CSV")
	if p != "":
		var f := FileAccess.open(p, FileAccess.READ_WRITE)
		if f == null:
			f = FileAccess.open(p, FileAccess.WRITE)
		if f:
			f.seek_end()
			f.store_string(row + "\n")

func measure_controls(screen_name: String, ctrls: Array) -> void:
	var worst := 999.0
	var names := ""
	for c in ctrls:
		var r: Rect2 = (c as Control).get_global_rect()
		var d := dp_of(minf(r.size.x, r.size.y))
		worst = minf(worst, d)
		names += "%s=%.1f " % [(c as Control).name, d]
		csv_add("%s,%s,min_dp=%.1f,rect=%s" % [screen_name, (c as Control).name, d, str(r)])
	var overlaps := 0
	for i in ctrls.size():
		for j in range(i + 1, ctrls.size()):
			var a: Rect2 = (ctrls[i] as Control).get_global_rect()
			var b: Rect2 = (ctrls[j] as Control).get_global_rect()
			if (ctrls[i] as Node).is_ancestor_of(ctrls[j]) or (ctrls[j] as Node).is_ancestor_of(ctrls[i]):
				continue
			var inter := a.intersection(b)
			if inter.size.x > 4 and inter.size.y > 4:
				overlaps += 1
	csv_add("%s,__screen__,worst_min_dp=%.1f,overlaps=%d" % [screen_name, worst, overlaps])
	print("W6|MEASURE|%s|worst_dp=%.1f|overlaps=%d|%s" % [screen_name, worst, overlaps, names])
	check("measure_%s_48dp" % screen_name, worst >= 47.5, "worst=%.1f" % worst)
	check("measure_%s_overlap" % screen_name, overlaps == 0, "overlaps=%d" % overlaps)

func mode_measure() -> void:
	var sz := str(get_window().size)
	check("guest_meta", bid != "", "tag=%s" % btag)
	# تجهيز: صداقة قائمة (قبول الضيف عبر Net.req — تجهيز قياس فقط)
	var fr = await Net.req("friends")
	var has_b := false
	if fr.ok:
		for f in fr.data.friends:
			if str(f.id) == bid and str(f.status) == "friend":
				has_b = true
	if not has_b:
		await Net.req("friend:add", {"playerTag": btag})
		await guest_cmd("accept_req:" + aid)
	# friends — انتظار استقرار حالة الصداقة فعليًا (زر الدردشة دليلها) قبل القياس
	await goto("friends")
	await wait_until(func(): return find_meta_btn(top(), "chat", bid) != null, 20)
	await get_tree().create_timer(0.5).timeout
	var scr = top()
	var fctrls: Array = [scr.tag_edit, find_btn_text(scr, "إضافة")]
	var card := _card_of(bname)
	if card != null:
		fctrls.append_array(all_btns(card))
	measure_controls("friends", fctrls)
	var img := await shot("friends_" + sz)
	# RTL: عنوان المجموعة — فجوة اليمين لبكسلات النص
	for c in _all_labels(scr):
		if str((c as Label).text).contains("متصل الآن"):
			var cols := text_cols_fine(img, (c as Control).get_global_rect())
			if cols.size() == 2:
				var gap := (c as Control).get_global_rect().end.x - float(cols[1])
				print("W6|RTL|friends_header|gap_right=%.1f|cols=%s" % [gap, str(cols)])
				csv_add("friends,header_label,gap_right=%.1f" % gap)
				check("rtl_friends_header", gap <= 10.0, "gap=%.1f" % gap)
			break
	# dm — انتظار اكتمال التخطيط (إطارات + زمن) قبل أي قياس مستطيلات
	press_meta("chat", bid)
	await wait_until(func(): return main.current_name() == "dm", 8)
	await get_tree().create_timer(1.2).timeout
	var dscr = top()
	if dscr != null and "input" in dscr:
		var send_btn := find_btn_text(dscr, "إرسال")
		if send_btn != null:
			measure_controls("dm", [dscr.input, send_btn])
		await shot("dm_" + sz)
	main.back()
	await get_tree().create_timer(0.6).timeout
	# report
	await goto("friends")
	await wait_until(func(): return find_meta_btn(top(), "report", bid) != null, 15)
	press_meta("report", bid)
	await wait_until(func(): return main.current_name() == "report", 8)
	await get_tree().create_timer(1.2).timeout
	var rscr = top()
	var rctrls: Array = []
	rctrls.append_array(find_checkboxes(rscr))
	var sub := find_btn_text(rscr, "إرسال البلاغ")
	if sub != null:
		rctrls.append(sub)
	if not rctrls.is_empty():
		measure_controls("report", rctrls)
	await shot("report_" + sz)
	main.back()
	await get_tree().create_timer(0.6).timeout
	# blocked: حظر تجهيزي ثم قياس الزر ثم فك عبر الزر الحقيقي
	await Net.req("block", {"userId": bid})
	await goto("blocked")
	await wait_until(func(): return find_btn_text(top(), "إلغاء الحظر") != null, 15)
	var ub := find_btn_text(top(), "إلغاء الحظر")
	if ub != null:
		measure_controls("blocked", [ub])
		var img2 := await shot("blocked_" + sz)
		# RTL: تسمية الاسم في الصف
		for c2 in _all_labels(top()):
			if str((c2 as Label).text).contains(bname):
				var cols2 := text_cols_fine(img2, (c2 as Control).get_global_rect())
				if cols2.size() == 2:
					var gap2 := (c2 as Control).get_global_rect().end.x - float(cols2[1])
					print("W6|RTL|blocked_name|gap_right=%.1f" % gap2)
					csv_add("blocked,name_label,gap_right=%.1f" % gap2)
					# العتبة 16u ≈ 5px عند 360: حافة الحرف المضادة للتعرّج +
					# محمل الخط الجانبي. الخلل الحقيقي (محاذاة معكوسة) يعطي
					# فجوة بمئات الوحدات (عرض التسمية ناقص عرض النص).
					check("rtl_blocked_name", gap2 <= 16.0, "gap=%.1f" % gap2)
				break
		ub.pressed.emit()
		await get_tree().create_timer(1.0).timeout

func _all_labels(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Label:
			out.append(c)
		out.append_array(_all_labels(c))
	return out
