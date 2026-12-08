class_name TileView
extends Control
## حجر دومينو عاجي مجسّم بصرياً، مرسوم برمجياً بالكامل (P0-1، بلا أصول خارجية):
## تدرج عاجي عمودي، شطبة مضيئة أعلى وداكنة أسفل، نقاط محفورة بظل داخلي ولمعة، فاصل ذهبي بمسمار.
## horizontal=true: النصف الأول يسار والثاني يمين.
signal tapped
var a := 0
var b := 0
var horizontal := false
var selected := false
var dimmed := false
var glow := false
var back := false
const PIPS := {
	0: [], 1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8],
}
var _press_pos := Vector2.ZERO

static var _face_cache := {}
static var _pip_cache := {}
static var _pin_tex: ImageTexture

func setup(ta: int, tb: int, horiz: bool, w: float) -> TileView:
	a = ta
	b = tb
	horizontal = horiz
	var long := w * 2.0
	custom_minimum_size = Vector2(long, w) if horiz else Vector2(w, long)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	return self

## يولّد وجه الحجر: تدرج عمودي (إضاءة من الأعلى) + شطبة + قصّ زوايا مدوّرة. يُخزَّن مؤقتاً لكل مقاس.
static func _face(w: int, h: int, rad: int, kind: String) -> ImageTexture:
	var key := "%d:%d:%d:%s" % [w, h, rad, kind]
	if _face_cache.has(key):
		return _face_cache[key]
	var top: Color; var mid: Color; var bot: Color
	match kind:
		"dim":
			top = Color("c0b7a0"); mid = Color("a89f88"); bot = Color("7d745e")
		"back":
			top = Color("7d5027"); mid = Color("5a3a1c"); bot = Color("39220f")
		_:
			top = Color("fbf3df"); mid = Color("f1e7d2"); bot = Color("cdbb99")
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var t := float(y) / float(maxi(1, h - 1))
		var c: Color
		if t < 0.30:
			c = top.lerp(mid, t / 0.30)
		else:
			c = mid.lerp(bot, pow((t - 0.30) / 0.70, 1.25))
		for x in range(w):
			img.set_pixel(x, y, c)
	# شطبة: صفّان علويان فاتحان، صفّان سفليان داكنان، وعمودان جانبيان خفيفا التعتيم
	for x in range(w):
		for i in range(mini(2, h)):
			img.set_pixel(x, i, img.get_pixel(x, i).lerp(Color(1, 1, 1), 0.55 - 0.25 * i))
			var bi := h - 1 - i
			img.set_pixel(x, bi, img.get_pixel(x, bi).lerp(Color(0.22, 0.16, 0.08), 0.45 - 0.18 * i))
	for y in range(h):
		for i in range(mini(2, w)):
			img.set_pixel(i, y, img.get_pixel(i, y).lerp(Color(0.3, 0.24, 0.13), 0.16 - 0.07 * i))
			img.set_pixel(w - 1 - i, y, img.get_pixel(w - 1 - i, y).lerp(Color(0.3, 0.24, 0.13), 0.16 - 0.07 * i))
	_corner_aa(img, rad)
	var tex := ImageTexture.create_from_image(img)
	_face_cache[key] = tex
	return tex

## شفافية خارج الزوايا المدوّرة مع حافة ناعمة
static func _corner_aa(img: Image, rad: int) -> void:
	var w := img.get_width(); var h := img.get_height()
	for dy in range(rad + 1):
		for dx in range(rad + 1):
			var d := Vector2(dx - 0.5, dy - 0.5).length()
			var alpha := clampf(rad - d, 0.0, 1.0)
			if alpha >= 1.0:
				continue
			var px := rad - dx; var py := rad - dy
			for p in [Vector2i(px, py), Vector2i(w - 1 - px, py), Vector2i(px, h - 1 - py), Vector2i(w - 1 - px, h - 1 - py)]:
				var c := img.get_pixel(p.x, p.y)
				c.a *= alpha
				img.set_pixel(p.x, p.y, c)

## نقطة محفورة: لمعة سفلية (إزاحة)، قرص متدرج داكن، ظل داخلي علوي
static func _pip(kind: String) -> ImageTexture:
	if _pip_cache.has(kind):
		return _pip_cache[kind]
	const S := 64; const R := 26.0
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(S / 2.0, S / 2.0)
	var center_col := Color(0.14, 0.11, 0.07); var edge_col := Color(0.03, 0.02, 0.01)
	var hi := Color(1.0, 0.96, 0.84, 0.5)
	if kind == "red":
		center_col = Color(0.52, 0.13, 0.08); edge_col = Color(0.22, 0.04, 0.02)
		hi = Color(1.0, 0.85, 0.7, 0.38)
	for y in range(S):
		for x in range(S):
			var p := Vector2(x + 0.5, y + 0.5)
			var dh := (p - c - Vector2(1.5, 2.2)).length()
			if dh < R:
				var a := clampf(R - dh, 0.0, 1.0) * hi.a
				img.set_pixel(x, y, Color(hi.r, hi.g, hi.b, a))
			var d := (p - c).length()
			if d < R:
				var t := d / R
				var col := center_col.lerp(edge_col, t * t)
				col.a = clampf(R - d, 0.0, 1.0)
				img.set_pixel(x, y, col)
			var di := (p - c - Vector2(0, -3.0)).length()
			if di < R * 0.82 and p.y < c.y:
				var cur := img.get_pixel(x, y)
				img.set_pixel(x, y, cur.lerp(Color(0, 0, 0, cur.a), 0.38))
	var tex := ImageTexture.create_from_image(img)
	_pip_cache[kind] = tex
	return tex

## مسمار الفاصل الذهبي: قرص متدرج مع لمعة
static func _pin() -> ImageTexture:
	if _pin_tex:
		return _pin_tex
	const S := 32; const R := 13.0
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(S / 2.0, S / 2.0)
	for y in range(S):
		for x in range(S):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := (p - c).length()
			if d < R:
				var t := d / R
				var col := Color("e9bd68").lerp(Color("7a5a1e"), t * t)
				col.a = clampf(R - d, 0.0, 1.0)
				img.set_pixel(x, y, col)
			var dl := (p - c - Vector2(-3, -3)).length()
			if dl < 4.0:
				var cur := img.get_pixel(x, y)
				if cur.a > 0.0:
					img.set_pixel(x, y, cur.lerp(Color(1, 1, 1), 0.5))
	_pin_tex = ImageTexture.create_from_image(img)
	return _pin_tex

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if selected:
		r = Rect2(Vector2(0, -14), size)
	var rad := int(minf(size.x, size.y) * 0.18)
	var bg := StyleBoxFlat.new()
	bg.set_corner_radius_all(rad)
	if back:
		bg.bg_color = Color("5a3a1c")
		bg.border_color = UI.GOLD
		bg.set_border_width_all(2)
		bg.shadow_color = Color(0, 0, 0, 0.45)
		bg.shadow_size = 6
		draw_style_box(bg, r)
		draw_texture_rect(_face(int(r.size.x) - 4, int(r.size.y) - 4, rad - 2, "back"), r.grow(-2), false)
		return
	var bw := 5 if (selected or glow) else 2
	bg.bg_color = UI.IVORY if not dimmed else Color("8c846f")
	bg.border_color = UI.GOLD_L if (selected or glow) else Color("241c0e")
	bg.set_border_width_all(bw)
	bg.shadow_color = Color(0, 0, 0, 0.5)
	bg.shadow_size = 7
	draw_style_box(bg, r)
	var fr := r.grow(-bw)
	draw_texture_rect(_face(int(fr.size.x), int(fr.size.y), rad - bw, "dim" if dimmed else "ivory"), fr, false)
	var half := minf(size.x, size.y)
	var h1: Rect2
	var h2: Rect2
	# الفاصل الذهبي: ظل سفلي ثم خط ذهبي ثم مسمار
	if horizontal:
		h1 = Rect2(r.position, Vector2(half, half))
		h2 = Rect2(r.position + Vector2(half, 0), Vector2(half, half))
		var x := r.position.x + half
		draw_line(Vector2(x, r.position.y + half * 0.18 + 1.5), Vector2(x, r.position.y + half * 0.82 + 1.5), Color("6b4d18"), 4.0, true)
		draw_line(Vector2(x, r.position.y + half * 0.18), Vector2(x, r.position.y + half * 0.82), Color("e0b45e"), 2.5, true)
	else:
		h1 = Rect2(r.position, Vector2(half, half))
		h2 = Rect2(r.position + Vector2(0, half), Vector2(half, half))
		var y := r.position.y + half
		draw_line(Vector2(r.position.x + half * 0.18, y + 1.5), Vector2(r.position.x + half * 0.82, y + 1.5), Color("6b4d18"), 4.0, true)
		draw_line(Vector2(r.position.x + half * 0.18, y), Vector2(r.position.x + half * 0.82, y), Color("e0b45e"), 2.5, true)
	var pc := Vector2(r.position.x + half / 2.0 if not horizontal else r.position.x + half, r.position.y + half if not horizontal else r.position.y + half / 2.0)
	if horizontal:
		pc = Vector2(r.position.x + half, r.position.y + half / 2.0)
	else:
		pc = Vector2(r.position.x + half / 2.0, r.position.y + half)
	var pr := half * 0.075
	draw_circle(pc + Vector2(0, 1.5), pr, Color(0, 0, 0, 0.35))
	draw_texture_rect(_pin(), Rect2(pc - Vector2(pr, pr), Vector2(pr * 2, pr * 2)), false)
	_pips(h1, a)
	_pips(h2, b)

func _pips(rc: Rect2, n: int) -> void:
	var c := rc.get_center()
	var step := rc.size.x * 0.27
	var rad := rc.size.x * 0.088
	var tex := _pip("red" if (n == 6 or n == 0) else "dark")
	for idx in PIPS[n]:
		var cx: int = idx % 3
		var cy: int = idx / 3
		var p := c + Vector2((cx - 1) * step, (cy - 1) * step)
		draw_texture_rect(tex, Rect2(p - Vector2(rad, rad), Vector2(rad * 2, rad * 2)), false)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_press_pos = ev.position
		elif ev.position.distance_to(_press_pos) < 24:
			tapped.emit()
