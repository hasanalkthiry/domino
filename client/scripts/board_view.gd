class_name BoardView
extends Control
## لوح الدومينو على شكل ثعبان: الصف الأول يمين، والثاني يسار، وهكذا. الدبل عمودي.
var board: Array = []
# مرحلة إعادة تصميم شاشة اللعب 1: حجر اللوح 62→72u لوضوح الأطراف واستغلال
# مساحة الطاولة المستردة من بطاقة الخصم والمؤقت؛ فاصل الأحجار 4→6u.
# مرحلة 2: ثوابت نظام المكونات للوح (تطابق BOARD_TILE_W في match.gd).
const TILE_W := 72.0
const GAP := 6.0
const SLOT_GAP := 10.0    # بعد خانة اللعب عن طرف السلسلة
const SLOT_INSET := 4.0   # حصر الخانة داخل حدود منطقة اللوح
const SLOT_FRAME := 3.5   # سماكة إطار خانة اللعب (حالة متاح/محدد)
var tw := TILE_W
## آخر حجر وُضع (لحركة الاستقرار W6): يُكتشف بمقارنة اللوح السابق بالجديد.
var _prev_board: Array = []
var _placed_tile: Array = []
## موضعا اللعب المتاحان (W2/W4): مستطيلان متقطعان متوهجان عند طرفي السلسلة.
var show_slots := false
var _slot_rects: Array[Rect2] = []
var _pulse := 0.0

func _process(dt: float) -> void:
	if show_slots:
		_pulse += dt
		queue_redraw()

func _draw() -> void:
	if not show_slots:
		return
	var glow_a := 0.35 + 0.25 * sin(_pulse * 3.0)
	for r in _slot_rects:
		# توهج خلفي عريض ثم خط ذهبي متقطع
		_draw_dashed_rect(r.grow(6), Color(0.91, 0.74, 0.41, glow_a * 0.5), 10.0)
		_draw_dashed_rect(r, Color(0.91, 0.74, 0.41, 0.95), SLOT_FRAME)

func _draw_dashed_rect(r: Rect2, col: Color, w: float) -> void:
	var dash := 14.0
	var gap := 9.0
	var edges := [
		[r.position, Vector2(r.end.x, r.position.y)],
		[Vector2(r.end.x, r.position.y), r.end],
		[r.end, Vector2(r.position.x, r.end.y)],
		[Vector2(r.position.x, r.end.y), r.position],
	]
	for e in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var dir := (b - a).normalized()
		var total := a.distance_to(b)
		var d := 0.0
		while d < total:
			var p0 := a + dir * d
			var p1 := a + dir * minf(d + dash, total)
			draw_line(p0, p1, col, w, true)
			d += dash + gap

func _init() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	resized.connect(_relayout)

func set_board(b: Array) -> void:
	_placed_tile = []
	if not _prev_board.is_empty() and b.size() > _prev_board.size():
		var prev_counts := {}
		for e in _prev_board:
			var k := str(e.tile)
			prev_counts[k] = int(prev_counts.get(k, 0)) + 1
		for e in b:
			var k := str(e.tile)
			if int(prev_counts.get(k, 0)) > 0:
				prev_counts[k] = int(prev_counts[k]) - 1
			else:
				_placed_tile = e.tile
				break
	_prev_board = b.duplicate(true)
	board = b
	_relayout()

func _relayout() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var width := size.x
	if width < 100.0 or board.is_empty():
		custom_minimum_size.y = 0
		return
	var row_h := tw * 2.0 + 12.0
	# توزيع الأحجار على الصفوف
	var rows: Array = []
	var cur: Array = []
	var cursor := 0.0
	for i in board.size():
		var t: Array = board[i].tile
		var w := tw if int(t[0]) == int(t[1]) else tw * 2.0
		if cursor + w > width and not cur.is_empty():
			rows.append(cur)
			cur = []
			cursor = 0.0
		cur.append(i)
		cursor += w + GAP
	rows.append(cur)
	# مرحلة إعادة التصميم 1: توسيط السلسلة عموديًا داخل منطقة الطاولة بدل
	# التصاقها بالأعلى وترك فراغ كبير أسفلها (عندما تتسع المنطقة).
	var content_h := rows.size() * row_h
	var y_off := maxf(0.0, (size.y - content_h) / 2.0)
	for r in rows.size():
		var rev := r % 2 == 1
		var total := 0.0
		for i in rows[r]:
			var t: Array = board[i].tile
			total += (tw if int(t[0]) == int(t[1]) else tw * 2.0) + GAP
		total -= GAP
		var x := (width - total) / 2.0 if rows.size() == 1 else (width - total if rev else 0.0)
		# في الصف المعكوس نرسم من اليمين إلى اليسار
		var ordered: Array = rows[r].duplicate()
		if rev:
			ordered.reverse()
			x = width - total if rows.size() > 1 else x
		var cx := x
		for i in ordered:
			var t: Array = board[i].tile
			var dbl := int(t[0]) == int(t[1])
			var a := int(t[0])
			var b := int(t[1])
			if rev and not dbl:
				a = int(t[1])
				b = int(t[0])
			var tv := TileView.new().setup(a, b, not dbl, tw)
			tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var h := tw * 2.0 if dbl else tw
			tv.position = Vector2(cx, y_off + r * row_h + (row_h - h) / 2.0)
			tv.size = tv.custom_minimum_size
			add_child(tv)
			# حركة الوضع (W6): سفر 220ms + استقرار spring-lite 80ms — للحجر الجديد فقط
			if not _placed_tile.is_empty() and a == int(_placed_tile[0]) and b == int(_placed_tile[1]):
				tv.pivot_offset = tv.size / 2.0
				tv.scale = Vector2(1.08, 1.08)
				tv.modulate.a = 0.6
				var ptw := tv.create_tween()
				ptw.tween_property(tv, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				ptw.parallel().tween_property(tv, "modulate:a", 1.0, 0.22)
				ptw.tween_property(tv, "scale", Vector2(1.04, 1.04), 0.04)
				ptw.tween_property(tv, "scale", Vector2.ONE, 0.08)
				_placed_tile = []
			cx += tv.size.x + GAP
	custom_minimum_size.y = rows.size() * row_h
	_update_slots()

## موضعا اللعب: قبل أول حجر وبعد آخر حجر في السلسلة (حسب موضعهما الفعلي).
func _update_slots() -> void:
	_slot_rects.clear()
	if board.is_empty() or get_child_count() == 0:
		queue_redraw()
		return
	var first: Control = get_child(0)
	var last: Control = get_child(get_child_count() - 1)
	var sw := tw * 2.0
	var sh := tw
	var left := Rect2(first.position - Vector2(sw + SLOT_GAP, 0), Vector2(sw, sh))
	if left.position.x < 4:
		left = Rect2(first.position + Vector2(0, -sh - SLOT_GAP), Vector2(sw, sh))
	var right := Rect2(last.position + Vector2(last.size.x + SLOT_GAP, 0), Vector2(sw, sh))
	if right.end.x > size.x - 4:
		right = Rect2(last.position + Vector2(0, last.size.y + SLOT_GAP), Vector2(sw, sh))
	# مرحلة إعادة التصميم 1: حصر خانتي اللعب داخل حدود منطقة اللوح دائمًا
	# (كانتا تخرجان أعلى/أسفل المنطقة عند امتلاء الصف الأول/الأخير).
	left.position.x = clampf(left.position.x, SLOT_INSET, maxf(SLOT_INSET, size.x - sw - SLOT_INSET))
	left.position.y = clampf(left.position.y, SLOT_INSET, maxf(SLOT_INSET, size.y - sh - SLOT_INSET))
	right.position.x = clampf(right.position.x, SLOT_INSET, maxf(SLOT_INSET, size.x - sw - SLOT_INSET))
	right.position.y = clampf(right.position.y, SLOT_INSET, maxf(SLOT_INSET, size.y - sh - SLOT_INSET))
	_slot_rects = [left, right]
	queue_redraw()
