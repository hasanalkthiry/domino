class_name TileView
extends Control
## حجر دومينو مرسوم برمجياً. horizontal=true: النصف الأول يسار والثاني يمين.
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

func setup(ta: int, tb: int, horiz: bool, w: float) -> TileView:
	a = ta
	b = tb
	horizontal = horiz
	var long := w * 2.0
	custom_minimum_size = Vector2(long, w) if horiz else Vector2(w, long)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	return self

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if selected:
		r = Rect2(Vector2(0, -14) if not horizontal else Vector2(0, -14), size)
	var bg := StyleBoxFlat.new()
	if back:
		bg.bg_color = Color("5a3a1c")
		bg.set_corner_radius_all(int(minf(size.x, size.y) * 0.18))
		bg.border_color = UI.GOLD
		bg.set_border_width_all(2)
		draw_style_box(bg, r)
		return
	bg.bg_color = UI.IVORY if not dimmed else Color("8c846f")
	bg.set_corner_radius_all(int(minf(size.x, size.y) * 0.18))
	bg.border_color = UI.GOLD_L if (selected or glow) else Color("1a1408")
	bg.set_border_width_all(5 if (selected or glow) else 2)
	bg.shadow_color = Color(0, 0, 0, 0.45)
	bg.shadow_size = 6
	draw_style_box(bg, r)
	var half := minf(size.x, size.y)
	var h1: Rect2
	var h2: Rect2
	if horizontal:
		h1 = Rect2(r.position, Vector2(half, half))
		h2 = Rect2(r.position + Vector2(half, 0), Vector2(half, half))
		draw_line(r.position + Vector2(half, half * 0.18), r.position + Vector2(half, half * 0.82), Color("3a3220"), 3)
	else:
		h1 = Rect2(r.position, Vector2(half, half))
		h2 = Rect2(r.position + Vector2(0, half), Vector2(half, half))
		draw_line(r.position + Vector2(half * 0.18, half), r.position + Vector2(half * 0.82, half), Color("3a3220"), 3)
	_pips(h1, a)
	_pips(h2, b)

func _pips(rc: Rect2, n: int) -> void:
	var c := rc.get_center()
	var step := rc.size.x * 0.27
	var rad := rc.size.x * 0.085
	var col := Color("1a1408") if not (n == 6 or n == 0) else Color("7a1f14")
	if n < 6 and n > 0:
		col = Color("1a1408")
	for idx in PIPS[n]:
		var cx: int = idx % 3
		var cy: int = idx / 3
		draw_circle(c + Vector2((cx - 1) * step, (cy - 1) * step), rad, col)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_press_pos = ev.position
		elif ev.position.distance_to(_press_pos) < 24:
			tapped.emit()
