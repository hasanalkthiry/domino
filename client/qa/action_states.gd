extends Node
## اختبار حالات زرّي السحب/التمرير الأربع لكل زر (W5) بحالات تركيبية بلا خادم.
## يُشغَّل: xvfb-run -a godot --path client qa/action_states.tscn
## يطبع ACTION_STATES SUMMARY checks=N fails=M ويخرج 1 عند أي فشل.
var fails := 0
var checks := 0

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
	print("ACTION_STATES SUMMARY checks=%d fails=%d" % [checks, fails])
	get_tree().quit(0 if fails == 0 else 1)

func check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("PASS " + label)
	else:
		fails += 1
		print("FAIL " + label)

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

func _buttons(scr) -> Dictionary:
	var out := {}
	for c in scr.act_row.get_children():
		if c is Button:
			if str(c.text).begins_with("اسحب"):
				out["draw"] = c
			elif str(c.text).begins_with("مرّر"):
				out["pass"] = c
	return out

func run() -> void:
	Net.lobby = {"code": "TEST"}
	var scr = load("res://scripts/screens/match.gd").new()
	add_child(scr)
	# الحالة 1: دوري، بلا حركة، مخزون 14 → سحب مفعّل، تمرير معطّل
	Net.match_state = _state(true, 14, [[0, 0], [1, 1]])
	scr.build(FakeApp.new(), {})
	await get_tree().process_frame
	var b := _buttons(scr)
	check(b.has("draw") and b.has("pass"), "s1: both buttons present")
	check(b.get("draw") != null and not b["draw"].disabled, "s1: draw enabled (my turn, no playable, stock 14)")
	check(b.get("pass") != null and b["pass"].disabled, "s1: pass disabled (stock > 0)")
	# الحالة 2: دور الخصم → كلاهما معطّل
	scr.st = _state(false, 14, [[0, 0], [1, 1]])
	scr._render()
	await get_tree().process_frame
	b = _buttons(scr)
	check(b.get("draw") != null and b["draw"].disabled, "s2: draw disabled (not my turn)")
	check(b.get("pass") != null and b["pass"].disabled, "s2: pass disabled (not my turn)")
	# الحالة 3: دوري وعندي حركة (3|2 يناسب الطرف 3) → كلاهما معطّل
	scr.st = _state(true, 14, [[3, 2], [1, 1]])
	scr._render()
	await get_tree().process_frame
	b = _buttons(scr)
	check(b.get("draw") != null and b["draw"].disabled, "s3: draw disabled (has playable)")
	check(b.get("pass") != null and b["pass"].disabled, "s3: pass disabled (has playable)")
	# الحالة 4: دوري، بلا حركة، مخزون 0 → سحب معطّل، تمرير مفعّل
	scr.st = _state(true, 0, [[0, 0], [1, 1]])
	scr._render()
	await get_tree().process_frame
	b = _buttons(scr)
	check(b.get("draw") != null and b["draw"].disabled, "s4: draw disabled (stock 0)")
	check(b.get("pass") != null and not b["pass"].disabled, "s4: pass enabled (my turn, no playable, stock 0)")
	# زر معطّل في Godot لا يصدر pressed أصلاً (سلوك المحرك) — نتحقق من الخاصية فقط.
	check(b.get("draw") != null and b["draw"].disabled, "s4b: disabled draw still disabled (blocks interaction)")
