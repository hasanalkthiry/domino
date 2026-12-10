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

## نافذة نهاية المباراة فوق الطاولة (W6): تظهر كطفل لشاشة المباراة عند match:ended.
func _has_overlay() -> bool:
	return _find_overlay() != null

func _find_overlay():
	var m = cur()
	if m == null:
		return null
	for c in m.get_children():
		if c is WinOverlay:
			return c
	return null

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
	for combo in [["draw", 2], ["block", 2], ["draw", 4], ["block", 4]]:
		await play_combo(combo[0], combo[1])
	await nav_test()
	await reconnect_test()
	main.go("history")
	await get_tree().create_timer(0.8).timeout
	await shot("14_history")
	await dm_report_test()

## W9 — توسيع QA: مسارا DM وReport بصديق مُجهَّز حقيقي.
## التجهيز: عملية Godot ثانية حقيقية (qa/w9_guest.tscn) بحساب test-login
## مستقل يُسكّ من هنا عبر HTTP ويُمرَّر رمزُه بملف داخل مجلد التجهيز (لا يُطبع
## الرمز في أي سجل). الاستلام حيّ عبر حدث chat:dm الحقيقي من الخادم — الضيف
## يرسل من عمليته عبر المسار الحقيقي نفسه (لا حقن حدث محلي). البلاغ: تنقّل +
## تحقق سبب فارغ فقط — لا إرسال بلاغ حقيقي داخل مشهد QA (M3/الخطة §7-W9)؛
## الإرسال الحقيقي ضد خادم التطوير مُثبت في سجل A5 لوحدة W6.
var w9_dir := "/tmp/w9qa"
var w9_seq := 0

func _w9_read(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)

func _w9_write(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(s)

func _w9_guest_cmd(cmd: String, timeout := 30.0) -> bool:
	w9_seq = int(Time.get_unix_time_from_system()) + w9_seq % 1000
	_w9_write(w9_dir + "/cmd.txt", "%d|%s" % [w9_seq, cmd])
	return await wait_until(func(): return _w9_read(w9_dir + "/ack.txt").strip_edges() == str(w9_seq), timeout)

func _w9_mint_guest() -> Dictionary:
	var req := HTTPRequest.new()
	add_child(req)
	var srv := OS.get_environment("FG_SERVER")
	var nm := "qa9g%d" % int(Time.get_unix_time_from_system())
	var err := req.request(srv + "/auth/test-login", PackedStringArray(["content-type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify({"name": nm}))
	if err != OK:
		req.queue_free()
		return {}
	var r: Array = await req.request_completed
	req.queue_free()
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	return j if j is Dictionary else {}

func _dm_bubbles(scr) -> Array:
	var out: Array = []
	if scr == null or not ("msgs" in scr) or scr.msgs == null:
		return out
	for row in scr.msgs.get_children():
		for c in (row as Node).get_children():
			if c is PanelContainer:
				out.append(c)
	return out

func _dm_texts(scr) -> Array:
	var out: Array = []
	for p in _dm_bubbles(scr):
		var ls: Array = []
		_collect_labels(p, ls)
		out.append_array(ls)
	return out

func _collect_labels(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Label:
			out.append((c as Label).text)
		_collect_labels(c, out)

func _press_btn(n: Node, text: String) -> bool:
	for b in find_btns(n):
		if (b as Button).text == text:
			(b as Button).pressed.emit()
			return true
	return false

func _toast_has(part: String) -> bool:
	var ls: Array = []
	if main.get("toast_box") != null:
		_collect_labels(main.toast_box, ls)
	for t in ls:
		if str(t).contains(part):
			return true
	return false

func _find_checkboxes(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is CheckBox:
			out.append(c)
		out.append_array(_find_checkboxes(c))
	return out

func dm_report_test() -> void:
	main.reset_to("home")
	await get_tree().create_timer(0.5).timeout
	if OS.get_environment("FG_W9_DIR") != "":
		w9_dir = OS.get_environment("FG_W9_DIR")
	DirAccess.make_dir_recursive_absolute(w9_dir)
	for f in ["guest_meta.json", "ack.txt", "state.txt", "cmd.txt", "guest_token.txt"]:
		var p: String = w9_dir + "/" + f
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var gj := await _w9_mint_guest()
	var gtok := str(gj.get("token", ""))
	ok(gtok != "" and gj.get("user") is Dictionary, "w9 dm/report: guest test-login minted (token via staging file, never logged)")
	if gtok == "":
		return
	_w9_write(w9_dir + "/guest_token.txt", gtok)
	var pid := OS.create_process(OS.get_executable_path(), PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "qa/w9_guest.tscn", "--", w9_dir]))
	ok(pid > 0, "w9 dm/report: guest process launched (pid>0)")
	var meta_ok := await wait_until(func(): return FileAccess.file_exists(w9_dir + "/guest_meta.json"), 60)
	ok(meta_ok, "w9 dm/report: guest online in second real process")
	if not meta_ok:
		if pid > 0:
			OS.kill(pid)
		return
	var gm = JSON.parse_string(_w9_read(w9_dir + "/guest_meta.json"))
	var bid := str(gm.get("id", ""))
	var btag := str(gm.get("tag", ""))
	var bname := str(gm.get("name", ""))
	await Net.req("friend:add", {"playerTag": btag})
	await _w9_guest_cmd("accept_req:" + str(Net.user.id))
	var fr = await Net.req("friends")
	var is_friend := false
	if fr.ok:
		for f in fr.data.friends:
			if str(f.id) == bid and str(f.status) == "friend":
				is_friend = true
	ok(is_friend, "w9 dm/report: friendship staged with guest (add + guest accept)")
	# --- DM ---
	main.go("dm", {"userId": bid, "name": bname})
	await get_tree().create_timer(1.0).timeout
	ok(main.current_name() == "dm", "w9 dm: opens for staged friend")
	var scr = cur()
	ok(scr.title_label.text == bname, "w9 dm: title is the friend name")
	scr.input.text = "رسالة QA W9 من المضيف"
	_press_btn(scr, "إرسال")
	var sent := await wait_until(func(): return _dm_texts(scr).size() >= 1, 15)
	ok(sent and _dm_texts(scr).has("رسالة QA W9 من المضيف"), "w9 dm: send -> my bubble appears")
	var panels := _dm_bubbles(scr)
	ok(panels.size() >= 1 and (panels[0] as Control).size_flags_horizontal == Control.SIZE_SHRINK_BEGIN, "w9 dm: my bubble on the mine side")
	var fx0 := int(Fx.play_counts.get("msg", 0))
	await _w9_guest_cmd("send_dm:%s|%s|%s" % [str(Net.user.id), str(Net.user.get("displayName", "")), "رسالة QA W9 من الضيف"])
	var got := await wait_until(func(): return _dm_texts(scr).size() >= 2, 25)
	ok(got and _dm_texts(scr).has("رسالة QA W9 من الضيف"), "w9 dm: live receive through the real chat:dm server event")
	panels = _dm_bubbles(scr)
	ok(panels.size() >= 2 and (panels[1] as Control).size_flags_horizontal == Control.SIZE_SHRINK_END, "w9 dm: received bubble on the other side")
	ok(int(Fx.play_counts.get("msg", 0)) == fx0 + 1, "w9 dm: msg sound fired exactly once on receive")
	main.back()
	await get_tree().create_timer(0.6).timeout
	main.go("dm", {"userId": bid, "name": bname})
	var hist := await wait_until(func(): return _dm_texts(cur()).size() >= 2, 20)
	var tx := _dm_texts(cur())
	ok(hist and tx.size() == 2 and tx[0] == "رسالة QA W9 من المضيف" and tx[1] == "رسالة QA W9 من الضيف", "w9 dm: history reloads both messages in order (chat:dm-history)")
	main.back()
	await get_tree().create_timer(0.6).timeout
	# --- Report (تنقّل + تحقق فقط؛ لا إرسال حقيقي داخل QA) ---
	main.go("report", {"userId": bid, "name": bname})
	await get_tree().create_timer(1.0).timeout
	ok(main.current_name() == "report", "w9 report: opens for staged user")
	var rs = cur()
	ok(_find_checkboxes(rs).size() == 5, "w9 report: 5 reason options present")
	_press_btn(rs, "إرسال البلاغ")
	var toast_seen := await wait_until(func(): return _toast_has("اختر سبباً"), 6)
	ok(toast_seen and main.current_name() == "report", "w9 report: empty-reason submit -> validation error and stays (validation only, no submission)")
	main.back()
	await _w9_guest_cmd("quit", 10)
	await get_tree().create_timer(1.0).timeout
	if pid > 0:
		OS.kill(pid)

func nav_test() -> void:
	main.go("login")
	await get_tree().create_timer(0.5).timeout
	await shot("02_login")
	main.reset_to("home")
	await get_tree().create_timer(0.5).timeout
	await shot("40_home_nav")
	for k in ["friends", "leaderboard", "profile", "settings", "home"]:
		var nav: Node = null
		for b in find_btns(cur()):
			if b.text == {"home": "الرئيسية", "friends": "الأصدقاء", "leaderboard": "المتصدرون", "profile": "حسابي", "settings": "الإعدادات"}[k] or b.tooltip_text == {"home": "الرئيسية", "friends": "الأصدقاء", "leaderboard": "المتصدرون", "profile": "حسابي", "settings": "الإعدادات"}[k]:
				nav = b
		ok(nav != null, "nav button " + k + " exists")
		if nav != null:
			nav.pressed.emit()
			await get_tree().create_timer(0.6).timeout
			ok(main.current_name() == k, "nav -> " + k)
			await shot("41_nav_" + k)

func find_btns(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(find_btns(c))
	return out

func reconnect_test() -> void:
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	var r = await Net.req("room:create", {"opts": {"name": "rc", "system": "block", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 1}})
	ok(r.ok, "reconnect test: create room")
	Net.lobby = r.data.lobby
	main.go("lobby")
	await get_tree().create_timer(0.3).timeout
	cur()._start()
	ok(await wait_until(func(): return main.current_name() == "match", 10), "reconnect test: match started")
	await get_tree().create_timer(0.5).timeout
	var hand_before: Array = (Net.match_state.yourHand as Array).duplicate(true)
	var board_before: int = (Net.match_state.board as Array).size()
	var seat_before: int = int(Net.match_state.currentTurnSeat)
	Net._ws.close()
	ok(await wait_until(func(): return not Net.online, 5), "reconnect test: offline detected")
	await get_tree().create_timer(0.3).timeout
	ok(main.conn_banner.visible, "reconnect test: banner shown while offline")
	await shot("30_offline_banner")
	ok(await wait_until(func(): return Net.online, 20), "reconnect test: back online")
	await get_tree().create_timer(1.0).timeout
	ok(not main.conn_banner.visible, "reconnect test: banner hidden")
	ok(main.current_name() == "match", "reconnect test: still on match screen")
	var st2: Dictionary = Net.match_state
	var hb: Array = hand_before.map(func(t): return str(t))
	var ha: Array = (st2.yourHand as Array).map(func(t): return str(t))
	var board_txt := str(st2.board)
	var gained := ha.filter(func(t): return not hb.has(t))
	var lost_unplayed := hb.filter(func(t): return not ha.has(t) and board_txt.find(t) < 0)
	ok(not st2.is_empty() and gained.is_empty() and lost_unplayed.is_empty() and ha.size() <= hb.size(), "reconnect test: hand restored (no tile gained, none lost unless played onto the board) before=%d after=%d" % [hb.size(), ha.size()])
	ok((st2.board as Array).size() >= board_before, "reconnect test: board restored")
	ok(int(st2.currentTurnSeat) >= 0 and seat_before >= 0, "reconnect test: turn state present")
	await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})

func play_combo(system: String, pc: int) -> void:
	var tag := "%s_%d" % [system, pc]
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	main.go("create")
	await get_tree().create_timer(0.3).timeout
	var cs = cur()
	cs.system_opt = system
	cs.players = pc
	cs.bots = pc - 1
	cs.turn = 0
	cs.target = 20
	cs._refresh()
	await shot("20_create_" + tag)
	await cs._create()
	ok(await wait_until(func(): return main.current_name() == "lobby", 10), "create %s room -> lobby" % tag)
	await get_tree().create_timer(0.4).timeout
	await shot("21_lobby_" + tag)
	ok(Net.lobby.players.size() == pc, "lobby has me + bots (%s)" % tag)
	cur()._start()
	ok(await wait_until(func(): return main.current_name() == "match", 10), "start -> match screen (%s)" % tag)
	await get_tree().create_timer(0.8).timeout
	await shot("22_match_start_" + tag)
	ok(str(Net.match_state.system) == system and int(Net.match_state.rules.playerCount) == pc, "server rules system/players (%s)" % tag)
	var ms: Dictionary = Net.match_state
	var others := 0
	for pl in ms.players:
		others += int(pl.tileCount)
	var total := int(ms.boneyardCount) + (ms.board as Array).size() + others
	var expect_total := 14 if (system == "block" and pc == 2) else 28  # Block لاعبان: 14 حجراً خارج اللعب بالقاعدة (D-0x)
	ok(total == expect_total, "tile invariant: stock+board+hands (%s) = %d, expected %d" % [tag, total, expect_total])
	ok(int(ms.boneyardCount) <= (14 if (system == "draw" and pc == 2) else 0), "stock never exceeds initial (%s) stock=%d" % [tag, int(ms.boneyardCount)])
	var moves := 0
	var t0 := Time.get_ticks_msec()
	var snapped := false
	# W8: مع نافذة النهاية تبقى الشاشة «match» بعد انتهاء المباراة، فالخروج من الحلقة
	# يكون عند ظهور النافذة لا عند تغيير الشاشة. المهلة 180s لأن مباريات 4 لاعبين
	# تحتاج ~120s+ تحت llvmpipe (نفس بطء W0: draw_4 وصل 16 حركة في 100s).
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 180000:
		if _has_overlay():
			break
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
				if int(st.boneyardCount) > 0:
					m._draw()
				else:
					m._pass()
			if moves == 14:
				await shot("25_match_late_" + tag)
			if moves == 4 and not snapped:
				snapped = true
				await shot("23_match_mid_" + tag)
		await get_tree().create_timer(0.05).timeout
	# نافذة النهاية فوق الطاولة (W6): المباراة تنتهي بنافذة، وشاشة النتيجة تأتي بزرها
	ok(await wait_until(func(): return _has_overlay(), 15), "match ended -> end overlay on match screen (%s, moves=%d)" % [tag, moves])
	await get_tree().create_timer(0.8).timeout
	await shot("24_overlay_" + tag)
	var ov = _find_overlay()
	ok(ov != null, "end overlay shown (%s)" % tag)
	if ov != null:
		ov.result_pressed.emit()
	ok(await wait_until(func(): return main.current_name() == "result", 10), "overlay result button -> result screen (%s)" % tag)
	await get_tree().create_timer(0.5).timeout
	await shot("24_result_" + tag)
	# فحوص النتيجة تقرأ Net.last_result — لا معنى لها إن لم نصل لشاشة النتيجة
	# (بدون هذا الحارس تقرأ نتيجة المجموعة السابقة وتفشل بتضليل).
	if main.current_name() != "result":
		ok(false, "result checks skipped - not on result screen (%s)" % tag)
	else:
		_check_result(pc, tag)
	await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})

func _check_result(pc: int, tag: String) -> void:
	ok(Net.last_result.has("players") and Net.last_result.players.size() == pc, "result has %d players (%s)" % [pc, tag])
	var wins := 0
	var losses := 0
	for p in Net.last_result.players:
		if str(p.result) == "WIN": wins += 1
		elif str(p.result) == "LOSS": losses += 1
	ok(wins == pc / 2 and losses == pc / 2, "result: %d WIN + %d LOSS (%s) got %d/%d" % [pc / 2, pc / 2, tag, wins, losses])
	ok(str(Net.last_result.get("winReason", "")) != "", "result has winReason (%s): %s" % [tag, str(Net.last_result.get("winReason", ""))])
	var me_res := ""
	for p in Net.last_result.players:
		if str(p.id) == str(Net.user.id): me_res = str(p.result)
	ok(me_res in ["WIN", "LOSS"], "my outcome shown as win/loss (%s): %s" % [tag, me_res])
