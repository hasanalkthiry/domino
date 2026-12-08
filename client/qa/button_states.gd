extends Node
## T3 — إثبات حالات الأزرار V5 على البناء الحقيقي (بدون خادم).
## يُشغَّل: xvfb-run -a godot --path client qa/button_states.tscn
## المرحلة 1: زرّا UI.btn (رئيسي + ثانوي) في VBox خاص.
## المرحلة 2: شاشة المباراة الحقيقية (FakeApp + حالة تركيبية كما في action_states):
## زر الخروج (UI.btn ثانوي) وزر أيقونة الدردشة (_icon_btn).
## كل زر يُقاد: عادي → تحويم (warp_mouse حقيقي) → ضغط (InputEventMouseButton
## حقيقي عبر parse_input_event) → معطّل (محاولة ضغط + التحقق من عدم إطلاق
## أي رد فعل). تُقاس كل إطار أثناء الضغط: scale، إزاحة الموضع، والزمن منذ
## button_down. تُحفظ الإطارات في /tmp/t3-frames وتُجمَّع بـ ffmpeg إلى
## docs/phase2/evidence/t1-t8/t3-buttons.mp4. يطبع BTN سطور قياس + ملخصاً.
class FakeApp:
	extends RefCounted
	func toast(_m: String, _k := "info") -> void:
		pass
	func confirm(_m: String, _cb: Callable) -> void:
		pass
	func go(_n: String, _a := {}, _r := false) -> void:
		pass
	func back() -> void:
		pass
	func reset_to(_n: String) -> void:
		pass

var _frame := 0
var _cap := false
var _acc := 0.0
var _readout: Label
var _sampling := false
var _samples := []
var _t0 := 0
var _cur_name := ""
var _cur_state := ""
var _cur_btn: Button
var _cur_base_pos := Vector2.ZERO
var _press_counts := {}
var _results := {}

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	UI.make_theme() # يهيّئ الخطوط الثابتة (UI.lbl العريض) كما تفعل main.gd
	DirAccess.make_dir_recursive_absolute("/tmp/t3-frames")
	_cap = true
	await run()
	_cap = false
	print("BTN_SUMMARY")
	for k in _results:
		print("BTN|%s|%s" % [k, _results[k]])
	get_tree().quit(0)

func _process(dt: float) -> void:
	if _cap:
		_acc += dt
		if _acc >= 0.08:
			_acc = 0.0
			_frame += 1
			var img := get_viewport().get_texture().get_image()
			if img:
				img.save_png("/tmp/t3-frames/f%04d.png" % _frame)
	if _sampling:
		var b: Button = _cur_btn
		if b != null and is_instance_valid(b):
			var el: int = Time.get_ticks_msec() - _t0
			var off: Vector2 = b.position - _cur_base_pos
			_samples.append([el, b.scale.x, off.y])
			if _readout:
				_readout.text = "%s | %s | scale %.3f | off %+.1f | %dms" % [_cur_name, _cur_state, b.scale.x, off.y, el]

func _vp_pos(b: Button) -> Vector2:
	# warp_mouse وget_mouse_position بإحداثيات canvas (1080×1920)، أما
	# InputEventMouseButton فيتوقع إحداثيات نافذة فعلية فيُحوَّل داخلياً ×2.
	return b.get_global_rect().get_center()

func _ev_pos(b: Button) -> Vector2:
	var s: Vector2 = Vector2(get_window().size) / get_viewport().get_visible_rect().size
	return b.get_global_rect().get_center() * s

func _inject(b: Button, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = _ev_pos(b)
	Input.parse_input_event(ev)

func _state(my_turn: bool, stock: int, hand: Array) -> Dictionary:
	return {
		"rules": {"playerCount": 2, "targetScore": 100},
		"system": "draw",
		"status": "playing",
		"roundNo": 1,
		"yourSeat": 0,
		"currentTurnSeat": 0 if my_turn else 1,
		"boneyardCount": stock,
		"board": [{"tile": [3, 4]}],
		"leftEnd": 3,
		"rightEnd": 4,
		"yourHand": hand,
		"players": [
			{"seat": 0, "displayName": "أنت", "score": 0, "tileCount": hand.size(), "connected": true},
			{"seat": 1, "displayName": "بوت", "score": 0, "tileCount": 7, "connected": true},
		],
	}

func _find_btns(n: Node, out: Dictionary) -> void:
	for c in n.get_children():
		if c is Button:
			if str(c.text) == "خروج":
				out["exit"] = c
			elif str((c as Button).tooltip_text) == "دردشة":
				out["chat"] = c
		_find_btns(c, out)

func _set_readout(t: String) -> void:
	if _readout:
		_readout.text = t

func _drive(name: String, b: Button) -> void:
	var base_pos: Vector2 = b.position
	var base_scale: Vector2 = b.scale
	var before: int = int(_press_counts.get(name, 0))
	_cur_btn = b
	_cur_base_pos = base_pos
	# عادي
	_cur_name = name
	_cur_state = "normal"
	_set_readout("%s | normal | scale %.3f | off +0.0" % [name, base_scale.x])
	await get_tree().create_timer(0.5).timeout
	# تحويم عبر warp_mouse حقيقي (xvfb)
	_cur_state = "hover"
	get_viewport().warp_mouse(_vp_pos(b))
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	var mp: Vector2 = get_viewport().get_mouse_position()
	var hover_ok: bool = b.get_global_rect().has_point(mp)
	print("BTN|%s|hover|mouse_in_rect=%s|mouse_vp=(%.0f,%.0f)" % [name, str(hover_ok), mp.x, mp.y])
	_set_readout("%s | hover | mouse in rect: %s" % [name, str(hover_ok)])
	# ضغط حقيقي + عيّنة كل إطار
	_cur_state = "pressed"
	_samples = []
	_t0 = Time.get_ticks_msec()
	_sampling = true
	_inject(b, true)
	var reached_ms := -1
	var reached_scale := 0.0
	var reached_off := 0.0
	for i in range(60):
		await get_tree().process_frame
		if _samples.is_empty():
			continue
		var s: Array = _samples[_samples.size() - 1]
		if reached_ms < 0 and float(s[1]) <= 0.975 and float(s[2]) >= 1.8:
			reached_ms = int(s[0])
			reached_scale = float(s[1])
			reached_off = float(s[2])
			break
	# أبقِ مضغوطاً قليلاً ليثبت الإطار المضغوط في الفيديو
	await get_tree().create_timer(0.5).timeout
	var held_scale: float = b.scale.x
	var held_off: float = (b.position - base_pos).y
	_sampling = false
	print("BTN|%s|samples=%s" % [name, str(_samples.slice(0, 12))])
	_inject(b, false)
	await get_tree().create_timer(0.5).timeout
	var rest_scale: float = b.scale.x
	var rest_off: float = (b.position - base_pos).y
	var fired: int = int(_press_counts.get(name, 0)) - before
	# معطّل: محاولة ضغط حقيقية يجب ألا تُطلق شيئاً ولا تحرّك الزر
	_cur_state = "disabled"
	b.disabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	var d_before: int = int(_press_counts.get(name, 0))
	_set_readout("%s | DISABLED | press attempt..." % name)
	_inject(b, true)
	await get_tree().create_timer(0.3).timeout
	_inject(b, false)
	await get_tree().create_timer(0.3).timeout
	var d_fired: int = int(_press_counts.get(name, 0)) - d_before
	var d_scale: float = b.scale.x
	var d_off: float = (b.position - base_pos).y
	b.disabled = false
	await get_tree().process_frame
	_results[name] = "scale_press=%.3f off_press=%+.1f reached_ms=%d reached_scale=%.3f reached_off=%+.1f held_scale=%.3f held_off=%+.1f rest_scale=%.3f rest_off=%+.1f hover=%s pressed_fires=%d disabled_fires=%d disabled_scale=%.3f disabled_off=%+.1f" % [held_scale, held_off, reached_ms, reached_scale, reached_off, held_scale, held_off, rest_scale, rest_off, str(hover_ok), fired, d_fired, d_scale, d_off]
	print("BTN|%s|%s" % [name, _results[name]])

func run() -> void:
	# ---- المرحلة 1: زرّا UI.btn ----
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_readout = UI.lbl("T3 — V5 button states", 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	_readout.autowrap_mode = TextServer.AUTOWRAP_OFF
	_readout.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_readout.offset_top = 24
	_readout.offset_left = 10
	_readout.offset_right = -10
	_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_readout)
	var vb := UI.vbox(24)
	vb.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vb.offset_left = -220
	vb.offset_right = 220
	vb.offset_top = -140
	vb.offset_bottom = 140
	root.add_child(vb)
	var primary := UI.btn("زر رئيسي", func(): _press_counts["primary"] = int(_press_counts.get("primary", 0)) + 1, "primary", 110)
	var secondary := UI.btn("زر ثانوي", func(): _press_counts["secondary"] = int(_press_counts.get("secondary", 0)) + 1, "secondary", 110)
	vb.add_child(primary)
	vb.add_child(secondary)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await _drive("primary", primary)
	await _drive("secondary", secondary)
	root.queue_free()
	await get_tree().process_frame
	# ---- المرحلة 2: شاشة المباراة الحقيقية ----
	Net.lobby = {"code": "TEST"}
	Net.match_state = _state(true, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]])
	var scr = load("res://scripts/screens/match.gd").new()
	add_child(scr)
	scr.build(FakeApp.new(), {})
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_readout = UI.lbl("T3 — match screen buttons", 30, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	_readout.autowrap_mode = TextServer.AUTOWRAP_OFF
	_readout.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_readout.offset_top = 330
	_readout.offset_left = 10
	_readout.offset_right = -10
	_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_readout)
	var found := {}
	_find_btns(scr, found)
	print("BTN|found exit=%s chat=%s" % [str(found.has("exit")), str(found.has("chat"))])
	if found.has("exit"):
		var ex: Button = found["exit"]
		ex.pressed.connect(func(): _press_counts["exit"] = int(_press_counts.get("exit", 0)) + 1)
		await _drive("exit", ex)
	if found.has("chat"):
		var ch: Button = found["chat"]
		ch.pressed.connect(func(): _press_counts["chat"] = int(_press_counts.get("chat", 0)) + 1)
		await _drive("chat", ch)
	# أعد لوحة الدردشة مخفية إن فُتحت بالضغط
	if scr.chat_panel.visible:
		scr.chat_panel.visible = false
