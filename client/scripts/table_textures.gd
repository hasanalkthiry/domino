class_name TableTextures
extends RefCounted
## خامات الطاولة المولّدة إجرائياً (W2): جوخ وخشب جوز.
## التوليد خارج Godot بسكربت حتمي (docs/phase2/tools/generate_*.py، بذرة ثابتة)
## لأن توليد 1024×768 بكسلاً بحلقة GDScript بطيء جداً عند التشغيل؛
## الصور الناتجة أصول مولّدة موثقة، وليست أصولاً عشوائية من الويب.
## الجولة 1 للخشب: حبيبات متموّجة منتظمة مرفوضة بصرياً (مظهر مموج).
## الجولة 2 (الحالية): حبيبات غير منتظمة بخطوط داكنة/فاتحة متفرقة — مقبولة.
static var _felt: Texture2D
static var _wood_h: Texture2D
static var _wood_v: Texture2D
static var _vignette: Texture2D
static var _light_pool: Texture2D

static func felt() -> Texture2D:
	if _felt == null:
		_felt = load("res://brand/felt_board.png")
	return _felt

static func wood_h() -> Texture2D:
	if _wood_h == null:
		_wood_h = load("res://brand/wood_h.png")
	return _wood_h

static func wood_v() -> Texture2D:
	if _wood_v == null:
		_wood_v = load("res://brand/wood_v.png")
	return _wood_v

## تدرج شعاعي شفاف في الوسط إلى داكن عند الحواف (فينييت).
static func vignette() -> Texture2D:
	if _vignette == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0))
		g.set_color(1, Color(0.02, 0.03, 0.02, 0.38))
		g.add_point(0.62, Color(0, 0, 0, 0.05))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 512
		gt.height = 512
		_vignette = gt
	return _vignette

## مرحلة 3: بركة ضوء دافئة محسوبة فوق الجوخ (مركز علوي)، توليد إجرائي
## بلا أصول جديدة — تعزز عمق القماش الأخضر دون مساس بوضوح الأحجار.
static func light_pool() -> Texture2D:
	if _light_pool == null:
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.90, 0.66, 0.20))
		g.set_color(1, Color(1.0, 0.90, 0.66, 0.0))
		g.add_point(0.55, Color(1.0, 0.88, 0.62, 0.07))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.38)
		gt.fill_to = Vector2(1.0, 0.38)
		gt.width = 512
		gt.height = 512
		_light_pool = gt
	return _light_pool
