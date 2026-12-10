extends Node
## W9 — عميل ضيف حقيقي ثانٍ (عملية Godot مستقلة) لتجهيز مسارات مستخدمَين في
## qa.gd الموسّعة (DM/Report) وفي touch.gd الموسّعة (صديق/غرف/ردهة).
## الفرق عن w6_guest: الجلسة لا تأتي من بيئة العملية (العملية الأم qa/touch
## ترث FG_TOKEN الخاص بالمضيف)، بل من ملف رمز داخل مجلد التجهيز — يُكتب من
## العملية الأم بعد سكّه عبر /auth/test-login، ويُضبط Net.token هنا قبل
## إنشاء main.tscn (Net يقرأ البيئة في _ready الخاص به، والاتصال الفعلي لا
## يبدأ إلا عند إقلاع splash داخل main، فيسري الرمز المضبوط هنا).
## المجلد: أول وسيط مستخدم بعد "--" أو FG_DIR (افتراضي /tmp/w9qa).
## الأوامر عبر cmd.txt = "<seq>|<cmd>"، الإقرار ack.txt، الحالة state.txt،
## والهوية guest_meta.json. لا يطبع أي رمز جلسة ولا يكتبه في أي سجل.
var main: Control
var dir := "/tmp/w9qa"
var last_seq := ""

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		dir = args[0]
	elif OS.get_environment("FG_DIR") != "":
		dir = OS.get_environment("FG_DIR")
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(540, 960)
	var tok := _read(dir + "/guest_token.txt").strip_edges()
	if tok != "":
		Net.token = tok
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await wait_until(func(): return main.current_name() == "home", 40)
	_write_file(dir + "/guest_meta.json", JSON.stringify({"id": str(Net.user.get("id", "")), "tag": str(Net.user.get("playerTag", Net.user.get("player_tag", ""))), "name": str(Net.user.get("displayName", ""))}))
	print("W9GUEST READY user=", str(Net.user.get("displayName", "")))
	_write_state()
	while true:
		await get_tree().create_timer(0.4).timeout
		_write_state()
		var c := _read(dir + "/cmd.txt").strip_edges()
		if c == "" or c == last_seq:
			continue
		last_seq = c
		var parts := c.split("|", true, 1)
		var cmd := parts[1] if parts.size() > 1 else ""
		await _do(cmd)
		_write_file(dir + "/ack.txt", parts[0])
		_write_state()

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func _read(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)

func _write_file(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(s)

func _labels(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Label:
			out.append((c as Label).text)
		_labels(c, out)

func _write_state() -> void:
	var scr := "?"
	if main and main.has_method("current_name"):
		scr = main.current_name()
	var fxmsg := int(Fx.play_counts.get("msg", 0))
	var extra := ""
	var top = main.top() if main else null
	if top != null and scr == "dm" and "msgs" in top and top.msgs != null:
		var texts: Array = []
		_labels(top.msgs, texts)
		extra = "|dmbubbles=%d|dmtexts=%s" % [texts.size(), ";;".join(texts)]
	elif top != null and scr == "lobby":
		extra = "|lobbycode=%s|lobbyplayers=%d" % [str(Net.lobby.get("code", "")), (Net.lobby.get("players", []) as Array).size()]
	_write_file(dir + "/state.txt", "screen=%s|online=%s|fxmsg=%d%s" % [scr, str(Net.online), fxmsg, extra])

func _all_btns(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_all_btns(c))
	return out

func _do(cmd: String) -> void:
	print("W9GUEST CMD ", cmd)
	if cmd == "quit":
		get_tree().quit()
	elif cmd.begins_with("accept_req:"):
		await Net.req("friend:accept", {"userId": cmd.trim_prefix("accept_req:")})
	elif cmd.begins_with("send_dm:"):
		# send_dm:<uid>|<name>|<body>
		var p := cmd.trim_prefix("send_dm:").split("|")
		if p.size() >= 3:
			main.go("dm", {"userId": p[0], "name": p[1]})
			await get_tree().create_timer(1.0).timeout
			var top = main.top()
			if top != null and "input" in top:
				top.input.text = p[2]
				for c in _all_btns(top):
					if (c as Button).text == "إرسال":
						(c as Button).pressed.emit()
						break
				await get_tree().create_timer(0.8).timeout
	elif cmd == "create_public":
		var r = await Net.req("room:create", {"opts": {"name": "w9pub", "system": "draw", "maxPlayers": 2, "isPrivate": false, "turnSeconds": 0, "targetScore": 20, "bots": 0}})
		if r.ok:
			Net.lobby = r.data.lobby
			main.go("lobby")
			await get_tree().create_timer(0.8).timeout
	elif cmd.begins_with("join:"):
		var rj = await Net.req("room:join", {"code": cmd.trim_prefix("join:")})
		if rj.ok:
			Net.lobby = rj.data.lobby
			main.go("lobby")
			await get_tree().create_timer(0.8).timeout
	elif cmd == "leave_room":
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		main.reset_to("home")
		await get_tree().create_timer(0.6).timeout
	elif cmd.begins_with("go:"):
		main.go(cmd.trim_prefix("go:"))
		await get_tree().create_timer(0.6).timeout
