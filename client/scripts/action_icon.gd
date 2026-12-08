class_name ActionIcon
extends Control
## أيقونات صف الإجراءات مرسومة برمجياً بأشكال مملوءة ذهبية (W5) — بلا أصول خارجية.
## الأنواع: mic / chat / emoji / draw / pass. تُرسم في الوسط وتتناسب مع حجم العنصر.
var kind := "chat"
var col := Color("e9bd68")

func _init(k := "chat") -> void:
	kind = k
	custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var c := size / 2.0
	var s := minf(size.x, size.y) / 44.0
	match kind:
		"mic":
			# جسم الميكروفون المملوء + قوس الحامل + القاعدة
			draw_rect(Rect2(c + Vector2(-8, -18) * s, Vector2(16, 26) * s), col, true)
			draw_circle(c + Vector2(0, 8) * s, 8 * s, col)
			draw_arc(c + Vector2(0, 0) * s, 15 * s, 0, PI, 24, col, 4.0 * s, true)
			draw_line(c + Vector2(0, 15) * s, c + Vector2(0, 21) * s, col, 4.0 * s, true)
			draw_line(c + Vector2(-8, 21) * s, c + Vector2(8, 21) * s, col, 4.0 * s, true)
		"chat":
			# فقاعة مملوءة + ذيل + سطران داكنان
			var sb := StyleBoxFlat.new()
			sb.bg_color = col
			sb.set_corner_radius_all(int(9 * s))
			draw_style_box(sb, Rect2(c + Vector2(-18, -15) * s, Vector2(36, 26) * s))
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-12, 10) * s, c + Vector2(-4, 10) * s, c + Vector2(-12, 18) * s]), col)
			var dk := Color("1a1408")
			draw_line(c + Vector2(-12, -6) * s, c + Vector2(12, -6) * s, dk, 3.0 * s, true)
			draw_line(c + Vector2(-12, 1) * s, c + Vector2(6, 1) * s, dk, 3.0 * s, true)
		"emoji":
			# وجه مملوء + عينان + ابتسامة
			draw_circle(c, 19 * s, col)
			var dk := Color("1a1408")
			draw_circle(c + Vector2(-7, -5) * s, 2.6 * s, dk)
			draw_circle(c + Vector2(7, -5) * s, 2.6 * s, dk)
			draw_arc(c + Vector2(0, 2) * s, 10 * s, PI * 0.15, PI * 0.85, 20, dk, 3.0 * s, true)
		"draw":
			# سهم للأسفل داخل صينية (سحب)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -16) * s, c + Vector2(-9, -4) * s, c + Vector2(-3, -4) * s,
				c + Vector2(-3, 6) * s, c + Vector2(3, 6) * s, c + Vector2(3, -4) * s,
				c + Vector2(9, -4) * s]), col)
			draw_rect(Rect2(c + Vector2(-16, 12) * s, Vector2(32, 4) * s), col, true)
		"pass":
			# سهم لليمين فوق خط (تمرير)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-16, -8) * s, c + Vector2(6, -8) * s, c + Vector2(6, -14) * s,
				c + Vector2(18, 0) * s, c + Vector2(6, 14) * s, c + Vector2(6, 8) * s,
				c + Vector2(-16, 8) * s]), col)
