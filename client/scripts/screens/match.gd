extends Screen
## شاشة المباراة: كل الحالة تأتي من الخادم (match:state)، والعميل يرسل النيّة فقط.
## ── مرحلة إعادة التصميم 2: نظام المكونات (أحجام/مسافات/حواف/حالات) ──
## مسافات: سلم واحد لكل الشاشة (وحدات قماش 1080).
const SP_XS := 4    # فاصل الأحجار/الأسطر الضيقة
const SP_S := 8     # داخل المكونات الصغيرة
const SP_M := 12    # الفاصل القياسي بين أقسام الشاشة وبطاقاتها
const SP_L := 16    # داخل البطاقات
const SP_XL := 24   # هامش الشاشة الجانبي/العلوي
const SP_BOTTOM := 30  # هامش أسفل يد اللاعب (مرحلة 1)
## أنصاف أقطار الحواف: بطاقة واحدة لكل البطاقات، وزر واحد، وحبة = نصف الارتفاع.
const RAD_CARD := 26
const RAD_BTN := 32   # يطابق أزرار UI.btn في ui.gd
const RAD_BADGE := 26
const RAD_TIMER := 39  # نصف ارتفاع حبة المؤقت
const RAD_ICON := 72   # نصف قطر زر الأيقونة الدائري (144/2)
## أحجام المكونات الموحدة.
const BTN_H := 144.0        # ارتفاع كل الأزرار = UI.TOUCH ‏(48dp عند 360)
const ICON_BTN := 144.0     # زر أيقونة مربع بمنطقة لمس كاملة
const ICON_INSET := 30      # حشو رسم الأيقونة داخل زرها (حجم بصري 84)
const AVATAR := 76.0
const AVATAR_SIDE := 64.0   # بطاقات جوانب الأربعة
const HAND_TILE_W := 144.0  # عرض حجر اليد = 48dp عند 360
const BOARD_TILE_W := 72.0  # يطابق tw في board_view.gd
const MINI_TILE_W := 14.0   # مصغرات أحجار الخصم
const PILE_TILE_W := 40.0   # أحجار كومة المخزون
const TIMER_W := 320
const TIMER_H := 78
const HAND_AREA_H := 316
const SIDE_COL_W := 184
## سلم الخطوط العربية (استخدام فقط — ملفات الخط لا تتغير).
const FS_CAPTION := 22
const FS_BODY_S := 24
const FS_BODY := 26
const FS_BODY_L := 28
const FS_TITLE_S := 34
const FS_TITLE := 36
const FS_TIMER := 40
## سماكات إطارات الحالات: عادي 2، محدد/دور 4، مضغوط 4، معطّل 2 باهت.
const FRAME_NORMAL := 2
const FRAME_SELECTED := 4
const FRAME_PRESSED := 4
const FRAME_DISABLED := 2
const ALPHA_DISABLED := 0.45
const ALPHA_PROGRESS := 0.65  # قيد التنفيذ (busy): تعتيم + تعطيل مؤقت
## إصلاح تحقق المرحلة 2: علامة اختيار ثابتة لا تعتمد على اللون وحده —
## إطار مزدوج داخل حدود الحجر + شارة صح أعلى الوسط. التوهج/الرفع وحدهما
## جعلا القابل للعب والمحدد متطابقين بكسلاً بعد استقرار الحركة. الشارة
## بين نقطتي الزاوية العلويتين فلا تغطي النقاط، وكلها داخل مستطيل الحجر
## فلا تتداخل مع الجيران؛ الإزاحة -14 تطابق رفع الحجر المحدد المستقر.
class SelMark:
	extends Control
	func _draw() -> void:
		var r := Rect2(Vector2(0, -14), size)
		draw_rect(r.grow(-9), Color("241c0e"), false, 5.0)
		draw_rect(r.grow(-17), UI.GOLD_L, false, 4.0)
		var c := Vector2(r.get_center().x, r.position.y + 36)
		draw_circle(c, 22.0, Color("241c0e"))
		draw_arc(c, 22.0, 0.0, TAU, 48, UI.GOLD_L, 4.0, true)
		draw_polyline(PackedVector2Array([c + Vector2(-11, 0), c + Vector2(-3, 8), c + Vector2(12, -8)]), UI.GOLD100, 6.0, true)

var code := ""
var top_lbl: Label
var stock_lbl: Label
var stock_box: Control
var badge_lbl: Label
var round_lbl: Label
var players_row: HBoxContainer
var me_row: PanelContainer
const BoardViewS := preload("res://scripts/board_view.gd")
var board_flow: Control
var board_scroll: ScrollContainer
var hand_flow: HBoxContainer
var hand_scroll: ScrollContainer
var arrow_l: Label
var arrow_r: Label
var _last_hand_size := -1
var hint: Label
var timer_lbl: Label
var timer_pill: PanelContainer
var _timer_danger := false
var opp_left: VBoxContainer
var opp_right: VBoxContainer
var act_row: HBoxContainer
var side_row: HBoxContainer
var chat_panel: VBoxContainer
var _chat_btns: Array = []
var chat_toast: VBoxContainer
var selected := -1
var st: Dictionary = {}
var last_turn_seat := -2
var busy := false
## W6: حالة الحركات
var _deal_done := false
var _deal_round := -1
var _disp_my := -1.0
var _disp_their := -1.0
var _score_tw: Tween
var _turn_ring: PulseRing
var _ghost: TileView
var _round_no := 0

func _init() -> void:
	scaffold = false

func _setup(_a: Dictionary) -> void:
	code = str(Net.lobby.get("code", ""))
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, SP_XL)
	# W8: تكبير الطاولة — هوامش أصغر (أعلى 24 بدل 56 بعد نقل التنبيهات للأسفل)
	m.add_theme_constant_override("margin_top", SP_XL)
	# مرحلة إعادة التصميم 1: مساحة مريحة أسفل يد اللاعب (كانت 16)
	m.add_theme_constant_override("margin_bottom", SP_BOTTOM)
	add_child(m)
	var v := UI.vbox(SP_M)
	m.add_child(v)
	var top := UI.hbox(SP_M)
	var ex := UI.btn("خروج", _exit, "secondary", 80)
	ex.size_flags_horizontal = Control.SIZE_SHRINK_END
	ex.custom_minimum_size = Vector2(170, BTN_H)
	top_lbl = UI.lbl("", FS_TITLE_S, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	top_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var score_pill := PanelContainer.new()
	score_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_pill.add_theme_stylebox_override("panel", UI.grad_box(UI.SURFACE_DEEP, UI.SURFACE_RAISED, RAD_CARD, UI.GOLD, FRAME_NORMAL))
	score_pill.add_child(top_lbl)
	top.add_child(ex)
	top.add_child(score_pill)
	v.add_child(top)
	players_row = HBoxContainer.new()
	players_row.alignment = BoxContainer.ALIGNMENT_CENTER
	players_row.add_theme_constant_override("separation", SP_M)
	v.add_child(players_row)
	# مرحلة إعادة التصميم 1: مؤقت أفقي صغير ثابت الأبعاد. كان SHRINK_CENTER مع
	# autowrap على التسمية فينهار عرضه إلى 57u ويتفكك النص العربي حرفًا حرفًا
	# ويرتفع 462u قاطعًا الشاشة. الآن: حد أدنى صريح 320×78 وautowrap مطفأ.
	timer_pill = PanelContainer.new()
	timer_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	timer_pill.custom_minimum_size = Vector2(TIMER_W, TIMER_H)
	# T6: حبة المؤقت/الدور بتدرج + شريط سفلي داكن (ليست مسطحة بإطار فقط)
	timer_pill.add_theme_stylebox_override("panel", UI.grad_box(UI.SURFACE_RAISED, UI.SURFACE_DEEP, RAD_TIMER, Color(UI.GOLD, 0.5), FRAME_NORMAL, Color(0, 0, 0, 0.55)))
	timer_lbl = UI.lbl("", FS_TIMER, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	timer_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_pill.add_child(timer_lbl)
	v.add_child(timer_pill)
	# صف الوسط: الخصمان جانبياً (4 لاعبين فقط) يحيطان بالطاولة
	var mid_row := HBoxContainer.new()
	mid_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_row.add_theme_constant_override("separation", SP_M)
	opp_left = UI.vbox(SP_M)
	opp_left.custom_minimum_size = Vector2(SIDE_COL_W, 0)  # مرحلة 1: كان 220 فيخنق الطاولة في الأربعة
	opp_left.size_flags_horizontal = Control.SIZE_FILL  # بلا EXPAND كان العمود يتمدد لـ336 ويخنق الطاولة
	opp_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	opp_left.visible = false
	mid_row.add_child(opp_left)
	var bc := TableFrame.new()
	bc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_row.add_child(bc)
	opp_right = UI.vbox(SP_M)
	opp_right.custom_minimum_size = Vector2(SIDE_COL_W, 0)
	opp_right.size_flags_horizontal = Control.SIZE_FILL
	opp_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	opp_right.visible = false
	mid_row.add_child(opp_right)
	v.add_child(mid_row)
	board_scroll = ScrollContainer.new()
	board_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# W8: TableFrame عنصر عادي لا يحجّم أطفاله (ليس PanelContainer) — نثبّت منطقة اللوح
	# والتراكب يدوياً على منطقة الجوخ (داخل الإطار). قبل هذا الإصلاح كانا بحجم 0 فلا تظهر
	# أحجار اللوح أبداً، وكانت كومة المخزون والشارة في غير موضعهما.
	board_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board_scroll.offset_left = TableFrame.FRAME + 12
	board_scroll.offset_top = TableFrame.FRAME + 12
	board_scroll.offset_right = -(TableFrame.FRAME + 12)
	board_scroll.offset_bottom = -(TableFrame.FRAME + 12)
	bc.add_child(board_scroll)
	board_flow = BoardViewS.new()
	board_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# مرحلة إعادة التصميم 1: اللوح يملأ ارتفاع منطقة الطاولة ليوسّط السلسلة
	# عموديًا؛ عند تجاوز السلسلة للارتفاع يبقى التمرير العمودي كما هو.
	board_flow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_scroll.add_child(board_flow)
	var ov := Control.new()
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.layout_direction = Control.LAYOUT_DIRECTION_LTR
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.offset_left = TableFrame.FRAME
	ov.offset_top = TableFrame.FRAME
	ov.offset_right = -TableFrame.FRAME
	ov.offset_bottom = -TableFrame.FRAME
	bc.add_child(ov)
	round_lbl = UI.lbl("", FS_BODY, UI.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	round_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	round_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	round_lbl.offset_left = 26
	round_lbl.offset_top = 18
	round_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(round_lbl)
	stock_box = HBoxContainer.new()
	stock_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	stock_box.offset_left = 26
	stock_box.offset_top = -92
	stock_box.offset_bottom = -20
	stock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stock_box.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var pile := Control.new()
	pile.custom_minimum_size = Vector2(96, 84)
	pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(4):
		var pt := TileView.new().setup(0, 0, false, PILE_TILE_W)
		pt.back = true
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pt.position = Vector2(i * 8, -i * 5)
		pile.add_child(pt)
	stock_box.add_child(pile)
	stock_lbl = UI.lbl("", FS_TITLE_S, UI.GOLD_L, HORIZONTAL_ALIGNMENT_LEFT, true)
	stock_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	stock_box.add_child(stock_lbl)
	ov.add_child(stock_box)
	var bp := PanelContainer.new()
	bp.add_theme_stylebox_override("panel", UI.box(Color(0.12, 0.34, 0.25, 0.9), RAD_BADGE, Color(0.84, 0.63, 0.24, 0.45), FRAME_NORMAL))
	# مرحلة إعادة التصميم 1: شارة النظام أعلى يمين الطاولة بدل أسفلها، حتى لا
	# تغطي أحجار السلسلة عند امتدادها للصف السفلي.
	bp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bp.offset_left = -250
	bp.offset_right = -22
	bp.offset_top = 18
	bp.offset_bottom = 70
	bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_lbl = UI.lbl("", FS_BODY_L, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	badge_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	bp.add_child(badge_lbl)
	ov.add_child(bp)
	chat_panel = UI.vbox(SP_S)
	chat_panel.visible = false
	var qf := HFlowContainer.new()
	qf.add_theme_constant_override("h_separation", SP_S)
	qf.add_theme_constant_override("v_separation", SP_S)
	for t in ["أحسنت!", "لعبة حلوة", "استعجل شوي", "يا سلام", "حظ أوفر", "شكراً"]:
		qf.add_child(_chat_btn(t, "quick"))
	for t in ["👏", "😂", "🔥", "😮", "👍", "😢"]:
		qf.add_child(_chat_btn(t, "emoji"))
	chat_panel.add_child(qf)
	v.add_child(chat_panel)
	me_row = PanelContainer.new()
	v.add_child(me_row)
	hint = UI.lbl("", FS_TITLE, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(hint)
	side_row = UI.hbox(SP_M)
	side_row.visible = false
	v.add_child(side_row)
	act_row = UI.hbox(SP_M)
	v.add_child(act_row)
	# يد اللاعب: صف واحد دائماً بتمرير أفقي عند تجاوز العرض، مع سهلين للإشارة للأحجار خارج العرض
	# مرحلة إعادة التصميم 1: ارتفاع منطقة اليد 340→316 (حجر 288 + هوامش تنفس)
	var hs_wrap := Control.new()
	hs_wrap.custom_minimum_size = Vector2(0, HAND_AREA_H)
	v.add_child(hs_wrap)
	hand_scroll = ScrollContainer.new()
	hand_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand_scroll.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	hs_wrap.add_child(hand_scroll)
	hand_flow = HBoxContainer.new()
	hand_flow.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hand_flow.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# مرحلة إعادة التصميم 1: فاصل 8→4 حتى تتسع 7 أحجار بعرض 144 (48dp) في
	# 1032u المتاحة بالضبط: 7×144 + 6×4 = 1032 دون تمرير.
	hand_flow.add_theme_constant_override("separation", SP_XS)
	hand_scroll.add_child(hand_flow)
	arrow_l = _scroll_arrow("‹", true)
	arrow_r = _scroll_arrow("›", false)
	hs_wrap.add_child(arrow_l)
	hs_wrap.add_child(arrow_r)
	hand_scroll.get_h_scroll_bar().value_changed.connect(func(_v): _update_hand_arrows())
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

func _scroll_arrow(t: String, left: bool) -> Label:
	var l := UI.lbl(t, 72, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size = Vector2(48, 0)
	if left:
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		l.offset_left = 2
	else:
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		l.offset_right = -2
	l.visible = false
	return l

func _update_hand_arrows() -> void:
	if not is_instance_valid(hand_scroll) or hand_flow == null:
		return
	await get_tree().process_frame
	var sb := hand_scroll.get_h_scroll_bar()
	var rng := sb.max_value - sb.page
	var can := rng > 4.0
	# W8: إذا كانت اليد تتسع في العرض نعيد التمرير إلى 0 — وإلا يبقى إزاحة قديمة من سحب سابق
	# فتظهر أول الأحجار مقصوصة (4 وحدات) مع فراغ على اليمين.
	if not can:
		hand_scroll.scroll_horizontal = 0
	arrow_l.visible = can and hand_scroll.scroll_horizontal > 4
	arrow_r.visible = can and hand_scroll.scroll_horizontal < int(rng) - 4

func _scroll_to_new() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var n := hand_flow.get_child_count()
	if n > 0:
		hand_scroll.ensure_control_visible(hand_flow.get_child(n - 1))

func _chat_btn(t: String, kind: String) -> Button:
	var b := UI.btn(t, func(): await Net.req("chat:room", {"code": code, "kind": kind, "body": t}), "secondary", 70)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", FS_BODY_L)
	return b

func _team_of(seat: int) -> int:
	# الأربعة: المقعدان 0 و2 ضد 1 و3. لاعبان: كل مقعد جانب
	if int(st.get("rules", {}).get("playerCount", 2)) == 4:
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
	var my_sc := 0
	var their_sc := 0
	for p in st.players:
		if _team_of(int(p.seat)) == _team_of(int(st.yourSeat)):
			my_sc = int(p.score)
		else:
			their_sc = int(p.score)
	var four := int(rules.get("playerCount", 2)) == 4
	_round_no = int(st.roundNo)
	_set_score(my_sc, their_sc, _round_no, four)
	round_lbl.text = ""
	badge_lbl.text = "Block" if str(st.system) == "block" else "Classic Draw"
	var show_stock: bool = int(st.boneyardCount) > 0 or (str(st.system) == "draw" and int(rules.get("playerCount", 2)) == 2)
	stock_box.visible = show_stock
	stock_lbl.text = "  المخزون %d" % int(st.boneyardCount)
	UI.clear(players_row)
	UI.clear(me_row)
	UI.clear(opp_left)
	UI.clear(opp_right)
	_turn_ring = null
	opp_left.visible = false
	opp_right.visible = false
	var mine := int(st.yourSeat)
	for p in st.players:
		var seat := int(p.seat)
		var turn := seat == int(st.currentTurnSeat) and str(st.status) == "playing"
		var same_team: bool = seat != mine and _team_of(seat) == _team_of(mine) and int(rules.get("playerCount", 2)) == 4
		var nm := str(p.displayName) if seat != mine else "أنت"
		var avc: Color = UI.GOLD_L if turn else (UI.GREEN if same_team else UI.GOLD)
		# مرحلة إعادة التصميم 1: أفاتار أصغر (96→76، و64 لبطاقات الجوانب في
		# الأربعة) ضمن بطاقة خصم أفقية مدمجة بدل العمودية الطويلة.
		var side_card: bool = four and seat != mine and not same_team
		var av_sz := AVATAR_SIDE if side_card else AVATAR
		var av := PanelContainer.new()
		av.custom_minimum_size = Vector2(av_sz, av_sz)
		av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		av.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# حلقة الدور على الأفاتار: حد ذهبي عريض 8 عند الدور، 3 عادياً
		# هوامش محتوى UI.box ‏(28+28) كانت تمدد الأفاتار الصغير لبيضاوي — تُصفَّر هنا.
		var av_box := UI.box(UI.FELT, int(av_sz / 2.0), avc, 8 if turn else 3)
		av_box.content_margin_left = 0
		av_box.content_margin_right = 0
		av_box.content_margin_top = 0
		av_box.content_margin_bottom = 0
		av.add_theme_stylebox_override("panel", av_box)
		var av_lbl := UI.lbl(nm.substr(0, 1), FS_TITLE, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
		av_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		av_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		av.add_child(av_lbl)
		# حلقة الدور النابضة (W6): حول أفاتار صاحب الدور فقط
		if turn:
			var ring := PulseRing.new()
			av.add_child(ring)
			_turn_ring = ring
		var cnt := "%d أحجار%s" % [int(p.tileCount), "" if p.connected else " · منقطع"]
		if seat == mine:
			var mh := UI.hbox(SP_L)
			# T6: بطاقة «أنت / دورك» بتدرج + شريط سفلي داكن (ليست مسطحة بإطار فقط)
			if turn:
				me_row.add_theme_stylebox_override("panel", UI.grad_box(Color(0.26, 0.20, 0.08), Color(0.13, 0.10, 0.05), RAD_CARD, UI.GOLD_L, FRAME_SELECTED, UI.GOLD600))
			else:
				me_row.add_theme_stylebox_override("panel", UI.grad_box(UI.SURFACE_RAISED, UI.SURFACE_DEEP, RAD_CARD, Color(UI.GOLD, 0.25), FRAME_NORMAL, Color(0, 0, 0, 0.55)))
			var mv := UI.vbox(0)
			mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mv.add_child(UI.lbl(nm + ("  ·  دورك" if turn else ""), FS_TITLE_S, UI.GOLD_L if turn else UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
			mv.add_child(UI.lbl("%d نقطة · %s" % [int(p.score), cnt], FS_BODY, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
			mh.add_child(mv)
			mh.add_child(av)
			me_row.add_child(mh)
			continue
		var c := _opponent_card(p, nm, turn, same_team, cnt, av, side_card)
		# 4 لاعبين: الشريك أعلى، والخصمان عمودياً يمين/يسار الطاولة
		# مرحلة إعادة التصميم 1: كان الشرط seat%2==1 فيضع الخصمين (1 و3)
		# معًا في عمود واحد ويضيّق الطاولة؛ الآن كل خصم في جهته نسبة لمقعدي.
		if four and not same_team:
			if seat == (mine + 1) % 4:
				opp_left.add_child(c)
				opp_left.visible = true
			else:
				opp_right.add_child(c)
				opp_right.visible = true
		else:
			players_row.add_child(c)

	# اللوح
	board_flow.set_board(st.board)
	# موضعا اللعب المتاحان يظهران فقط في دوري وعند وجود أحجار على اللوح
	board_flow.show_slots = _my_turn() and not (st.board as Array).is_empty()
	# اليد
	UI.clear(hand_flow)
	var my_turn := _my_turn()
	var hand: Array = st.yourHand
	if selected >= hand.size():
		selected = -1
	# التوزيع (W6): أول عرض لليد مع لوح فارغ — 7 أحجار بفارق 40ms و180ms لكل حجر
	var dealing := (not _deal_done or _deal_round != _round_no) and not hand.is_empty() and (st.board as Array).is_empty()
	# السحب (W6): حجر جديد في اليد — 260ms
	var drawn_new := _last_hand_size >= 0 and hand.size() > _last_hand_size
	for i in hand.size():
		var t: Array = hand[i]
		# مرحلة إعادة التصميم 1: عرض حجر اليد 136→144u = 48dp كاملة عند 360
		# (كان 45.3dp)، وتوسيط عمودي داخل منطقة اليد بدل الالتصاق بالأعلى.
		var tv := TileView.new().setup(int(t[0]), int(t[1]), false, HAND_TILE_W)
		tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var ok := my_turn and not _fits(t).is_empty()
		tv.dimmed = my_turn and not ok
		tv.glow = ok
		tv.selected = (i == selected)
		if i == selected:
			var mark := SelMark.new()
			mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tv.add_child(mark)
		var idx := i
		tv.tapped.connect(func(): _tap_tile(idx))
		hand_flow.add_child(tv)
		if dealing:
			tv.animate_in(0.18, float(i) * 0.04)
		elif drawn_new and i == hand.size() - 1:
			tv.animate_in(0.26, 0.0)
	if dealing:
		_deal_done = true
		_deal_round = _round_no
	# حجر جديد مسحوب: أظهره تلقائياً (يُلحق بآخر الصف من الخادم)
	if _last_hand_size >= 0 and hand.size() > _last_hand_size:
		_scroll_to_new()
	_last_hand_size = hand.size()
	_update_hand_arrows()
	_actions()
	var turn_changed := last_turn_seat != int(st.currentTurnSeat)
	if str(st.status) == "finished":
		hint.text = "انتهت المباراة"
	elif my_turn:
		if Fx and turn_changed:
			Fx.play("turn")
			Fx.buzz(40)
		hint.text = "دورك" + ("  (اختر حجراً مضيئاً)" if _has_playable() else "")
	else:
		var who := ""
		for p in st.players:
			if int(p.seat) == int(st.currentTurnSeat):
				who = str(p.displayName)
		hint.text = "دور %s…" % who
	if turn_changed:
		_turn_transition()
	last_turn_seat = int(st.currentTurnSeat)

## زر أيقونة دائري ذهبي مملوء (W5): منطقة لمس 48dp كاملة (UI.TOUCH).
func _icon_btn(kind: String, cb: Callable, tip: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(ICON_BTN, ICON_BTN)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = tip
	b.add_theme_stylebox_override("normal", UI.grad_box(UI.SURFACE_RAISED, UI.SURFACE_DEEP, RAD_ICON, UI.GOLD, FRAME_NORMAL + 1))
	b.add_theme_stylebox_override("hover", UI.grad_box(Color(0.16, 0.14, 0.09), UI.SURFACE_DEEP, RAD_ICON, UI.GOLD_L, FRAME_SELECTED))
	b.add_theme_stylebox_override("pressed", UI.grad_box(Color(0.2, 0.17, 0.08), Color(0.1, 0.09, 0.05), RAD_ICON, UI.GOLD_L, FRAME_PRESSED))
	b.add_theme_stylebox_override("disabled", UI.grad_box(Color(0.12, 0.11, 0.09), Color(0.08, 0.07, 0.06), RAD_ICON, Color(UI.GOLD, 0.25), FRAME_DISABLED))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic := ActionIcon.new(kind)
	# مرحلة إعادة التصميم 1: توحيد الحجم البصري للأيقونة مع أزرار النص —
	# منطقة اللمس تبقى 144u كاملة، والرسم يُحشى 30u من كل جهة بدل ملء الزر.
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = ICON_INSET
	ic.offset_top = ICON_INSET
	ic.offset_right = -ICON_INSET
	ic.offset_bottom = -ICON_INSET
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.pressed.connect(func(): Fx.tap(); cb.call())
	UI._bind_press(b)
	return b

## عدّ النقاط التصاعدي 500ms (W6): يعرض الأرقام وهي تتغير من القديم إلى الجديد.
func _set_score(my_sc: int, their_sc: int, round_no: int, four: bool) -> void:
	var target := int(rules_target_score())
	if _disp_my < 0.0:
		_disp_my = float(my_sc)
		_disp_their = float(their_sc)
		_apply_score_text(four, target, round_no)
		return
	if int(_disp_my) == my_sc and int(_disp_their) == their_sc:
		_apply_score_text(four, target, round_no)
		return
	if _score_tw != null and _score_tw.is_valid():
		_score_tw.kill()
	var from_my := _disp_my
	var from_their := _disp_their
	_score_tw = create_tween()
	_score_tw.tween_method(_score_step.bind(my_sc, their_sc, from_my, from_their, four, target, round_no), 0.0, 1.0, 0.5)

func rules_target_score() -> int:
	return int((st.get("rules", {}) as Dictionary).get("targetScore", 100))

func _score_step(p: float, my_t: int, their_t: int, my_f: float, their_f: float, four: bool, target: int, round_no: int) -> void:
	_disp_my = lerpf(my_f, float(my_t), p)
	_disp_their = lerpf(their_f, float(their_t), p)
	_apply_score_text(four, target, round_no)

func _apply_score_text(four: bool, target: int, round_no: int) -> void:
	top_lbl.text = "%s %d  ·  الهدف %d  ·  %s %d\nالجولة %d" % ["نحن" if four else "أنت", int(_disp_my), target, "هم" if four else "الخصم", int(_disp_their), round_no]

## انتقال الدور (منفصل عن نبض الحلقة): تلميح الدور يظهر بفيد 220ms.
func _turn_transition() -> void:
	hint.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(hint, "modulate:a", 1.0, 0.22)

## مرحلة 2: حالة «محدد» لزرَّي الدردشة/الرموز: لوحة مفتوحة = إطار عريض فاتح.
func _toggle_chat() -> void:
	chat_panel.visible = not chat_panel.visible
	_mark_chat_selected()

func _mark_chat_selected() -> void:
	for cb in _chat_btns:
		if is_instance_valid(cb):
			if chat_panel.visible:
				(cb as Button).add_theme_stylebox_override("normal", UI.grad_box(Color(0.30, 0.23, 0.09), Color(0.16, 0.12, 0.05), RAD_ICON, UI.GOLD100, FRAME_SELECTED))
			else:
				(cb as Button).add_theme_stylebox_override("normal", UI.grad_box(UI.SURFACE_RAISED, UI.SURFACE_DEEP, RAD_ICON, UI.GOLD, FRAME_NORMAL + 1))

func _actions() -> void:
	UI.clear(act_row)
	UI.clear(side_row)
	side_row.visible = false
	# T2: زر الميكروفون أُزيل — لا ميزة صوتية خلفه (انظر docs/phase2/FUTURE_VOICE_CHAT.md).
	# الصف الآن: دردشة، رمز تعبيري، سحب، تمرير.
	_chat_btns = [
		_icon_btn("chat", _toggle_chat, "دردشة"),
		_icon_btn("emoji", _toggle_chat, "رموز تعبيرية"),
	]
	for cb in _chat_btns:
		act_row.add_child(cb)
	_mark_chat_selected()
	if st.is_empty() or str(st.status) != "playing":
		_apply_busy()
		return
	var my_turn := _my_turn()
	var rules: Dictionary = st.rules
	var can_draw: bool = my_turn and int(st.boneyardCount) > 0 and not _has_playable()
	var can_pass: bool = my_turn and not _has_playable() and int(st.boneyardCount) == 0
	if int(st.boneyardCount) > 0 or (str(st.system) == "draw" and int(rules.playerCount) == 2):
		# W8: نص مختصر + قصّ النص + خط 34 — النص الكامل «اسحب من المخزون (14)» بخط 40
		# كان يطلب 450 وحدة فيتجاوز الصف ويُقصّ زر التمرير خارج الشاشة (64 وحدة).
		var d := UI.btn("اسحب (%d)" % int(st.boneyardCount), _draw, "secondary", 90)
		d.disabled = not can_draw
		d.clip_text = true
		d.add_theme_font_size_override("font_size", FS_TITLE_S)
		_mark_action_state(d, can_draw)
		act_row.add_child(d)
	var p := UI.btn("مرّر الدور", _pass, "secondary", 90)
	p.disabled = not can_pass
	p.clip_text = true
	p.add_theme_font_size_override("font_size", FS_TITLE_S)
	_mark_action_state(p, can_pass)
	act_row.add_child(p)
	if selected >= 0 and my_turn:
		var t: Array = st.yourHand[selected]
		var sides := _fits(t)
		if sides.size() == 2:
			side_row.visible = true
			side_row.add_child(UI.btn("ضعه يسار اللوح", func(): _play(t, "left", selected), "primary", 90))
			side_row.add_child(UI.btn("ضعه يمين اللوح", func(): _play(t, "right", selected), "primary", 90))
	_apply_busy()

## مرحلة إعادة التصميم 2: حالات زر الإجراء الخمس، بلا اعتماد على اللون وحده:
## عادي/متاح: إطار ذهبي عريض FRAME_SELECTED ونص GOLD100.
## مضغوط: إطار FRAME_PRESSED وخلفية أفتح (إضافة لحركة الضغط في UI._bind_press).
## معطّل: إطار FRAME_DISABLED باهت ونص شفاف ALPHA_DISABLED.
## قيد التنفيذ (busy): تعطيل مؤقت + تعتيم ALPHA_PROGRESS عبر _set_busy.
## محدد: لا ينطبق على أزرار الإجراء (لحظية)؛ يطبق على الحجر وأزرار الأيقونة.
func _mark_action_state(b: Button, enabled: bool) -> void:
	if enabled:
		b.add_theme_stylebox_override("normal", UI.grad_box(Color(0.30, 0.23, 0.09), Color(0.16, 0.12, 0.05), RAD_BTN, UI.GOLD_L, FRAME_SELECTED))
		b.add_theme_stylebox_override("hover", UI.grad_box(Color(0.36, 0.28, 0.11), Color(0.19, 0.15, 0.06), RAD_BTN, UI.GOLD100, FRAME_SELECTED))
		b.add_theme_stylebox_override("pressed", UI.grad_box(Color(0.42, 0.33, 0.13), Color(0.22, 0.17, 0.07), RAD_BTN, UI.GOLD100, FRAME_PRESSED))
		b.add_theme_color_override("font_color", UI.GOLD100)
		b.add_theme_color_override("font_pressed_color", UI.GOLD100)
	else:
		b.add_theme_stylebox_override("disabled", UI.grad_box(Color(0.12, 0.11, 0.09), Color(0.08, 0.07, 0.06), RAD_BTN, Color(UI.GOLD, 0.25), FRAME_DISABLED))
		b.add_theme_color_override("font_disabled_color", Color(UI.GOLD_L, ALPHA_DISABLED))

## مرحلة 2: حالة «قيد التنفيذ» مربوطة بـbusy القائمة فقط (لا تغيير منطق):
## أثناء إرسال إجراء تُعطَّل أزرار الصف وتُعتَّم، وعند الانتهاء يُعاد بناؤها.
func _set_busy(v: bool) -> void:
	busy = v
	if act_row == null:
		return
	if v:
		_apply_busy()
	elif not st.is_empty():
		_actions()

## إصلاح تحقق المرحلة 2: إعادة رسم (match:state أثناء busy) كانت تعيد بناء
## الأزرار متاحة رغم busy=true. تُعاد الحالة على الأزرار المبنية حديثًا في
## نهاية _actions() (ومسار العودة المبكرة) ما دام busy قائمًا.
func _apply_busy() -> void:
	if not busy or act_row == null:
		return
	for row in [act_row, side_row]:
		if row == null:
			continue
		for c in row.get_children():
			if c is Button:
				(c as Button).disabled = true
				(c as Control).modulate.a = ALPHA_PROGRESS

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
		_play(t, sides[0], i)
		return
	var was_selected := selected == i
	selected = -1 if was_selected else i
	if not was_selected:
		Fx.play("pickup")
	_render()

func _play(t: Array, side: String, idx := -1) -> void:
	if busy:
		return
	_set_busy(true)
	# الحجر الشبح 0.6 قبل قبول الخادم (W6) — معاينة غير مؤكدة، لا تغيّر حالة اللوح
	_show_ghost(t, side)
	var r := await Net.req("match:play", {"code": code, "tile": [int(t[0]), int(t[1])], "side": side, "seq": Net.next_seq()})
	_set_busy(false)
	selected = -1
	_hide_ghost()
	if r.ok:
		Fx.play("place")
		Fx.buzz(25)
	else:
		app.toast(r.error, "error")
		# اهتزاز الرفض ±6dp (18 وحدة) خلال 160ms ثم إعادة الرسم
		if idx >= 0 and idx < hand_flow.get_child_count():
			var tile := hand_flow.get_child(idx) as Control
			var x0: float = tile.position.x
			var sh := create_tween()
			sh.tween_property(tile, "position:x", x0 + 18.0, 0.05)
			sh.tween_property(tile, "position:x", x0 - 18.0, 0.05)
			sh.tween_property(tile, "position:x", x0, 0.06)
			await sh.finished
		_render()

## الحجر الشبح: نسخة شفافة 0.6 عند موضع اللعب المقصود، تُزال عند الرفض أو عند وصول الحالة.
func _show_ghost(t: Array, side: String) -> void:
	_hide_ghost()
	var bv := board_flow as BoardView
	if bv == null or bv._slot_rects.is_empty():
		return
	var dbl := int(t[0]) == int(t[1])
	# مرحلة 3: الشبح بمقاس حجر اللوح الفعلي واتجاه خانة الطرف (الدبل عرضي عليها)
	var slot0: Rect2 = bv._slot_rects[0] if side == "left" else bv._slot_rects[1]
	# إصلاح تحقق مرحلة 3: ترتيب نصفَي الشبح — القيمة المطابقة مواجهة لطرف
	# السلسلة دائماً (يمين/يسار، أفقي/عمودي، وبما يشمل خانة منعطفة):
	# اتجاه الابتعاد عن حجر الطرف يحدد أي نصف يقابله. رسم فقط؛ ترتيب
	# الحجر في الطلب والقواعد دون أي تغيير.
	var end_rect: Rect2 = bv._tile_rects[0] if side == "left" else bv._tile_rects[bv._tile_rects.size() - 1]
	var horiz := (slot0.size.x >= slot0.size.y) != dbl
	var match_v := int(st.get("leftEnd" if side == "left" else "rightEnd", t[0]))
	var other_v := int(t[1]) if int(t[0]) == match_v else int(t[0])
	var away := slot0.get_center() - end_rect.get_center()
	var axis := Vector2.RIGHT if horiz else Vector2.DOWN
	var va := match_v if away.dot(axis) >= 0.0 else other_v
	var vb := other_v if va == match_v else match_v
	var g := TileView.new().setup(va, vb, horiz, bv.tw)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.modulate.a = 0.6
	var slot: Rect2 = bv._slot_rects[0] if side == "left" else bv._slot_rects[1]
	# إصلاح تحقق مرحلة 3: موضع الشبح داخل حدود اللوح بالكامل وبلا تداخل
	# مع الأحجار أو الشارة أو المخزون — بحث أقرب موضع صالح لمركز الخانة
	# (كل الفروع: عادي/دبل × يسار/يمين) بدل إزاحة قد تخرجه من الحد.
	var reserved: Array[Rect2] = []
	var badge := badge_lbl.get_parent() as Control
	if badge != null:
		reserved.append(Rect2(badge.global_position - bv.global_position, badge.size))
	if stock_box.visible:
		reserved.append(Rect2(stock_box.global_position - bv.global_position, stock_box.size))
	# بحث بمقاس كامل أولاً قرب الخانة؛ فإن لم يتسع (دبل عرضي عند حد سفلي
	# مزدحم) صُغّر الشبح تدريجياً حتى 50% بدل نقله بعيداً عن الطرف.
	var base_size := g.size
	var placed := false
	for sc in [1.0, 0.9, 0.8, 0.7, 0.6, 0.5]:
		g.pivot_offset = Vector2.ZERO
		g.scale = Vector2(sc, sc)
		var gsz: Vector2 = base_size * float(sc)
		var pref := slot.get_center() - gsz / 2.0
		var lo := Vector2(4, 4)
		var hi := bv.size - gsz - Vector2(4, 4)
		pref.x = clampf(pref.x, lo.x, maxf(lo.x, hi.x))
		pref.y = clampf(pref.y, lo.y, maxf(lo.y, hi.y))
		var cands: Array[Vector2] = [pref]
		var gy := lo.y
		while gy <= hi.y:
			var gx := lo.x
			while gx <= hi.x:
				if Vector2(gx, gy).distance_to(pref) <= bv.tw * 2.0:
					cands.append(Vector2(gx, gy))
				gx += 6.0
			gy += 6.0
		cands.sort_custom(func(a: Vector2, b: Vector2) -> bool:
			return a.distance_squared_to(pref) < b.distance_squared_to(pref))
		for pos in cands:
			var gr := Rect2(pos, gsz)
			var hit := false
			for r in bv._tile_rects:
				if gr.intersects(r):
					hit = true
					break
			if not hit:
				for r in reserved:
					if gr.intersects(r):
						hit = true
						break
			if not hit:
				g.position = pos
				placed = true
				break
		if placed:
			break
	if not placed:
		# حل أخير موثق: أصغر مقاس محصور داخل الحدود عند مركز الخانة
		g.pivot_offset = Vector2.ZERO
		g.scale = Vector2(0.5, 0.5)
		var gsz2: Vector2 = base_size * 0.5
		g.position = Vector2(
			clampf(slot.get_center().x - gsz2.x / 2.0, 4.0, maxf(4.0, bv.size.x - gsz2.x - 4.0)),
			clampf(slot.get_center().y - gsz2.y / 2.0, 4.0, maxf(4.0, bv.size.y - gsz2.y - 4.0)))
	bv.add_child(g)
	_ghost = g

func _hide_ghost() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null

## T1: مفتاح نتيجة المباراة الحالية لصوت النتيجة (رمز الغرفة + محتوى النتيجة).
func _result_sound_key() -> String:
	return str(code) + "|" + str(Net.last_result)

## نافذة نهاية المباراة فوق الطاولة (قرار ملزم 2): لا تنقّل ولا تغيير في حالة المباراة.
func show_end_overlay() -> void:
	var r: Dictionary = Net.last_result
	var me := str(Net.user.id)
	var win := false
	var pc := (r.get("players", []) as Array).size()
	var my_side := 0
	for p in r.get("players", []):
		if str(p.id) == me:
			my_side = int(p.seat) if pc == 2 else int(p.seat) % 2
			if str(p.result) == "WIN":
				win = true
	var us := 0
	var them := 0
	for p in r.get("players", []):
		var sd := int(p.seat) if pc == 2 else int(p.seat) % 2
		if sd == my_side:
			us = int(p.finalScore)
		else:
			them = int(p.finalScore)
	var title := ("فزتم!" if pc == 4 else "فزت!") if win else "انتهت المباراة"
	var sub := ("مبروك لك!" if win else "حظ أوفر، العبها مرة ثانية")
	var reason := str(r.get("winReason", ""))
	if reason == "domino":
		sub += " — انتهت بدومينو"
	elif reason == "blocked":
		sub += " — اللعب مقفل"
	elif reason == "score":
		sub += " — وصل الهدف"
	var ov := WinOverlay.new(win, title, sub, "%d : %d" % [us, them], us)
	add_child(ov)
	# T1: صوت النتيجة من هنا فقط (المالك الوحيد) — عبر Fx.play_result المُحصَّن
	# ضد التكرار؛ شاشة النتائج تستدعيه بنفس المفتاح فيُتجاهل.
	Fx.play_result(win, _result_sound_key())
	ov.rematch_pressed.connect(func():
		var rr := await Net.req("match:rematch", {"code": code})
		if rr.ok:
			app.toast("بانتظار بقية اللاعبين…", "ok")
		else:
			app.toast(rr.error, "error"))
	ov.result_pressed.connect(func(): app.go("result", {}, true))
	ov.home_pressed.connect(func():
		await Net.req("room:leave", {"code": code})
		Net.lobby = {}
		Net.match_state = {}
		app.reset_to("home"))

func _draw() -> void:
	if busy:
		return
	_set_busy(true)
	var r := await Net.req("match:draw", {"code": code, "seq": Net.next_seq()})
	_set_busy(false)
	if r.ok:
		Fx.play("draw")
	else:
		app.toast(r.error, "error")

func _pass() -> void:
	if busy:
		return
	_set_busy(true)
	var r := await Net.req("match:pass", {"code": code, "seq": Net.next_seq()})
	_set_busy(false)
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
		timer_pill.visible = false
		return
	timer_pill.visible = true
	var left := (float(st.turnDeadlineAt) - Net.server_now_ms()) / 1000.0
	timer_lbl.text = "الوقت %d" % maxi(0, int(ceil(left))) if left < 100000 else ""
	# عرض فقط: الحبة تتحول إلى الأحمر عند 5 ثوانٍ أو أقل — لا تغيير في منطق المؤقت
	var danger := left <= 5.0
	if _turn_ring != null and is_instance_valid(_turn_ring):
		_turn_ring.danger = danger
	if danger != _timer_danger:
		_timer_danger = danger
		timer_lbl.add_theme_color_override("font_color", UI.DANGER if danger else UI.GOLD_L)
		# T6: نفس التدرج في حالة الخطر، بحد أحمر وشريط سفلي داكن
		if danger:
			timer_pill.add_theme_stylebox_override("panel", UI.grad_box(Color(0.28, 0.10, 0.06), Color(0.14, 0.06, 0.04), RAD_TIMER, UI.DANGER, FRAME_SELECTED - 1, Color(0, 0, 0, 0.55)))
		else:
			timer_pill.add_theme_stylebox_override("panel", UI.grad_box(UI.SURFACE_RAISED, UI.SURFACE_DEEP, RAD_TIMER, Color(UI.GOLD, 0.5), FRAME_NORMAL, Color(0, 0, 0, 0.55)))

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
			var l := UI.lbl("%s: %s" % [str(d.from), str(d.body)], FS_TITLE_S, UI.IVORY)
			var p := PanelContainer.new()
			p.add_child(l)
			chat_toast.add_child(p)
			Fx.play("msg")
			var t := create_tween()
			t.tween_interval(3.0)
			t.tween_property(p, "modulate:a", 0.0, 0.4)
			t.tween_callback(p.queue_free)


## بطاقة خصم/شريك: أفاتار + اسم + نقاط + أحجار مصغرة + شارة الفريق + شارة الدور.
## مرحلة إعادة التصميم 1: البطاقة العلوية أفقية مدمجة (كانت عمودية بارتفاع
## ~270u وفراغ كبير) — أفاتار | اسم+حالة | نقاط+أحجار+مصغرات، بارتفاع ~124u.
## بطاقات الجوانب (4 لاعبين، عرض 220u) تبقى عمودية لكن مضغوطة.
func _opponent_card(p: Dictionary, nm: String, turn: bool, same_team: bool, cnt: String, av: PanelContainer, side_card := false) -> PanelContainer:
	var avc: Color = UI.GOLD_L if turn else (UI.GREEN if same_team else UI.GOLD)
	var c := PanelContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# T6: بطاقة الخصم/الشريك بتدرج + شريط سفلي داكن (ليست مسطحة بإطار فقط)
	if turn:
		c.add_theme_stylebox_override("panel", UI.grad_box(Color(0.24, 0.19, 0.08), Color(0.12, 0.10, 0.05), RAD_CARD, avc, FRAME_SELECTED, UI.GOLD600))
	else:
		c.add_theme_stylebox_override("panel", UI.grad_box(UI.SURFACE_RAISED, UI.SURFACE_DEEP, RAD_CARD, avc if same_team else Color(UI.GOLD, 0.2), FRAME_NORMAL, Color(0, 0, 0, 0.55)))
	if not p.connected:
		c.modulate.a = ALPHA_PROGRESS  # منقطع: تعتيم واضح إضافة للنص الأحمر
	var bk := HBoxContainer.new()
	bk.layout_direction = Control.LAYOUT_DIRECTION_LTR
	bk.alignment = BoxContainer.ALIGNMENT_CENTER
	bk.add_theme_constant_override("separation", 3)
	for _i in mini(int(p.tileCount), 9):
		var tv := TileView.new().setup(0, 0, false, MINI_TILE_W)
		tv.back = true
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bk.add_child(tv)
	# شارة الفريق (المواصفات §9): درع للفريق، معيّن للخصوم
	var team_txt := "🛡 فريقك" if same_team else "◆ خصم"
	if turn:
		team_txt += " · دوره الآن"
	if side_card:
		var cv := UI.vbox(SP_XS)
		c.add_child(cv)
		cv.add_child(av)
		var nl := UI.lbl(nm, FS_BODY, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true)
		nl.autowrap_mode = TextServer.AUTOWRAP_OFF
		nl.clip_text = true
		cv.add_child(nl)
		var tl := UI.lbl(team_txt, FS_CAPTION, UI.GOLD_L if turn else (UI.GREEN if same_team else UI.MUTED), HORIZONTAL_ALIGNMENT_CENTER, true)
		tl.autowrap_mode = TextServer.AUTOWRAP_OFF
		tl.clip_text = true
		cv.add_child(tl)
		# سطرا نقاط/أحجار منفصلان: السطر الواحد الطويل كان يفرض عرض العمود
		# (~300u) ويخنق الطاولة في الأربعة رغم حد العمود الأدنى.
		var sl := UI.lbl("%d نقطة" % int(p.score), FS_BODY_S, UI.GOLD_L if p.connected else UI.RED, HORIZONTAL_ALIGNMENT_CENTER, true)
		sl.autowrap_mode = TextServer.AUTOWRAP_OFF
		sl.clip_text = true
		cv.add_child(sl)
		var cl := UI.lbl(cnt, FS_CAPTION, UI.MUTED if p.connected else UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
		cl.autowrap_mode = TextServer.AUTOWRAP_OFF
		cl.clip_text = true
		cv.add_child(cl)
		cv.add_child(bk)
		return c
	var row := UI.hbox(SP_L + SP_XS)
	c.add_child(row)
	row.add_child(av)
	var name_col := UI.vbox(SP_XS)
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var nl2 := UI.lbl(nm, FS_TITLE_S, UI.IVORY, HORIZONTAL_ALIGNMENT_LEFT, true)
	nl2.autowrap_mode = TextServer.AUTOWRAP_OFF
	nl2.clip_text = true
	name_col.add_child(nl2)
	var tl2 := UI.lbl(team_txt, FS_BODY_S, UI.GOLD_L if turn else (UI.GREEN if same_team else UI.MUTED), HORIZONTAL_ALIGNMENT_LEFT, true)
	tl2.autowrap_mode = TextServer.AUTOWRAP_OFF
	tl2.clip_text = true
	name_col.add_child(tl2)
	row.add_child(name_col)
	var score_col := UI.vbox(SP_XS)
	score_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sl2 := UI.lbl("%d نقطة · %s" % [int(p.score), cnt], FS_BODY_L, UI.GOLD_L if p.connected else UI.RED, HORIZONTAL_ALIGNMENT_LEFT, true)
	sl2.autowrap_mode = TextServer.AUTOWRAP_OFF
	sl2.clip_text = true
	score_col.add_child(sl2)
	score_col.add_child(bk)
	row.add_child(score_col)
	return c