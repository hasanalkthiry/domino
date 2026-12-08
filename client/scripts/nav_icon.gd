extends Control
## أيقونات شريط التنقل مرسومة بالمتجهات (بلا صور).
var kind := "home"
var col := Color.WHITE
func _init() -> void:
	custom_minimum_size = Vector2(44, 44)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
	var c := size / 2.0
	var w := 3.5
	match kind:
		"home":
			draw_polyline(PackedVector2Array([c + Vector2(-18, 0), c + Vector2(0, -17), c + Vector2(18, 0)]), col, w, true)
			draw_polyline(PackedVector2Array([c + Vector2(-13, -3), c + Vector2(-13, 16), c + Vector2(13, 16), c + Vector2(13, -3)]), col, w, true)
			draw_rect(Rect2(c + Vector2(-4, 5), Vector2(8, 11)), col, false, w)
		"friends":
			draw_arc(c + Vector2(-7, -6), 7, 0, TAU, 24, col, w, true)
			draw_arc(c + Vector2(-7, 18), 14, PI, TAU, 24, col, w, true)
			draw_arc(c + Vector2(11, -4), 5, 0, TAU, 20, col, w, true)
			draw_arc(c + Vector2(11, 15), 9, PI * 1.1, PI * 1.9, 16, col, w, true)
		"leaderboard":
			draw_rect(Rect2(c + Vector2(-17, 2), Vector2(10, 14)), col, false, w)
			draw_rect(Rect2(c + Vector2(-5, -10), Vector2(10, 26)), col, false, w)
			draw_rect(Rect2(c + Vector2(7, -3), Vector2(10, 19)), col, false, w)
		"profile":
			draw_arc(c + Vector2(0, -7), 8, 0, TAU, 24, col, w, true)
			draw_arc(c + Vector2(0, 20), 16, PI * 1.1, PI * 1.9, 24, col, w, true)
		"settings":
			draw_arc(c, 8, 0, TAU, 24, col, w, true)
			for i in 8:
				var a := TAU * i / 8.0
				draw_line(c + Vector2(cos(a), sin(a)) * 12, c + Vector2(cos(a), sin(a)) * 18, col, w + 1, true)
