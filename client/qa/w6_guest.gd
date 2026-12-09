extends Node
## W6 — عميل ضيف حقيقي ثانٍ (عملية Godot مستقلة بجلسة test-login خاصة) لتجهيز
## مسارات مستخدمَين حقيقيَّين في w6_probe: صداقة (قبول/رفض عبر واجهته الحقيقية)،
## DM حيّ، وجود (presence). الأوامر عبر ملفات في FG_DIR (افتراضي /tmp/w6):
## cmd.txt = "<seq>|<cmd>"، الحالة في state.txt، الإقرار في ack.txt،
## والهوية في guest_meta.json. لا يطبع أي رمز جلسة.
var main: Control
var dir := "/tmp/w6"
var last_seq := ""

func _ready() -> void:
	var d := OS.get_environment("FG_DIR")
	if d != "":
		dir = d
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(540, 960)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await wait_until(func(): return main.current_name() == "home", 40)
	_write_file(dir + "/guest_meta.json", JSON.stringify({"id": str(Net.user.get("id", "")), "tag": str(Net.user.get("playerTag", Net.user.get("player_tag", ""))), "name": str(Net.user.get("displayName", ""))}))
	print("W6GUEST READY user=", str(Net.user.get("displayName", "")))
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
	var dlg := false
	var dlg_text := ""
	if main.get("dialog") != null:
		dlg = (main.dialog as ConfirmationDialog).visible
		dlg_text = (main.dialog as ConfirmationDialog).dialog_text
	var extra := ""
	var top = main.top() if main else null
	if top != null and scr == "dm" and "msgs" in top and top.msgs != null:
		var texts: Array = []
		_labels(top.msgs, texts)
		extra = "|dmbubbles=%d|dmtexts=%s" % [texts.size(), ";;".join(texts)]
	elif top != null and scr == "friends" and "list" in top and top.list != null:
		var texts2: Array = []
		_labels(top.list, texts2)
		extra = "|friendtexts=%s" % ";;".join(texts2)
	elif top != null and scr == "blocked":
		var texts3: Array = []
		_labels(top.body, texts3)
		extra = "|blockedtexts=%s" % ";;".join(texts3)
	_write_file(dir + "/state.txt", "screen=%s|online=%s|fxmsg=%d|dialog=%s|dlgtext=%s%s" % [scr, str(Net.online), fxmsg, str(dlg), dlg_text, extra])

func _find_meta_btn(n: Node, action: String, uid: String) -> Button:
	for c in n.get_children():
		if c is Button and c.has_meta("action") and str(c.get_meta("action")) == action and str(c.get_meta("uid")) == uid:
			return c
		var r := _find_meta_btn(c, action, uid)
		if r != null:
			return r
	return null

func _do(cmd: String) -> void:
	print("W6GUEST CMD ", cmd)
	if cmd == "quit":
		get_tree().quit()
	elif cmd.begins_with("go:"):
		main.go(cmd.trim_prefix("go:"))
	elif cmd.begins_with("go_dm:"):
		var p := cmd.trim_prefix("go_dm:").split(":", true, 1)
		main.go("dm", {"userId": p[0], "name": p[1] if p.size() > 1 else ""})
	elif cmd.begins_with("press:"):
		var p2 := cmd.trim_prefix("press:").split(":", true, 1)
		var b := _find_meta_btn(main, p2[0], p2[1])
		if b != null:
			b.pressed.emit()
		else:
			print("W6GUEST press NOT FOUND ", cmd)
	elif cmd == "confirm":
		if main.get("dialog") != null and (main.dialog as ConfirmationDialog).visible:
			(main.dialog as ConfirmationDialog).get_ok_button().pressed.emit()
	elif cmd.begins_with("send_dm:"):
		var top = main.top()
		if top != null and "input" in top:
			top.input.text = cmd.trim_prefix("send_dm:")
			for c in _all_btns(top):
				if (c as Button).text == "إرسال":
					(c as Button).pressed.emit()
					break
	elif cmd.begins_with("accept_req:"):
		await Net.req("friend:accept", {"userId": cmd.trim_prefix("accept_req:")})
	await get_tree().create_timer(0.6).timeout

func _all_btns(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_all_btns(c))
	return out
