extends Node
## قياس FPS لكل حركة على حدة (W6) — تشغيل حقيقي على xvfb + llvmpipe (ليس محاكياً).
## يُشغَّل: xvfb-run -a godot --path client qa/anim_perf.tscn
## يطبع ANIM_PERF سطراً لكل حركة: متوسط FPS، أسوأ إطار (ms)، عدد الإطارات.
var _samples: Array[float] = []
var _measuring := false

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

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	await run()
	get_tree().quit(0)

func _process(dt: float) -> void:
	if _measuring:
		_samples.append(dt)

func _measure(name: String, secs: float) -> void:
	_samples.clear()
	_measuring = true
	await get_tree().create_timer(secs).timeout
	_measuring = false
	var n := _samples.size()
	var total := 0.0
	var worst := 0.0
	var frozen := 0
	for d in _samples:
		total += d
		worst = maxf(worst, d)
		if d > 0.2:
			frozen += 1
	var fps := float(n) / total if total > 0.0 else 0.0
	print("ANIM_PERF %s fps=%.1f frames=%d worst_ms=%.0f frozen_over_200ms=%d" % [name, fps, n, worst * 1000.0, frozen])

func _state(my_turn: bool, stock: int, hand: Array, turn_seat: int) -> Dictionary:
	return {
		"rules": {"playerCount": 2, "targetScore": 100},
		"system": "draw",
		"status": "playing",
		"roundNo": 1,
		"yourSeat": 0,
		"currentTurnSeat": turn_seat,
		"boneyardCount": stock,
		"board": [{"tile": [3, 4]}],
		"leftEnd": 3,
		"rightEnd": 4,
		"yourHand": hand,
		"players": [
			{"seat": 0, "displayName": "أنت", "score": 12, "tileCount": hand.size(), "connected": true},
			{"seat": 1, "displayName": "بوت", "score": 8, "tileCount": 7, "connected": true},
		],
	}

func run() -> void:
	Net.lobby = {"code": "TEST"}
	Net.user = {"id": "me"}
	Net.last_result = {"players": [
		{"id": "me", "seat": 0, "result": "WIN", "finalScore": 20},
		{"id": "bot", "seat": 1, "result": "LOSS", "finalScore": 8},
	], "winReason": "domino", "rounds": []}
	var scr = load("res://scripts/screens/match.gd").new()
	add_child(scr)
	Net.match_state = _state(true, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 0)
	scr.build(FakeApp.new(), {})
	await get_tree().process_frame
	await get_tree().process_frame
	# 1) خط الأساس بلا حركة (بعد استقرار التوزيع)
	await _measure("idle_baseline", 2.0)
	# 2) التوزيع: إعادة عرض اليد مع لوح فارغ
	scr.st = _state(true, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 0)
	scr.st["board"] = []
	scr._deal_done = false
	scr._deal_round = -1
	scr._render()
	await _measure("deal_stagger", 2.0)
	# 3) الالتقاط: تحديد حجر قابل للعب
	scr.st = _state(true, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 0)
	scr.selected = 3
	scr._render()
	await _measure("pickup_lift", 1.0)
	scr.selected = -1
	scr._render()
	# 4) نبض حلقة الدور (دور الخصم — الحلقة على أفاتاره)
	scr.st = _state(false, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 1)
	scr._render()
	await _measure("turn_pulse", 2.0)
	# 5) انتقال الدور (تغيّر المقعد)
	scr.st = _state(true, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 0)
	scr._render()
	await _measure("turn_transition", 1.0)
	# 6) الحجر الشبح
	scr._show_ghost([3, 2], "left")
	await _measure("ghost_preview", 1.0)
	scr._hide_ghost()
	# 7) نافذة الفوز مع الجسيمات
	scr.show_end_overlay()
	await _measure("win_overlay_particles", 2.0)
	print("ANIM_PERF SUMMARY done")
