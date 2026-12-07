class_name Screen
extends Control
var app
var title := ""
var scaffold := true
var show_back := true
var body: VBoxContainer
var header: HBoxContainer
var title_label: Label

func build(a, args: Dictionary) -> void:
	app = a
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bgtex := TextureRect.new()
	bgtex.texture = load("res://brand/table_felt_1080x1920.png")
	bgtex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bgtex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bgtex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bgtex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bgtex)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.05, 0.04, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	if scaffold:
		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.add_theme_constant_override("margin_left", 40)
		m.add_theme_constant_override("margin_right", 40)
		m.add_theme_constant_override("margin_top", 70)
		m.add_theme_constant_override("margin_bottom", 40)
		add_child(m)
		var v := UI.vbox(24)
		m.add_child(v)
		header = UI.hbox(16)
		v.add_child(header)
		if show_back:
			var bb := UI.btn("رجوع", func(): app.back(), "secondary", 90)
			bb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			bb.custom_minimum_size = Vector2(220, 90)
			header.add_child(bb)
		title_label = UI.lbl(title, 54, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(title_label)
		if show_back:
			var pad := Control.new()
			pad.custom_minimum_size = Vector2(220, 0)
			header.add_child(pad)
		var sc := ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(sc)
		body = UI.vbox(22)
		sc.add_child(body)
	_setup(args)

func _setup(_args: Dictionary) -> void:
	pass

func on_evt(_e: String, _d) -> void:
	pass

func on_resume() -> void:
	pass

func row_card(children: Array) -> PanelContainer:
	var c := UI.card()
	var h := UI.hbox(18)
	c.add_child(h)
	for x in children:
		if x is Label:
			x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(x)
	return c
