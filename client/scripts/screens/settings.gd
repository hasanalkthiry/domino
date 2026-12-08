extends Screen
func _init() -> void:
	nav_key = "settings"
	show_back = false

func _section(t: String) -> void:
	body.add_child(UI.lbl(t, 28, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))

func _group() -> VBoxContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UI.box(Color(0.12, 0.10, 0.07, 0.95), 30, Color(0.84, 0.63, 0.24, 0.3), 2))
	var v := UI.vbox(0)
	c.add_child(v)
	body.add_child(c)
	return v

func _pad(n: Control) -> Control:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 16)
	m.add_child(n)
	return m

func _switch(on: bool, cb: Callable) -> Button:
	var sw := Button.new()
	sw.toggle_mode = true
	sw.custom_minimum_size = Vector2(120, 64)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var off := UI.box(Color(0.08, 0.07, 0.05, 1), 32, Color(0.84, 0.63, 0.24, 0.35), 2)
	var onb := UI.box(Color(0.12, 0.42, 0.30, 1), 32, Color(0.30, 0.68, 0.48, 0.8), 2)
	for k in ["normal", "hover", "focus"]:
		sw.add_theme_stylebox_override(k, off)
	for k in ["pressed", "hover_pressed"]:
		sw.add_theme_stylebox_override(k, onb)
	sw.text = "●"
	sw.add_theme_font_size_override("font_size", 40)
	for k in ["font_color", "font_hover_color"]:
		sw.add_theme_color_override(k, UI.MUTED)
	for k in ["font_pressed_color", "font_hover_pressed_color"]:
		sw.add_theme_color_override(k, UI.GOLD_L)
	sw.button_pressed = on
	sw.alignment = HORIZONTAL_ALIGNMENT_RIGHT if on else HORIZONTAL_ALIGNMENT_LEFT
	sw.toggled.connect(func(v):
		sw.alignment = HORIZONTAL_ALIGNMENT_RIGHT if v else HORIZONTAL_ALIGNMENT_LEFT
		cb.call(v))
	return sw

func _toggle_row(g: VBoxContainer, title: String, sub: String, on: bool, cb: Callable) -> void:
	var h := UI.hbox(14)
	var col := UI.vbox(2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UI.lbl(title, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
	col.add_child(UI.lbl(sub, 26, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	h.add_child(UI.hit_wrap(_switch(on, cb)))
	h.add_child(col)
	g.add_child(_pad(h))

func _link_row(g: VBoxContainer, title: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = title
	b.flat = true
	b.custom_minimum_size = Vector2(0, UI.TOUCH)
	b.add_theme_font_size_override("font_size", 38)
	b.add_theme_color_override("font_color", UI.IVORY)
	b.add_theme_color_override("font_hover_color", UI.GOLD_L)
	b.add_theme_color_override("font_pressed_color", UI.GOLD_L)
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.pressed.connect(func(): Fx.tap(); cb.call())
	g.add_child(_pad(b))

func _setup(_a: Dictionary) -> void:
	title_label.text = "الإعدادات"
	_section("الصوت والاهتزاز")
	var g := _group()
	_toggle_row(g, "المؤثرات الصوتية", "نقر الأحجار والتنبيهات", Fx.sound_on, func(v): Fx.sound_on = v; Fx.save(); Fx.play("click"))
	_toggle_row(g, "الاهتزاز", "عند وضع الحجر ودورك", Fx.haptic_on, func(v): Fx.haptic_on = v; Fx.save(); Fx.buzz(60))
	var vh := UI.vbox(6)
	vh.add_child(UI.lbl("مستوى الصوت", 32, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var sl := HSlider.new()
	sl.min_value = 0.1
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = Fx.volume
	sl.custom_minimum_size = Vector2(0, 56)
	sl.value_changed.connect(func(x): Fx.volume = x; Fx.save())
	sl.drag_ended.connect(func(_c): Fx.play("place"))
	vh.add_child(sl)
	g.add_child(_pad(vh))
	_section("الحساب")
	var g2 := _group()
	_link_row(g2, "المحظورون", func(): app.go("blocked"))
	_link_row(g2, "الخصوصية والشروط", func(): OS.shell_open(Net.server.trim_suffix("/") + "/privacy"))
	body.add_child(UI.lbl("الخادم: %s   ·   الإصدار %s" % [Net.server, str(ProjectSettings.get_setting("application/config/version"))], 26, UI.MUTED))
	body.add_child(UI.lbl("الخادم المجاني قد ينام بعد دقائق من عدم الاستخدام وتُفقد الغرف المفتوحة عند إعادة تشغيله.", 26, UI.MUTED))
