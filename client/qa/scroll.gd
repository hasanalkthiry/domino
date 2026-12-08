extends Node
## اختبار تمرير يد الأحجار (قرار حسن 11:29): صف واحد دائماً، سهلا الإشارة، كشف الحجر المسحوب تلقائياً،
## الاختيار بعد التمرير، والتقاط 7/8/9/10 أحجار من مباريات حقيقية ضد بوت.
## FG_WIN=WxH FG_SHOTS=dir godot --path client qa/scroll.tscn
var main: Control
var fails := 0
var checks := 0
var shots := "/tmp/shots_scroll"
var captured := {}
var prev_hand := -1

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("PASS ", what)
	else:
		fails += 1
		print("FAIL ", what)

func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png("%s/%s.png" % [shots, name])

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func _ready() -> void:
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(540, 960)
	shots = OS.get_environment("FG_SHOTS") if OS.get_environment("FG_SHOTS") != "" else "/tmp/shots_scroll"
	DirAccess.make_dir_recursive_absolute(shots)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	print("SCROLL SUMMARY checks=%d fails=%d captured=%s" % [checks, fails, str(captured.keys())])
	get_tree().quit(1 if fails > 0 else 0)

func cur() -> Screen:
	return main.top()

func run() -> void:
	ok(await wait_until(func(): return main.current_name() == "home", 30), "boot -> home")
	for attempt in range(2):
		var r = await Net.req("room:create", {"opts": {"name": "sc", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 1}})
		Net.lobby = r.data.lobby
		main.go("lobby")
		await get_tree().create_timer(0.4).timeout
		cur()._start()
		ok(await wait_until(func(): return main.current_name() == "match", 10), "match started (attempt %d)" % attempt)
		await get_tree().create_timer(0.8).timeout
		await play_match()
		if captured.has(8) and captured.has(9) and captured.has(10):
			break
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		await get_tree().create_timer(0.5).timeout
		main.reset_to("home")
		await get_tree().create_timer(0.4).timeout
	ok(captured.has(7), "captured 7 tiles live")
	ok(captured.has(8), "captured 8 tiles live")
	if not captured.has(9):
		print("NOTE 9 tiles not reached in live matches (covered by layout harness)")
	if not captured.has(10):
		print("NOTE 10 tiles not reached in live matches (covered by layout harness)")

func play_match() -> void:
	var t0 := Time.get_ticks_msec()
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 40000:
		var m = cur()
		if m != null and m.has_method("_my_turn") and m.st != null and not (m.st as Dictionary).is_empty():
			var st: Dictionary = m.st
			var n: int = (st.yourHand as Array).size()
			if n != prev_hand:
				if prev_hand >= 0 and n > prev_hand:
					await check_autoscroll(m)
				prev_hand = n
				if n in [7, 8, 9, 10] and not captured.has(n):
					captured[n] = true
					await shot("hand_%d" % n)
					await check_layout(m, n)
			if m._my_turn() and not m.busy:
				var played := false
				var best_i := -1
				var best_sum := 99
				for i in st.yourHand.size():
					if not m._fits(st.yourHand[i]).is_empty():
						var sm := int(st.yourHand[i][0]) + int(st.yourHand[i][1])
						if sm < best_sum:
							best_sum = sm; best_i = i
				if best_i >= 0:
					m._play(st.yourHand[best_i], m._fits(st.yourHand[best_i])[0])
					played = true
				if not played:
					if int(st.boneyardCount) > 0:
						m._draw()
					else:
						m._pass()
		await get_tree().create_timer(0.05).timeout
		if captured.has(8) and captured.has(9) and captured.has(10):
			return

func check_layout(m, n: int) -> void:
	var hf = m.hand_flow
	var hs = m.hand_scroll
	await get_tree().process_frame
	await get_tree().process_frame
	var ys := {}
	var full_h := true
	for c in hf.get_children():
		ys[int(c.global_position.y)] = true
		if abs(c.size.y - 272.0) > 1.0:
			full_h = false
	ok(ys.size() == 1, "hand %d: single row (one y)" % n)
	ok(full_h, "hand %d: tiles full height 272 (no vertical cut)" % n)
	ok(hf.get_child_count() == n, "hand %d: row holds all tiles" % n)
	var sb = hs.get_h_scroll_bar()
	var overflow: bool = sb.max_value > sb.page + 1.0
	ok(overflow == (n > 7), "hand %d: scrollable iff overflow (overflow=%s)" % [n, str(overflow)])
	if overflow:
		hs.scroll_horizontal = 0
		await get_tree().process_frame
		await get_tree().process_frame
		ok(m.arrow_r.visible and not m.arrow_l.visible, "hand %d: right arrow only at start" % n)
		hs.scroll_horizontal = int(sb.max_value - sb.page)
		await get_tree().process_frame
		await get_tree().process_frame
		ok(m.arrow_l.visible and not m.arrow_r.visible, "hand %d: left arrow only at end" % n)
		# الاختيار بعد التمرير: نفس مسار إشارة اللمس الحقيقية (tapped) أثناء دوري
		if await wait_until(func(): return is_instance_valid(m) and m._my_turn(), 15):
			var ti := -1
			var sides: Array = []
			for i in (m.st.yourHand as Array).size():
				var f: Array = m._fits(m.st.yourHand[i])
				if f.size() == 2:
					ti = i; sides = f; break
				if f.size() == 1 and ti == -1:
					ti = i; sides = f
			var before := str(m.st.board) + str((m.st.yourHand as Array).size())
			(m.hand_flow.get_child(ti) as TileView).tapped.emit()
			await get_tree().create_timer(0.5).timeout
			if sides.size() == 2:
				ok(m.selected == ti, "hand %d: tap selects tile after scrolling" % n)
				m.selected = -1
				m._render()
			else:
				ok(str(m.st.board) + str((m.st.yourHand as Array).size()) != before or m.busy, "hand %d: tap plays tile after scrolling" % n)
		else:
			ok(false, "hand %d: reached my turn for tap test" % n)
		hs.scroll_horizontal = 0
	else:
		ok(not m.arrow_l.visible and not m.arrow_r.visible, "hand %d: no arrows without overflow" % n)

func check_autoscroll(m) -> void:
	# بعد السحب: الحجر الأخير (الملحق) يجب أن يظهر كاملاً داخل منطقة العرض
	for i in range(4):
		await get_tree().process_frame
	var hs = m.hand_scroll
	var n: int = m.hand_flow.get_child_count()
	if n == 0:
		return
	var last = m.hand_flow.get_child(n - 1)
	var lx: float = last.global_position.x
	var rx: float = lx + last.size.x
	var vx0: float = hs.global_position.x
	var vx1: float = vx0 + hs.size.x
	ok(lx >= vx0 - 2.0 and rx <= vx1 + 2.0, "auto-scroll reveals newly drawn tile fully")
