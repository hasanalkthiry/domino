extends Node
## W8 diagnostic (one-off): replicates w4_probe lobby mode's INVITE section step for step,
## then dumps every visible Button on the friends-invite screen (text/tooltip/meta/labels)
## and clicks the invite action via its meta (the W6-era finder) to prove delivery.
var main: Node
var dir := ""
var shots := ""

func _ready() -> void:
	await get_tree().process_frame
	var token := OS.get_environment("FG_TOKEN")
	Net.server = OS.get_environment("FG_SERVER")
	dir = OS.get_environment("FG_DIR")
	shots = OS.get_environment("FG_SHOTS")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	# Net reads FG_SERVER/FG_TOKEN from env itself; main boots splash->home automatically.
	await wait_until(func(): return main.current_name() == "home", 30)
	print("DIAG|boot|home=", main.current_name())
	# guest meta (tag) written by w4_guest
	var meta := {}
	var f := FileAccess.open(dir + "/guest_meta.json", FileAccess.READ)
	if f:
		meta = JSON.parse_string(f.get_as_text())
	var tag := str(meta.get("tag", ""))
	print("DIAG|guest_tag=", tag)
	var ra = await Net.req("friend:add", {"playerTag": tag})
	print("DIAG|friend-add|ok=", ra.ok, " status=", str(ra.data.get("status", "")) if ra.ok else str(ra.get("error", "")))
	var host_id := str(Net.user.get("id", ""))
	print("DIAG|guest-accept|sent=", await guest_cmd("accept:" + host_id))
	await get_tree().create_timer(0.6).timeout
	var r2 = await Net.req("room:create", {"opts": {"name": "w4-invite", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 0}})
	print("DIAG|create-room-invite|ok=", r2.ok)
	Net.lobby = r2.data.lobby
	main.go("lobby", {}, true)
	await get_tree().create_timer(0.7).timeout
	var db := btn_by_text("دعوة صديق")
	print("DIAG|lobby-invite-btn|found=", db != null)
	if db:
		click(db)
	var onf := await wait_until(func(): return main.current_name() == "friends", 8)
	print("DIAG|invite-screen|on_friends=", onf, " invite_code_set=", str(str(main.top().get("invite_code")) == str(Net.lobby.get("code", ""))))
	await get_tree().create_timer(0.8).timeout
	# dump all visible buttons on the friends screen
	var arr := []
	find_btns(main.top(), arr)
	print("DIAG|buttons|count=", arr.size())
	var inv: Button = null
	for b in arr:
		var labs := []
		find_labels(b, labs)
		var lt := ""
		for l in labs:
			lt += str(l.text) + "|"
		print("DIAG|btn|text='", b.text, "' tooltip='", b.tooltip_text, "' action='", str(b.get_meta("action", "")), "' labels='", lt, "'")
		if str(b.get_meta("action", "")) == "invite":
			inv = b
	print("DIAG|invite-meta-btn|found=", inv != null)
	await shot("diag_friends_invite")
	if inv:
		click(inv)
		var dlg := await wait_until(func(): return str(gstate().get("dialog", "false")) == "true", 12)
		print("DIAG|invite-delivered|dialog=", dlg, " text=", str(gstate().get("dlgtext", "")))
	print("DIAG DONE")
	get_tree().quit()

func wait_until(fn: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if fn.call():
			return true
		await get_tree().create_timer(0.25).timeout
		t += 0.25
	return fn.call()

var seq := 0

func _write_file(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(s)
	f.close()

func _read_file(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	var f := FileAccess.open(p, FileAccess.READ)
	var s := f.get_as_text()
	f.close()
	return s

func guest_cmd(cmd: String) -> bool:
	seq += 1
	var my := str(seq)
	_write_file(dir + "/cmd.txt", "%s|%s" % [my, cmd])
	return await wait_until(func(): return _read_file(dir + "/ack.txt").strip_edges() == my, 25.0)

func gstate() -> Dictionary:
	var out := {}
	for part in _read_file(dir + "/state.txt").strip_edges().split("|"):
		var kv := part.split("=", true, 1)
		if kv.size() == 2:
			out[kv[0]] = kv[1]
	return out

func find_btns(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and (c as Control).is_visible_in_tree():
			out.append(c)
		find_btns(c, out)

func find_labels(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Label:
			out.append(c)
		find_labels(c, out)

func btn_by_text(text: String) -> Button:
	var arr := []
	find_btns(main.top(), arr)
	for b in arr:
		if (b as Button).text == text:
			return b
	return null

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

func shot(nm: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img and shots != "":
		img.save_png(shots + "/" + nm + ".png")
