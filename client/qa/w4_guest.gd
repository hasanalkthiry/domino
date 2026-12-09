extends Node
## W4 — عميل ضيف حقيقي (عملية Godot ثانية بجلسة WS مستقلة عبر test-login
## خاص به) لتجهيز مسارات لاعبَين في w4_probe: إنشاء غرفة عامة، الانضمام
## برمز، قبول صداقة، المغادرة. الأوامر عبر ملفات في FG_DIR (افتراضي /tmp/w4):
## cmd.txt = "<seq>|<cmd>"، والحالة تُكتب دوريًا في state.txt، والإقرار
## في ack.txt. لا يطبع أي رمز جلسة.
var main: Control
var dir := "/tmp/w4"
var last_seq := ""
var state_timer := 0.0

func _ready() -> void:
	var d := OS.get_environment("FG_DIR")
	if d != "":
		dir = d
	get_window().size = Vector2i(540, 960)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await wait_until(func(): return main.current_name() == "home", 40)
	print("GUEST READY user=", str(Net.user.get("displayName", "")))
	_write_file(dir + "/guest_meta.json", JSON.stringify({"id": str(Net.user.get("id", "")), "tag": str(Net.user.get("player_tag", Net.user.get("playerTag", ""))), "name": str(Net.user.get("displayName", ""))}))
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

func _write_state() -> void:
	var scr := "?"
	if main and main.has_method("current_name"):
		scr = main.current_name()
	var players := -1
	var ids := ""
	if not Net.lobby.is_empty():
		players = (Net.lobby.get("players", []) as Array).size()
		var arr := []
		for p in Net.lobby.get("players", []):
			arr.append("%s@%s" % [str(p.get("id", "")), str(p.get("seat", "?"))])
		ids = ",".join(arr)
	var chat := -1
	var top = main.top() if main else null
	if top != null and "chat_log" in top and top.chat_log != null:
		chat = top.chat_log.get_child_count()
	var dlg := false
	var dlg_text := ""
	if main and main.get("dialog") != null:
		dlg = (main.dialog as ConfirmationDialog).visible
		dlg_text = (main.dialog as ConfirmationDialog).dialog_text
	_write_file(dir + "/state.txt", "screen=%s|players=%d|ids=%s|chat=%d|dialog=%s|dlgtext=%s|online=%s|fxmsg=%d" % [scr, players, ids, chat, str(dlg), dlg_text, str(Net.online), int(Fx.play_counts.get("msg", 0))])

func _do(cmd: String) -> void:
	print("GUEST CMD ", cmd)
	if cmd == "mkroom":
		var r = await Net.req("room:create", {"opts": {"name": "guest-public", "system": "draw", "maxPlayers": 2, "isPrivate": false, "turnSeconds": 0, "targetScore": 100, "bots": 0}})
		if r.ok:
			Net.lobby = r.data.lobby
			_write_file(dir + "/room.txt", str(Net.lobby.get("code", "")))
			main.go("lobby", {}, true)
	elif cmd.begins_with("join:"):
		await main.join_by_code(cmd.trim_prefix("join:"))
	elif cmd.begins_with("accept:"):
		await Net.req("friend:accept", {"userId": cmd.trim_prefix("accept:")})
	elif cmd == "leave":
		if not Net.lobby.is_empty():
			await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
			Net.lobby = {}
		main.reset_to("home")
	elif cmd == "quit":
		get_tree().quit()
	await get_tree().create_timer(0.5).timeout
