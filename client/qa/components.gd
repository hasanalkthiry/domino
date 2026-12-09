extends Node
## W1 — A3: قبول المكونات المشتركة آليًا (حالات × 3 مقاسات نافذة).
## يُشغَّل: FG_WIN=1080x1920 FG_SHOTS=<dir> xvfb-run -a godot --path client qa/components.tscn
## يطبع COMP|<component>|<check>|<PASS/FAIL>|<detail> وملخص COMPONENTS SUMMARY.
## ملاحظة hover: بيئة xvfb فيها مؤشر فأر فتُقاس فعلًا؛ على أجهزة اللمس الحقيقية
## hover غير منطبقة (N/A) — سطر ملاحظة لا فحص.
var checks := 0
var fails := 0
var _rows: Array = []
var _refs := {}
var _counts := {}
var _vals := {}
var _sampling := false
var _samples: Array = []
var _cur_btn: Button
var _t0 := 0
var _base_pos := Vector2.ZERO
var _win_label := "1080x1920"

func ok(cond: bool, comp: String, check: String, detail := "") -> void:
	checks += 1
	if not cond:
		fails += 1
	print("COMP|%s|%s|%s|%s" % [comp, check, "PASS" if cond else "FAIL", detail])

func _process(_dt: float) -> void:
	if _sampling and _cur_btn != null and is_instance_valid(_cur_btn):
		_samples.append([Time.get_ticks_msec() - _t0, _cur_btn.scale.x, _cur_btn.position.y - _base_pos.y])

func _vp_pos(c: Control) -> Vector2:
	return c.get_global_rect().get_center()

func _ev_pos(c: Control) -> Vector2:
	var s: Vector2 = Vector2(get_window().size) / get_viewport().get_visible_rect().size
	return c.get_global_rect().get_center() * s

func _inject(c: Control, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = _ev_pos(c)
	Input.parse_input_event(ev)

func _click(c: Control) -> void:
	_inject(c, true)
	await get_tree().create_timer(0.12).timeout
	_inject(c, false)
	await get_tree().create_timer(0.12).timeout

func _find_buttons(n: Node, out: Array) -> void:
	for ch in n.get_children():
		if ch is Button:
			out.append(ch)
		_find_buttons(ch, out)

func _find_first(n: Node, cls: String) -> Node:
	for ch in n.get_children():
		if ch.get_class() == cls:
			return ch
		var r := _find_first(ch, cls)
		if r != null:
			return r
	return null

func _row(c: Control) -> Control:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 40)
	m.add_theme_constant_override("margin_right", 40)
	m.add_child(c)
	_rows.append(m)
	return m

func _ready() -> void:
	var w := OS.get_environment("FG_WIN")
	if w != "":
		_win_label = w
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(1080, 1920)
	UI.make_theme()
	await run()
	print("COMPONENTS SUMMARY size=%s checks=%d fails=%d" % [_win_label, checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	# المرحلة أ: قياس زمن الضغط في مسرح خفيف معزول (تقنية button_states مرحلة 1)
	# — العرض الكامل ثقيل الرسم تحت llvmpipe فلا يحلّل عيّنات 100ms.
	# إطار المرحلة 540x960 (سابقة T3 نفسها): عند 1080x1920 يرسم llvmpipe بأقل
	# من 10fps فلا تستطيع العيّنات لكل إطار حلّ 100ms؛ مدة الحركة نفسها (0.09s
	# في _bind_press) مستقلة عن الدقة. يُستعاد مقاس FG_WIN للعرض بعدها.
	var fg_size := Vector2i(1080, 1920)
	var wenv := OS.get_environment("FG_WIN")
	if wenv != "":
		var pp := wenv.split("x")
		fg_size = Vector2i(int(pp[0]), int(pp[1]))
	get_window().size = Vector2i(540, 960)
	var stage := Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	var sbg := ColorRect.new()
	sbg.color = UI.BG
	sbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(sbg)
	var svb := UI.vbox(24)
	svb.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	svb.offset_left = -440
	svb.offset_right = 440
	svb.offset_top = -160
	svb.offset_bottom = 160
	stage.add_child(svb)
	_refs["btn_primary"] = UI.btn("رئيسي", func(): _counts["primary"] = int(_counts.get("primary", 0)) + 1, "primary", 110)
	_refs["btn_secondary"] = UI.btn("ثانوي", func(): _counts["secondary"] = int(_counts.get("secondary", 0)) + 1, "secondary", 110)
	svb.add_child(_refs["btn_primary"])
	svb.add_child(_refs["btn_secondary"])
	await get_tree().create_timer(0.8).timeout
	# إحماء: دورة ضغط كاملة لكل زر قبل القياس (اهتزاز الإطار الأول تحت
	# llvmpipe يفسد عيّنة أول ضغطة؛ عدّادات القياس تُصفَّر باللقطة اللاحقة).
	for wb in [_refs["btn_primary"], _refs["btn_secondary"]]:
		_inject(wb, true)
		await get_tree().create_timer(0.25).timeout
		_inject(wb, false)
		await get_tree().create_timer(0.35).timeout
	await _drive_btn("btn_primary", "primary", false)
	await _drive_btn("btn_primary", "primary")
	await _drive_btn("btn_secondary", "secondary")
	var bp0: Button = _refs["btn_primary"]
	get_viewport().warp_mouse(_vp_pos(bp0))
	await get_tree().process_frame
	await get_tree().process_frame
	var mp0: Vector2 = get_viewport().get_mouse_position()
	ok(bp0.get_global_rect().has_point(mp0), "btn", "hover_mouse_in_rect", "xvfb pointer; N/A on touch hardware")
	bp0.grab_focus()
	await get_tree().process_frame
	ok(bp0.has_focus(), "btn", "focus_grab", "")
	stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_window().size = fg_size
	await get_tree().create_timer(0.4).timeout
	# المرحلة ب: العرض الكامل لبقية الفحوص
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var vb := UI.vbox(28)
	sc.add_child(vb)
	# --- بناء العرض ---
	_refs["sec_label"] = UI.section_label("عنوان القسم التجريبي")
	vb.add_child(_row(_refs["sec_label"]))
	var btns := UI.hbox(16)
	_refs["btn_primary_sc"] = UI.btn("رئيسي", func(): _counts["primary_sc"] = int(_counts.get("primary_sc", 0)) + 1, "primary", 110)
	_refs["btn_secondary_sc"] = UI.btn("ثانوي", func(): _counts["secondary_sc"] = int(_counts.get("secondary_sc", 0)) + 1, "secondary", 110)
	_refs["btn_ivory"] = UI.btn("عاجي", func(): _counts["ivory"] = int(_counts.get("ivory", 0)) + 1, "ivory", 110)
	_refs["btn_danger"] = UI.btn("خطر", func(): _counts["danger"] = int(_counts.get("danger", 0)) + 1, "danger", 110)
	for k in ["btn_primary_sc", "btn_secondary_sc", "btn_ivory", "btn_danger"]:
		btns.add_child(_refs[k])
	vb.add_child(_row(btns))
	_refs["switch"] = UI.switch(false, func(v): _vals["switch"] = v; _counts["switch"] = int(_counts.get("switch", 0)) + 1)
	vb.add_child(_row(_refs["switch"]))
	_refs["segmented"] = UI.segmented("مقطعي", [["أ", "a"], ["ب", "b"]], 0, func(v): _vals["seg"] = v)
	vb.add_child(_row(_refs["segmented"]))
	_refs["chip_flow"] = UI.chip_flow([20, 50, 100, 250, 500], 2, func(v): _vals["chip"] = v)
	vb.add_child(_row(_refs["chip_flow"]))
	_refs["field"] = UI.field("حقل تجريبي", 10)
	vb.add_child(_row(_refs["field"]))
	_refs["field_area"] = UI.field_area("منطقة نص", 500)
	vb.add_child(_row(_refs["field_area"]))
	_refs["stat_tile"] = UI.stat_tile("42", "تسمية")
	vb.add_child(_row(_refs["stat_tile"]))
	_refs["list_row"] = UI.list_row([UI.lbl("صف قائمة", 34, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT), UI.lbl("قيمة", 34, UI.GOLD_L)])
	vb.add_child(_row(_refs["list_row"]))
	_refs["card_standard"] = UI.card_panel("standard")
	_refs["card_standard"].add_child(UI.lbl("بطاقة standard", 30))
	_refs["card_featured"] = UI.card_panel("featured")
	_refs["card_featured"].add_child(UI.lbl("بطاقة featured", 30))
	_refs["card_selected"] = UI.card_panel("selected")
	_refs["card_selected"].add_child(UI.lbl("بطاقة selected", 30))
	_refs["card_empty"] = UI.card_panel("empty")
	_refs["card_empty"].add_child(UI.lbl("بطاقة empty", 30))
	for k in ["card_standard", "card_featured", "card_selected", "card_empty"]:
		vb.add_child(_row(_refs[k]))
	_refs["progress"] = UI.progress_bar(0, 250)
	vb.add_child(_row(_refs["progress"]))
	_refs["slider"] = UI.slider(0.8, func(x): _vals["slider"] = x)
	vb.add_child(_row(_refs["slider"]))
	_refs["empty_empty"] = UI.empty_state("empty", "حالة فارغة")
	_refs["empty_loading"] = UI.empty_state("loading", "جارٍ التحميل…")
	_refs["empty_error"] = UI.empty_state("error", "حدث خطأ")
	for k in ["empty_empty", "empty_loading", "empty_error"]:
		vb.add_child(_row(_refs[k]))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	var kinds := ["mic", "chat", "emoji", "draw", "pass", "plus", "code", "users", "send", "copy", "refresh", "flag", "block", "trophy", "check", "x", "chevron"]
	_refs["icon_kinds"] = kinds
	for k in kinds:
		var ic := ActionIcon.new(k)
		ic.custom_minimum_size = Vector2(96, 96)
		grid.add_child(ic)
		(_refs["icons"] as Array if _refs.has("icons") else []).append(ic)
		if not _refs.has("icons"):
			_refs["icons"] = [ic]
	vb.add_child(_row(grid))
	_refs["grid"] = grid
	await get_tree().create_timer(0.6).timeout
	await _checks()
	# --- لقطتان + فحوص البكسل: أعلى العرض (عنوان القسم) ثم أسفله (الأيقونات) ---
	_refs["scroll"] = sc
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "" and img:
		DirAccess.make_dir_recursive_absolute(sd)
		img.save_png("%s/components_%s.png" % [sd, _win_label])
	if img:
		_pixel_check_label(img)
	else:
		ok(false, "screenshot", "captured", "no image")
	sc.scroll_vertical = 100000
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var img2 := get_viewport().get_texture().get_image()
	if sd != "" and img2:
		img2.save_png("%s/components_%s_bottom.png" % [sd, _win_label])
	if img2:
		_pixel_check_icons(img2)
	else:
		ok(false, "screenshot", "captured_bottom", "no image")

func _checks() -> void:
	# btn: الأنواع الأربعة داخل العرض (إطلاق مرة + وجود/أبعاد)؛ قياس الزمن
	# والتعطيل والتحويم والتركيز أُنجزت في المرحلة أ على نفس المصنع.
	for pair in [["btn_primary_sc", "primary_sc"], ["btn_secondary_sc", "secondary_sc"], ["btn_ivory", "ivory"], ["btn_danger", "danger"]]:
		var ob: Button = _refs[pair[0]]
		var obefore: int = int(_counts.get(pair[1], 0))
		await _click(ob)
		ok(int(_counts.get(pair[1], 0)) - obefore == 1, pair[0], "press_fires_once", "")
		var orr := ob.get_global_rect()
		ok(ob.is_visible_in_tree() and orr.size.x > 0 and orr.size.y > 0, pair[0], "instantiated_visible_sized", "rect=%s" % str(orr.size))
	# switch
	var swrap: Control = _refs["switch"]
	var srect := swrap.get_global_rect()
	ok(minf(srect.size.x, srect.size.y) >= 144.0, "switch", "hit_area>=144", "rect=%s" % str(srect.size))
	await _click(swrap)
	ok(int(_counts.get("switch", 0)) == 1 and bool(_vals.get("switch", false)) == true, "switch", "click_toggles_once", "counts=%s val=%s" % [str(_counts.get("switch", 0)), str(_vals.get("switch"))])
	# segmented
	var seg_btns: Array = []
	_find_buttons(_refs["segmented"], seg_btns)
	ok(seg_btns.size() == 2, "segmented", "two_options", "n=%d" % seg_btns.size())
	if seg_btns.size() == 2:
		await _click(seg_btns[1])
		var pressed_n := 0
		for b in seg_btns:
			if (b as Button).button_pressed:
				pressed_n += 1
		ok(str(_vals.get("seg", "")) == "b" and pressed_n == 1, "segmented", "select_second", "val=%s pressed=%d" % [str(_vals.get("seg")), pressed_n])
	# chip_flow: زر 250
	var chip_btns: Array = []
	_find_buttons(_refs["chip_flow"], chip_btns)
	var chip250: Button = null
	for b in chip_btns:
		if (b as Button).text == "250":
			chip250 = b
	ok(chip250 != null, "chip_flow", "has_250", "n=%d" % chip_btns.size())
	if chip250 != null:
		await _click(chip250)
		ok(int(_vals.get("chip", 0)) == 250, "chip_flow", "select_250", "val=%s" % str(_vals.get("chip")))
	# field: كتابة حقيقية بمفاتيح — الحد الأقصى والمؤشر
	var f: LineEdit = _refs["field"]
	f.grab_focus()
	await get_tree().process_frame
	for ch in "abcdefghijklmno":
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.unicode = ch.unicode_at(0)
		Input.parse_input_event(ev)
		await get_tree().process_frame
	ok(f.text.length() == 10, "field", "max_length_enforced", "len=%d text=%s" % [f.text.length(), f.text])
	ok(f.caret_column == f.text.length(), "field", "caret_at_end", "caret=%d" % f.caret_column)
	UI.set_field_error(f, true)
	var sb_on := f.get_theme_stylebox("normal") as StyleBoxFlat
	ok(sb_on != null and sb_on.border_color == UI.DANGER, "field", "error_border_danger", "")
	UI.set_field_error(f, false)
	var sb_off := f.get_theme_stylebox("normal") as StyleBoxFlat
	ok(sb_off != null and sb_off.border_color == UI.GOLD, "field", "error_cleared", "")
	# field_area
	var fa: TextEdit = _refs["field_area"]
	fa.text = "نص تجريبي"
	ok(fa.text == "نص تجريبي", "field_area", "set_get_text", "")
	UI.set_field_error(fa, true)
	var fab_on := fa.get_theme_stylebox("normal") as StyleBoxFlat
	ok(fab_on != null and fab_on.border_color == UI.DANGER, "field_area", "error_border_danger", "")
	UI.set_field_error(fa, false)
	var fab_off := fa.get_theme_stylebox("normal") as StyleBoxFlat
	ok(fab_off != null and fab_off.border_color == UI.GOLD, "field_area", "error_cleared", "")
	# وجود/أبعاد
	for k in ["stat_tile", "list_row", "card_standard", "card_featured", "card_selected", "card_empty", "progress", "slider"]:
		var c: Control = _refs[k]
		var r := c.get_global_rect()
		ok(c.is_visible_in_tree() and r.size.x > 0 and r.size.y > 0, k, "instantiated_visible_sized", "rect=%s" % str(r.size))
	# تميّز أنماط البطاقات
	var s_std := (_refs["card_standard"] as PanelContainer).get_theme_stylebox("panel")
	var s_fea := (_refs["card_featured"] as PanelContainer).get_theme_stylebox("panel")
	var s_sel := (_refs["card_selected"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	var s_emp := (_refs["card_empty"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	ok(s_std != s_fea and s_std != s_sel and s_std != s_emp and s_fea != s_sel, "card_panel", "variants_distinct", "")
	ok(s_sel != null and s_sel.border_color == UI.GOLD and s_sel.get_border_width_all() == 3, "card_panel", "selected_gold_3", "")
	ok(s_emp != null and s_emp.border_color == UI.LINE_SOFT, "card_panel", "empty_line_soft", "")
	# عدم تداخل صفوف العرض المتتالية
	var ovl := 0
	for i in range(_rows.size() - 1):
		var a := (_rows[i] as Control).get_global_rect()
		var b := (_rows[i + 1] as Control).get_global_rect()
		if a.intersects(b):
			ovl += 1
	ok(ovl == 0, "showcase", "no_row_overlaps", "overlaps=%d" % ovl)
	# progress_bar
	var pb: ProgressBar = _refs["progress"]
	pb.value = 130
	ok(pb.value == 130.0, "progress_bar", "set_value", "v=%s" % str(pb.value))
	pb.value = 999
	ok(pb.value == 250.0, "progress_bar", "clamped_to_max", "v=%s" % str(pb.value))
	# slider
	var sl: HSlider = _refs["slider"]
	sl.value = 0.5
	await get_tree().process_frame
	ok(absf(float(_vals.get("slider", -1.0)) - 0.5) < 0.001, "slider", "value_changed_cb", "val=%s" % str(_vals.get("slider")))
	var cerr := sl.drag_ended.connect(func(_v): pass)
	ok(cerr == 0, "slider", "drag_ended_connectable", "err=%d" % cerr)
	# empty_state: عناوين وأيقونات متميزة
	var titles := {"empty_empty": "حالة فارغة", "empty_loading": "جارٍ التحميل…", "empty_error": "حدث خطأ"}
	var icon_kinds := {}
	for k in titles:
		var found := ""
		var stack: Array = [_refs[k]]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is ActionIcon:
				icon_kinds[k] = (n as ActionIcon).kind
			if n is Label and (n as Label).text == titles[k]:
				found = (n as Label).text
			for ch in n.get_children():
				stack.append(ch)
		ok(found == titles[k], "empty_state", "title_" + k, "")
	ok(str(icon_kinds.get("empty_empty")) == "chat" and str(icon_kinds.get("empty_loading")) == "refresh" and str(icon_kinds.get("empty_error")) == "flag", "empty_state", "distinct_icons", str(icon_kinds))
	# section_label محاذاة
	var sl2: Label = _refs["sec_label"]
	ok(sl2.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT, "section_label", "align_right", "")

func _drive_btn(key: String, count_key: String, measure := true) -> void:
	var b: Button = _refs[key]
	var before: int = int(_counts.get(count_key, 0))
	_base_pos = b.position
	_cur_btn = b
	_samples = []
	_t0 = Time.get_ticks_msec()
	_sampling = true
	_inject(b, true)
	# عيّنات لنافذة ثابتة ثم استيفاء خطي لزمن عبور العتبة بين العيّنتين
	# المحيطتين (إطارات llvmpipe خشنة ~50ms فلا تحلّ العيّنة الخام وحدها).
	var t_end := Time.get_ticks_msec() + 320
	while Time.get_ticks_msec() < t_end:
		await get_tree().process_frame
	_sampling = false
	var reached_ms := -1
	var raw_ms := -1
	var r_scale := 0.0
	var r_off := 0.0
	for i in range(_samples.size()):
		var s: Array = _samples[i]
		if float(s[1]) <= 0.975 and float(s[2]) >= 1.8:
			raw_ms = int(s[0])
			r_scale = float(s[1])
			r_off = float(s[2])
			if i == 0:
				reached_ms = raw_ms
			else:
				var p: Array = _samples[i - 1]
				var t_sc := _cross(int(p[0]), float(p[1]), int(s[0]), float(s[1]), 0.975)
				var t_of := _cross(int(p[0]), float(p[2]), int(s[0]), float(s[2]), 1.8)
				reached_ms = maxi(t_sc, t_of)
			break
	_inject(b, false)
	await get_tree().create_timer(0.35).timeout
	var fired: int = int(_counts.get(count_key, 0)) - before
	if not measure:
		print("COMP|%s|warmup_drive|NOTE|unmeasured full drive before measurement (first-drive jank under llvmpipe)" % key)
	else:
		ok(fired == 1, key, "press_fires_once", "fired=%d" % fired)
		ok(reached_ms >= 0 and reached_ms <= 100, key, "pressed_within_100ms", "reached_ms=%d (interp; raw_sample_ms=%d) scale=%.3f off=%+.1f" % [reached_ms, raw_ms, r_scale, r_off])
	# معطّل: لا رجعة ولا حركة
	b.disabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	var d_before: int = int(_counts.get(count_key, 0))
	_inject(b, true)
	await get_tree().create_timer(0.3).timeout
	_inject(b, false)
	await get_tree().create_timer(0.3).timeout
	var d_fired: int = int(_counts.get(count_key, 0)) - d_before
	if measure:
		ok(d_fired == 0 and b.scale == Vector2.ONE and absf(b.position.y - _base_pos.y) < 0.01, key, "disabled_no_fire_no_move", "fired=%d scale=%s off=%+.2f" % [d_fired, str(b.scale), b.position.y - _base_pos.y])
	b.disabled = false
	await get_tree().process_frame

func _cross(t1: int, v1: float, t2: int, v2: float, target: float) -> int:
	if v1 == v2:
		return t2
	var f := clampf((v1 - target) / (v1 - v2), 0.0, 1.0)
	return int(round(lerpf(float(t1), float(t2), f)))

func _pixel_check_label(img: Image) -> void:
	var vis: Vector2 = get_viewport().get_visible_rect().size
	var factor := Vector2(img.get_width() / vis.x, img.get_height() / vis.y)
	# section_label: أقصى بكسل نص يمينًا ضمن 12px من الحافة اليمنى
	var lab: Label = _refs["sec_label"]
	var r := lab.get_global_rect()
	var x0 := int(r.position.x * factor.x)
	var x1 := int((r.position.x + r.size.x) * factor.x)
	var y0 := int(r.position.y * factor.y)
	var y1 := int((r.position.y + r.size.y) * factor.y)
	var rightmost := -1
	for y in range(maxi(0, y0), mini(img.get_height(), y1)):
		for x in range(maxi(0, x0), mini(img.get_width(), x1)):
			var px := img.get_pixel(x, y)
			if px.r > 0.45 and px.g > 0.4 and px.b > 0.25:
				rightmost = maxi(rightmost, x)
	ok(rightmost >= 0 and (x1 - 1 - rightmost) <= 12, "section_label", "pixel_right_edge", "rightmost=%d edge=%d gap=%d" % [rightmost, x1 - 1, (x1 - 1 - rightmost) if rightmost >= 0 else -1])

func _pixel_check_icons(img: Image) -> void:
	var vis: Vector2 = get_viewport().get_visible_rect().size
	var factor := Vector2(img.get_width() / vis.x, img.get_height() / vis.y)
	# الأيقونات: عدّ البكسلات الذهبية لكل نوع (get_global_rect بعد التمرير = إحداثيات الإطار الحالية)
	var icons: Array = _refs.get("icons", [])
	var kinds: Array = _refs.get("icon_kinds", [])
	for i in icons.size():
		var ic: Control = icons[i]
		var ir := ic.get_global_rect()
		var ix0 := int(ir.position.x * factor.x)
		var ix1 := int((ir.position.x + ir.size.x) * factor.x)
		var iy0 := int(ir.position.y * factor.y)
		var iy1 := int((ir.position.y + ir.size.y) * factor.y)
		var n := 0
		for y in range(maxi(0, iy0), mini(img.get_height(), iy1)):
			for x in range(maxi(0, ix0), mini(img.get_width(), ix1)):
				var px := img.get_pixel(x, y)
				if px.r > 0.7 and px.g > 0.5 and px.b < 0.45:
					n += 1
		ok(n > 40, "icon_" + str(kinds[i]), "gold_pixels>40", "n=%d" % n)
