class_name WinOverlay
extends Control
## نافذة الاحتفال فوق الطاولة داخل شاشة المباراة (W6، قرار ملزم 2):
## ليست شاشة مستقلة ولا مسار تنقل جديد، ولا تغيّر حالة المباراة، ولا تحجب معلومات النتيجة.
## الفوز: التاج يهبط 400ms مع توهج + ≤40 جسيماً ذهبياً لمدة 1.2s + عدّ النقاط 600ms.
## الخسارة: تخفيت هادئ 300ms بلا جسيمات.
signal rematch_pressed
signal result_pressed
signal home_pressed

var win := true
var _particles: Array = []
var _pt := 0.0
var _dim: ColorRect
var _crown: Control
var _score_lbl: Label
var _score_from := 0
var _score_to := 0

class Crown extends Control:
	var col := Color("e9bd68")
	func _init() -> void:
		custom_minimum_size = Vector2(220, 170)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		var w := 200.0
		var o := Vector2((size.x - w) / 2.0, 10)
		var pts := PackedVector2Array([Vector2(0, 150), Vector2(0, 40), Vector2(50, 90), Vector2(100, 0), Vector2(150, 90), Vector2(200, 40), Vector2(200, 150)])
		var p2 := PackedVector2Array()
		for p in pts:
			p2.append(o + p)
		p2.append(o + pts[0])
		draw_circle(o + Vector2(100, 80), 120, Color(0.84, 0.63, 0.24, 0.10))
		draw_polyline(p2, col, 8.0, true)
		draw_line(o + Vector2(0, 150), o + Vector2(200, 150), col, 8.0, true)
		for c in [Vector2(0, 40), Vector2(100, 0), Vector2(200, 40)]:
			draw_circle(o + c, 9, col)

func _init(p_win: bool, title: String, sub: String, score_text: String, score_to: int) -> void:
	win = p_win
	_score_to = score_to
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim = ColorRect.new()
	_dim.color = Color(0.04, 0.03, 0.02, 0.0)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.grad_box(UI.PANEL2, UI.PANEL_C, 36, UI.GOLD, 3))
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var v := UI.vbox(16)
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	if win:
		_crown = Crown.new()
		_crown.modulate.a = 0.0
		v.add_child(_crown)
	v.add_child(UI.lbl(title, 96, UI.GOLD_L if win else UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UI.lbl(sub, 34, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	_score_lbl = UI.lbl(score_text, 64, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(_score_lbl)
	var bar := UI.hbox(12)
	var again := UI.btn("إعادة اللعب", func(): rematch_pressed.emit(), "primary", 110)
	var res := UI.btn("عرض النتيجة", func(): result_pressed.emit(), "secondary", 110)
	var home := UI.btn("الرئيسية", func(): home_pressed.emit(), "secondary", 110)
	bar.add_child(again)
	bar.add_child(res)
	bar.add_child(home)
	v.add_child(bar)
	if win:
		# جسيمات ذهبية ≤40 لمدة 1.2s
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261208
		for i in 40:
			_particles.append({
				"p": Vector2(rng.randf_range(120, 960), rng.randf_range(300, 700)),
				"v": Vector2(rng.randf_range(-260, 260), rng.randf_range(-420, -120)),
				"r": rng.randf_range(4.0, 9.0),
				"life": rng.randf_range(0.7, 1.2),
			})

func _ready() -> void:
	# دخول النافذة: تخفيت 300ms (خسارة) أو أسرع مع التاج (فوز)
	var tw := create_tween()
	tw.tween_property(_dim, "color:a", 0.62 if win else 0.7, 0.3)
	if win and _crown != null:
		_crown.position.y -= 90
		var ct := create_tween()
		ct.tween_property(_crown, "position:y", _crown.position.y + 90, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ct.parallel().tween_property(_crown, "modulate:a", 1.0, 0.4)
		# عدّ النقاط 600ms
		var st := create_tween()
		st.tween_method(_count_step, 0.0, 1.0, 0.6)
	elif not win:
		_score_lbl.modulate.a = 0.0
		var lt := create_tween()
		lt.tween_property(_score_lbl, "modulate:a", 1.0, 0.3)

func _count_step(p: float) -> void:
	var val := int(round(lerpf(float(_score_from), float(_score_to), p)))
	_score_lbl.text = "%d نقطة" % val

func _process(dt: float) -> void:
	if _particles.is_empty():
		return
	_pt += dt
	if _pt > 1.2:
		_particles.clear()
		queue_redraw()
		return
	for pt in _particles:
		pt["v"] = (pt["v"] as Vector2) + Vector2(0, 900) * dt
		pt["p"] = (pt["p"] as Vector2) + (pt["v"] as Vector2) * dt
		pt["life"] = float(pt["life"]) - dt
	queue_redraw()

func _draw() -> void:
	for pt in _particles:
		var a := clampf(float(pt["life"]), 0.0, 1.0)
		draw_circle(pt["p"], float(pt["r"]), Color(0.91, 0.74, 0.41, a))
