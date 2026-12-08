extends Screen
## المتصدرون: ترتيب حقيقي من الخادم (أمر leaderboard)، لا بيانات وهمية.
func _init() -> void:
	nav_key = "leaderboard"
	show_back = false

func _setup(_a: Dictionary) -> void:
	title_label.text = "المتصدرون"
	_load()

func _load() -> void:
	UI.clear(body)
	body.add_child(UI.lbl("جارٍ التحميل…", 34, UI.MUTED))
	var r := await Net.req("leaderboard")
	UI.clear(body)
	if not r.ok:
		body.add_child(UI.lbl(r.error, 34, UI.RED))
		body.add_child(UI.btn("إعادة المحاولة", _load, "secondary"))
		return
	var players: Array = r.data.players
	if players.is_empty():
		body.add_child(UI.lbl("لا يوجد متصدرون بعد. العب مباراة لتظهر في الترتيب.", 36, UI.MUTED))
		return
	for p in players:
		var c := PanelContainer.new()
		var me: bool = p.isMe
		var rank := int(p.rank)
		var border := UI.GOLD_L if me else (UI.GOLD if rank <= 3 else Color(UI.GOLD, 0.25))
		c.add_theme_stylebox_override("panel", UI.box(Color(UI.GOLD, 0.15) if me else UI.PANEL, 28, border, 4 if me else 2))
		var h := UI.hbox(18)
		c.add_child(h)
		h.add_child(UI.lbl(str(rank), 44, UI.GOLD_L if rank <= 3 else UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
		h.get_child(0).custom_minimum_size = Vector2(80, 0)
		(h.get_child(0) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(UI.avatar(str(p.displayName), 84))
		var v := UI.vbox(2)
		v.add_child(UI.lbl(str(p.displayName) + ("  (أنت)" if me else ""), 36, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
		v.add_child(UI.lbl("المستوى %d · %d مباراة" % [int(p.level), int(p.matchesPlayed)], 26, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var wl := UI.lbl("%d" % int(p.wins), 44, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
		wl.autowrap_mode = TextServer.AUTOWRAP_OFF
		var wc := UI.vbox(0)
		wc.add_child(wl)
		var wt := UI.lbl("فوز", 24, UI.MUTED)
		wt.autowrap_mode = TextServer.AUTOWRAP_OFF
		wc.add_child(wt)
		h.add_child(wc)
		body.add_child(c)
	var me = r.data.get("me")
	if me != null and int(me.rank) > 50:
		body.add_child(UI.lbl("ترتيبك: %d" % int(me.rank), 36, UI.GOLD_L))

func on_resume() -> void:
	_load()
