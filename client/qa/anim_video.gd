extends Node
## تسجيل فيديو قصير لحركات شاشة المباراة (W9): يحفظ إطاراً كل 0.12s أثناء تسلسل
## الحركات نفسه في anim_perf، ثم تُجمَّع الإطارات بـ ffmpeg إلى فيديو صامت.
## (التقاط الشاشة عبر x11grab أعطى إطارات سوداء — التقاط منفذ العرض مباشرة موثوق.)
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

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	DirAccess.make_dir_recursive_absolute("/tmp/anim-frames")
	await run()
	print("ANIM_VIDEO frames=%d" % _frame)
	get_tree().quit(0)

func _process(dt: float) -> void:
	if not _cap:
		return
	_acc += dt
	if _acc >= 0.12:
		_acc = 0.0
		_frame += 1
		var img := get_viewport().get_texture().get_image()
		if img:
			img.save_png("/tmp/anim-frames/f%04d.png" % _frame)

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
	_cap = true
	# التوزيع
	scr.st = _state(true, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 0)
	scr.st["board"] = []
	scr._deal_done = false
	scr._deal_round = -1
	scr._render()
	await get_tree().create_timer(2.0).timeout
	# الالتقاط
	scr.st = _state(true, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 0)
	scr.selected = 3
	scr._render()
	await get_tree().create_timer(1.2).timeout
	scr.selected = -1
	scr._render()
	# نبض الدور ثم انتقاله
	scr.st = _state(false, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 1)
	scr._render()
	await get_tree().create_timer(2.0).timeout
	scr.st = _state(true, 14, [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]], 0)
	scr._render()
	await get_tree().create_timer(1.0).timeout
	# الشبح ثم نافذة الفوز
	scr._show_ghost([3, 2], "left")
	await get_tree().create_timer(1.0).timeout
	scr._hide_ghost()
	scr.show_end_overlay()
	await get_tree().create_timer(2.5).timeout
	_cap = false
