extends Node
## T7 — لقطة مباراة حقيقية منتصف اللعب: مباراة بوت (draw، لاعبان) ضد خادم
## التطوير، تُلعب تلقائياً حتى تكون اللوحة فيها >= 4 أحجار ويكون الدور دوري
## ومعي حجر قابل للعب — عندها يجب أن تظهر خانات اللعب المتوهجة
## (board_flow.show_slots = _my_turn() and board non-empty).
## تحفظ اللقطة في /tmp/t7-mid-match.png وتطبع سطر T7_STATE.
## يُشغَّل: FG_SERVER=http://127.0.0.1:8787 FG_TOKEN=<test-login token>
##   xvfb-run -a godot --path client qa/match_shot.tscn
var main: Control

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	DirAccess.make_dir_recursive_absolute("/tmp")
	await run()
	get_tree().quit(0)

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func _has_overlay() -> bool:
	var m = main.top()
	if m == null:
		return false
	for c in m.get_children():
		if c is WinOverlay:
			return true
	return false

func run() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	if not await wait_until(func(): return main.current_name() == "home", 30):
		print("T7_FAIL no home")
		return
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	main.go("create")
	await get_tree().create_timer(0.3).timeout
	var cs = main.top()
	cs.system_opt = "draw"
	cs.players = 2
	cs.bots = 1
	cs.turn = 0
	cs.target = 20
	cs._refresh()
	await cs._create()
	if not await wait_until(func(): return main.current_name() == "lobby", 10):
		print("T7_FAIL no lobby")
		return
	await get_tree().create_timer(0.4).timeout
	main.top()._start()
	if not await wait_until(func(): return main.current_name() == "match", 10):
		print("T7_FAIL no match")
		return
	await get_tree().create_timer(1.5).timeout
	var t0 := Time.get_ticks_msec()
	var moves := 0
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 180000:
		if _has_overlay():
			print("T7_FAIL match ended before capture (moves=%d)" % moves)
			return
		var m = main.top()
		if m == null:
			await get_tree().create_timer(0.05).timeout
			continue
		var st: Dictionary = m.st
		var board_n: int = (st.get("board", []) as Array).size()
		if board_n >= 4 and m._my_turn() and m._has_playable() and not m.busy:
			var slots: bool = bool(m.board_flow.show_slots)
			print("T7_STATE system=%s players=%d board=%d turn_seat=%d your_seat=%d hand=%d stock=%d slots=%s my_turn=%s playable=%s" % [
				str(st.get("system", "?")), int((st.get("rules", {}) as Dictionary).get("playerCount", 0)),
				board_n, int(st.get("currentTurnSeat", -1)), int(st.get("yourSeat", -1)),
				(st.get("yourHand", []) as Array).size(), int(st.get("boneyardCount", -1)),
				str(slots), str(m._my_turn()), str(m._has_playable())])
			await get_tree().process_frame
			await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			if img:
				img.save_png("/tmp/t7-mid-match.png")
				print("T7_SAVED /tmp/t7-mid-match.png size=%s" % str(img.get_size()))
			return
		if m._my_turn() and not m.busy:
			var played := false
			for i in st.yourHand.size():
				if not m._fits(st.yourHand[i]).is_empty():
					m._tap_tile(i)
					await get_tree().create_timer(0.35).timeout
					if m.selected >= 0:
						var sides: Array = m._fits(st.yourHand[i])
						m._play(st.yourHand[i], sides[0])
					played = true
					moves += 1
					break
			if not played:
				if int(st.boneyardCount) > 0:
					m._draw()
				else:
					m._pass()
		await get_tree().create_timer(0.05).timeout
	print("T7_FAIL timeout without target state (moves=%d)" % moves)
