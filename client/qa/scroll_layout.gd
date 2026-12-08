extends Node
## حزمة هندسية حتمية لتخطيط يد الأحجار (نفس إعداد الحاويات والحجر الحقيقيين): 7/8/9/10 أحجار.
## تكملة لاختبار scroll.gd الحي للأعداد التي قد لا تظهر في مباراة واحدة.
var fails := 0
var checks := 0
var shots := "/tmp/shots_scroll"

func ok(cond: bool, what: String) -> void:
	checks += 1
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1

func _ready() -> void:
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(540, 960)
	shots = OS.get_environment("FG_SHOTS") if OS.get_environment("FG_SHOTS") != "" else "/tmp/shots_scroll"
	DirAccess.make_dir_recursive_absolute(shots)
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	for n in [7, 8, 9, 10]:
		await build(n)
	print("LAYOUT SUMMARY checks=%d fails=%d" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func build(n: int) -> void:
	for c in get_children():
		if c is Control and not (c is ColorRect):
			c.queue_free()
	await get_tree().process_frame
	# نفس بنية match.gd: ScrollContainer LTR أفقي فقط + HBox فاصل 8 + TileView بعرض 136
	var sc := ScrollContainer.new()
	sc.layout_direction = Control.LAYOUT_DIRECTION_LTR
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	sc.custom_minimum_size = Vector2(1080, 340)
	sc.size = Vector2(1080, 340)
	add_child(sc)
	var hb := HBoxContainer.new()
	hb.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 8)
	sc.add_child(hb)
	var vals := [[6, 6], [0, 0], [5, 4], [3, 2], [6, 1], [2, 2], [4, 4], [1, 0], [6, 5], [3, 3]]
	for i in range(n):
		var t: Array = vals[i % vals.size()]
		var tv := TileView.new().setup(int(t[0]), int(t[1]), false, 136.0)
		if i == n - 1:
			tv.glow = true
		hb.add_child(tv)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var ys := {}
	for c in hb.get_children():
		ys[int(c.global_position.y)] = true
	ok(ys.size() == 1, "layout %d: single row" % n)
	ok(hb.size.x >= n * 136.0 + (n - 1) * 8.0, "layout %d: content width holds all tiles (%.0f)" % [n, hb.size.x])
	var sb = sc.get_h_scroll_bar()
	var overflow: bool = sb.max_value > sb.page + 1.0
	ok(overflow == (n > 7), "layout %d: scrollable iff n>7 (max=%.0f page=%.0f)" % [n, sb.max_value, sb.page])
	if overflow:
		sc.scroll_horizontal = int(sb.max_value - sb.page)
		await get_tree().process_frame
		await get_tree().process_frame
		var last = hb.get_child(n - 1)
		ok(last.global_position.x + last.size.x <= sc.global_position.x + sc.size.x + 1.0, "layout %d: last tile fully visible at end scroll" % n)
		sc.scroll_horizontal = 0
		await get_tree().process_frame
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png("%s/layout_%d.png" % [shots, n])
