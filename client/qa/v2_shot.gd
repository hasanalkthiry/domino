extends Control
## لقطة نظيفة لشاشة المباراة بلا تنبيهات وبلا أحجار على اللوح (لقياس V2 والفحص البصري).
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
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	get_window().size = Vector2i(1080, 1920)
	var scr = load("res://scripts/screens/match.gd").new()
	add_child(scr)
	Net.lobby = {"code": "TEST"}
	Net.match_state = {
		"rules": {"playerCount": 2, "targetScore": 100}, "system": "draw", "status": "playing",
		"roundNo": 1, "yourSeat": 0, "currentTurnSeat": 0, "boneyardCount": 14,
		"board": [], "leftEnd": null, "rightEnd": null,
		"yourHand": [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]],
		"players": [
			{"seat": 0, "displayName": "أنت", "score": 0, "tileCount": 7, "connected": true},
			{"seat": 1, "displayName": "بوت", "score": 0, "tileCount": 7, "connected": true},
		],
	}
	scr.build(FakeApp.new(), {})
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png("/tmp/v2-match.png")
		print("V2SHOT saved /tmp/v2-match.png")
	get_tree().quit(0)
