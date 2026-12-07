extends Screen
var box: VBoxContainer
var chat_log: VBoxContainer
func _init() -> void:
	show_back = false
func _setup(_a: Dictionary) -> void:
	title_label.text = "الغرفة"
	box = UI.vbox(20)
	body.add_child(box)
	chat_log = UI.vbox(6)
	body.add_child(chat_log)
	_render()

func _team_text(seat: int, lb: Dictionary) -> String:
	var rules_layout := str(lb.get("layout", ""))
	return ""

func _render() -> void:
	UI.clear(box)
	var lb: Dictionary = Net.lobby
	if lb.is_empty():
		return
	title_label.text = str(lb.name)
	var me := str(Net.user.id)
	var is_host := str(lb.hostId) == me
	var c := UI.card()
	var v := UI.vbox(10)
	c.add_child(v)
	v.add_child(UI.lbl("كود الغرفة", 30, UI.MUTED))
	v.add_child(UI.lbl(str(lb.code), 100, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true))
	var r := UI.hbox(12)
	r.add_child(UI.btn("نسخ الكود", func(): DisplayServer.clipboard_set(str(lb.code)); app.toast("نُسخ الكود", "ok"), "secondary", 90))
	r.add_child(UI.btn("نسخ رابط الدعوة", func(): DisplayServer.clipboard_set("انضم لغرفتي في «قروب الأصدقاء»: كود %s\n%s" % [str(lb.code), str(lb.inviteUrl)]); app.toast("نُسخ الرابط", "ok"), "secondary", 90))
	v.add_child(r)
	v.add_child(UI.lbl("%s · %s · %d لاعبين · الهدف %d" % ["Block" if str(lb.system) == "block" else "Classic Draw", "خاصة" if lb.isPrivate else "عامة", int(lb.maxPlayers), int(lb.get("targetScore", 100))], 32, UI.MUTED))
	box.add_child(c)
	var players: Array = lb.players
	for p in players:
		var pid := str(p.id)
		var nm := str(p.displayName) + ("  (بوت)" if p.get("isBot", false) else "") + ("  (المضيف)" if p.isHost else "")
		var info := UI.vbox(2)
		info.add_child(UI.lbl(nm, 40, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
		var st := "متصل" if p.connected else "غير متصل"
		info.add_child(UI.lbl("المقعد %d · %s" % [int(p.seat) + 1, st], 28, UI.GREEN if p.connected else UI.RED, HORIZONTAL_ALIGNMENT_RIGHT))
		var parts: Array = [UI.avatar(str(p.displayName), 90), info]
		if is_host and pid != me and not p.get("isBot", false):
			var kb := UI.btn("طرد", func():
				var rr := await Net.req("room:kick", {"code": str(lb.code), "userId": pid})
				if not rr.ok: app.toast(rr.error, "error"), "danger", 80)
			kb.size_flags_horizontal = Control.SIZE_SHRINK_END
			kb.custom_minimum_size = Vector2(160, 80)
			parts.append(kb)
		var rc := row_card(parts)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(rc)
	for i in range(players.size(), int(lb.maxPlayers)):
		box.add_child(row_card([UI.lbl("بانتظار لاعب… (المقعد %d)" % (i + 1), 36, UI.MUTED)]))
	box.add_child(UI.btn("دعوة صديق", func(): app.go("friends", {"invite_code": str(lb.code)}), "secondary"))
	if is_host:
		var can := players.size() >= 2
		var sb := UI.btn("ابدأ المباراة" if can else "يلزم لاعبان على الأقل", _start)
		sb.disabled = not can
		box.add_child(sb)
	else:
		box.add_child(UI.lbl("بانتظار المضيف ليبدأ المباراة…", 36, UI.GOLD_L))
	box.add_child(UI.lbl("دردشة سريعة", 30, UI.MUTED))
	var q := HFlowContainer.new()
	q.add_theme_constant_override("h_separation", 10)
	q.add_theme_constant_override("v_separation", 10)
	for t in ["أحسنت!", "لعبة حلوة", "استعجل شوي", "مرة ثانية؟", "شكراً"]:
		var b := UI.btn(t, func(): await Net.req("chat:room", {"code": str(lb.code), "kind": "quick", "body": t}), "secondary", 80)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 30)
		q.add_child(b)
	box.add_child(q)
	box.add_child(UI.btn("مغادرة الغرفة", _leave, "danger"))

func _start() -> void:
	var r := await Net.req("room:start", {"code": str(Net.lobby.code)})
	if not r.ok:
		app.toast(r.error, "error")

func _leave() -> void:
	var code := str(Net.lobby.code)
	await Net.req("room:leave", {"code": code})
	Net.lobby = {}
	Net.match_state = {}
	app.reset_to("home")

func on_evt(e: String, d) -> void:
	match e:
		"room:lobby":
			_render()
		"chat:message":
			var l := UI.lbl("%s: %s" % [str(d.from), str(d.body)], 32, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
			chat_log.add_child(l)
			Fx.play("msg")
			while chat_log.get_child_count() > 5:
				chat_log.get_child(0).queue_free()
				chat_log.remove_child(chat_log.get_child(0))
