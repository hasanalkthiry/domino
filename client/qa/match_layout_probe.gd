extends Node
## مرحلة إعادة تصميم شاشة اللعب 1 — مسبار تخطيط مرحلي حتمي (أداة QA فقط،
## تُستبعد من التصدير عبر exclude_filter=qa/*): يرحّل حالة مباراة ثابتة
## (لاعبان، draw، دوري، سلسلة لوح قابلة للضبط FG_BOARD_N، يد 7، مخزون 7)
## دون خادم، يلتقط لقطة FG_OUT ويطبع مستطيلات العناصر للقياس.
## التشغيل: FG_WIN=360x640 FG_OUT=/path/shot.png [FG_BOARD_N=10]
##   [FG_TIMER_LEFT=18] xvfb-run -a godot --path client qa/match_layout_probe.tscn

class FakeApp:
	extends Node
	func toast(_m, _k = ""): pass
	func confirm(_m, _cb): pass
	func go(_n, _a = {}, _r = false): pass
	func reset_to(_n): pass
	func back(): pass

func _chain(n: int) -> Array:
	# سلسلة صالحة: قيم متعاقبة بأطراف متطابقة، تتضمن دبلات
	var vals := [6, 6, 3, 3, 5, 1, 1, 4, 2, 2, 0, 5, 5, 6, 4, 4, 3, 0, 0, 2, 6, 1, 3, 5, 2, 4, 0, 6]
	var out := []
	for i in n:
		out.append({"tile": [vals[i], vals[i + 1]]})
	return out

func _ready() -> void:
	var win := OS.get_environment("FG_WIN")
	if win != "":
		var p := win.split("x")
		get_window().size = Vector2i(int(p[0]), int(p[1]))
	var board_n := int(OS.get_environment("FG_BOARD_N")) if OS.get_environment("FG_BOARD_N") != "" else 10
	var timer_left := float(OS.get_environment("FG_TIMER_LEFT")) if OS.get_environment("FG_TIMER_LEFT") != "" else 18.0
	var board := _chain(board_n)
	var four := OS.get_environment("FG_PLAYERS") == "4"
	var hand: Array = [[6, 2], [3, 3], [0, 1], [5, 5], [2, 4], [1, 6], [0, 0]]
	if OS.get_environment("FG_HAND") == "stuck":
		# يد بلا حجر قابل للعب (طرفا اللوح 6 و0 في الحالة الافتراضية) → سحب متاح
		hand = [[3, 3], [1, 2], [5, 5], [2, 4], [1, 1], [3, 5], [4, 4]]
	var players: Array = [
		{"seat": 0, "displayName": "حسن", "score": 35, "tileCount": 7, "connected": true},
		{"seat": 1, "displayName": "الخصم أبو فهد", "score": 42, "tileCount": 5, "connected": true},
	]
	if four:
		players = [
			{"seat": 0, "displayName": "حسن", "score": 35, "tileCount": 7, "connected": true},
			{"seat": 1, "displayName": "أبو فهد", "score": 42, "tileCount": 5, "connected": true},
			{"seat": 2, "displayName": "شريكي سالم", "score": 35, "tileCount": 6, "connected": true},
			{"seat": 3, "displayName": "خالد", "score": 42, "tileCount": 4, "connected": false},
		]
	Net.lobby = {"code": "QA00"}
	Net.match_state = {
		"status": "playing", "system": "draw", "roundNo": 2,
		"rules": {"playerCount": 4 if four else 2, "targetScore": 100},
		"yourSeat": 0, "currentTurnSeat": 0,
		"players": players,
		"board": board,
		"leftEnd": board[0].tile[0], "rightEnd": board[board.size() - 1].tile[1],
		"yourHand": hand,
		"boneyardCount": 7,
		"turnDeadlineAt": Net.server_now_ms() + timer_left * 1000.0,
	}
	var scr = load("res://scripts/screens/match.gd").new()
	add_child(scr)
	scr.build(FakeApp.new(), {})
	# مرحلة 2: FG_SELECTED=<index> يرحّل حالة حجر محدد، FG_BUSY=1 حالة قيد التنفيذ
	if OS.get_environment("FG_SELECTED") != "":
		scr.selected = int(OS.get_environment("FG_SELECTED"))
		scr._render()
	if OS.get_environment("FG_BUSY") == "1":
		scr._set_busy(true)
	# مرحلة 3: FG_DIM=1 إضاءة خافتة (تعتيم شامل) لفحص وضوح النقاط
	if OS.get_environment("FG_DIM") == "1":
		var dim := ColorRect.new()
		dim.color = Color(0.02, 0.03, 0.05, 0.45)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dim)
	for i in 12:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	_report(scr)
	var out := OS.get_environment("FG_OUT")
	if out != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(out)
		print("PROBE_SAVED %s size=%s" % [out, str(img.get_size())])
	get_tree().quit(0)

func _r(c: Control) -> String:
	var g := c.get_global_rect()
	return "x=%.0f y=%.0f w=%.0f h=%.0f" % [g.position.x, g.position.y, g.size.x, g.size.y]

func _report(scr) -> void:
	print("PROBE viewport=%s" % str(get_viewport().get_visible_rect().size))
	if scr.players_row.get_child_count() > 0:
		print("PROBE opp_card %s" % _r(scr.players_row.get_child(0)))
	print("PROBE timer_pill %s text='%s' visible=%s" % [_r(scr.timer_pill), scr.timer_lbl.text, str(scr.timer_pill.visible)])
	print("PROBE board_scroll %s" % _r(scr.board_scroll))
	var bf: Control = scr.board_flow
	print("PROBE board_flow %s min_h=%.0f tiles=%d" % [_r(bf), bf.custom_minimum_size.y, bf.get_child_count()])
	if bf.get_child_count() > 0:
		var bb := Rect2()
		var first := true
		for t in bf.get_children():
			var g: Rect2 = (t as Control).get_global_rect()
			bb = g if first else bb.merge(g)
			first = false
		print("PROBE board_tiles_bbox x=%.0f y=%.0f w=%.0f h=%.0f" % [bb.position.x, bb.position.y, bb.size.x, bb.size.y])
		print("PROBE slot_rects=%s" % str(bf._slot_rects))
	print("PROBE opp_left %s visible=%s kids=%d" % [_r(scr.opp_left), str(scr.opp_left.visible), scr.opp_left.get_child_count()])
	print("PROBE opp_right %s visible=%s kids=%d" % [_r(scr.opp_right), str(scr.opp_right.visible), scr.opp_right.get_child_count()])
	for c in scr.opp_left.get_children():
		print("PROBE side_card_L %s min=%s" % [_r(c), str(c.get_combined_minimum_size())])
	for c in scr.opp_right.get_children():
		print("PROBE side_card_R %s min=%s" % [_r(c), str(c.get_combined_minimum_size())])
	print("PROBE me_row %s" % _r(scr.me_row))
	print("PROBE hint %s text='%s'" % [_r(scr.hint), scr.hint.text])
	for b in scr.act_row.get_children():
		print("PROBE act_btn %s tip='%s' text='%s' disabled=%s" % [_r(b), str(b.tooltip_text), str(b.text) if b is Button else "", str(b.disabled) if b is Button else ""])
	print("PROBE hand_scroll %s" % _r(scr.hand_scroll))
	for t in scr.hand_flow.get_children():
		print("PROBE hand_tile %s" % _r(t))
