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

func _chip(text: String, green := false) -> Control:
	var c := PanelContainer.new()
	var bg := Color(0.12, 0.34, 0.25, 0.9) if green else Color(0.23, 0.17, 0.08, 0.9)
	c.add_theme_stylebox_override("panel", UI.box(bg, 30, Color(0.84, 0.63, 0.24, 0.45), 2))
	var l := UI.lbl(text, 28, UI.GOLD_L if not green else UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	m.add_child(l)
	c.add_child(m)
	return c

func _seat_card(p, is_host: bool, me: String, lb: Dictionary) -> Control:
	# W4: بطاقة المقعد على UI.card_panel("standard") المشترك (توحيد لون
	# الخلفية 0.14->0.12 مع بقية بطاقات standard؛ الحد والحاشية كما هما).
	var c := UI.card_panel("standard")
	c.custom_minimum_size = Vector2(0, 250)
	var v := UI.vbox(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 14)
	m.add_child(v)
	c.add_child(m)
	if p == null:
		var plus := UI.lbl("+", 80, UI.MUTED)
		v.add_child(plus)
		v.add_child(UI.lbl("مقعد فاضي", 28, UI.MUTED))
		return c
	var pid := str(p.id)
	var av := UI.avatar(str(p.displayName), 110)
	av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(av)
	var nm := str(p.displayName) + ("  🤖" if false else "")
	v.add_child(UI.lbl(nm, 38, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true))
	var tags := UI.hbox(8)
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	if p.isHost:
		tags.add_child(_chip("المضيف"))
	if p.get("isBot", false):
		tags.add_child(_chip("بوت"))
	tags.add_child(_chip("متصل" if p.connected else "غير متصل", p.connected))
	v.add_child(tags)
	if is_host and pid != me and not p.get("isBot", false):
		var kb := UI.btn("طرد", func():
			var rr := await Net.req("room:kick", {"code": str(lb.code), "userId": pid})
			if not rr.ok: app.toast(rr.error, "error"), "danger", 64)
		# W4 (B3): كان الارتفاع الأدنى 64u (قيس فعليًا 98u/32.7dp داخل
		# البطاقة) — رُفع إلى 144u (48dp)؛ نفس الرجعة والنص واللون.
		kb.custom_minimum_size = Vector2(0, UI.TOUCH)
		v.add_child(kb)
	return c

func _seat_grid(players: Array, seats: Array, is_host: bool, me: String, lb: Dictionary) -> Control:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	for sidx in seats:
		var pl = null
		for p in players:
			if int(p.seat) == int(sidx):
				pl = p
		g.add_child(_seat_card(pl, is_host, me, lb))
	return g

func _section(title: String, sub: String) -> Control:
	var h := UI.hbox(10)
	var sl := UI.lbl(sub, 26, UI.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	sl.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(sl)
	var t := UI.lbl(title, 36, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	return h

func _render() -> void:
	UI.clear(box)
	var lb: Dictionary = Net.lobby
	if lb.is_empty():
		return
	title_label.text = str(lb.name)
	var me := str(Net.user.id)
	var is_host := str(lb.hostId) == me
	var players: Array = lb.players
	var maxp := int(lb.maxPlayers)
	# بطاقة الكود
	var c := UI.card_panel("standard")
	var v := UI.vbox(12)
	c.add_child(v)
	var top := UI.hbox(12)
	var cp := UI.btn("نسخ", func(): DisplayServer.clipboard_set(str(lb.code)); app.toast("نُسخ الكود", "ok"), "secondary", 84)
	cp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# W4 (B3): كان الارتفاع الأدنى المعلن 84u (وإن قيس الزر 162u فعليًا
	# داخل صف بطاقة الكود بفضل ارتفاع الصف) — رُفع الأدنى إلى 144u (48dp)
	# ضمانًا للمقاس في أي تخطيط؛ نفس الرجعة والعرض 190.
	cp.custom_minimum_size = Vector2(190, UI.TOUCH)
	top.add_child(cp)
	var code_col := UI.vbox(0)
	code_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_col.add_child(UI.lbl("كود الغرفة", 26, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	code_col.add_child(UI.lbl(" ".join(str(lb.code).split("")), 76, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
	top.add_child(code_col)
	v.add_child(top)
	box.add_child(c)
	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 10)
	chips.add_child(_chip("Block" if str(lb.system) == "block" else "Classic"))
	chips.add_child(_chip("%d لاعبين" % maxp, true))
	chips.add_child(_chip("هدف %d" % int(lb.get("targetScore", 100))))
	chips.add_child(_chip("خاصة" if lb.isPrivate else "عامة"))
	box.add_child(chips)
	# المقاعد: فريقان في الأربعة (1 و3 ضد 2 و4)، قائمة واحدة في اللاعبين
	if maxp == 4:
		box.add_child(_section("فريقنا", "المقعد 1 و3"))
		box.add_child(_seat_grid(players, [0, 2], is_host, me, lb))
		box.add_child(_section("الفريق المقابل", "المقعد 2 و4"))
		box.add_child(_seat_grid(players, [1, 3], is_host, me, lb))
	else:
		box.add_child(_section("اللاعبون", "المقعد 1 و2"))
		box.add_child(_seat_grid(players, [0, 1], is_host, me, lb))
	var row := UI.hbox(12)
	row.add_child(UI.btn("دعوة صديق", func(): app.go("friends", {"invite_code": str(lb.code)}), "secondary", 96))
	row.add_child(UI.btn("نسخ رابط الدعوة", func(): DisplayServer.clipboard_set("انضم لغرفتي في «قروب الأصدقاء»: كود %s\n%s" % [str(lb.code), str(lb.inviteUrl)]); app.toast("نُسخ الرابط", "ok"), "secondary", 96))
	box.add_child(row)
	box.add_child(UI.lbl("دردشة سريعة", 30, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var q := HFlowContainer.new()
	q.add_theme_constant_override("h_separation", 10)
	q.add_theme_constant_override("v_separation", 10)
	for t in ["أحسنت!", "لعبة حلوة", "استعجل شوي", "مرة ثانية؟", "شكراً"]:
		var b := UI.btn(t, func(): await Net.req("chat:room", {"code": str(lb.code), "kind": "quick", "body": t}), "secondary", 80)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 30)
		q.add_child(b)
	box.add_child(q)
	if is_host:
		var can := players.size() >= 2
		var sb := UI.btn("بدء المباراة" if can else "يلزم لاعبان على الأقل", _start, "primary", 124)
		sb.disabled = not can
		box.add_child(sb)
	else:
		box.add_child(UI.lbl("بانتظار المضيف ليبدأ المباراة…", 36, UI.GOLD_L))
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
