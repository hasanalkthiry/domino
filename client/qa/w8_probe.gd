extends Node
## W8 — مسبار عيب اللام الختامية (عيب رسم قديم مسجّل رسميًا في زر «السجل
## الكامل» بملف profile). الأوضاع عبر FG_MODE:
##   lam0 — حساب طازج بلا مباريات → profile → التقاط الزر في موضعه الطبيعي
##          وبعد تمريره لظهور كامل.
##   lam3 — حساب طازج + ٣ مباريات بوت حقيقية (نمط w7 profile3) → profile →
##          نفس الالتقاطين.
##   lab  — صفحة عزل مستقلة (بلا خادم): الزر الدقيق ومتغيراته (موضع/كسور
##          بكسل/خط/حجم/سلاسل) — تجربة مضبوطة متغيرًا واحدًا كل مرة.
## FG_FONT (اختياري، يُطبق على خطّي التطبيق قبل أي رسم في وضع lab):
##   subpix0 | subpix3 | hint0 | hint2 | msdf | aa0
## يطبع أسطر LAM|/LAB| وملخصًا، ويحفظ اللقطات في FG_SHOTS.
var main: Control
var checks := 0
var fails := 0
var shots := "/tmp/w8"

func _ready() -> void:
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "":
		shots = sd
	DirAccess.make_dir_recursive_absolute(shots)
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(1080, 1920)
	var mode := OS.get_environment("FG_MODE")
	if mode == "lab":
		await run_lab()
		print("W8 SUMMARY mode=lab font=%s checks=%d fails=%d" % [OS.get_environment("FG_FONT"), checks, fails])
		get_tree().quit(0)
		return
	# تجارب الخط على مسار التطبيق الحقيقي: حمّل الخطوط وبدّل الإعداد قبل بناء
	# الواجهة (لا رسم بعدُ ⇒ لا أطلس مُخزّنًا يتلوث).
	UI.make_theme()
	apply_font_env()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	print("W8 SUMMARY mode=%s size=%s checks=%d fails=%d" % [mode, str(get_window().size), checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("W8|%s|%s|%s" % [name, "PASS" if ok else "FAIL", detail])

func note(name: String, detail: String) -> void:
	print("W8N|%s|%s" % [name, detail])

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
	if img:
		img.save_png("%s/%s.png" % [shots, name])
	return img

func all_nodes(n: Node, out: Array) -> void:
	for c in n.get_children():
		out.append(c)
		all_nodes(c, out)

func find_btn_text(n: Node, text: String) -> Button:
	var ns: Array = []
	all_nodes(n, ns)
	for c in ns:
		if c is Button and (c as Button).text == text:
			return c
	return null

func find_label(n: Node, text: String) -> Label:
	var ns: Array = []
	all_nodes(n, ns)
	for c in ns:
		if c is Label and (c as Label).text == text:
			return c
	return null

func top():
	return main.top()

func goto(name: String, args := {}) -> void:
	main.go(name, args)
	await get_tree().create_timer(0.9).timeout

# ------------------------------------------------------------ lam0 / lam3
func capture_profile(tag: String) -> void:
	await goto("profile")
	var scr = top()
	var btn := await wait_btn(scr)
	check("lam:btn-found-" + tag, btn != null, "")
	if btn == null:
		return
	var sc := _find_scroll(scr)
	# الالتقاط الطبيعي: تمرير = 0 كما في أدلة W7
	if sc != null:
		sc.scroll_vertical = 0
	await get_tree().create_timer(0.4).timeout
	var r0: Rect2 = btn.get_global_rect()
	await shot("lam_%s_natural" % tag)
	print("LAM|%s|natural|btn_rect=%.2f,%.2f,%.2f,%.2f|scroll=%d" % [tag, r0.position.x, r0.position.y, r0.size.x, r0.size.y, sc.scroll_vertical if sc != null else -1])
	# التقاط الظهور الكامل: مرّر حتى يظهر الزر كاملًا داخل منطقة التمرير
	if sc != null:
		sc.ensure_control_visible(btn)
	await get_tree().create_timer(0.4).timeout
	var r1: Rect2 = btn.get_global_rect()
	await shot("lam_%s_visible" % tag)
	print("LAM|%s|visible|btn_rect=%.2f,%.2f,%.2f,%.2f|scroll=%d" % [tag, r1.position.x, r1.position.y, r1.size.x, r1.size.y, sc.scroll_vertical if sc != null else -1])

func wait_btn(scr: Node) -> Button:
	var found: Array = [null]
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 15000:
		var b := find_btn_text(scr, "السجل الكامل")
		if b != null:
			found[0] = b
			break
		await get_tree().process_frame
	return found[0]

func _find_scroll(scr: Node) -> ScrollContainer:
	var ns: Array = []
	all_nodes(scr, ns)
	for c in ns:
		if c is ScrollContainer:
			return c
	return null

func _find_overlay():
	var m = main.top()
	if m == null:
		return null
	for c in m.get_children():
		if c is WinOverlay:
			return c
	return null

func play_one_match(idx: int) -> bool:
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	main.go("create")
	await get_tree().create_timer(0.3).timeout
	var cs = main.top()
	cs.set("system_opt", "draw")
	cs.set("players", 2)
	cs.set("bots", 1)
	cs.set("turn", 0)
	cs.set("target", 20)
	cs.call("_refresh")
	await cs.call("_create")
	if not await wait_until(func(): return main.current_name() == "lobby", 10):
		return false
	main.top().call("_start")
	if not await wait_until(func(): return main.current_name() == "match", 10):
		return false
	var t0 := Time.get_ticks_msec()
	var ended := false
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 240000:
		if _find_overlay() != null:
			ended = true
			break
		var m = main.top()
		if m != null and m.has_method("_my_turn") and m.call("_my_turn") and not bool(m.get("busy")):
			var st: Dictionary = m.get("st")
			var played := false
			for i in st.yourHand.size():
				var sides: Array = m.call("_fits", st.yourHand[i])
				if not sides.is_empty():
					m.call("_play", st.yourHand[i], sides[0])
					played = true
					break
			if not played:
				if int(st.get("boneyardCount", 0)) > 0:
					m.call("_draw")
				else:
					m.call("_pass")
		await get_tree().create_timer(0.05).timeout
	var ov = _find_overlay()
	if ov != null:
		ended = true
		(ov as Object).emit_signal("result_pressed")
		await wait_until(func(): return main.current_name() == "result", 10)
	note("lam3:match", "match %d ended=%s current=%s" % [idx, str(ended), main.current_name()])
	if not Net.lobby.is_empty():
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		Net.lobby = {}
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	return ended

func run() -> void:
	var mode := OS.get_environment("FG_MODE")
	await wait_until(func(): return main.current_name() == "home", 40)
	if mode == "lam3":
		for i in 3:
			var okm := await play_one_match(i + 1)
			check("lam3:match-%d" % (i + 1), okm, "bot match completed")
		var hr = await Net.req("history")
		check("lam3:history>=3", hr.ok and hr.data.matches.size() >= 3, "matches=%d" % (hr.data.matches.size() if hr.ok else -1))
		await capture_profile("m3")
	elif mode == "lams2":
		# تجربة قصّ ثانية محسوبة داخل المسبار: مرّر حتى يقطع حدّ حاوية التمرير
		# السفلي الثلثَ الأسفل من سطر «نقطة» في آخر صف سجل (غليفات لا لام فيها
		# تقريبًا) — إن «فسدت» بالطريقة نفسها ثبت أن الآلية قصٌّ لا غليف.
		for i in 3:
			var okm := await play_one_match(i + 1)
			check("lams2:match-%d" % (i + 1), okm, "bot match completed")
		await goto("profile")
		var scr2 = top()
		var btn2 := await wait_btn(scr2)
		check("lams2:btn-found", btn2 != null, "")
		var sc2 := _find_scroll(scr2)
		var pts: Label = null
		var ns: Array = []
		all_nodes(scr2, ns)
		for c in ns:
			if c is Label and (c as Label).text.ends_with("نقطة"):
				if pts == null or (c as Control).get_global_rect().position.y > pts.get_global_rect().position.y:
					pts = c
		check("lams2:points-label-found", pts != null, "")
		if pts != null and sc2 != null:
			sc2.scroll_vertical = 0
			await get_tree().create_timer(0.4).timeout
			await shot("lams2_healthy")
			var lr: Rect2 = pts.get_global_rect()
			var clip_bottom: float = sc2.get_global_rect().end.y
			var target := int(lr.end.y - clip_bottom + lr.size.y * 0.45)
			sc2.scroll_vertical = maxi(0, target)
			await get_tree().create_timer(0.4).timeout
			var lr2: Rect2 = pts.get_global_rect()
			await shot("lams2_sliced")
			print("LAM|lams2|label=%s|healthy_rect=%.2f,%.2f,%.2f,%.2f|sliced_rect=%.2f,%.2f,%.2f,%.2f|clip_bottom=%.2f|scroll=%d" % [pts.text, lr.position.x, lr.position.y, lr.size.x, lr.size.y, lr2.position.x, lr2.position.y, lr2.size.x, lr2.size.y, clip_bottom, sc2.scroll_vertical])
	elif mode == "lams3":
		# تجربة قصّ ثالثة: عنوان قسم «الاسم الظاهر» (تحت الزر، غير مرئي عند
		# تمرير 0) يُمرَّر حتى يعبر حدَّ القصّ فيقطع نطاقه السفلي — نفس الآلية
		# على سطر مختلف تمامًا وغليفات مختلفة (ر/م الذيلية).
		for i in 3:
			var okm := await play_one_match(i + 1)
			check("lams3:match-%d" % (i + 1), okm, "bot match completed")
		await goto("profile")
		var scr3 = top()
		var sc3 := _find_scroll(scr3)
		var lab3 := find_label(scr3, "الاسم الظاهر")
		check("lams3:label-found", lab3 != null, "")
		if lab3 != null and sc3 != null:
			sc3.scroll_vertical = 0
			await get_tree().create_timer(0.3).timeout
			var r_un: Rect2 = lab3.get_global_rect()
			var clip_bottom3: float = sc3.get_global_rect().end.y
			var s := int(r_un.position.y - clip_bottom3 + r_un.size.y * 0.55)
			sc3.scroll_vertical = maxi(0, s)
			await get_tree().create_timer(0.4).timeout
			var r_sl: Rect2 = lab3.get_global_rect()
			await shot("lams3_sliced")
			print("LAM|lams3|label=الاسم الظاهر|unscrolled_rect=%.2f,%.2f,%.2f,%.2f|sliced_rect=%.2f,%.2f,%.2f,%.2f|clip_bottom=%.2f|scroll=%d" % [r_un.position.x, r_un.position.y, r_un.size.x, r_un.size.y, r_sl.position.x, r_sl.position.y, r_sl.size.x, r_sl.size.y, clip_bottom3, sc3.scroll_vertical])
			sc3.scroll_vertical = maxi(0, s + 220)
			await get_tree().create_timer(0.4).timeout
			var r_he: Rect2 = lab3.get_global_rect()
			await shot("lams3_healthy")
			print("LAM|lams3|healthy_rect=%.2f,%.2f,%.2f,%.2f|scroll=%d" % [r_he.position.x, r_he.position.y, r_he.size.x, r_he.size.y, sc3.scroll_vertical])
	elif mode == "lams":
		# تجربة القصّ المضبوطة: نفس الحساب (٣ مباريات) ونفس الشاشة، لكن بتمرير
		# يقطع سطر نصّ صفٍّ آخر — إن ظهر «الفساد» نفسه على غليفات غير اللام
		# فالسبب قصّ حاوية التمرير لا الغليف.
		for i in 3:
			var okm := await play_one_match(i + 1)
			check("lams:match-%d" % (i + 1), okm, "bot match completed")
		await goto("profile")
		var scr = top()
		var btn := await wait_btn(scr)
		check("lams:btn-found", btn != null, "")
		var sc := _find_scroll(scr)
		if sc != null:
			sc.scroll_vertical = 0
		await get_tree().create_timer(0.4).timeout
		await shot("lams_scroll0")
		if sc != null:
			sc.scroll_vertical = 155
		await get_tree().create_timer(0.4).timeout
		var rb: Rect2 = btn.get_global_rect() if btn != null else Rect2()
		await shot("lams_scroll155")
		print("LAM|lams|scroll155|btn_rect=%.2f,%.2f,%.2f,%.2f" % [rb.position.x, rb.position.y, rb.size.x, rb.size.y])
	elif mode == "lam0":
		var hr = await Net.req("history")
		check("lam0:history==0", hr.ok and hr.data.matches.is_empty(), "matches=%d" % (hr.data.matches.size() if hr.ok else -1))
		await capture_profile("m0")

# ------------------------------------------------------------------- lab
func apply_font_env() -> void:
	var mode := OS.get_environment("FG_FONT")
	if mode == "":
		return
	for f in [UI.font_bold, UI.font_regular]:
		var ff := f as FontFile
		if ff == null:
			continue
		match mode:
			"subpix0":
				ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			"subpix3":
				ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_HALF
			"hint0":
				ff.hinting = TextServer.HINTING_NONE
			"hint2":
				ff.hinting = TextServer.HINTING_NORMAL
			"msdf":
				ff.multichannel_signed_distance_field = true
			"aa0":
				ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	print("LAB|font_env=%s|bold_subpix=%d bold_hinting=%d bold_msdf=%s" % [mode,
		(UI.font_bold as FontFile).subpixel_positioning, (UI.font_bold as FontFile).hinting,
		str((UI.font_bold as FontFile).multichannel_signed_distance_field)])

func lab_row(id: String, c: Control) -> void:
	await get_tree().process_frame
	var r := c.get_global_rect()
	print("LAB|%s|rect=%.2f,%.2f,%.2f,%.2f" % [id, r.position.x, r.position.y, r.size.x, r.size.y])

func run_lab() -> void:
	var theme := UI.make_theme()
	apply_font_env()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = theme
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.067, 0.05, 1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 40)
	m.add_theme_constant_override("margin_top", 30)
	m.add_theme_constant_override("margin_bottom", 30)
	root.add_child(m)
	var v := UI.vbox(12)
	m.add_child(v)
	# 1) الزر الدقيق في تدفق VBox طبيعي
	var b1 := UI.btn("السجل الكامل", func(): pass, "secondary", 84)
	v.add_child(b1)
	# 2) نفس الزر بعد فاصل 1 وحدة (قلب تكافؤ Y)
	v.add_child(UI.spacer(1))
	var b2 := UI.btn("السجل الكامل", func(): pass, "secondary", 84)
	v.add_child(b2)
	# 3+4) زرّان في مسرح يدوي الموضع: إزاحتا Y كسريتان 0.0 و0.5
	for off in [0.0, 0.5]:
		var stage := Control.new()
		stage.custom_minimum_size = Vector2(0, 156)
		var b := UI.btn("السجل الكامل", func(): pass, "secondary", 84)
		b.position = Vector2(0, 6.0 + off)
		b.size = Vector2(1000, 144)
		stage.add_child(b)
		v.add_child(stage)
		if off == 0.0:
			lab_pending.append(["stage_y0", b])
		else:
			lab_pending.append(["stage_y05", b])
	# 5) تسميات: عريض/عادي وأحجام مختلفة
	var l_b40 := UI.lbl("السجل الكامل", 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(l_b40)
	var l_r40 := UI.lbl("السجل الكامل", 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, false)
	v.add_child(l_r40)
	var l_b54 := UI.lbl("السجل الكامل", 54, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(l_b54)
	var l_b38 := UI.lbl("السجل الكامل", 38, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(l_b38)
	# 6) زر بحجم خط 44
	var b44 := UI.btn("السجل الكامل", func(): pass, "secondary", 84)
	b44.add_theme_font_size_override("font_size", 44)
	v.add_child(b44)
	# 7) متغيرات السلاسل (تسميات عريضة 40، محاذاة يمين لعزل الغليف الأخير)
	for s in ["الكامل", "السجل", "حال", "رجل", "الإحصائيات"]:
		var lv := UI.lbl(s, 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true)
		v.add_child(lv)
		lab_pending.append(["str_" + s, lv])
	# 8) مالئ أطلس: فقرة عربية طويلة ثم الزر مرة أخرى
	var fill := UI.lbl("الأصدقاء المتصدرون الإعدادات المباريات الأخيرة الغرفة الخاصة العامة الصوت الاهتزاز المستوى الخبرة النقاط الفوز الخسارة الانسحاب التعادل الجولة الهدف الخصم الفريق الحساب المحظورون البلاغ الرسائل الدعوة القبول الرفض الحظر النسخ", 30, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, false)
	fill.custom_minimum_size = Vector2(0, 150)
	v.add_child(fill)
	var b3 := UI.btn("السجل الكامل", func(): pass, "secondary", 84)
	v.add_child(b3)
	await get_tree().process_frame
	await get_tree().process_frame
	await lab_row("btn_vbox", b1)
	await lab_row("btn_vbox_shift1", b2)
	for p in lab_pending:
		await lab_row(str(p[0]), p[1])
	await lab_row("lbl_bold40", l_b40)
	await lab_row("lbl_reg40", l_r40)
	await lab_row("lbl_bold54", l_b54)
	await lab_row("lbl_bold38", l_b38)
	await lab_row("btn_size44", b44)
	await lab_row("btn_after_fill", b3)
	await shot("lab")

var lab_pending: Array = []
