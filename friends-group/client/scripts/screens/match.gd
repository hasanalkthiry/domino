extends Screen
## شاشة المباراة: كل الحالة تأتي من الخادم (match:state)، والعميل يرسل النيّة فقط.
var code := ""
var top_lbl: Label
var players_row: HBoxContainer
var board_flow: HFlowContainer
var board_scroll: ScrollContainer
var hand_flow: HFlowContainer
var hint: Label
var timer_lbl: Label
var act_row: HBoxContainer
var side_row: HBoxContainer
var chat_panel: VBoxContainer
var chat_toast: VBoxContainer
var selected := -1
var st: Dictionary = {}
var last_turn_seat := -2
var busy := false

func _init() -> void:
	scaffold = false

func _setup(_a: Dictionary) -> void:
	code = str(Net.lobby.get("code", ""))
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 24)
	m.add_theme_constant_override("margin_top", 56)
	m.add_theme_constant_override("margin_bottom", 24)
	add_child(m)
	var v := UI.vbox(14)
	m.add_child(v)
	var top := UI.hbox(12)
	var ex := UI.btn("خروج", _exit, "danger", 80)
	ex.size_flags_horizontal = Control.SIZE_SHRINK_END
	ex.custom_minimum_size = Vector2(190, 80)
	var cb := UI.btn("دردشة", func(): chat_panel.visible = not chat_panel.visible, "secondary", 80)
	cb.size_flags_horizontal = Control.SIZE_SHRINK_END
	cb.custom_minimum_size = Vector2(210, 80)
	top_lbl = UI.lbl("", 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	top_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ex)
	top.add_child(top_lbl)
	top.add_child(cb)
	v.add_child(top)
	players_row = UI.hbox(10)
	v.add_child(players_row)
	timer_lbl = UI.lbl("", 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(timer_lbl)
	var bc := PanelContainer.new()
	bc.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.2, 0.13, 0.75), 36, Color(UI.GOLD, 0.5), 3))
	bc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(bc)
	board_scroll = ScrollContainer.new()
	board_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bc.add_child(board_scroll)
	board_flow = HFlowContainer.new()
	board_flow.layout_direction = Control.LAYOUT_DIRECTION_LTR
	board_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_flow.add_theme_constant_override("h_separation", 6)
	board_flow.add_theme_constant_override("v_separation", 10)
	board_scroll.add_child(board_flow)
	chat_panel = UI.vbox(8)
	chat_panel.visible = false
	var qf := HFlowContainer.new()
	qf.add_theme_constant_override("h_separation", 8)
	qf.add_theme_constant_override("v_separation", 8)
	for t in ["أحسنت!", "لعبة حلوة", "استعجل شوي", "يا سلام", "حظ أوفر", "شكراً"]:
		qf.add_child(_chat_btn(t, "quick"))
	for t in ["👏", "😂", "🔥", "😮", "👍", "😢"]:
		qf.add_child(_chat_btn(t, "emoji"))
	chat_panel.add_child(qf)
	v.add_child(chat_panel)
	hint = UI.lbl("", 38, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(hint)
	side_row = UI.hbox(12)
	side_row.visible = false
	v.add_child(side_row)
	act_row = UI.hbox(12)
	v.add_child(act_row)
	var hs := ScrollContainer.new()
	hs.custom_minimum_size = Vector2(0, 290)
	hs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(hs)
	hand_flow = HFlowContainer.new()
	hand_flow.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hand_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	hand_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_flow.add_theme_constant_override("h_separation", 8)
	hand_flow.add_theme_constant_override("v_separation", 8)
	hs.add_child(hand_flow)
	chat_toast = UI.vbox(6)
	chat_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	chat_toast.offset_top = 330
	chat_toast.offset_left = 60
	chat_toast.offset_right = -60
	chat_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chat_toast)
	if Net.match_state.is_empty():
		var r := await Net.req("match:state")
		if r.ok:
			Net.match_state = r.data.state
	st = Net.match_state
	_render()

func _chat_btn(t: String, kind: String) -> Button:
	var b := UI.btn(t, func(): await Net.req("chat:room", {"code": code, "kind": kind, "body": t}), "secondary", 70)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 30)
	return b

func _team_of(seat: int) -> int:
	var rules: Dictionary = st.get("rules", {})
	if str(rules.get("layout", "")) == "1v3":
		return 0 if seat == 0 else 1
	if rules.get("teams", false) and int(rules.get("playerCount", 2)) == 4:
		return seat % 2
	return seat

func _my_turn() -> bool:
	return not st.is_empty() and int(st.currentTurnSeat) == int(st.yourSeat) and str(st.status) == "playing"

func _fits(t: Array) -> Array:
	var sides := []
	var l = st.get("leftEnd")
	var r = st.get("rightEnd")
	if (st.board as Array).is_empty():
		return ["right"]
	if l != null and (int(t[0]) == int(l) or int(t[1]) == int(l)):
		sides.append("left")
	if r != null and (int(t[0]) == int(r) or int(t[1]) == int(r)):
		sides.append("right")
	return sides

func _has_playable() -> bool:
	for t in st.yourHand:
		if not _fits(t).is_empty():
			return true
	return false

func _render() -> void:
	if st.is_empty():
		hint.text = "جارٍ تحميل المباراة…"
		return
	var rules: Dictionary = st.rules
	top_lbl.text = "%s · الجولة %d · الهدف %d" % ["يمني" if str(st.mode) == "yemeni" else "كلاسيكي", int(st.roundNo), int(rules.targetScore)]
	UI.clear(players_row)
	var mine := int(st.yourSeat)
	for p in st.players:
		var seat := int(p.seat)
		var c := PanelContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var turn := seat == int(st.currentTurnSeat) and str(st.status) == "playing"
		var same_team: bool = seat != mine and _team_of(seat) == _team_of(mine) and (rules.get("teams", false) or str(rules.get("layout", "")) == "1v3")
		c.add_theme_stylebox_override("panel", UI.box(Color(UI.GOLD, 0.25) if turn else Color(0, 0, 0, 0.5), 22, UI.GOLD_L if turn else (UI.GREEN if same_team else Color(1, 1, 1, 0.15)), 4 if turn else 2))
		var v := UI.vbox(0)
		c.add_child(v)
		var nm := str(p.displayName) if seat != mine else "أنت"
		var nl := UI.lbl(nm, 28, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true)
		nl.autowrap_mode = TextServer.AUTOWRAP_OFF
		nl.clip_text = true
		v.add_child(nl)
		v.add_child(UI.lbl("%d نقطة" % int(p.score), 30, UI.GOLD_L))
		v.add_child(UI.lbl("%d أحجار%s" % [int(p.tileCount), "" if p.connected else " (منقطع)"], 24, UI.MUTED if p.connected else UI.RED))
		players_row.add_child(c)
	# اللوح
	UI.clear(board_flow)
	var board: Array = st.board
	if board.is_empty():
		var el := UI.lbl("اللوح فارغ. أول حجر يفتح اللعب.", 36, UI.IVORY)
		el.custom_minimum_size = Vector2(900, 80)
		board_flow.add_child(el)
	var tw := 54.0
	for i in board.size():
		var b: Dictionary = board[i]
		var t: Array = b.tile
		var dbl := int(t[0]) == int(t[1])
		var tv := TileView.new().setup(int(t[0]), int(t[1]), not dbl, tw)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_flow.add_child(tv)
	# اليد
	UI.clear(hand_flow)
	var my_turn := _my_turn()
	var hand: Array = st.yourHand
	if selected >= hand.size():
		selected = -1
	for i in hand.size():
		var t: Array = hand[i]
		var tv := TileView.new().setup(int(t[0]), int(t[1]), false, 84.0)
		var ok := my_turn and not _fits(t).is_empty()
		tv.dimmed = my_turn and not ok
		tv.glow = ok
		tv.selected = (i == selected)
		var idx := i
		tv.tapped.connect(func(): _tap_tile(idx))
		hand_flow.add_child(tv)
	_actions()
	if str(st.status) == "finished":
		hint.text = "انتهت المباراة"
	elif my_turn:
		if Fx and last_turn_seat != int(st.currentTurnSeat):
			Fx.play("turn")
			Fx.buzz(40)
		hint.text = "دورك" + ("  (اختر حجراً مضيئاً)" if _has_playable() else "")
	else:
		var who := ""
		for p in st.players:
			if int(p.seat) == int(st.currentTurnSeat):
				who = str(p.displayName)
		hint.text = "دور %s…" % who
	last_turn_seat = int(st.currentTurnSeat)

func _actions() -> void:
	UI.clear(act_row)
	UI.clear(side_row)
	side_row.visible = false
	if st.is_empty() or str(st.status) != "playing":
		return
	var my_turn := _my_turn()
	var rules: Dictionary = st.rules
	var can_draw: bool = my_turn and rules.drawAllowed and int(st.boneyardCount) > 0 and not _has_playable()
	var can_pass: bool = my_turn and not _has_playable() and (not rules.drawAllowed or int(st.boneyardCount) == 0)
	var d := UI.btn("اسحب من الكومة (%d)" % int(st.boneyardCount), _draw, "secondary", 90)
	d.disabled = not can_draw
	act_row.add_child(d)
	var p := UI.btn("مرّر الدور", _pass, "secondary", 90)
	p.disabled = not can_pass
	act_row.add_child(p)
	if selected >= 0 and my_turn:
		var t: Array = st.yourHand[selected]
		var sides := _fits(t)
		if sides.size() == 2:
			side_row.visible = true
			side_row.add_child(UI.btn("ضعه يسار اللوح", func(): _play(t, "left"), "primary", 90))
			side_row.add_child(UI.btn("ضعه يمين اللوح", func(): _play(t, "right"), "primary", 90))

func _tap_tile(i: int) -> void:
	Fx.tap()
	if not _my_turn() or busy:
		return
	var t: Array = st.yourHand[i]
	var sides := _fits(t)
	if sides.is_empty():
		app.toast("هذا الحجر لا يناسب طرفي اللوح", "error")
		return
	if sides.size() == 1:
		_play(t, sides[0])
		return
	selected = -1 if selected == i else i
	_render()

func _play(t: Array, side: String) -> void:
	if busy:
		return
	busy = true
	var r := await Net.req("match:play", {"code": code, "tile": [int(t[0]), int(t[1])], "side": side, "seq": Net.next_seq()})
	busy = false
	selected = -1
	if r.ok:
		Fx.play("place")
		Fx.buzz(25)
	else:
		app.toast(r.error, "error")
		_render()

func _draw() -> void:
	if busy:
		return
	busy = true
	var r := await Net.req("match:draw", {"code": code, "seq": Net.next_seq()})
	busy = false
	if r.ok:
		Fx.play("draw")
	else:
		app.toast(r.error, "error")

func _pass() -> void:
	if busy:
		return
	busy = true
	var r := await Net.req("match:pass", {"code": code, "seq": Net.next_seq()})
	busy = false
	if not r.ok:
		app.toast(r.error, "error")

func _exit() -> void:
	app.confirm("الخروج من المباراة يُحسب انسحاباً. متأكد؟", func():
		await Net.req("room:leave", {"code": code})
		Net.lobby = {}
		Net.match_state = {}
		app.reset_to("home"))

func _process(_dt: float) -> void:
	if st.is_empty() or str(st.get("status", "")) != "playing" or st.get("turnDeadlineAt") == null:
		timer_lbl.text = ""
		return
	var left := (float(st.turnDeadlineAt) - Net.server_now_ms()) / 1000.0
	timer_lbl.text = "الوقت %d" % maxi(0, int(ceil(left))) if left < 100000 else ""
	timer_lbl.add_theme_color_override("font_color", UI.RED if left < 6 else UI.GOLD_L)

func on_evt(e: String, d) -> void:
	match e:
		"match:state":
			st = d
			_render()
		"room:resume":
			st = Net.match_state
			_render()
		"match:notice":
			app.toast(str(d))
		"chat:message":
			var l := UI.lbl("%s: %s" % [str(d.from), str(d.body)], 34, UI.IVORY)
			var p := PanelContainer.new()
			p.add_child(l)
			chat_toast.add_child(p)
			Fx.play("msg")
			var t := create_tween()
			t.tween_interval(3.0)
			t.tween_property(p, "modulate:a", 0.0, 0.4)
			t.tween_callback(p.queue_free)
