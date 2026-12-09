extends Node
## W2 — مسبار RTL (A4): قياس مواضع النص الفعلية بالبكسل تحت جذر RTL الحقيقي
## (main.tscn — main.gd يضبط layout_direction=RTL على الجذر)، لا فحص خصائص.
## يُشغَّل مثل touch.tscn:
##   FG_SERVER=http://127.0.0.1:8787 FG_TOKEN=<token> FG_WIN=1080x1920 \
##   FG_SHOTS=<dir> xvfb-run -a godot --path client qa/label_probe.tscn
## الصفحات: DIAG (تشخيص السبب الجذري — متغيرات اتجاه/محاذاة)، ثم مصفوفة
## R1–R9 على صفحات مسبار فوق التطبيق الحي، R8 على شاشة النتائج الحقيقية
## ببيانات مُصطنعة، وR10 بقيادة التطبيق الحقيقي ضد خادم التطوير.
## كل قياس يطبع سطر RTL|... ويُحفظ في CSV داخل FG_SHOTS، مع لقطة لكل حالة.
var main: Control
var fails := 0
var total := 0
var size_name := ""
var shots := "/tmp/rtl-shots"
var rows: Array = []  # CSV rows
var host: PanelContainer
var pages := {}
var qa2 := {}  # مستخدم ثانٍ مُصطنع (أصدقاء/حظر/dm)

const DT := "نص عربي للقياس والتشخيص"
const R2_TEXT := "الغرفة ABC123"
const R3_TEXT := "المستوى 12 · 250 خبرة"

func _ready() -> void:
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
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	_write_csv()
	print("RTL SUMMARY size=%s cases=%d fails=%d" % [size_name, total, fails])
	get_tree().quit(1 if fails > 0 else 0)

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func _capture() -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()

func _shot(img: Image, name: String) -> void:
	if img:
		img.save_png("%s/rtl_%s_%s.png" % [shots, name, size_name])

func _factor(img: Image) -> Vector2:
	var vis: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(img.get_width() / vis.x, img.get_height() / vis.y)

## مسح بكسلات النص داخل مستطيل (إحداثيات وحدات العرض): يعيد
## [أيسر بكسل نص، أقصى بكسل نص يمينًا] بوحدات العرض، أو [-1,-1] إن لم يوجد.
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

## مسح لكل سطر على حدة (R4): يعيد مصفوفة [gap_left, gap_right] لكل سطر نصي.
func _scan_lines(img: Image, r: Rect2, lum_min: float) -> Array:
	var f := _factor(img)
	var x0 := maxi(0, int(r.position.x * f.x))
	var x1 := mini(img.get_width() - 1, int((r.position.x + r.size.x) * f.x))
	var y0 := maxi(0, int(r.position.y * f.y))
	var y1 := mini(img.get_height() - 1, int((r.position.y + r.size.y) * f.y))
	var row_has := {}
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var px := img.get_pixel(x, y)
			var lum := 0.2126 * px.r + 0.7152 * px.g + 0.0722 * px.b
			if lum > lum_min:
				row_has[y] = true
	var lines: Array = []
	var cur: Array = []
	var last := -10
	for y in row_has.keys():
		pass
	var ys: Array = row_has.keys()
	ys.sort()
	for y in ys:
		if int(y) - last > maxi(3, int(8 * f.y)) and not cur.is_empty():
			lines.append(cur)
			cur = []
		cur.append(int(y))
		last = int(y)
	if not cur.is_empty():
		lines.append(cur)
	var out: Array = []
	for ln in lines:
		var lo := -1
		var hi := -1
		for y in ln:
			for x in range(x0, x1 + 1):
				var px := img.get_pixel(x, y)
				var lum := 0.2126 * px.r + 0.7152 * px.g + 0.0722 * px.b
				if lum > lum_min:
					if lo < 0 or x < lo:
						lo = x
					if x > hi:
						hi = x
		out.append([lo / f.x, (hi + 1) / f.x])
	return out

func _record(case_id: String, screen: String, cols: Array, cont: Rect2, pad: Array, ok: bool, detail: String) -> void:
	total += 1
	if not ok:
		fails += 1
	var res := "PASS" if ok else "FAIL"
	print("RTL|%s|%s|size=%s|text_cols=%.0f..%.0f|container=%.0f..%.0f|pad=%.0f,%.0f|%s|%s" % [
		case_id, screen, size_name, cols[0], cols[1], cont.position.x, cont.position.x + cont.size.x,
		pad[0], pad[1], res, detail])
	rows.append("%s,%s,%s,%.0f,%.0f,%.0f,%.0f,%.0f,%.0f,%s,%s" % [
		case_id, screen, size_name, cols[0], cols[1], cont.position.x, cont.position.x + cont.size.x,
		pad[0], pad[1], res, detail.replace(",", ";")])

func _record_na(case_id: String, screen: String, reason: String) -> void:
	print("RTL|%s|%s|size=%s|NA|%s" % [case_id, screen, size_name, reason])
	rows.append("%s,%s,%s,,,,,,,NA,%s" % [case_id, screen, size_name, reason.replace(",", ";")])

func _write_csv() -> void:
	var path := "%s/rtl_measurements_%s.csv" % [shots, size_name]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_line("case,screen,size,text_start,text_end,container_left,container_right,pad_left,pad_right,result,detail")
		for r in rows:
			f.store_line(r)
		f.close()
	print("RTL CSV written: ", path)

## حكم R1: النص مُرسّخ عند الحافة اليمنى (فجوة يمنى ≤ 8 وحدات).
func _anchored_right(cols: Array, cont: Rect2) -> bool:
	return cols[0] >= 0.0 and (cont.position.x + cont.size.x - cols[1]) <= 8.0

func _raw_label(text: String, size: int, color: Color, align: HorizontalAlignment, bold: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", UI.font_bold)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _page(name: String) -> VBoxContainer:
	var v := UI.vbox(18)
	v.visible = false
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 40)
	m.add_theme_constant_override("margin_right", 40)
	m.add_theme_constant_override("margin_top", 36)
	m.add_theme_constant_override("margin_bottom", 36)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_child(v)
	host.add_child(m)
	pages[name] = v
	return v

func _show(name: String) -> void:
	host.visible = true
	for k in pages:
		(pages[k] as Control).visible = (k == name)
	await get_tree().create_timer(0.3).timeout

func _mk_host() -> void:
	host = PanelContainer.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.065, 0.05, 1.0), 0, Color(0, 0, 0, 0), 0))
	host.z_index = 500
	main.add_child(host)

## تسلسل فهارس بداية الحروف بالترتيب البصري (يسار→يمين) من TextServer —
## دليل مرافق بالبكسل على سلامة اتجاه Bidi للنص المختلط.
func _shape_seq(text: String) -> Array:
	var tl := TextLine.new()
	tl.direction = TextServer.DIRECTION_RTL
	tl.add_string(text, UI.font_bold, 44)
	var seq: Array = []
	for g in TextServerManager.get_primary_interface().shaped_text_get_glyphs(tl.get_rid()):
		seq.append(int(g.get("start", -1)))
	return seq

func _subseq_in_order(seq: Array, sub: Array) -> bool:
	var i := 0
	for v in seq:
		if i < sub.size() and int(v) == int(sub[i]):
			i += 1
	return i >= sub.size()

func _diag_measure(tag: String, l: Label, img: Image) -> Array:
	var r := l.get_global_rect()
	var cols := _scan(img, r, 0.45)
	var gl: float = cols[0] - r.position.x if cols[0] >= 0 else -1.0
	var gr: float = (r.position.x + r.size.x - cols[1]) if cols[0] >= 0 else -1.0
	var side := "NONE"
	if cols[0] >= 0:
		side = "RIGHT" if gr <= 8.0 else ("LEFT" if gl <= 8.0 else "CENTER")
	print("DIAG|%s|text_cols=%.0f..%.0f|rect=%.0f..%.0f w=%.0f|gap_left=%.0f gap_right=%.0f|anchored=%s|layout_dir=%d align=%d" % [
		tag, cols[0], cols[1], r.position.x, r.position.x + r.size.x, r.size.x, gl, gr, side,
		l.get_layout_direction(), l.horizontal_alignment])
	return cols

func _block_diff(img: Image, ra: Rect2, rb: Rect2) -> int:
	var f := _factor(img)
	var ax := int(ra.position.x * f.x)
	var ay := int(ra.position.y * f.y)
	var bx := int(rb.position.x * f.x)
	var by := int(rb.position.y * f.y)
	var w := mini(int(ra.size.x * f.x), int(rb.size.x * f.x))
	var h := mini(int(ra.size.y * f.y), int(rb.size.y * f.y))
	var d := 0
	for y in h:
		for x in w:
			if img.get_pixel(ax + x, ay + y) != img.get_pixel(bx + x, by + y):
				d += 1
	return d

var _diag_refs := {}

func build_diag() -> void:
	var v := _page("diag")
	var a := UI.lbl(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(a)
	_diag_refs["A_prod_right"] = a
	var b := UI.lbl(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_LEFT, true)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(b)
	_diag_refs["B_prod_left"] = b
	var c := UI.lbl(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(c)
	_diag_refs["C_prod_center"] = c
	var d := _raw_label(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	d.layout_direction = Control.LAYOUT_DIRECTION_LTR
	v.add_child(d)
	_diag_refs["D_raw_ltr"] = d
	var e := _raw_label(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	e.layout_direction = Control.LAYOUT_DIRECTION_LTR
	e.text_direction = Control.TEXT_DIRECTION_RTL
	v.add_child(e)
	_diag_refs["E_raw_ltr_rtltext"] = e
	var fl := _raw_label(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	fl.layout_direction = Control.LAYOUT_DIRECTION_LOCALE
	v.add_child(fl)
	_diag_refs["F_raw_locale"] = fl
	var g := _raw_label(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	g.text_direction = Control.TEXT_DIRECTION_LTR
	v.add_child(g)
	_diag_refs["G_raw_textltr"] = g
	var h := _raw_label(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	v.add_child(h)
	_diag_refs["H_raw_inherited"] = h
	var hb := HBoxContainer.new()
	hb.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var il := UI.lbl(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(il)
	v.add_child(hb)
	_diag_refs["I_prod_right_ltrbox"] = il
	var hb2 := HBoxContainer.new()
	hb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var j := UI.lbl(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	j.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	j.custom_minimum_size = Vector2(460, 92)
	hb2.add_child(j)
	v.add_child(hb2)
	_diag_refs["J_prod_right_shrink"] = j

func run_diag() -> void:
	await _show("diag")
	var img := await _capture()
	_shot(img, "diag")
	for tag in _diag_refs:
		var l: Label = _diag_refs[tag]
		_diag_measure(tag, l, img)
	var jl: Label = _diag_refs["J_prod_right_shrink"]
	var tw := UI.font_bold.get_string_size(DT, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	print("DIAG|J_widths|label_rect_w=%.0f font_text_w=%.0f (rect≈text ⇒ المحاذاة بلا أثر عند الانكماش)" % [jl.get_global_rect().size.x, tw])

# ================= R1–R9 (صفحات المسبار) =================
var _r := {}

func build_cases() -> void:
	# R1 — تسمية قسم عربية بسيطة align=RIGHT (نص طويل بما يكفي لقياس العرض)
	var v1 := _page("r1")
	var r1 := UI.lbl("إعدادات الغرفة العامة والصوت والتنبيهات والمظهر", 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	r1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v1.add_child(r1)
	_r["r1"] = r1
	var r1s := UI.section_label("تسمية قسم من المصنع المشترك")
	v1.add_child(r1s)
	_r["r1_section"] = r1s
	# R2 — عربي + لاتيني
	var v2 := _page("r2")
	var r2 := UI.lbl(R2_TEXT, 44, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	r2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v2.add_child(r2)
	_r["r2"] = r2
	var e2 := _raw_label(R2_TEXT, 44, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	e2.layout_direction = Control.LAYOUT_DIRECTION_LTR
	e2.text_direction = Control.TEXT_DIRECTION_RTL
	v2.add_child(e2)
	_r["r2_e"] = e2
	var g2 := _raw_label(R2_TEXT, 44, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	g2.text_direction = Control.TEXT_DIRECTION_LTR
	v2.add_child(g2)
	_r["r2_g"] = g2
	# R3 — عربي + أرقام
	var v3 := _page("r3")
	var r3 := UI.lbl(R3_TEXT, 44, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	r3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v3.add_child(r3)
	_r["r3"] = r3
	# R4 — عنوان طويل يلتفّ لسطرين داخل صندوق ثابت العرض
	var v4 := _page("r4")
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(720, 190)
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var r4 := UI.lbl("هذه غرفة خاصة بالأصدقاء المقربين فقط، ويمكن لصاحب الغرفة دعوة من يريد", 36, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	r4.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(r4)
	v4.add_child(wrap)
	_r["r4"] = r4
	# R5 — حقل إدخال
	var v5 := _page("r5")
	var r5 := UI.field("اكتب اسم الغرفة هنا…", 40)
	v5.add_child(r5)
	_r["r5"] = r5
	# R6 — داخل بطاقة مقابل خارجها
	var v6 := _page("r6")
	var r6o := UI.lbl("بطاقة نتيجة المباراة الأخيرة", 34, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	r6o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v6.add_child(r6o)
	_r["r6_out"] = r6o
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.grad_box(UI.SURFACE_RAISED, UI.SURFACE_DEEP, 28, Color(UI.GOLD, 0.5), 2, Color(0, 0, 0, 0.55)))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r6i := UI.lbl("بطاقة نتيجة المباراة الأخيرة", 34, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	card.add_child(r6i)
	v6.add_child(card)
	_r["r6_card"] = card
	_r["r6_in"] = r6i
	# R7 — صف HBox: تسمية + أيقونة
	var v7 := _page("r7")
	var row := UI.hbox(16)
	var r7 := UI.lbl("قائمة اللاعبين في الغرفة", 34, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	r7.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(r7)
	var ic := ActionIcon.new("users")
	ic.custom_minimum_size = Vector2(72, 72)
	row.add_child(ic)
	v7.add_child(row)
	_r["r7"] = r7
	_r["r7_icon"] = ic
	_r["r7_row"] = row
	# R9 — ضابطا LEFT وCENTER
	var v9 := _page("r9")
	var r9l := UI.lbl(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_LEFT, true)
	r9l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v9.add_child(r9l)
	_r["r9_left"] = r9l
	var r9c := UI.lbl(DT, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true)
	r9c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v9.add_child(r9c)
	_r["r9_center"] = r9c

func _case_basic(case_id: String, key: String, shot_name: String) -> Array:
	await _show(key)
	var img := await _capture()
	_shot(img, shot_name)
	var l: Label = _r[key]
	var r := l.get_global_rect()
	var cols := _scan(img, r, 0.45)
	return [cols, r, img]

func run_cases() -> void:
	# R1
	var b1 := await _case_basic("R1", "r1", "r1")
	var wpct := 0.0
	if b1[0][0] >= 0:
		wpct = 100.0 * (float(b1[0][1]) - float(b1[0][0])) / (b1[1] as Rect2).size.x
	_record("R1", "probe", b1[0], b1[1], [0, 0], _anchored_right(b1[0], b1[1]) and wpct >= 40.0, "width_pct=%.0f" % wpct)
	_diag_measure("R1_section_label", _r["r1_section"], b1[2])
	# R2
	var b2 := await _case_basic("R2", "r2", "r2")
	var seq2 := _shape_seq(R2_TEXT)
	var shape2 := _subseq_in_order(seq2, [7, 8, 9, 10, 11, 12])
	print("DIAG|R2_shape|visual_start_seq=%s latin_ascending=%s" % [str(seq2), str(shape2)])
	var d_ae := _block_diff(b2[2], (_r["r2"] as Label).get_global_rect(), (_r["r2_e"] as Label).get_global_rect())
	var d_ag := _block_diff(b2[2], (_r["r2"] as Label).get_global_rect(), (_r["r2_g"] as Label).get_global_rect())
	print("DIAG|R2_blocks|diff_prod_vs_LTR+RTLtext=%d diff_prod_vs_textLTR=%d" % [d_ae, d_ag])
	_record("R2", "probe", b2[0], b2[1], [0, 0], _anchored_right(b2[0], b2[1]) and shape2, "shape_latin_ltr=%s blk_vs_E=%d blk_vs_G=%d" % [str(shape2), d_ae, d_ag])
	# R3
	var b3 := await _case_basic("R3", "r3", "r3")
	var seq3 := _shape_seq(R3_TEXT)
	var shape3 := _subseq_in_order(seq3, [8, 9]) and _subseq_in_order(seq3, [13, 14, 15])
	print("DIAG|R3_shape|visual_start_seq=%s digits_in_order=%s" % [str(seq3), str(shape3)])
	_record("R3", "probe", b3[0], b3[1], [0, 0], _anchored_right(b3[0], b3[1]) and shape3, "digits_in_order=%s" % str(shape3))
	# R4
	await _show("r4")
	var img4 := await _capture()
	_shot(img4, "r4")
	var l4: Label = _r["r4"]
	var r4r := l4.get_global_rect()
	var lines := _scan_lines(img4, r4r, 0.45)
	var ok4 := l4.get_line_count() == 2 and lines.size() == 2
	var det4 := "label_lines=%d scanned=%d" % [l4.get_line_count(), lines.size()]
	for i in lines.size():
		var gl4 := float(lines[i][0]) - r4r.position.x
		var gr4 := r4r.position.x + r4r.size.x - float(lines[i][1])
		var lw := float(lines[i][1]) - float(lines[i][0])
		det4 += " L%d:gapL=%.0f gapR=%.0f" % [i + 1, gl4, gr4]
		if gr4 > 8.0 or (gl4 < 8.0 and lw < 0.85 * r4r.size.x):
			ok4 = false
	var cols4 := [-1.0, -1.0]
	if lines.size() > 0:
		cols4 = [lines[0][0], lines[0][1]]
	_record("R4", "probe", cols4, r4r, [0, 0], ok4, det4)
	# R6
	await _show("r6")
	var img6 := await _capture()
	_shot(img6, "r6")
	var lo: Label = _r["r6_out"]
	var li: Label = _r["r6_in"]
	var cardr: Rect2 = (_r["r6_card"] as Control).get_global_rect()
	var ro := lo.get_global_rect()
	var ri := li.get_global_rect()
	var co := _scan(img6, ro, 0.45)
	var ci := _scan(img6, ri, 0.45)
	var go_: float = ro.position.x + ro.size.x - co[1] if co[0] >= 0 else -1.0
	var gi: float = ri.position.x + ri.size.x - ci[1] if ci[0] >= 0 else -1.0
	var padl := ri.position.x - cardr.position.x
	var padr := (cardr.position.x + cardr.size.x) - (ri.position.x + ri.size.x)
	_record("R6", "probe", ci, cardr, [padl, padr], go_ >= 0 and gi >= 0 and gi <= 8.0 and absf(gi - go_) <= 2.0, "gap_out=%.0f gap_in=%.0f" % [go_, gi])
	# R7
	await _show("r7")
	var img7 := await _capture()
	_shot(img7, "r7")
	var l7: Label = _r["r7"]
	var r7r := l7.get_global_rect()
	var c7 := _scan(img7, r7r, 0.45)
	var icr: Rect2 = (_r["r7_icon"] as Control).get_global_rect()
	var rowr: Rect2 = (_r["r7_row"] as Control).get_global_rect()
	var ok7 := _anchored_right(c7, r7r) and icr.position.x + icr.size.x <= r7r.position.x + 8.0 and absf(icr.position.x - rowr.position.x) <= 8.0
	_record("R7", "probe", c7, rowr, [0, 0], ok7, "icon_x=%.0f..%.0f label_x=%.0f..%.0f" % [icr.position.x, icr.position.x + icr.size.x, r7r.position.x, r7r.position.x + r7r.size.x])
	# R9
	await _show("r9")
	var img9 := await _capture()
	_shot(img9, "r9")
	var ll: Label = _r["r9_left"]
	var rl := ll.get_global_rect()
	var cl := _scan(img9, rl, 0.45)
	var left_ok: bool = cl[0] >= 0 and cl[0] - rl.position.x <= 8.0
	print("DIAG|R9_left|gap_left=%.0f ok=%s" % [cl[0] - rl.position.x, str(left_ok)])
	var lc: Label = _r["r9_center"]
	var rc := lc.get_global_rect()
	var cc := _scan(img9, rc, 0.45)
	var glc: float = cc[0] - rc.position.x if cc[0] >= 0 else -1.0
	var grc: float = rc.position.x + rc.size.x - cc[1] if cc[0] >= 0 else -1.0
	var center_ok: bool = cc[0] >= 0 and absf(glc - grc) <= 12.0
	print("DIAG|R9_center|gap_left=%.0f gap_right=%.0f ok=%s" % [glc, grc, str(center_ok)])
	_record("R9", "probe", cl, rl, [0, 0], left_ok and center_ok, "LEFT gap_left=%.0f; CENTER gap_left=%.0f gap_right=%.0f" % [cl[0] - rl.position.x, glc, grc])

func run_r5() -> void:
	await _show("r5")
	var e: LineEdit = _r["r5"]
	var er := e.get_global_rect()
	var sb := e.get_theme_stylebox("normal")
	var ml := sb.get_margin(SIDE_LEFT)
	var mr := sb.get_margin(SIDE_RIGHT)
	# منطقة النص الفعلية = مستطيل الحقل منقوصًا بهوامش محتوى الأسلوب فقط
	var tarea := Rect2(er.position + Vector2(ml, 6), er.size - Vector2(ml + mr, 12))
	var tright := tarea.position.x + tarea.size.x
	var img := await _capture()
	_shot(img, "r5_placeholder")
	var ph := _scan(img, tarea, 0.32)
	var ph_gap: float = tright - ph[1] if ph[0] >= 0 else -999.0
	var ph_ok: bool = ph[0] >= 0 and ph_gap <= 8.0 and ph_gap >= -4.0
	e.text = "غرفة الأصدقاء المقربين"
	await get_tree().create_timer(0.3).timeout
	var img2 := await _capture()
	_shot(img2, "r5_typed")
	var ty := _scan(img2, tarea, 0.45)
	var ty_gap: float = tright - ty[1] if ty[0] >= 0 else -999.0
	var ty_ok: bool = ty[0] >= 0 and ty_gap <= 8.0 and ty_gap >= -4.0
	# المؤشر: يجلس عند حافة منطقة النص اليمنى (داخل هامش المحتوى) — نمسح
	# مستطيل الحقل كاملًا تقريبًا (حاشية 6 فقط لاستبعاد خط الإطار) بحثًا عن
	# أعمدة ذهبية طويلة عبر إطارات متعددة (وميض المؤشر).
	e.text = ""
	e.grab_focus()
	await get_tree().create_timer(0.2).timeout
	print("DIAG|R5_focus|has_focus=", e.has_focus(), " caret_column=", e.caret_column)
	var carea := Rect2(er.position + Vector2(6, 18), er.size - Vector2(12, 36))
	var caret_right := await _caret_scan(carea)
	var caret_note := ""
	if caret_right < 0 and _factor(await _capture()).x < 0.99:
		# المؤشر عرضه وحدتان: عند إطار 360×640 يصير دون البكسل ولا يمكن
		# قياسه فيزيائيًا. موضعه بوحدات العرض لا يعتمد على حجم النافذة،
		# فنعيد القياس بإطار 1080×1920 (عدسة تكبير) ثم نعيد الحجم.
		var orig := get_window().size
		get_window().size = Vector2i(1080, 1920)
		await get_tree().create_timer(0.4).timeout
		e.grab_focus()
		caret_right = await _caret_scan(carea)
		caret_note = " caret_at_1080_framebuffer"
		get_window().size = orig
		await get_tree().create_timer(0.3).timeout
	var caret_gap: float = tright - caret_right if caret_right >= 0 else -999.0
	var caret_ok: bool = caret_right >= 0 and absf(caret_gap) <= 14.0
	print("DIAG|R5_caret|caret_right=%.0f text_area_right=%.0f gap=%.0f%s" % [caret_right, tright, caret_gap, caret_note])
	_record("R5", "probe", ty, tarea, [ml, mr], ph_ok and ty_ok and caret_ok,
		"placeholder_gap=%.0f typed_gap=%.0f caret_gap=%.0f%s" % [ph_gap, ty_gap, caret_gap, caret_note])

## مسح متعدد الإطارات لعمود المؤشر الذهبي داخل carea؛ يعيد حافته اليمنى
## بوحدات العرض أو -1 إن لم يُرصد.
func _caret_scan(carea: Rect2) -> float:
	var caret_cols := {}
	var f0 := Vector2.ONE
	for i in 14:
		var im := await _capture()
		var f := _factor(im)
		f0 = f
		var x0 := maxi(0, int(carea.position.x * f.x))
		var x1 := mini(im.get_width() - 1, int((carea.position.x + carea.size.x) * f.x))
		var y0 := maxi(0, int(carea.position.y * f.y))
		var y1 := mini(im.get_height() - 1, int((carea.position.y + carea.size.y) * f.y))
		var colcount := {}
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var px := im.get_pixel(x, y)
				var lum := 0.2126 * px.r + 0.7152 * px.g + 0.0722 * px.b
				if lum > 0.55 and px.r - px.b > 0.22:
					colcount[x] = int(colcount.get(x, 0)) + 1
		for cx in colcount:
			if int(colcount[cx]) >= maxi(3, int(24 * f.y)):
				caret_cols[int(cx)] = true
		await get_tree().create_timer(0.12).timeout
	if caret_cols.is_empty():
		return -1.0
	var mx := -1
	for cx in caret_cols:
		mx = maxi(mx, int(cx))
	return (mx + 1) / f0.x

# ================= R8 — شاشة النتائج الحقيقية =================
class FakeApp:
	extends RefCounted
	func toast(_m: String, _k := "info") -> void:
		pass
	func confirm(_m: String, _cb: Callable) -> void:
		pass
	func go(_n: String, _a := {}, _r := false) -> void:
		pass
	func back() -> void:
		pass
	func reset_to(_n: String) -> void:
		pass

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

func run_r8() -> void:
	host.visible = false
	var me_id := str(Net.user.get("id", "me"))
	Net.last_result = {
		"winReason": "domino",
		"players": [
			{"id": me_id, "seat": 0, "result": "WIN", "finalScore": 35},
			{"id": "bot", "seat": 1, "result": "LOSS", "finalScore": 20},
		],
		"rounds": [
			{"roundNo": 1, "winnerSide": 0, "points": 15},
			{"roundNo": 2, "winnerSide": 1, "points": 20},
		],
	}
	Net.match_state = {"players": [
		{"id": me_id, "displayName": "أنت", "seat": 0},
		{"id": "bot", "displayName": "بوت", "seat": 1},
	]}
	Net.lobby = {"code": "TEST", "targetScore": 100}
	var scr = load("res://scripts/screens/result.gd").new()
	main.add_child(scr)
	scr.build(FakeApp.new(), {})
	await get_tree().create_timer(0.9).timeout
	var img := await _capture()
	_shot(img, "r8")
	var cu := _find_col(scr, "أنت")
	var ct := _find_col(scr, "الخصم")
	if cu == null or ct == null:
		_record("R8", "result", [-1.0, -1.0], Rect2(), [0, 0], false, "columns not found us=%s them=%s" % [str(cu != null), str(ct != null)])
	else:
		var ru := cu.get_global_rect()
		var rt := ct.get_global_rect()
		var us_cx := ru.position.x + ru.size.x / 2.0
		var them_cx := rt.position.x + rt.size.x / 2.0
		var name_u: Label = null
		var name_t: Label = null
		for c in cu.get_children():
			if c is Label and (c as Label).text == "أنت":
				name_u = c
		for c in ct.get_children():
			if c is Label and (c as Label).text == "الخصم":
				name_t = c
		var cu_cols := _scan(img, name_u.get_global_rect(), 0.45)
		var ct_cols := _scan(img, name_t.get_global_rect(), 0.45)
		_record("R8", "result", cu_cols, ru, [0, 0], us_cx > them_cx,
			"us_col_cx=%.0f them_col_cx=%.0f us_name_cols=%.0f..%.0f them_name_cols=%.0f..%.0f (الأعمدة لا تتغير بالمحاذاة؛ الحكم على الجوانب)" % [us_cx, them_cx, cu_cols[0], cu_cols[1], ct_cols[0], ct_cols[1]])
	scr.queue_free()
	await get_tree().process_frame

# ================= R10 — قيادة التطبيق الحقيقي =================
## باحث التسمية: Label مرئية، نص غير فارغ، horizontal_alignment==RIGHT (قصد
## المصنع)، الاتجاه المحسوم لسلسلة الآباء (لا التسمية نفسها — إصلاح lbl قد
## يضبط اتجاه التسمية ذاتها) ليس LTR صريحًا (يستبعد شبكة stats وstock المباراة)،
## عرض ≥ 260 ووحدة وارتفاع ≤ 150. يختار الأعلى ثم الأعرض. يعيد [label, سبب].
func _parent_dir(l: Control) -> int:
	var p := l.get_parent()
	while p != null:
		if p is Control:
			return (p as Control).get_layout_direction()
		p = p.get_parent()
	return Control.LAYOUT_DIRECTION_RTL

func _collect_labels(n: Node, out: Array) -> void:
	if n is Label:
		out.append(n)
	for c in n.get_children():
		_collect_labels(c, out)

func _find_screen_label(scr: Control) -> Label:
	var all: Array = []
	_collect_labels(scr, all)
	var best: Label = null
	for l in all:
		var lab := l as Label
		if not lab.is_visible_in_tree() or lab.text.strip_edges() == "":
			continue
		if lab.horizontal_alignment != HORIZONTAL_ALIGNMENT_RIGHT:
			continue
		if _parent_dir(lab) == Control.LAYOUT_DIRECTION_LTR:
			continue
		var r := lab.get_global_rect()
		if r.size.x < 260.0 or r.size.y > 150.0:
			continue
		if best == null:
			best = lab
		else:
			var br := best.get_global_rect()
			if r.position.y < br.position.y - 4.0 or (absf(r.position.y - br.position.y) <= 4.0 and r.size.x > br.size.x):
				best = lab
	return best

func _measure_screen_fast(screen: String) -> void:
	# نسخة سريعة لشاشة البداية العابرة: تثبيت قصير ثم الالتقاط فورًا
	var img := await _capture()
	_shot(img, "r10_" + screen)
	var scr: Control = main.top()
	if scr == null or main.current_name() != screen:
		_record_na("R10", screen, "لم تُلقَط الشاشة مستقرة أثناء وجودها")
		return
	var lab := _find_screen_label(scr)
	if lab == null:
		_record_na("R10", screen, "لا توجد تسمية عربية بقصد RIGHT قابلة للقياس على هذه الشاشة (انظر W2_RTL.md)")
		return
	var r := lab.get_global_rect()
	var cols := _scan(img, r, 0.25)
	_record("R10", screen, cols, r, [0, 0], _anchored_right(cols, r), "label=\"%s\" size=%d" % [lab.text.substr(0, 28), lab.get_theme_font_size("font_size")])

func _measure_screen(screen: String) -> void:
	await get_tree().create_timer(0.9).timeout
	var img := await _capture()
	_shot(img, "r10_" + screen)
	var scr: Control = main.top()
	if scr == null:
		_record_na("R10", screen, "no current screen")
		return
	var lab := _find_screen_label(scr)
	if lab == null:
		_record_na("R10", screen, "لا توجد تسمية عربية بقصد RIGHT قابلة للقياس على هذه الشاشة (انظر W2_RTL.md)")
		return
	var r := lab.get_global_rect()
	# عتبة 0.25 (لا 0.40): عند إطارات العرض المصغّرة (360/412) تسقط ضربات
	# الحروف الطرفية المضادة للتعرّج دون 0.40 إضاءةً رغم وجودها — تحقّق
	# خارجي بـ PIL على اللقطات: حافة تسمية settings عند 360 تعود من 1032
	# (عتبة 0.30) إلى 1038 (عتبة 0.25) دون أن تتحرك أي حافة أخرى زورًا.
	var cols := _scan(img, r, 0.25)
	_record("R10", screen, cols, r, [0, 0], _anchored_right(cols, r), "label=\"%s\" size=%d" % [lab.text.substr(0, 28), lab.get_theme_font_size("font_size")])

func _make_qa2() -> void:
	var http := HTTPRequest.new()
	add_child(http)
	var body := JSON.stringify({"name": "qa2rtl"})
	var err := http.request(Net.server + "/auth/test-login", ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if err != OK:
		print("DIAG|qa2|request err=", err)
		return
	var res: Array = await http.request_completed
	if res.size() >= 4 and int(res[1]) == 200:
		var j = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
		if j is Dictionary and j.has("user"):
			var u: Dictionary = j["user"]
			qa2 = {"id": str(u.get("id", "")), "tag": str(u.get("player_tag", u.get("playerTag", "")))}
			print("DIAG|qa2|created id=", qa2["id"], " tag=", qa2["tag"])
	http.queue_free()

func _stage_history() -> void:
	# مباراة سريعة ضد بوت ثم انسحاب (QUIT) ⇒ صف في السجل — نفس أسلوب touch.tscn
	var h = await Net.req("history")
	if h.ok and h.data is Dictionary and ((h.data.get("matches", []) as Array).size() > 0 or (h.data.get("history", []) as Array).size() > 0):
		return
	if h.ok and h.data is Array and (h.data as Array).size() > 0:
		return
	var r = await Net.req("room:create", {"opts": {"name": "t", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 1}})
	if not r.ok:
		print("DIAG|history-stage|room:create failed: ", r.error)
		return
	Net.lobby = r.data.lobby
	main.go("lobby")
	await get_tree().create_timer(0.8).timeout
	if main.top() != null and main.top().has_method("_start"):
		main.top()._start()
	await wait_until(func(): return main.current_name() == "match", 12)
	await get_tree().create_timer(1.2).timeout
	await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
	await get_tree().create_timer(1.5).timeout
	main.reset_to("home")
	await wait_until(func(): return main.current_name() == "home", 12)

func run_r10() -> void:
	host.visible = false
	# تجهيز مسبق: مباراة سريعة واحدة تملأ السجل ولوحة المتصدرين معًا
	# (اللوحة لا تُدرج إلا من لعب مباراة — شاشة فارغة على خادم جديد).
	await _stage_history()
	# login + بقية الشاشات عبر التنقل الحقيقي
	var order := ["home", "create", "join", "profile", "settings", "stats", "leaderboard", "history", "friends", "blocked", "lobby", "result", "report", "dm", "login"]
	for s in order:
		match s:
			"history":
				await _stage_history()
				main.go("history")
			"friends":
				if qa2.has("id") and str(qa2["id"]) != "":
					await Net.req("unblock", {"userId": str(qa2["id"])})
				if qa2.has("tag") and str(qa2["tag"]) != "":
					await Net.req("friend:add", {"playerTag": str(qa2["tag"])})
				main.go("friends")
			"blocked":
				if qa2.has("id") and str(qa2["id"]) != "":
					await Net.req("block", {"userId": str(qa2["id"])})
				main.go("blocked")
			"lobby":
				var r = await Net.req("room:create", {"opts": {"name": "t", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 1}})
				if r.ok:
					Net.lobby = r.data.lobby
				main.go("lobby")
			"result":
				var me_id := str(Net.user.get("id", "me"))
				Net.last_result = {"winReason": "domino", "players": [
					{"id": me_id, "seat": 0, "result": "WIN", "finalScore": 35},
					{"id": "bot", "seat": 1, "result": "LOSS", "finalScore": 20}], "rounds": []}
				Net.match_state = {"players": [
					{"id": me_id, "displayName": "أنت", "seat": 0},
					{"id": "bot", "displayName": "بوت", "seat": 1}]}
				if not Net.lobby.has("targetScore"):
					Net.lobby = {"code": "TEST", "targetScore": 100}
				main.go("result")
			"report":
				main.go("report", {"userId": str(qa2.get("id", "")), "name": "qa2rtl"})
			"dm":
				main.go("dm", {"userId": str(qa2.get("id", "")), "name": "qa2rtl"})
			"create":
				main.go("create")
			"join":
				main.go("join")
			_:
				main.go(s)
		await _measure_screen(s)
		if s == "lobby":
			await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		main.reset_to("home")
		await wait_until(func(): return main.current_name() == "home", 12)

func run() -> void:
	# splash أولًا: محاولات سريعة لالتقاطها قبل اكتمال الدخول التلقائي
	var splash_done := false
	for i in 10:
		if main.current_name() == "splash":
			await get_tree().create_timer(0.15).timeout
			if main.current_name() == "splash":
				await _measure_screen_fast("splash")
				splash_done = true
			break
		await get_tree().create_timer(0.15).timeout
	if not splash_done:
		_record_na("R10", "splash", "غادرت شاشة البداية قبل الالتقاط؛ فحص الكود: كل تسمياتها CENTER بالتصميم")
	await wait_until(func(): return main.current_name() == "home", 30)
	await get_tree().create_timer(0.5).timeout
	await _make_qa2()
	_mk_host()
	build_diag()
	build_cases()
	await run_diag()
	await run_cases()
	await run_r5()
	await run_r8()
	await run_r10()
