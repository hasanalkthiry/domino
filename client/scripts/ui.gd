class_name UI
extends RefCounted
## هوية «قروب الأصدقاء»: ذهبي ملكي على أخضر ملكي، خط IBM Plex Sans Arabic.
## التوكنات الكاملة A1 (VISUAL_IDENTITY §2 / mockups/A1_tokens.png) — لا لون خارجها.
## Charcoal Black
const BG950 := Color("0d0c09")
const BG := Color("12110d")
const BG900 := Color("12110d")
const BG850 := Color("171410")
const PANEL_C := Color("1d1912")
const PANEL2 := Color("262017")
const SURFACE_INSET := Color("0f0d0a")
const SURFACE_DEEP := Color("15120d")
const SURFACE_RAISED := Color("221d15")
## Metallic Gold
const GOLD100 := Color("f6e3b4")
const GOLD := Color("d6a13d")
const GOLD_L := Color("e9bd68")
const GOLD300 := Color("e9bd68")
const GOLD400 := Color("d6a13d")
const GOLD600 := Color("8f6a24")
## Emerald Green
const EM400 := Color("2a7a58")
const EM500 := Color("3a7a5a")
const FELT := Color("1d5a41")
const EM600 := Color("1d5a41")
const EM700 := Color("174b35")
const FELT_D := Color("103624")
const EM800 := Color("103624")
const EM900 := Color("0a2418")
## Warm Ivory
const IVORY := Color("f1e7d2")
const IVORY_D := Color("d9c9a3")
const TEXT_C := Color("f5f0e7")
## Walnut
const WALNUT300 := Color("6a4a2b")
const WALNUT500 := Color("4a3520")
const WALNUT800 := Color("2c1f12")
## States
const DANGER := Color("c4533a")
const DANGER_TEXT := Color("e58a73")
const ONLINE := Color("5cc78a")
const WARN := Color("e0a53a")
const MUTED := Color("a99d84")
const LINE := Color("55432c")
const LINE_SOFT := Color("3a2f20")
## Legacy aliases (kept for existing callers)
const RED := Color("c4553f")
const GREEN := Color("4fae7b")
const PANEL := Color(0.07, 0.067, 0.05, 0.82)

## قائمة التوكنات الفعلية (للتسليم والفحص) — الاسم: القيمة السداسية.
static func token_list() -> Dictionary:
	return {
		"bg-950": "#0D0C09", "bg-900": "#12110D", "bg-850": "#171410",
		"panel": "#1D1912", "panel-2": "#262017", "surface-inset": "#0F0D0A",
		"surface-deep": "#15120D", "surface-raised": "#221D15",
		"gold-100": "#F6E3B4", "gold-300": "#E9BD68", "gold-400": "#D6A13D", "gold-600": "#8F6A24",
		"em-400": "#2A7A58", "em-500": "#3A7A5A", "em-600": "#1D5A41", "em-700": "#174B35",
		"em-800": "#103624", "em-900": "#0A2418",
		"ivory": "#F1E7D2", "ivory-d": "#D9C9A3", "text": "#F5F0E7",
		"walnut-300": "#6A4A2B", "walnut-500": "#4A3520", "walnut-800": "#2C1F12",
		"danger": "#C4533A", "danger-text": "#E58A73", "online": "#5CC78A", "warn": "#E0A53A",
		"mute": "#A99F8E", "line": "#55432C", "line-soft": "#3A2F20",
	}

static var font_regular: FontFile
static var font_bold: FontFile
static var _grad_cache := {}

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

## صندوق بتدرج عمودي + حد + شريط سفلي داكن (ظل/سماكة) — مولّد مرة واحدة ومخزّن.
## top/bot: لونا التدرج. bottom: لون الشريط السفلي (شفاف = بلا شريط).
static func grad_box(top: Color, bot: Color, radius := 28, border := Color(0, 0, 0, 0), bw := 0, bottom := Color(0, 0, 0, 0)) -> StyleBoxTexture:
	var key := "%s:%s:%d:%s:%d:%s" % [top.to_html(), bot.to_html(), radius, border.to_html(), bw, bottom.to_html()]
	if _grad_cache.has(key):
		return _grad_cache[key]
	const S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for y in range(S):
		var t := float(y) / float(S - 1)
		var c := top.lerp(bot, pow(t, 1.15))
		# لمعة علوية خفيفة (إضاءة من الأعلى) في أول 12% من الارتفاع
		if t < 0.12:
			c = c.lerp(Color(1, 1, 1), 0.28 * (1.0 - t / 0.12))
		# شريط سفلي داكن (سماكة 3dp) في آخر 7%
		if bottom.a > 0.0 and t > 0.93:
			c = c.lerp(bottom, 0.85)
		for x in range(S):
			img.set_pixel(x, y, c)
	# حد خارجي
	if bw > 0 and border.a > 0.0:
		for i in range(bw):
			for x in range(S):
				img.set_pixel(x, i, border)
				img.set_pixel(x, S - 1 - i, border)
			for y in range(S):
				img.set_pixel(i, y, border)
				img.set_pixel(S - 1 - i, y, border)
	# زوايا مدوّرة بشفافية ناعمة
	var rad := int(radius * 0.55)
	for dy in range(rad + 1):
		for dx in range(rad + 1):
			var d := Vector2(dx - 0.5, dy - 0.5).length()
			var alpha := clampf(rad - d, 0.0, 1.0)
			if alpha >= 1.0:
				continue
			var px := rad - dx
			var py := rad - dy
			for p in [Vector2i(px, py), Vector2i(S - 1 - px, py), Vector2i(px, S - 1 - py), Vector2i(S - 1 - px, S - 1 - py)]:
				var c := img.get_pixel(p.x, p.y)
				c.a *= alpha
				img.set_pixel(p.x, p.y, c)
	var tex := ImageTexture.create_from_image(img)
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = 28
	s.texture_margin_right = 28
	s.texture_margin_top = 18
	s.texture_margin_bottom = 18
	# StyleBoxTexture بلا خاصية نصف قطر (خاصة بـ StyleBoxFlat) — الزوايا المدوّرة
	# مرسومة أصلاً في صورة التدرج نفسها (شفافية _corner_aa).
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	# بلا ظل منبثق (shadow_* خاصة بـ StyleBoxFlat) — العمق يأتي من شريط bottom الداكن.
	_grad_cache[key] = s
	return s

## صندوق لوحة داكنة بتدرج رأسي خفيف (panel-2 -> panel) + حد line-soft.
static func panel_box(radius := 32, border := LINE_SOFT, bw := 2) -> StyleBoxTexture:
	return grad_box(PANEL2, PANEL_C, radius, border, bw)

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
	t.set_stylebox("normal", "Button", grad_box(GOLD300, GOLD400, 32, Color(0, 0, 0, 0), 0, GOLD600))
	t.set_stylebox("hover", "Button", grad_box(GOLD100, GOLD300, 32, Color(0, 0, 0, 0), 0, GOLD600))
	t.set_stylebox("pressed", "Button", grad_box(Color("b98729"), GOLD600, 32, Color(0, 0, 0, 0), 0, GOLD600))
	t.set_stylebox("disabled", "Button", grad_box(Color(0.25, 0.23, 0.18), Color(0.18, 0.16, 0.12), 32))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", IVORY)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_stylebox("normal", "LineEdit", box(Color(0, 0, 0, 0.45), 24, GOLD, 2))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0.55), 24, GOLD_L, 3))
	t.set_stylebox("panel", "PanelContainer", panel_box(32, Color(GOLD, 0.45), 2))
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

## حركة ضغط الزر: تحجيم 0.97 + إزاحة 2 وحدة للأسفل خلال 90ms عند الضغط،
## والعودة خلال 120ms. (T3/V5: الإزاحة لم تكن موجودة — كانت تحجيماً فقط.)
static func _bind_press(b: Button) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.button_down.connect(func():
		b.set_meta("press_base_pos", b.position)
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "scale", Vector2(0.97, 0.97), 0.09)
		tw.tween_property(b, "position:y", b.position.y + 2.0, 0.09))
	b.button_up.connect(func():
		var base: Vector2 = b.get_meta("press_base_pos", b.position)
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)
		tw.tween_property(b, "position", base, 0.12))

static func btn(text: String, cb: Callable, kind := "primary", min_h := 110) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(TOUCH, maxf(min_h, TOUCH))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func(): Fx.tap(); cb.call())
	_bind_press(b)
	match kind:
		"secondary":
			b.add_theme_stylebox_override("normal", grad_box(SURFACE_RAISED, SURFACE_DEEP, 32, GOLD, 3))
			b.add_theme_stylebox_override("hover", grad_box(Color(0.15, 0.13, 0.08), SURFACE_DEEP, 32, GOLD_L, 3))
			b.add_theme_stylebox_override("pressed", grad_box(Color(0.2, 0.17, 0.08), Color(0.1, 0.09, 0.05), 32, GOLD_L, 3))
			b.add_theme_stylebox_override("disabled", grad_box(Color(0.12, 0.11, 0.09), Color(0.08, 0.07, 0.06), 32, Color(GOLD, 0.25), 2))
			b.add_theme_color_override("font_color", GOLD_L)
			b.add_theme_color_override("font_hover_color", GOLD_L)
			b.add_theme_color_override("font_pressed_color", GOLD_L)
			b.add_theme_color_override("font_disabled_color", Color(GOLD_L, 0.4))
		"ivory":
			b.add_theme_stylebox_override("normal", grad_box(Color("fbf3df"), IVORY_D, 32, Color(0, 0, 0, 0), 0, Color("b3a07a")))
			b.add_theme_stylebox_override("hover", grad_box(Color("fffaf0"), IVORY, 32))
			b.add_theme_stylebox_override("pressed", grad_box(IVORY_D, Color("c9b48a"), 32))
			b.add_theme_stylebox_override("disabled", grad_box(IVORY.darkened(0.3), IVORY.darkened(0.45), 32))
			for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
				b.add_theme_color_override(cn, Color("1a1a14"))
		"danger":
			b.add_theme_stylebox_override("normal", grad_box(Color("d4694f"), DANGER, 32, Color(0, 0, 0, 0), 0, Color("8a2f1e")))
			b.add_theme_stylebox_override("hover", grad_box(Color("e07a5f"), DANGER, 32))
			b.add_theme_stylebox_override("pressed", grad_box(DANGER, Color("8a2f1e"), 32))
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
			b.add_theme_color_override("font_pressed_color", Color.WHITE)
	return b

## شارة صغيرة (chip) بحد ذهبي خفيف ونص ذهبي.
static func chip(text: String, size := 28) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(GOLD, 0.12), 18, Color(GOLD, 0.45), 2))
	var l := lbl(text, size, GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(l)
	return p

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

## أفاتار دائري بالحرف الأول. bg/border للفريق/الحالة؛ تحسين العرض فقط (لا نظام صور جديد).
static func avatar(name: String, size := 96, bg := FELT, border := GOLD) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s := box(bg, size / 2, border, 3)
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
