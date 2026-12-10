extends Screen
func _init() -> void:
	nav_key = "settings"
	show_back = false

func _section(t: String) -> void:
	body.add_child(UI.section_label(t, 28))

func _group() -> VBoxContainer:
	# W7: UI.card_panel("standard") المشترك بدل اللوحة المحلية (نفس StyleBox
	# حرفيًا: لون/نصف قطر 30/حدّ — وهو تعريف المصنع القياسي نفسه).
	var c := UI.card_panel("standard")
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

# W1: حُذفت دالة المفتاح المحلية — UI.switch المشترك بديلها (مسار موحّد
# 130x70 كما في create_room، وكان هنا 120x64/خط 40؛ موثّق في W1_COMPONENTS).
func _toggle_row(g: VBoxContainer, title: String, sub: String, on: bool, cb: Callable) -> void:
	var h := UI.hbox(14)
	var col := UI.vbox(2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UI.lbl(title, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
	col.add_child(UI.lbl(sub, 26, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	h.add_child(UI.switch(on, cb))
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
	# W1: UI.slider المشترك (نفس الدلالات 0.1..1.0/0.05)؛ موقع drag_ended كما هو.
	var sl := UI.slider(Fx.volume, func(x): Fx.volume = x; Fx.save())
	sl.drag_ended.connect(func(_c): Fx.play("place"))
	vh.add_child(sl)
	g.add_child(_pad(vh))
	_section("الحساب")
	var g2 := _group()
	_link_row(g2, "المحظورون", func(): app.go("blocked"))
	_link_row(g2, "الخصوصية والشروط", func(): OS.shell_open(Net.server.trim_suffix("/") + "/privacy"))
	body.add_child(UI.lbl("الخادم: %s   ·   الإصدار %s" % [Net.server, str(ProjectSettings.get_setting("application/config/version"))], 26, UI.MUTED))
	body.add_child(UI.lbl("الخادم المجاني قد ينام بعد دقائق من عدم الاستخدام وتُفقد الغرف المفتوحة عند إعادة تشغيله.", 26, UI.MUTED))
