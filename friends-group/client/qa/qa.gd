extends Node
## اختبار آلي للعميل الحقيقي ضد خادم حقيقي (محلي): يقود الشاشات الفعلية ويتحقق من النتائج.
## يُشغَّل: FG_SERVER=http://127.0.0.1:8787 FG_TOKEN=... godot --path client qa/qa.tscn
var main: Control
var fails := 0
var checks := 0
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
		img.save_png("/tmp/shots/%s.png" % name)

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	get_window().size = Vector2i(540, 960)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	print("QA SUMMARY checks=%d fails=%d" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func cur() -> Screen:
	return main.top()

func run() -> void:
	await shot("00_splash")
	ok(await wait_until(func(): return main.current_name() == "home", 30), "splash -> home with saved token (real WS auth)")
	await get_tree().create_timer(0.5).timeout
	await shot("01_home")
	ok(Net.online and str(Net.user.get("displayName", "")) != "", "online as " + str(Net.user.get("displayName", "")))
	for s in ["profile", "stats", "history", "settings", "blocked", "friends", "join", "create"]:
		main.go(s)
		await get_tree().create_timer(0.6).timeout
		ok(main.current_name() == s, "screen " + s + " opens")
		await shot("s_" + s)
		main.back()
	# 1 ضد 3 مع ٣ بوتات من الخادم
	main.go("create")
	await get_tree().create_timer(0.3).timeout
	var cs = cur()
	cs.players = 4
	cs.layout = "1v3"
	cs.teams = false
	cs.bots = 3
	cs.turn = 0
	cs.target = 20
	cs._refresh()
	await cs._create()
	ok(await wait_until(func(): return main.current_name() == "lobby", 10), "create 1v3 room -> lobby")
	await get_tree().create_timer(0.4).timeout
	await shot("10_lobby")
	ok(Net.lobby.players.size() == 4, "lobby has me + 3 bots")
	cur()._start()
	ok(await wait_until(func(): return main.current_name() == "match", 10), "start -> match screen")
	await get_tree().create_timer(0.8).timeout
	await shot("11_match_start")
	ok(str(Net.match_state.rules.layout) == "1v3", "server rules layout=1v3")
	var moves := 0
	var t0 := Time.get_ticks_msec()
	var snapped := false
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 150000:
		var m = cur()
		if m != null and m.has_method("_my_turn") and m._my_turn() and not m.busy:
			var st: Dictionary = m.st
			var played := false
			for i in st.yourHand.size():
				if not m._fits(st.yourHand[i]).is_empty():
					var sides = m._fits(st.yourHand[i])
					m._play(st.yourHand[i], sides[0])
					played = true
					moves += 1
					break
			if not played:
				if st.rules.drawAllowed and int(st.boneyardCount) > 0:
					m._draw()
				else:
					m._pass()
			if moves == 4 and not snapped:
				snapped = true
				await shot("12_match_mid")
		await get_tree().create_timer(0.05).timeout
	ok(main.current_name() == "result", "match ended -> result screen (moves=%d)" % moves)
	await get_tree().create_timer(0.5).timeout
	await shot("13_result")
	ok(Net.last_result.has("players") and Net.last_result.players.size() == 4, "result has 4 players")
	await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
	main.reset_to("home")
	await get_tree().create_timer(0.5).timeout
	await Net.refresh_me()
	ok(int(Net.stats.get("matchesPlayed", 0)) >= 1, "stats updated by server: matches=%d" % int(Net.stats.get("matchesPlayed", 0)))
	main.go("history")
	await get_tree().create_timer(0.8).timeout
	await shot("14_history")
