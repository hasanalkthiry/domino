extends Control
## تشخيص مستطيلات شاشة المباراة (W8): يطبع المستطيلات العامة لكل عنصر تخطيط.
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
	get_window().size = Vector2i(1080, 1920)
	# نفس اتجاه التطبيق الحقيقي (main.gd يضبط RTL على الجذر)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var scr = load("res://scripts/screens/match.gd").new()
	add_child(scr)
	Net.lobby = {"code": "TEST"}
	Net.match_state = {
		"rules": {"playerCount": 2, "targetScore": 100}, "system": "draw", "status": "playing",
		"roundNo": 1, "yourSeat": 0, "currentTurnSeat": 0, "boneyardCount": 14,
		"board": [{"tile": [3, 4]}], "leftEnd": 3, "rightEnd": 4,
		"yourHand": [[0, 0], [1, 1], [2, 2], [3, 2], [4, 4], [5, 5], [6, 6]],
		"players": [
			{"seat": 0, "displayName": "أنت", "score": 0, "tileCount": 7, "connected": true},
			{"seat": 1, "displayName": "بوت", "score": 0, "tileCount": 7, "connected": true},
		],
	}
	scr.build(FakeApp.new(), {})
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_dump(scr, 0)
	get_tree().quit(0)

func _dump(n: Node, depth: int) -> void:
	if depth > 4:
		return
	if n is Control:
		var c := n as Control
		var nm := n.get_class()
		if n is TableFrame:
			nm = "TableFrame"
		elif n is BoardView:
			nm = "BoardView"
		elif n is ScrollContainer:
			nm = "ScrollContainer"
		print("RECT|%s|%s|pos=%s size=%s" % ["  ".repeat(depth) + str(n.name), nm, str(c.position), str(c.size)])
	for ch in n.get_children():
		_dump(ch, depth + 1)
