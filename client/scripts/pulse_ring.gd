class_name PulseRing
extends Control
## حلقة ذهبية نابضة حول أفاتار صاحب الدور (W6، ANIMATION_GUIDELINES §3):
## alpha 0.6↔1 بدورة 1200ms؛ عند ≤5 ثوانٍ تتحول لـ danger وتنبض 600ms.
## تُضاف كطفل للأفاتار (أكبر منه قليلاً) ولا تمنع اللمس.
var danger := false
var _t := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = -10
	offset_top = -10
	offset_right = 10
	offset_bottom = 10

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()

func _draw() -> void:
	var period := 0.6 if danger else 1.2
	var alpha := 0.6 + 0.4 * sin(TAU * _t / period)
	var col := Color("c4533a", alpha) if danger else Color("e9bd68", alpha)
	var c := size / 2.0
	var rad := minf(size.x, size.y) / 2.0 - 3.0
	draw_arc(c, rad, 0, TAU, 64, col, 5.0, true)
	# توهج خفيف خارجي
	draw_arc(c, rad + 5.0, 0, TAU, 64, Color(col.r, col.g, col.b, alpha * 0.25), 3.0, true)
