class_name TableFrame
extends Control
## إطار الطاولة الخشبي (W2, V2): خشب جوز بحبيبات، سماكة 54 وحدة لكل ضلع،
## شطبة بإضاءة علوية-يسرى (خط فاتح) وظل سفلي-يمنى (خط داكن)، وزوايا مفصلية.
## الداخل: جوخ (TextureRect) + فينييت شعاعي + خط ذهبي داخلي بشفافية 0.28.
const FRAME := 54.0

var felt_rect: TextureRect
var light_rect: TextureRect
var vignette_rect: TextureRect
var gold_line: Control

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	felt_rect = TextureRect.new()
	felt_rect.texture = TableTextures.felt()
	felt_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	felt_rect.stretch_mode = TextureRect.STRETCH_SCALE
	felt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(felt_rect)
	light_rect = TextureRect.new()
	light_rect.texture = TableTextures.light_pool()
	light_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	light_rect.stretch_mode = TextureRect.STRETCH_SCALE
	light_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(light_rect)
	vignette_rect = TextureRect.new()
	vignette_rect.texture = TableTextures.vignette()
	vignette_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette_rect.stretch_mode = TextureRect.STRETCH_SCALE
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette_rect)
	gold_line = _GoldLine.new()
	gold_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gold_line)
	resized.connect(_relayout)

func _relayout() -> void:
	var fr := Rect2(Vector2.ZERO, size)
	felt_rect.position = Vector2(FRAME, FRAME)
	felt_rect.size = Vector2(maxf(1.0, size.x - FRAME * 2.0), maxf(1.0, size.y - FRAME * 2.0))
	light_rect.position = felt_rect.position
	light_rect.size = felt_rect.size
	vignette_rect.position = felt_rect.position
	vignette_rect.size = felt_rect.size
	gold_line.position = felt_rect.position
	gold_line.size = felt_rect.size
	gold_line.queue_redraw()
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < FRAME * 2.0 + 10.0 or h < FRAME * 2.0 + 10.0:
		return
	var wh := TableTextures.wood_h()
	var wv := TableTextures.wood_v()
	# الأضلاع: العلوي والسفلي بعرض كامل (حبيبات أفقية)، والجانبان بينهما (حبيبات عمودية)
	draw_texture_rect(wh, Rect2(0, 0, w, FRAME), false)
	draw_texture_rect(wh, Rect2(0, h - FRAME, w, FRAME), false)
	draw_texture_rect(wv, Rect2(0, FRAME, FRAME, h - FRAME * 2.0), false)
	draw_texture_rect(wv, Rect2(w - FRAME, FRAME, FRAME, h - FRAME * 2.0), false)
	# شطبة: إضاءة علوية-يسرى، ظل سفلي-يمنى (اتجاه ضوء واحد V6)
	draw_rect(Rect2(0, 0, w, 4), Color(1, 0.92, 0.75, 0.30), true)
	draw_rect(Rect2(0, 0, 4, h), Color(1, 0.92, 0.75, 0.22), true)
	draw_rect(Rect2(0, h - 4, w, 4), Color(0.05, 0.02, 0.0, 0.45), true)
	draw_rect(Rect2(w - 4, 0, 4, h), Color(0.05, 0.02, 0.0, 0.38), true)
	# مرحلة 3: فواصل ألواح الجوز ومفاصل زوايا مائلة وتطعيم ذهبي رفيع
	# على منتصف الإطار — عمق خامة محسوب فوق نسيج الخشب القائم.
	var seam := Color(0.10, 0.06, 0.02, 0.55)
	for fx in [0.25, 0.5, 0.75]:
		draw_line(Vector2(w * fx, 3), Vector2(w * fx, FRAME - 3), seam, 2.0)
		draw_line(Vector2(w * fx, h - FRAME + 3), Vector2(w * fx, h - 3), seam, 2.0)
	for fy in [0.33, 0.66]:
		draw_line(Vector2(3, h * fy), Vector2(FRAME - 3, h * fy), seam, 2.0)
		draw_line(Vector2(w - FRAME + 3, h * fy), Vector2(w - 3, h * fy), seam, 2.0)
	for c in [Vector2.ZERO, Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:
		var inward := Vector2(FRAME, FRAME) * Vector2(1 if c.x == 0 else -1, 1 if c.y == 0 else -1)
		draw_line(c + inward * 0.06, c + inward, seam, 2.5)
	draw_rect(Rect2(FRAME / 2.0, FRAME / 2.0, w - FRAME, h - FRAME), Color(0.85, 0.66, 0.32, 0.45), false, 2.0)
	# حد خارجي داكن وحد داخلي يفصل الخشب عن الجوخ
	draw_rect(Rect2(0, 0, w, 2), Color(0.08, 0.05, 0.02, 0.9), false, 2.0)
	draw_rect(Rect2(FRAME - 2, FRAME - 2, w - FRAME * 2.0 + 4, h - FRAME * 2.0 + 4), Color(0.08, 0.05, 0.02, 0.9), false, 2.0)

class _GoldLine extends Control:
	func _draw() -> void:
		# مرحلة 3: ظل داخلي متدرج على حواف الجوخ (الإطار يعلو القماش)
		for i in 7:
			var a := 0.30 * (1.0 - float(i) / 7.0)
			draw_rect(Rect2(i, i, size.x - i * 2, 1), Color(0, 0, 0, a))
			draw_rect(Rect2(i, i, 1, size.y - i * 2), Color(0, 0, 0, a * 0.8))
			draw_rect(Rect2(i, size.y - i - 1, size.x - i * 2, 1), Color(0, 0, 0, a * 0.55))
			draw_rect(Rect2(size.x - i - 1, i, 1, size.y - i * 2), Color(0, 0, 0, a * 0.45))
		var r := Rect2(Vector2(10, 10), size - Vector2(20, 20))
		# خط ذهبي داخلي رفيع بشفافية 0.28 حول الجوخ (VISUAL_IDENTITY §3)
		draw_rect(r, Color(0.91, 0.74, 0.41, 0.28), false, 3.0)
		# زوايا مدوّرة بصرياً: دوائر صغيرة عند الزوايا الأربع
		for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			draw_arc(c, 3.0, 0, TAU, 12, Color(0.91, 0.74, 0.41, 0.28), 3.0)
