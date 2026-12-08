class_name UI
extends RefCounted
## هوية «قروب الأصدقاء»: ذهبي ملكي على أخضر ملكي، خط IBM Plex Sans Arabic.
const BG := Color("12110d")
const GOLD := Color("d6a13d")
const GOLD_L := Color("e9bd68")
const FELT := Color("1d5a41")
const FELT_D := Color("103624")
const IVORY := Color("f1e7d2")
const MUTED := Color("a99d84")
const RED := Color("c4553f")
const GREEN := Color("4fae7b")
const PANEL := Color(0.07, 0.067, 0.05, 0.82)

static var font_regular: FontFile
static var font_bold: FontFile

static func box(bg: Color, radius := 28, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	return s

static func make_theme() -> Theme:
	font_regular = load("res://fonts/IBMPlexSansArabic-Regular.ttf")
	font_bold = load("res://fonts/IBMPlexSansArabic-Bold.ttf")
	var t := Theme.new()
	t.default_font = font_regular
	t.default_font_size = 38
	t.set_color("font_color", "Label", IVORY)
	t.set_font("font", "Button", font_bold)
	t.set_font_size("font_size", "Button", 40)
	t.set_color("font_color", "Button", Color("1a1408"))
	t.set_color("font_hover_color", "Button", Color("1a1408"))
	t.set_color("font_pressed_color", "Button", Color("1a1408"))
	t.set_color("font_disabled_color", "Button", Color(0.3, 0.27, 0.2))
	t.set_stylebox("normal", "Button", box(GOLD, 32))
	t.set_stylebox("hover", "Button", box(GOLD_L, 32))
	t.set_stylebox("pressed", "Button", box(Color("b98729"), 32))
	t.set_stylebox("disabled", "Button", box(Color(0.25, 0.23, 0.18), 32))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", IVORY)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_stylebox("normal", "LineEdit", box(Color(0, 0, 0, 0.45), 24, GOLD, 2))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0.55), 24, GOLD_L, 3))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 32, Color(GOLD, 0.45), 2))
	t.set_stylebox("panel", "PopupPanel", box(Color("1a1810"), 28, GOLD, 2))
	t.set_stylebox("panel", "AcceptDialog", box(Color("1a1810"), 28, GOLD, 2))
	for cls in ["CheckButton", "CheckBox"]:
		t.set_color("font_color", cls, IVORY)
		t.set_color("font_hover_color", cls, IVORY)
		t.set_color("font_pressed_color", cls, GOLD_L)
		t.set_color("font_hover_pressed_color", cls, GOLD_L)
		t.set_color("font_focus_color", cls, IVORY)
		for sn in ["normal", "pressed", "hover", "hover_pressed", "focus", "disabled"]:
			t.set_stylebox(sn, cls, StyleBoxEmpty.new())
	return t

static func lbl(text: String, size := 38, color := IVORY, align := HORIZONTAL_ALIGNMENT_CENTER, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font_bold)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

## الحد الأدنى لمنطقة اللمس: 48dp عند عرض 360dp (الوحدات الافتراضية: العرض 1080) = 144 وحدة.
const TOUCH := 144.0

## يلفّ عنصراً صغيراً شكلاً (مثل مفتاح التبديل) بمنطقة لمس كاملة دون تضخيم رسمه.
static func hit_wrap(inner: Button) -> Control:
	var w := CenterContainer.new()
	w.custom_minimum_size = Vector2(maxf(inner.custom_minimum_size.x, TOUCH), TOUCH)
	w.mouse_filter = Control.MOUSE_FILTER_STOP
	w.add_to_group("touch")
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(inner)
	w.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			inner.button_pressed = not inner.button_pressed)
	return w

static func btn(text: String, cb: Callable, kind := "primary", min_h := 110) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(TOUCH, maxf(min_h, TOUCH))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func(): Fx.tap(); cb.call())
	match kind:
		"secondary":
			b.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0.35), 32, GOLD, 3))
			b.add_theme_stylebox_override("hover", box(Color(0.15, 0.13, 0.08, 0.6), 32, GOLD_L, 3))
			b.add_theme_stylebox_override("pressed", box(Color(0.2, 0.17, 0.08, 0.7), 32, GOLD_L, 3))
			b.add_theme_color_override("font_color", GOLD_L)
			b.add_theme_color_override("font_hover_color", GOLD_L)
			b.add_theme_color_override("font_pressed_color", GOLD_L)
		"ivory":
			b.add_theme_stylebox_override("normal", box(IVORY, 32))
			b.add_theme_stylebox_override("hover", box(IVORY.lightened(0.05), 32))
			b.add_theme_stylebox_override("pressed", box(IVORY.darkened(0.08), 32))
			b.add_theme_stylebox_override("disabled", box(IVORY.darkened(0.3), 32))
			for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
				b.add_theme_color_override(cn, Color("1a1a14"))
		"danger":
			b.add_theme_stylebox_override("normal", box(RED, 32))
			b.add_theme_stylebox_override("hover", box(RED.lightened(0.1), 32))
			b.add_theme_stylebox_override("pressed", box(RED.darkened(0.15), 32))
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
			b.add_theme_color_override("font_pressed_color", Color.WHITE)
	return b

static func card() -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p

static func vbox(sep := 20) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

static func hbox(sep := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h

static func spacer(h := 20) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

static func edit(placeholder: String, max_len := 40) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.max_length = max_len
	e.custom_minimum_size = Vector2(0, TOUCH)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return e

static func initials(name: String) -> String:
	return name.substr(0, 1) if name.length() > 0 else "؟"

static func avatar(name: String, size := 96) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s := box(FELT, size / 2, GOLD, 3)
	s.content_margin_left = 0
	s.content_margin_right = 0
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", s)
	var l := lbl(initials(name), int(size * 0.5), GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(l)
	return p
