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
		# ---- W1: أنواع جديدة بنفس الأسلوب المملوء الذهبي (إضافة فقط) ----
		"plus":
			draw_rect(Rect2(c + Vector2(-3.5, -16) * s, Vector2(7, 32) * s), col, true)
			draw_rect(Rect2(c + Vector2(-16, -3.5) * s, Vector2(32, 7) * s), col, true)
		"code":
			# رمز غرفة: قوسان زاويان + شرطة مائلة
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-6, -16) * s, c + Vector2(-18, 0) * s, c + Vector2(-6, 16) * s,
				c + Vector2(-1, 10) * s, c + Vector2(-9, 0) * s, c + Vector2(-1, -10) * s]), col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(6, -16) * s, c + Vector2(18, 0) * s, c + Vector2(6, 16) * s,
				c + Vector2(1, 10) * s, c + Vector2(9, 0) * s, c + Vector2(1, -10) * s]), col)
			draw_line(c + Vector2(4, -14) * s, c + Vector2(-4, 14) * s, col, 4.5 * s, true)
		"users":
			draw_circle(c + Vector2(-6, -6) * s, 8 * s, col)
			draw_arc(c + Vector2(-6, 16) * s, 12 * s, PI, TAU, 20, col, 7.0 * s, true)
			draw_circle(c + Vector2(11, -4) * s, 6 * s, col)
			draw_arc(c + Vector2(12, 15) * s, 9 * s, PI, TAU, 16, col, 5.5 * s, true)
		"send":
			# طائرة ورقية مملوءة
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-18, -4) * s, c + Vector2(18, -16) * s,
				c + Vector2(6, 16) * s, c + Vector2(1, 4) * s]), col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(1, 4) * s, c + Vector2(6, 16) * s, c + Vector2(-4, 18) * s]), col)
			draw_line(c + Vector2(1, 4) * s, c + Vector2(18, -16) * s, Color("1a1408"), 2.5 * s, true)
		"copy":
			var r1 := Rect2(c + Vector2(-4, -14) * s, Vector2(22, 26) * s)
			var sb1 := StyleBoxFlat.new()
			sb1.bg_color = Color(col, 0.45)
			sb1.set_corner_radius_all(int(4 * s))
			draw_style_box(sb1, r1)
			var r2 := Rect2(c + Vector2(-18, -2) * s, Vector2(22, 26) * s)
			var sb2 := StyleBoxFlat.new()
			sb2.bg_color = col
			sb2.set_corner_radius_all(int(4 * s))
			draw_style_box(sb2, r2)
		"refresh":
			draw_arc(c, 14 * s, -0.4, PI * 1.25, 28, col, 5.0 * s, true)
			draw_arc(c, 14 * s, PI * 0.85, PI * 1.9, 28, col, 5.0 * s, true)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(10, -20) * s, c + Vector2(21, -9) * s, c + Vector2(7, -7) * s]), col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-10, 20) * s, c + Vector2(-21, 9) * s, c + Vector2(-7, 7) * s]), col)
		"flag":
			draw_rect(Rect2(c + Vector2(-13, -18) * s, Vector2(4, 36) * s), col, true)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-9, -18) * s, c + Vector2(16, -12) * s, c + Vector2(-9, -5) * s]), col)
		"block":
			draw_arc(c, 15 * s, 0, TAU, 36, col, 5.0 * s, true)
			draw_line(c + Vector2(-10.5, 10.5) * s, c + Vector2(10.5, -10.5) * s, col, 5.0 * s, true)
		"trophy":
			var cup := StyleBoxFlat.new()
			cup.bg_color = col
			cup.set_corner_radius_all(int(5 * s))
			draw_style_box(cup, Rect2(c + Vector2(-11, -17) * s, Vector2(22, 20) * s))
			draw_arc(c + Vector2(-14, -10) * s, 7 * s, PI * 0.5, PI * 1.5, 16, col, 4.0 * s, true)
			draw_arc(c + Vector2(14, -10) * s, 7 * s, -PI * 0.5, PI * 0.5, 16, col, 4.0 * s, true)
			draw_rect(Rect2(c + Vector2(-2.5, 3) * s, Vector2(5, 8) * s), col, true)
			draw_rect(Rect2(c + Vector2(-9, 12) * s, Vector2(18, 4.5) * s), col, true)
		"check":
			draw_line(c + Vector2(-15, 1) * s, c + Vector2(-5, 11) * s, col, 6.0 * s, true)
			draw_line(c + Vector2(-5, 11) * s, c + Vector2(16, -12) * s, col, 6.0 * s, true)
		"x":
			draw_line(c + Vector2(-11, -11) * s, c + Vector2(11, 11) * s, col, 6.0 * s, true)
			draw_line(c + Vector2(11, -11) * s, c + Vector2(-11, 11) * s, col, 6.0 * s, true)
		"chevron":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-12, -14) * s, c + Vector2(10, 0) * s, c + Vector2(-12, 14) * s,
				c + Vector2(-6, 0) * s]), col)
