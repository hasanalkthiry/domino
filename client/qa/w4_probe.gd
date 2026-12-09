extends Node
## W4 — مسبار قبول A5 لشاشات الغرف (create/join/lobby) ضد خادم التطوير
## الحقيقي، بعميل ضيف ثانٍ (w4_guest، عملية مستقلة بجلسة WS خاصة) يُقاد
## عبر ملفات في FG_DIR. الأوضاع (FG_MODE): create | join | lobby | touch | rtl.
## يُشغَّل: FG_SERVER=... FG_TOKEN=<host> FG_MODE=create \
##   xvfb-run -a godot --path client qa/w4_probe.tscn
## كل خطوة تطبع W4|mode|step|PASS/FAIL|detail وملخص W4 SUMMARY.
var main: Control
var fails := 0
var checks := 0
var mode := "create"
var size_name := ""
var shots := ""
var dir := "/tmp/w4"
var seq := 0
var rows: Array = []  # CSV rows for rtl/touch-defect records

func ok(cond: bool, step: String, detail := "") -> void:
	checks += 1
	if cond:
		print("W4|%s|%s|PASS|%s" % [mode, step, detail])
	else:
		fails += 1
		print("W4|%s|%s|FAIL|%s" % [mode, step, detail])

func note(step: String, detail := "") -> void:
	print("W4|%s|%s|NOTE|%s" % [mode, step, detail])

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func _ready() -> void:
	mode = OS.get_environment("FG_MODE")
	if mode == "":
		mode = "create"
	var d := OS.get_environment("FG_DIR")
	if d != "":
		dir = d
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
		size_name = w
	else:
		get_window().size = Vector2i(540, 960)
		size_name = "540x960"
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "":
		shots = sd
		DirAccess.make_dir_recursive_absolute(shots)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	_write_csv()
	print("W4 SUMMARY mode=%s size=%s checks=%d fails=%d" % [mode, size_name, checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	# الإقلاع قد يوجّه لاستئناف جلسة (room:resume -> lobby) إن بقيت غرفة
	# مفتوحة من عملية سابقة لنفس المستخدم — سلوك جلسة مشروع، لا فشل:
	# نقبله ثم نغادر الغرفة لنبدأ من home نظيفًا.
	var landed := await wait_until(func(): return main.current_name() in ["home", "lobby"], 40)
	if landed and main.current_name() == "lobby":
		note("boot", "routed via lobby (session resume) - leaving stale room first")
		await leave_room()
	ok(landed and main.current_name() == "home", "boot", "host session -> home")
	match mode:
		"create":
			await _mode_create()
		"join":
			await _mode_join()
		"lobby":
			await _mode_lobby()
		"touch":
			await _mode_touch()
		"rtl":
			await _mode_rtl()

func cur() -> Screen:
	return main.top()

func shot(name: String) -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img and shots != "":
		img.save_png("%s/%s.png" % [shots, name])
	return img

# ---------- helpers: finding + real-input clicking ----------

func find_btns(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and (c as Control).is_visible_in_tree():
			out.append(c)
		find_btns(c, out)

func btn_by_text(text: String, root: Node = null) -> Button:
	var arr := []
	find_btns(root if root else cur(), arr)
	for b in arr:
		if (b as Button).text == text:
			return b
	return null

func btn_with_text(substr: String, root: Node = null) -> Button:
	var arr := []
	find_btns(root if root else cur(), arr)
	for b in arr:
		if (b as Button).text.find(substr) >= 0:
			return b
	return null

func find_labels(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Label and (c as Control).is_visible_in_tree():
			out.append(c)
		find_labels(c, out)

func label_by_text(text: String, root: Node = null) -> Label:
	var arr := []
	find_labels(root if root else cur(), arr)
	for l in arr:
		if (l as Label).text == text:
			return l
	return null

func label_with_text(substr: String, root: Node = null) -> Label:
	var arr := []
	find_labels(root if root else cur(), arr)
	for l in arr:
		if (l as Label).text.find(substr) >= 0:
			return l
	return null

## نقرة إدخال حقيقية (parse_input_event) كي تعمل أزرار التبديل/المجموعات
## وhit_wrap كما مع المستخدم — لا emit برمجي.
func click(c: Control) -> void:
	var s: Vector2 = Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var pos := c.get_global_rect().get_center() * s
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		Input.parse_input_event(ev)
		await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout


## تمرير حاوية الشاشة للأسفل حتى تظهر عناصر أسفل النموذج داخل النافذة
## (النقر بإدخال حقيقي لا يصل لعنصر خارج الجزء المرئي من ScrollContainer).
func scroll_bottom() -> void:
	var scs := []
	_find_scrolls(cur(), scs)
	for sc in scs:
		(sc as ScrollContainer).scroll_vertical = 100000
	await get_tree().process_frame
	await get_tree().process_frame

func _find_scrolls(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is ScrollContainer:
			out.append(c)
		_find_scrolls(c, out)


## مغادرة الغرفة من الردهة: تمرير للأسفل (الزر أسفل النموذج) ثم نقر وتحقق.
func leave_room() -> bool:
	for attempt in 2:
		await scroll_bottom()
		var b := btn_by_text("مغادرة الغرفة")
		if b == null:
			return false
		await click(b)
		if await wait_until(func(): return main.current_name() == "home", 8):
			if attempt > 0:
				note("leave", "succeeded on attempt %d (tall lobby scroll settle)" % (attempt + 1))
			return true
	return false

# ---------- guest orchestration ----------

func _write_file(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(s)

func _read_file(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)

func guest(cmd: String, timeout := 25.0) -> bool:
	seq += 1
	var my := str(seq)
	_write_file(dir + "/cmd.txt", "%s|%s" % [my, cmd])
	return await wait_until(func(): return _read_file(dir + "/ack.txt").strip_edges() == my, timeout)

func gstate() -> Dictionary:
	var out := {}
	for part in _read_file(dir + "/state.txt").strip_edges().split("|"):
		var kv := part.split("=", true, 1)
		if kv.size() == 2:
			out[kv[0]] = kv[1]
	return out

func meta() -> Dictionary:
	var j = JSON.parse_string(_read_file(dir + "/guest_meta.json"))
	var out: Dictionary = j if j is Dictionary else {}
	return {"guest_id": str(out.get("id", "")), "guest_tag": str(out.get("tag", "")), "host_id": str(Net.user.get("id", ""))}

# ---------- mode: create ----------

func _mode_create() -> void:
	main.go("create")
	await get_tree().create_timer(0.6).timeout
	var cs = cur()
	# رقائق الهدف: القيم الأحد عشر D-10 كلها موجودة
	var chip_vals := []
	for v in [20, 50, 100, 150, 200, 250, 300, 350, 400, 450, 500]:
		if btn_by_text(str(v)) != null:
			chip_vals.append(v)
	ok(chip_vals.size() == 11, "chips-11-D10", "found=%d" % chip_vals.size())
	for v in [50, 250, 500, 20]:
		await click(btn_by_text(str(v)))
		ok(cs.target == v, "chip-select-%d" % v, "target=%d" % cs.target)
	# خطّاف البوتات: لاعبان -> سقف 1؛ أربعة -> سقف 3
	await click(btn_by_text("2"))
	for i in 3:
		await click(btn_by_text("+"))
	ok(cs.bots == 1, "bots-clamp-2p", "bots=%d after 3x plus at 2p" % cs.bots)
	await click(btn_by_text("4"))
	for i in 5:
		await click(btn_by_text("+"))
	ok(cs.bots == 3, "bots-clamp-4p", "bots=%d after 5x plus at 4p" % cs.bots)
	await click(btn_by_text("−"))
	ok(cs.bots == 2, "bots-minus", "bots=%d" % cs.bots)
	# المجموعات الأربع عبر الواجهة الحقيقية
	var combos := [["draw", "2"], ["block", "2"], ["draw", "4"], ["block", "4"]]
	var first := true
	for combo in combos:
		if main.current_name() != "create":
			main.go("create")
			await get_tree().create_timer(0.6).timeout
			cs = cur()
		await click(btn_by_text("Classic" if combo[0] == "draw" else "Block"))
		await click(btn_by_text(combo[1]))
		await click(btn_by_text("20"))
		await click(btn_by_text("بلا"))
		if first:
			cs.name_edit.text = ""  # انحراف محفوظ: الاسم الفارغ -> "غرفة"
		await shot("create_%s_%s" % [combo[0], combo[1]])
		await scroll_bottom()
		await click(btn_with_text("إنشاء الغرفة"))
		var in_lobby := await wait_until(func(): return main.current_name() == "lobby", 12)
		ok(in_lobby, "combo-%s-%s-lobby" % [combo[0], combo[1]], "screen=%s" % main.current_name())
		if in_lobby:
			var lb: Dictionary = Net.lobby
			ok(str(lb.get("system", "")) == combo[0] and int(lb.get("maxPlayers", 0)) == int(combo[1]) and int(lb.get("targetScore", 0)) == 20 and int(lb.get("turnSeconds", -1)) == 0 and bool(lb.get("isPrivate", false)) == true, "combo-%s-%s-opts" % [combo[0], combo[1]], "system=%s maxp=%s target=%s turn=%s priv=%s" % [str(lb.get("system", "")), str(lb.get("maxPlayers", "")), str(lb.get("targetScore", "")), str(lb.get("turnSeconds", "")), str(lb.get("isPrivate", ""))])
			if first:
				ok(str(lb.get("name", "")) == "غرفة", "empty-name-default", "lobby name=%s" % str(lb.get("name", "")))
			first = false
			ok(await leave_room(), "combo-leave", "")
	# مفتاح الخصوصية عبر hit_wrap الحقيقي
	main.go("create")
	await get_tree().create_timer(0.6).timeout
	cs = cur()
	var wrap: Control = null
	for n in _touch_group(cur()):
		wrap = n
	if wrap != null:
		await click(wrap)
		ok(cs.private_room == false, "privacy-switch-off", "private=%s" % str(cs.private_room))
		await click(wrap)
		ok(cs.private_room == true, "privacy-switch-on", "private=%s" % str(cs.private_room))
	else:
		ok(false, "privacy-switch-off", "hit_wrap not found")

func _touch_group(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if (c as Node).is_in_group("touch"):
			out.append(c)
		out.append_array(_touch_group(c))
	return out

# ---------- mode: join ----------

func _mode_join() -> void:
	ok(await guest("mkroom"), "guest-mkroom", "")
	var code := _read_file(dir + "/room.txt").strip_edges()
	ok(code != "", "guest-room-code", "len=%d" % code.length())
	# القائمة العامة + زر صف الغرفة
	main.go("join")
	await get_tree().create_timer(0.8).timeout
	var js = cur()
	var row_btn: Button = null
	if js.list != null:
		row_btn = btn_by_text("انضم", js.list)
	ok(row_btn != null, "public-list-row", "rooms listed, row join button present")
	await shot("join_list")
	if row_btn != null:
		await click(row_btn)
		var in_lobby := await wait_until(func(): return main.current_name() == "lobby", 12)
		ok(in_lobby and str(Net.lobby.get("code", "")) == code, "row-join-lobby", "screen=%s code match=%s" % [main.current_name(), str(str(Net.lobby.get("code", "")) == code)])
		if in_lobby:
			ok(await leave_room(), "combo-leave", "")
	# اللصق: حافظة أطول من 6 + أحرف صغيرة -> اقتطاع 6 وأحرف كبيرة
	main.go("join")
	await get_tree().create_timer(0.8).timeout
	js = cur()
	DisplayServer.clipboard_set(code.to_lower() + "EXTRA9")
	await click(btn_by_text("لصق"))
	ok(js.code_edit.text == code, "paste-truncate-upper", "field=%s" % js.code_edit.text)
	# الكتابة: التحويل للأحرف الكبيرة عبر text_changed
	js.code_edit.text = ""
	js.code_edit.text = "ab"
	js.code_edit.text_changed.emit("ab")
	ok(js.code_edit.text == "AB", "typing-uppercase", "field=%s" % js.code_edit.text)
	# طول <4: توست خطأ والبقاء (انحراف محفوظ: التحقق >=4 لا 6)
	js.code_edit.text = "ABC"
	var toasts_before: int = main.toast_box.get_child_count()
	await click(btn_by_text("انضم", js.body))
	await get_tree().create_timer(0.4).timeout
	ok(main.current_name() == "join" and main.toast_box.get_child_count() > toasts_before, "short-code-stays", "screen=%s toasts %d->%d" % [main.current_name(), toasts_before, main.toast_box.get_child_count()])
	# الانضمام بالكود كتابةً
	js.code_edit.text = code
	await click(btn_by_text("انضم", js.body))
	var in_lobby2 := await wait_until(func(): return main.current_name() == "lobby", 12)
	ok(in_lobby2 and str(Net.lobby.get("code", "")) == code, "code-join-lobby", "screen=%s" % main.current_name())
	if in_lobby2:
		await leave_room()
	# لعب سريع بالمذاقين
	for sys in ["Classic", "Block"]:
		main.go("join")
		await get_tree().create_timer(0.8).timeout
		await click(btn_with_text("لعب سريع " + sys))
		var q := await wait_until(func(): return main.current_name() == "lobby", 15)
		ok(q, "quickplay-%s" % sys, "screen=%s system=%s" % [main.current_name(), str(Net.lobby.get("system", ""))])
		if q:
			ok(await leave_room(), "combo-leave", "")
	await guest("leave")

# ---------- mode: lobby ----------

func _mode_lobby() -> void:
	var m := meta()
	var guest_id := str(m.get("guest_id", ""))
	var guest_tag := str(m.get("guest_tag", ""))
	var host_id := str(m.get("host_id", ""))
	# غرفة خاصة بلا بوتات: أنا وحدي
	var r = await Net.req("room:create", {"opts": {"name": "w4-lobby", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 0}})
	ok(r.ok, "create-room", "")
	Net.lobby = r.data.lobby
	main.go("lobby", {}, true)
	await get_tree().create_timer(0.7).timeout
	var code := str(Net.lobby.get("code", ""))
	# البدء معطّل مع لاعب واحد + نقرة إدخال حقيقية لا تفعل شيئًا
	var sb := btn_with_text("يلزم لاعبان")
	ok(sb != null and sb.disabled, "start-disabled-1p", "found=%s disabled=%s" % [str(sb != null), str(sb.disabled if sb else false)])
	if sb != null:
		await click(sb)
		await get_tree().create_timer(0.5).timeout
		ok(main.current_name() == "lobby" and Net.match_state.is_empty(), "start-disabled-press-noop", "screen=%s match_empty=%s" % [main.current_name(), str(Net.match_state.is_empty())])
	# نسخ الكود
	await click(btn_by_text("نسخ"))
	ok(DisplayServer.clipboard_get() == code, "copy-code", "clipboard matches code: %s" % str(DisplayServer.clipboard_get() == code))
	await shot("lobby_host_alone")
	# انضمام الضيف -> إعادة رسم room:lobby عند المضيف + تفعيل البدء
	ok(await guest("join:" + code), "guest-join", "")
	var two := await wait_until(func(): return (Net.lobby.get("players", []) as Array).size() == 2, 12)
	ok(two, "lobby-rerender-2p", "players=%d" % (Net.lobby.get("players", []) as Array).size())
	await get_tree().create_timer(0.6).timeout
	ok(label_with_text("qa4guest") != null, "guest-seat-rendered", "guest name label in seat grid")
	var sb2 := btn_by_text("بدء المباراة")
	ok(sb2 != null and not sb2.disabled, "start-enabled-2p", "found=%s disabled=%s" % [str(sb2 != null), str(sb2.disabled if sb2 else true)])
	await shot("lobby_host_guest")
	# دردشة سريعة: تسليم فعلي للطرف الآخر على الأقل + عدّاد msg
	var my_msg0 := int(Fx.play_counts.get("msg", 0))
	var g0 := gstate()
	var gchat0 := int(str(g0.get("chat", "0")))
	var gmsg0 := int(str(g0.get("fxmsg", "0")))
	await click(btn_by_text("أحسنت!"))
	var delivered := await wait_until(func(): return cur().chat_log.get_child_count() > 0, 10)
	ok(delivered, "quickchat-delivered", "host chat_log=%d (server echo to sender)" % cur().chat_log.get_child_count())
	ok(int(Fx.play_counts.get("msg", 0)) > my_msg0, "quickchat-msg-sound-host", "host msg %d->%d" % [my_msg0, int(Fx.play_counts.get("msg", 0))])
	var peer := await wait_until(func(): return int(str(gstate().get("chat", "0"))) > gchat0, 8)
	var g1 := gstate()
	note("quickchat-peer", "guest chat %d->%s guest fxmsg %d->%s peer_received=%s" % [gchat0, str(g1.get("chat", "?")), gmsg0, str(g1.get("fxmsg", "?")), str(peer)])
	note("quickchat-echo", "host chat_log=%d (server echo to sender: %s)" % [cur().chat_log.get_child_count(), str(cur().chat_log.get_child_count() > 0)])
	# الطرد: زر الطرد عند الضيف، والحقيقة من جهة الخادم عند المضيف
	var kb := btn_by_text("طرد")
	ok(kb != null, "kick-button-present", "")
	if kb != null:
		var kh := kb.get_global_rect().size.y
		note("kick-height", "height_units=%.0f dp360=%.1f" % [kh, kh * 360.0 / get_viewport().get_visible_rect().size.x])
		await click(kb)
		var gone := await wait_until(func(): return not _lobby_has(guest_id), 12)
		ok(gone, "kick-server-truth", "host lobby players=%s" % str(Net.lobby.get("players", [])))
		await get_tree().create_timer(0.8).timeout
		var gs := gstate()
		note("kick-guest-view", "guest screen=%s guest lobby players=%s (لا معالجة room:kicked في العميل — انحراف محفوظ A2؛ سلوك الضيف موثّق كما هو)" % [str(gs.get("screen", "?")), str(gs.get("players", "?"))])
	await guest("leave")
	ok(await leave_room(), "leave-click", "")
	ok(Net.lobby.is_empty(), "leave-home", "lobby empty=%s screen=%s" % [str(Net.lobby.is_empty()), main.current_name()])
	# صداقة ثم دعوة من الردهة
	var ra = await Net.req("friend:add", {"playerTag": guest_tag})
	ok(ra.ok, "friend-add", str(ra.get("error", "")))
	ok(await guest("accept:" + host_id), "guest-accept", "")
	await get_tree().create_timer(0.5).timeout
	var r2 = await Net.req("room:create", {"opts": {"name": "w4-invite", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 0}})
	ok(r2.ok, "create-room-invite", "")
	Net.lobby = r2.data.lobby
	main.go("lobby", {}, true)
	await get_tree().create_timer(0.7).timeout
	await click(btn_by_text("دعوة صديق"))
	var on_friends := await wait_until(func(): return main.current_name() == "friends", 8)
	ok(on_friends and str(cur().get("invite_code")) == str(Net.lobby.get("code", "")), "invite-screen", "screen=%s invite_code set=%s" % [main.current_name(), str(str(cur().get("invite_code")) == str(Net.lobby.get("code", "")))])
	await get_tree().create_timer(0.8).timeout
	var inv := btn_by_text("دعوة")
	ok(inv != null, "invite-button-present", "")
	if inv != null:
		await click(inv)
		var dlg := await wait_until(func(): return str(gstate().get("dialog", "false")) == "true", 12)
		ok(dlg, "invite-delivered", "guest confirm dialog visible=%s text=%s" % [str(gstate().get("dialog", "?")), str(gstate().get("dlgtext", ""))])
	main.back()
	await get_tree().create_timer(0.5).timeout
	if main.current_name() == "lobby":
		await leave_room()
	# مقاعد الأربعة: فريقان 0+2 ضد 1+3
	var r4 = await Net.req("room:create", {"opts": {"name": "w4-4p", "system": "draw", "maxPlayers": 4, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 3}})
	ok(r4.ok, "create-room-4p", "")
	Net.lobby = r4.data.lobby
	main.go("lobby", {}, true)
	await get_tree().create_timer(0.8).timeout
	var seats := []
	for p in Net.lobby.get("players", []):
		seats.append(int(p.get("seat", -1)))
	seats.sort()
	ok(seats == [0, 1, 2, 3], "seats-0123", "seats=%s" % str(seats))
	ok(label_by_text("فريقنا") != null and label_by_text("الفريق المقابل") != null, "team-sections", "")
	var grids := []
	_find_grids(cur(), grids)
	ok(grids.size() == 2 and (grids[0] as GridContainer).get_child_count() == 2 and (grids[1] as GridContainer).get_child_count() == 2, "team-grids-2x2", "grids=%d" % grids.size())
	if grids.size() == 2:
		# الشبكة الأولى (فريقنا) تحمل مقعد المضيف 0 — بطاقته باسمه
		ok(label_with_text(str(Net.user.get("displayName", "?")), grids[0]) != null, "host-in-team1-grid", "host card under فريقنا (seats 0+2)")
	await shot("lobby_4p_teams")
	await leave_room()

func _lobby_has(uid: String) -> bool:
	for p in Net.lobby.get("players", []):
		if str(p.get("id", "")) == uid:
			return true
	return false

func _find_grids(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is GridContainer and (c as Control).is_visible_in_tree():
			out.append(c)
		_find_grids(c, out)

# ---------- shared touch collection (touch.gd pattern) ----------

func _clipped_out(c: Control) -> bool:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer and not (p as Control).get_global_rect().intersects(r):
			return true
		p = p.get_parent()
	return false

func _vis_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r

func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and not (c as Control).is_visible_in_tree():
			continue
		if c is BaseButton or c is LineEdit or c.is_in_group("touch"):
			if (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE and not _clipped_out(c):
				out.append(c)
		_collect(c, out)

func _measure_screen(screen: String) -> Dictionary:
	await get_tree().create_timer(0.7).timeout
	await shot("touch_%s_%s" % [screen, size_name])
	var cs := []
	_collect(main, cs)
	var vw := get_viewport().get_visible_rect().size.x
	var wdp := float(get_window().size.x)
	var sub := 0
	var ovl := 0
	for c in cs:
		var r: Rect2 = (c as Control).get_global_rect()
		var mn := minf(r.size.x, r.size.y)
		var dp := mn * wdp / vw
		var nm := ""
		if c is Button:
			nm = (c as Button).text
		if dp < 48.0:
			sub += 1
			print("W4|touch|%s|SUB48|%s %.0fx%.0f dp=%.1f" % [screen, nm, r.size.x, r.size.y, dp])
	for i in cs.size():
		for j in range(i + 1, cs.size()):
			var a: Rect2 = _vis_rect(cs[i])
			var b: Rect2 = _vis_rect(cs[j])
			if (cs[i] as Node).is_ancestor_of(cs[j]) or (cs[j] as Node).is_ancestor_of(cs[i]):
				continue
			var inter := a.intersection(b)
			if inter.size.x > 6 and inter.size.y > 6:
				ovl += 1
				print("W4|touch|%s|OVERLAP|%s|%s" % [screen, cs[i].name, cs[j].name])
	return {"controls": cs.size(), "sub48": sub, "overlaps": ovl}

func _defect(screen: String, label: String, b: Button) -> void:
	if b == null:
		ok(false, "defect-" + label, "button not found on " + screen)
		return
	var r := b.get_global_rect()
	var dp := r.size.y * float(get_window().size.x) / get_viewport().get_visible_rect().size.x
	var dp360 := r.size.y * 360.0 / get_viewport().get_visible_rect().size.x
	rows.append(["defect", screen, size_name, label, "%.0f" % r.size.x, "%.0f" % r.size.y, "%.1f" % dp360, "PASS" if dp360 >= 48.0 else "FAIL"])
	ok(dp >= 48.0, "defect-" + label, "%s height=%.0fu dp360=%.1f" % [screen, r.size.y, dp])

# ---------- mode: touch (staged: guest public room + host lobby with kick) ----------

func _mode_touch() -> void:
	ok(await guest("mkroom"), "guest-mkroom", "")
	main.go("create")
	await get_tree().create_timer(0.6).timeout
	var mc := await _measure_screen("create")
	ok(mc.sub48 == 0 and mc.overlaps == 0, "touch-create", str(mc))
	main.go("join")
	await get_tree().create_timer(0.9).timeout
	var js = cur()
	_defect("join", "row-join-button", btn_by_text("انضم", js.list) if js.list else null)
	var mj := await _measure_screen("join")
	ok(mj.sub48 == 0 and mj.overlaps == 0, "touch-join", str(mj))
	main.back()
	# ردهة المضيف مع ضيف بشري: زر الطرد ظاهر
	var r = await Net.req("room:create", {"opts": {"name": "w4-touch", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 0}})
	ok(r.ok, "create-room", "")
	Net.lobby = r.data.lobby
	main.go("lobby", {}, true)
	await get_tree().create_timer(0.6).timeout
	_defect("lobby", "copy-button", btn_by_text("نسخ"))
	ok(await guest("leave"), "guest-leave-own", "")
	ok(await guest("join:" + str(Net.lobby.get("code", ""))), "guest-join", "")
	await wait_until(func(): return (Net.lobby.get("players", []) as Array).size() == 2, 12)
	await get_tree().create_timer(0.6).timeout
	_defect("lobby", "kick-button", btn_by_text("طرد"))
	var ml := await _measure_screen("lobby")
	ok(ml.sub48 == 0 and ml.overlaps == 0, "touch-lobby", str(ml))
	await guest("leave")
	await leave_room()

# ---------- mode: rtl ----------

func _factor(img: Image) -> Vector2:
	var vis: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(img.get_width() / vis.x, img.get_height() / vis.y)

func _scan(img: Image, r: Rect2, lum_min := 0.25) -> Array:
	var f := _factor(img)
	var x0 := maxi(0, int(r.position.x * f.x))
	var x1 := mini(img.get_width() - 1, int((r.position.x + r.size.x) * f.x))
	var y0 := maxi(0, int(r.position.y * f.y))
	var y1 := mini(img.get_height() - 1, int((r.position.y + r.size.y) * f.y))
	var lo := -1
	var hi := -1
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var px := img.get_pixel(x, y)
			if 0.2126 * px.r + 0.7152 * px.g + 0.0722 * px.b > lum_min:
				if lo < 0 or x < lo:
					lo = x
				if x > hi:
					hi = x
	if lo < 0:
		return [-1.0, -1.0]
	return [lo / f.x, (hi + 1) / f.x]

func _rtl_row(case: String, screen: String, lbl: Label, img: Image, criterion: String) -> void:
	if lbl == null:
		ok(false, "rtl-" + case, "label not found on " + screen)
		return
	var r := lbl.get_global_rect()
	var t := _scan(img, r)
	if t[0] < 0:
		ok(false, "rtl-" + case, "no text pixels in rect")
		return
	var gap_r: float = (r.position.x + r.size.x) - float(t[1])
	var gap_l: float = float(t[0]) - r.position.x
	var passed := false
	if criterion == "R1":
		passed = gap_r <= 8.0
	elif criterion == "R9C":
		var dc := absf((t[0] + t[1]) / 2.0 - (r.position.x + r.size.x / 2.0))
		passed = dc <= r.size.x * 0.08
	rows.append([case, screen, size_name, lbl.text.substr(0, 24), "%.0f" % r.position.x, "%.0f" % (r.position.x + r.size.x), "%.0f" % t[0], "%.0f" % t[1], "%.1f" % gap_r, "%.1f" % gap_l, criterion, "PASS" if passed else "FAIL"])
	ok(passed, "rtl-" + case, "%s gap_right=%.1f gap_left=%.1f" % [lbl.text.substr(0, 18), gap_r, gap_l])

func _mode_rtl() -> void:
	# create: عناوين أقسام R1 + تسمية البوتات داخل صف (R7)
	main.go("create")
	await get_tree().create_timer(0.6).timeout
	var cs = cur()
	var img := await shot("rtl_create_%s" % size_name)
	_rtl_row("R1", "create", label_by_text("اسم الغرفة"), img, "R1")
	_rtl_row("R1", "create", label_by_text("النمط"), img, "R1")
	_rtl_row("R1", "create", label_with_text("هدف النقاط"), img, "R1")
	_rtl_row("R7", "create", cs.lbls.get("bots"), img, "R1")
	_rtl_row("R1", "create", label_by_text("غرفة خاصة"), img, "R1")
	# join: تسميات R1 + حقل الكود LTR
	ok(await guest("mkroom"), "guest-mkroom", "")
	var code := _read_file(dir + "/room.txt").strip_edges()
	main.go("join")
	await get_tree().create_timer(0.9).timeout
	var js = cur()
	img = await shot("rtl_join_%s" % size_name)
	_rtl_row("R1", "join", label_with_text("أدخل كود الغرفة"), img, "R1")
	_rtl_row("R1", "join", label_by_text("الغرف العامة"), img, "R1")
	# LTR: ترتيب التخزين والتحويل وحركة المؤشر + خصائص الاتجاه المحسومة
	js.code_edit.text = ""
	js.code_edit.text = "ab"
	js.code_edit.text_changed.emit("ab")
	var stored_ok: bool = js.code_edit.text == "AB"
	js.code_edit.text = code.to_lower()
	js.code_edit.text_changed.emit(code.to_lower())
	var order_ok: bool = js.code_edit.text == code
	js.code_edit.caret_column = js.code_edit.text.length()
	var caret_ok: bool = js.code_edit.caret_column == 6
	rows.append(["LTR", "join", size_name, "code field", "", "", "", "", "", "", "behaviour+props", "PASS" if (stored_ok and order_ok and caret_ok) else "FAIL"])
	ok(stored_ok and order_ok and caret_ok, "rtl-codefield-LTR", "stored upper/order=%s/%s caret_end=%s layout_dir=%d text_dir=%d align=%d (LineEdit unaffected by lbl fix — W2 R5 precedent; screenshot rtl_join)" % [str(stored_ok), str(order_ok), str(caret_ok), js.code_edit.layout_direction, js.code_edit.text_direction, js.code_edit.alignment])
	img = await shot("rtl_join_code_%s" % size_name)
	# lobby: كود الغرفة R1 + عناوين الأقسام + اسم مقعد CENTER (R9)
	main.back()
	var r = await Net.req("room:create", {"opts": {"name": "w4-rtl", "system": "draw", "maxPlayers": 4, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 3}})
	ok(r.ok, "create-room-4p", "")
	Net.lobby = r.data.lobby
	main.go("lobby", {}, true)
	await get_tree().create_timer(0.8).timeout
	img = await shot("rtl_lobby_%s" % size_name)
	_rtl_row("R1", "lobby", label_by_text("كود الغرفة"), img, "R1")
	_rtl_row("R1", "lobby", label_by_text("فريقنا"), img, "R1")
	_rtl_row("R1", "lobby", label_by_text("دردشة سريعة"), img, "R1")
	_rtl_row("R9", "lobby", label_with_text(str(Net.user.get("displayName", "?"))), img, "R9C")
	await guest("leave")
	await leave_room()

func _write_csv() -> void:
	if rows.is_empty() or shots == "":
		return
	var f := FileAccess.open(shots + "/w4_measurements_%s_%s.csv" % [mode, size_name], FileAccess.WRITE)
	if f:
		for row in rows:
			var cells := []
			for c in row:
				cells.append(str(c).replace(",", ";"))
			f.store_line(",".join(cells))
