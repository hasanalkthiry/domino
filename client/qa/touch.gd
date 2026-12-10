extends Node
## قياس مناطق اللمس الفعلية لكل الشاشات (وحدات العرض الافتراضي 1080 ثم dp عند عرض 360 و411 و480dp).
## يُشغَّل مثل qa.gd. يطبع TOUCH سطراً لكل عنصر تفاعلي وملخصاً. الحد الأدنى 48dp وفاصل 8dp.
var main: Control
const BASE_W := 1080.0
const MIN_DP := 48.0
const GAP_DP := 8.0
var rows := []
var violations := 0
var overlaps := 0
var total := 0

func _ready() -> void:
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(540, 960)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	print("TOUCH SUMMARY controls=%d under_48dp_at_360=%d overlaps=%d" % [total, violations, overlaps])
	get_tree().quit(0)

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func clipped_out(c: Control) -> bool:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer and not (p as Control).get_global_rect().intersects(r):
			return true
		p = p.get_parent()
	return false

func vis_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r

func collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and not (c as Control).is_visible_in_tree():
			continue
		if c is BaseButton or c is LineEdit or c is TileView or c.is_in_group("touch"):
			if c is TileView and (c as Control).size.x < 60:
				pass # بلاطات الزينة الصغيرة (عدّاد يد الخصم) غير تفاعلية
			elif (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE and not clipped_out(c):
				out.append(c)
		collect(c, out)

func measure(screen: String, fast := false) -> void:
	await get_tree().create_timer(0.15 if fast else 0.7).timeout
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "":
		DirAccess.make_dir_recursive_absolute(sd)
		var img := get_viewport().get_texture().get_image()
		if img:
			img.save_png("%s/%s.png" % [sd, screen])
	var cs := []
	collect(main, cs)
	for c in cs:
		var r: Rect2 = (c as Control).get_global_rect()
		var mn := minf(r.size.x, r.size.y)
		var vw := get_viewport().get_visible_rect().size.x
		var wdp := float(get_window().size.x) if OS.get_environment("FG_WIN") != "" else 360.0
		var dp360 := mn * wdp / vw
		var dp411 := mn * 411.0 / vw
		total += 1
		var bad := dp360 < MIN_DP
		if bad:
			violations += 1
		var label := ""
		if c is Button:
			label = (c as Button).text.replace("\n", " ")
			if label == "":
				label = (c as Button).tooltip_text
		print("TOUCH|%s|%s|%s|%.0fx%.0f@%.0f,%.0f|dp360=%.1f|dp411=%.1f|%s" % [screen, c.get_class() if not c is TileView else "TileView", label, r.size.x, r.size.y, r.position.x, r.position.y, dp360, dp411, "FAIL" if bad else "ok"])
	for i in cs.size():
		for j in range(i + 1, cs.size()):
			var a: Rect2 = vis_rect(cs[i])
			var b: Rect2 = vis_rect(cs[j])
			if (cs[i] as Node).is_ancestor_of(cs[j]) or (cs[j] as Node).is_ancestor_of(cs[i]):
				continue
			var inter := a.intersection(b)
			if inter.size.x > 6 and inter.size.y > 6:
				overlaps += 1
				print("OVERLAP|%s|%s|%s|%.0fx%.0f" % [screen, cs[i].name, cs[j].name, inter.size.x, inter.size.y])

func perf(screen: String) -> void:
	# عينة أداء خشنة (xvfb/llvmpipe: للكشف عن التراجعات الكبيرة فقط، لا تمثل الهاتف)
	for i in range(120): await get_tree().process_frame
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var obj := Performance.get_monitor(Performance.OBJECT_COUNT)
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("PERF|%s|fps=%d|mem_static=%.1fMB|objects=%d|draw_calls=%d" % [screen, Engine.get_frames_per_second(), mem, obj, dc])

## W9 — حالات مُجهَّزة قسرًا (لم تصلها تشغيلات T5/W8): ضيف حقيقي ثانٍ
## (qa/w9_guest.tscn، رمز test-login بملف تجهيز كما في qa.gd الموسّعة) ليكون:
## صديق حاضر، غرفة عامة في الانضمام، محادثة DM حاضرة، مستخدم محظور حاضر،
## وردهة بمنظور المضيف مع ضيف (زر الطرد). ومباراة بوت كاملة ليكون: match
## أثناء اللعب، result بنتيجة حقيقية، وhistory فيه مباراة.
var w9_dir := "/tmp/w9touch"
var w9_seq := 0
var g_pid := 0
var bid := ""
var btag := ""
var bname := ""

func _read(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)

func _write(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(s)

func guest_cmd(cmd: String, timeout := 30.0) -> bool:
	w9_seq = int(Time.get_unix_time_from_system()) + w9_seq % 1000
	_write(w9_dir + "/cmd.txt", "%d|%s" % [w9_seq, cmd])
	return await wait_until(func(): return _read(w9_dir + "/ack.txt").strip_edges() == str(w9_seq), timeout)

func guest_state() -> Dictionary:
	var out := {}
	for part in _read(w9_dir + "/state.txt").split("|"):
		var kv := part.split("=", true, 1)
		if kv.size() == 2:
			out[kv[0]] = kv[1]
	return out

func stage_guest() -> bool:
	if OS.get_environment("FG_W9_DIR") != "":
		w9_dir = OS.get_environment("FG_W9_DIR")
	DirAccess.make_dir_recursive_absolute(w9_dir)
	for f in ["guest_meta.json", "ack.txt", "state.txt", "cmd.txt", "guest_token.txt"]:
		var p: String = w9_dir + "/" + f
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var req := HTTPRequest.new()
	add_child(req)
	var srv := OS.get_environment("FG_SERVER")
	var err := req.request(srv + "/auth/test-login", PackedStringArray(["content-type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify({"name": "t9g%d" % int(Time.get_unix_time_from_system())}))
	if err != OK:
		req.queue_free()
		return false
	var r: Array = await req.request_completed
	req.queue_free()
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	if not (j is Dictionary) or str(j.get("token", "")) == "":
		return false
	_write(w9_dir + "/guest_token.txt", str(j.token))
	g_pid = OS.create_process(OS.get_executable_path(), PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "qa/w9_guest.tscn", "--", w9_dir]))
	if g_pid <= 0:
		return false
	var meta_ok := await wait_until(func(): return FileAccess.file_exists(w9_dir + "/guest_meta.json"), 60)
	if not meta_ok:
		return false
	var gm = JSON.parse_string(_read(w9_dir + "/guest_meta.json"))
	bid = str(gm.get("id", ""))
	btag = str(gm.get("tag", ""))
	bname = str(gm.get("name", ""))
	await Net.req("friend:add", {"playerTag": btag})
	await guest_cmd("accept_req:" + str(Net.user.id))
	var fr = await Net.req("friends")
	if fr.ok:
		for f in fr.data.friends:
			if str(f.id) == bid and str(f.status) == "friend":
				return true
	return false

func _has_overlay() -> bool:
	var m = main.top()
	if m == null:
		return false
	for c in m.get_children():
		if c is WinOverlay:
			return true
	return false

func play_match_measure() -> void:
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
	await wait_until(func(): return main.current_name() == "lobby", 10)
	await get_tree().create_timer(0.4).timeout
	main.top()._start()
	await wait_until(func(): return main.current_name() == "match", 10)
	await get_tree().create_timer(1.0).timeout
	await measure("match")
	await perf("match")
	var t0 := Time.get_ticks_msec()
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 180000:
		if _has_overlay():
			break
		var m = main.top()
		if m != null and m.has_method("_my_turn") and m._my_turn() and not m.busy:
			var st: Dictionary = m.st
			var played := false
			for i in st.yourHand.size():
				if not m._fits(st.yourHand[i]).is_empty():
					var sides = m._fits(st.yourHand[i])
					m._play(st.yourHand[i], sides[0])
					played = true
					break
			if not played:
				if int(st.boneyardCount) > 0:
					m._draw()
				else:
					m._pass()
		await get_tree().create_timer(0.05).timeout
	await wait_until(func(): return _has_overlay(), 15)
	await get_tree().create_timer(0.8).timeout
	var ov = null
	var mm = main.top()
	if mm != null:
		for c in mm.get_children():
			if c is WinOverlay:
				ov = c
	if ov != null:
		ov.result_pressed.emit()
	await wait_until(func(): return main.current_name() == "result", 10)
	await measure("result")
	await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
	main.reset_to("home")
	await get_tree().create_timer(0.5).timeout

func run() -> void:
	# splash: تُقاس عند الإقلاع قبل الانتقال إلى home
	var got_splash := await wait_until(func(): return main.current_name() == "splash", 15)
	if got_splash:
		await measure("splash", true)
	else:
		print("TOUCH-MISS|splash|not captured at boot")
	await wait_until(func(): return main.current_name() == "home", 30)
	await measure("home")
	for s in ["leaderboard", "profile", "stats", "settings", "create", "login"]:
		main.go(s)
		await measure(s)
		main.back()
	var staged := await stage_guest()
	print("TOUCH STAGE guest=%s" % str(staged))
	# join: غرفة عامة حاضرة (الضيف أنشأها وينتظر في ردهتها)
	if staged:
		await guest_cmd("create_public")
		await wait_until(func(): return guest_state().get("screen", "") == "lobby", 20)
	main.go("join")
	await measure("join")
	main.back()
	if staged:
		await guest_cmd("leave_room")
	# friends: صديق حاضر في القائمة
	main.go("friends")
	await measure("friends")
	main.back()
	# dm: محادثة حاضرة (رسالة مني + رسالة واردة حية من الضيف)
	if staged:
		main.go("dm", {"userId": bid, "name": bname})
		await get_tree().create_timer(1.0).timeout
		var dscr = main.top()
		if dscr != null and "input" in dscr:
			dscr.input.text = "رسالة لمس W9 من المضيف"
			for b in find_btns(dscr):
				if (b as Button).text == "إرسال":
					(b as Button).pressed.emit()
					break
			await get_tree().create_timer(1.0).timeout
		await guest_cmd("send_dm:%s|%s|%s" % [str(Net.user.id), str(Net.user.get("displayName", "")), "رسالة لمس W9 من الضيف"])
		await get_tree().create_timer(1.0).timeout
		await measure("dm")
		main.back()
		await get_tree().create_timer(0.5).timeout
	# report: هدف حقيقي (الضيف)
	if staged:
		main.go("report", {"userId": bid, "name": bname})
		await measure("report")
		main.back()
	# blocked: مستخدم محظور حاضر (صف بفك الحظر)، ثم فكّ لتنظيف التجهيز
	if staged:
		await Net.req("block", {"userId": bid})
		main.go("blocked")
		await measure("blocked")
		main.back()
		await Net.req("unblock", {"userId": bid})
	# match + result + history: مباراة بوت كاملة
	await play_match_measure()
	main.go("history")
	await measure("history")
	main.back()
	# lobby: منظور المضيف مع ضيف حاضر (زر الطرد قابل للوصول)
	if staged:
		main.reset_to("home")
		await get_tree().create_timer(0.4).timeout
		var r = await Net.req("room:create", {"opts": {"name": "t", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 0}})
		if r.ok:
			Net.lobby = r.data.lobby
			main.go("lobby")
			await get_tree().create_timer(0.5).timeout
			await guest_cmd("join:" + str(Net.lobby.get("code", "")))
			await wait_until(func(): return (Net.lobby.get("players", []) as Array).size() >= 2, 20)
			await get_tree().create_timer(0.8).timeout
			await measure("lobby")
			await guest_cmd("leave_room")
			await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		await guest_cmd("quit", 10)
		await get_tree().create_timer(0.8).timeout
		if g_pid > 0:
			OS.kill(g_pid)

func find_btns(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(find_btns(c))
	return out
