class_name BoardView
extends Control
## لوح الدومينو: سلسلة واحدة متصلة بتعرجات وانعطافات قائمة طبيعية
## (مرحلة 3): تتقدم أفقياً ثم تنعطف عمودياً بحجر واحد وتعود بالاتجاه
## المعاكس، والدبل عرضي على المسار. الرسم منفصل عن منطق اللعب: الترتيب
## واتجاه القيم والطرفان كما في board دون أي تغيير.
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
## مرحلة 3: هندسة السلسلة المحسوبة (للمعاينة/الشبح والتحقق): مستطيل واتجاه
## كل حجر بترتيب board، ومدخل/اتجاه الحجر التالي عند الطرف الأيمن.
var _tile_rects: Array[Rect2] = []
var _tile_dirs: Array[Vector2] = []
var _next_entry := Vector2.ZERO
var _next_dir := Vector2.RIGHT
var _prev_exit := Vector2.ZERO
var _prev_perp := 0.0
var _next_vert := false
var _dh := 1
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

## مستطيل حجر عند مدخل E واتجاه d: العادي طوله 2u على المسار وعرضه u،
## والدبل عرضي: طوله u على المسار وعرضه 2u عمودياً (متمركز على المسار).
func _tile_rect(e: Vector2, d: Vector2, dbl: bool, u: float) -> Rect2:
	var length := u if dbl else u * 2.0
	var perp := u * 2.0 if dbl else u
	var p := Vector2(-d.y, d.x)
	var pts := [e + p * perp / 2.0, e - p * perp / 2.0,
		e + d * length + p * perp / 2.0, e + d * length - p * perp / 2.0]
	var r := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r

## مدخل حجر منعطف: بجانب النصف الأخير من الحجر السابق، بفاصل GAP عن جانبه.
func _turn_entry(exit_pt: Vector2, d: Vector2, d2: Vector2, prev_perp: float, u: float) -> Vector2:
	return exit_pt - d * u / 2.0 + d2 * (prev_perp / 2.0 + GAP)

## محاكاة مسار السلسلة كاملة عند مقاس حجر u وعرض منطقة w (دون رسم):
## تقدم أفقي، فإذا لم يتسع الحجر التالي انعطاف عمودي بحجر واحد ثم عودة
## بالاتجاه الأفقي المعاكس. يعيد المستطيلات/الاتجاهات وإطارها المحيط.
func _simulate(u: float, w: float) -> Dictionary:
	var rects: Array[Rect2] = []
	var dirs: Array[Vector2] = []
	var d := Vector2.RIGHT
	var dh := 1
	var vert := false
	var e := Vector2.ZERO
	var prev_exit := Vector2.ZERO
	var prev_perp := u
	var row_y := 0.0
	for i in board.size():
		var t: Array = board[i].tile
		var dbl := int(t[0]) == int(t[1])
		if i > 0 and not vert:
			var r0 := _tile_rect(e, d, dbl, u)
			if r0.end.x > w - u / 2.0 or r0.position.x < u / 2.0:
				e = _turn_entry(prev_exit, d, Vector2.DOWN, prev_perp, u)
				d = Vector2.DOWN
				vert = true
		var r := _tile_rect(e, d, dbl, u)
		rects.append(r)
		dirs.append(d)
		var length := u if dbl else u * 2.0
		prev_perp = u * 2.0 if dbl else u
		prev_exit = e + d * length
		if vert:
			var d2 := Vector2(-dh, 0)
			dh = -dh
			e = _turn_entry(prev_exit, d, d2, prev_perp, u)
			# إصلاح تحقق مرحلة 3: مسافة صفوف دنيا 2u+GAP دائماً — الدبل
			# المنعطف كان يقرّب الصف التالي فيتداخل مع دبلات الصف السابق.
			e.y = maxf(e.y, row_y + u * 2.0 + GAP)
			row_y = e.y
			d = d2
			vert = false
		else:
			e = prev_exit + d * GAP
	var bbox := rects[0]
	for r in rects:
		bbox = bbox.merge(r)
	return {"rects": rects, "dirs": dirs, "bbox": bbox,
		"next_entry": e, "next_dir": d, "prev_exit": prev_exit,
		"prev_perp": prev_perp, "next_vert": vert, "dh": dh}

func _has_overlap(rects: Array) -> bool:
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if (rects[i] as Rect2).intersects(rects[j]):
				return true
	return false

## إصلاح تحقق مرحلة 3: منطقتا شارة النظام (أعلى يمين) والمخزون (أسفل
## يسار) في إحداثيات اللوح، مطابقة لهندسة التراكب في match.gd (قياس فعلي:
## شارة 228×77 عند (w-238,6)، مخزون 289×84 عند (14,h-80)). تُحجز في
## اختبار الملاءمة حتى لا تُحجب نقاط الأحجار خلفهما.
func _reserved(view: Vector2) -> Array[Rect2]:
	return [Rect2(view.x - 238.0, 6.0, 240.0, 80.0),
		Rect2(14.0, view.y - 80.0, 292.0, 84.0)]

func _hits_any(r: Rect2, rects: Array) -> bool:
	for t in rects:
		if r.intersects(t):
			return true
	return false

## إزاحة تضع السلسلة داخل الحدود وبلا مساس بالمناطق المحجوزة، الأقرب
## للتوسيط. تعيد Vector2.INF إن لم توجد إزاحة صالحة عند هذا المقاس.
func _fit_offset(bbox: Rect2, rects: Array, view: Vector2) -> Vector2:
	var lo := Vector2(SLOT_INSET, SLOT_INSET) - bbox.position
	var hi := view - Vector2(SLOT_INSET, SLOT_INSET) - bbox.end
	if hi.x < lo.x or hi.y < lo.y:
		return Vector2.INF
	var center := Vector2((view.x - bbox.size.x) / 2.0,
		maxf(SLOT_INSET, (view.y - bbox.size.y) / 2.0)) - bbox.position
	center.x = clampf(center.x, lo.x, hi.x)
	center.y = clampf(center.y, lo.y, hi.y)
	var reserved := _reserved(view)
	var xs: Array[float] = [center.x, lo.x, hi.x]
	var ys: Array[float] = [center.y, lo.y, hi.y]
	var gx := lo.x
	while gx <= hi.x:
		xs.append(gx)
		gx += 12.0
	var gy := lo.y
	while gy <= hi.y:
		ys.append(gy)
		gy += 12.0
	var cands: Array[Vector2] = []
	for x in xs:
		for y in ys:
			cands.append(Vector2(x, y))
	cands.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(center) < b.distance_squared_to(center))
	for off in cands:
		var ok := true
		for r in rects:
			if _hits_any(Rect2(r.position + off, r.size), reserved):
				ok = false
				break
		if ok:
			return off
	return Vector2.INF

func _relayout() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_tile_rects.clear()
	_tile_dirs.clear()
	if size.x < 100.0 or board.is_empty():
		custom_minimum_size.y = 0
		return
	# مرحلة 3: أكبر مقاس حجر (72 نزولاً) تتسع به السلسلة المتصلة داخل
	# المنطقة عرضاً وارتفاعاً دون قص أو تمرير؛ السلاسل الطويلة تصغر قليلاً.
	# منطقة العرض الفعلية هي نافذة التمرير لا حجم المحتوى (الذي يتمدد معه)
	var view := size
	var par := get_parent()
	if par is ScrollContainer:
		view = (par as Control).size
	var avail := Vector2(view.x - SLOT_INSET * 2.0, view.y - SLOT_INSET * 2.0)
	# إصلاح تحقق مرحلة 3: لا يُقبل fallback متداخل أبداً — البحث ينزل
	# بالمقاس حتى 16، والملاءمة تشمل الحدود والمناطق المحجوزة (شارة/مخزون).
	var sim: Dictionary = {}
	var u := TILE_W
	var off := Vector2.INF
	while u >= 16.0:
		sim = _simulate(u, avail.x)
		var bb: Rect2 = sim.bbox
		if bb.size.x <= avail.x and bb.size.y <= avail.y and not _has_overlap(sim.rects):
			off = _fit_offset(bb, sim.rects, view)
			if off != Vector2.INF:
				break
		u -= 2.0
	if u < 16.0:
		# أقصى تصغير: هندسة بلا تداخل بنيوياً؛ توسيط دون حجز كحل أخير موثق
		u = 16.0
		sim = _simulate(u, avail.x)
		var bb2: Rect2 = sim.bbox
		off = Vector2((view.x - bb2.size.x) / 2.0,
			maxf(SLOT_INSET, (view.y - bb2.size.y) / 2.0)) - bb2.position
	tw = u
	var bbox: Rect2 = sim.bbox
	_tile_rects = sim.rects
	_tile_dirs = sim.dirs
	for i in _tile_rects.size():
		_tile_rects[i] = Rect2(_tile_rects[i].position + off, _tile_rects[i].size)
	_next_entry = sim.next_entry + off
	_next_dir = sim.next_dir
	_prev_exit = sim.prev_exit + off
	_prev_perp = sim.prev_perp
	_next_vert = sim.next_vert
	_dh = sim.dh
	for i in board.size():
		var t: Array = board[i].tile
		var a := int(t[0])
		var b := int(t[1])
		var dbl := a == b
		var d: Vector2 = _tile_dirs[i]
		# اتجاه القيم: النصف المتصل بالسابق أولاً على المسار دائماً.
		var horiz := (d.x != 0.0) != dbl
		var va := a
		var vb := b
		if not dbl and (d == Vector2.LEFT or d == Vector2.UP):
			va = b
			vb = a
		var tv := TileView.new().setup(va, vb, horiz, tw)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.position = _tile_rects[i].position
		tv.size = _tile_rects[i].size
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
	custom_minimum_size.y = bbox.size.y + SLOT_INSET * 2.0
	_update_slots()

## موضعا اللعب: امتداد المسار نفسه عند الطرفين (يساراً قبل أول حجر بعكس
## اتجاهه، ويميناً بعد آخر حجر بمتابعة المسار أو انعطافه عند الحد).
func _update_slots() -> void:
	_slot_rects.clear()
	if board.is_empty() or _tile_rects.is_empty():
		queue_redraw()
		return
	var d0: Vector2 = _tile_dirs[0]
	var first: Rect2 = _tile_rects[0]
	var entry0 := first.get_center() - d0 * ((tw if int(board[0].tile[0]) == int(board[0].tile[1]) else tw * 2.0) / 2.0)
	var left := _tile_rect(entry0 - d0 * GAP, -d0, false, tw)
	var right := _tile_rect(_next_entry, _next_dir, false, tw)
	if not _next_vert and (right.end.x > size.x - SLOT_INSET or right.position.x < SLOT_INSET):
		var te := _turn_entry(_prev_exit, _next_dir, Vector2.DOWN, _prev_perp, tw)
		right = _tile_rect(te, Vector2.DOWN, false, tw)
	left = _fit_slot(left, first)
	right = _fit_slot(right, _tile_rects[_tile_rects.size() - 1])
	_slot_rects = [left, right]
	queue_redraw()

## خانة طرف داخل الحدود وبلا تداخل مع الأحجار: الامتداد الطبيعي أولاً،
## فإن ضاقت الجهة انعطفت الخانة أسفل حجر الطرف أو أعلاه، وإلا حُصرت.
func _fit_slot(primary: Rect2, end_tile: Rect2) -> Rect2:
	var cands := [primary,
		Rect2(Vector2(end_tile.get_center().x - tw, end_tile.end.y + GAP), Vector2(tw * 2.0, tw)),
		Rect2(Vector2(end_tile.get_center().x - tw, end_tile.position.y - GAP - tw), Vector2(tw * 2.0, tw)),
		Rect2(Vector2(end_tile.end.x + GAP, end_tile.get_center().y - tw / 2.0), Vector2(tw * 2.0, tw)),
		Rect2(Vector2(end_tile.position.x - GAP - tw * 2.0, end_tile.get_center().y - tw / 2.0), Vector2(tw * 2.0, tw))]
	var reserved := _reserved(size)
	for r in cands:
		r.position.x = clampf(r.position.x, SLOT_INSET, maxf(SLOT_INSET, size.x - r.size.x - SLOT_INSET))
		r.position.y = clampf(r.position.y, SLOT_INSET, maxf(SLOT_INSET, size.y - r.size.y - SLOT_INSET))
		if not _hits_any(r, _tile_rects) and not _hits_any(r, reserved):
			return r
	var r := primary
	r.position.x = clampf(r.position.x, SLOT_INSET, maxf(SLOT_INSET, size.x - r.size.x - SLOT_INSET))
	r.position.y = clampf(r.position.y, SLOT_INSET, maxf(SLOT_INSET, size.y - r.size.y - SLOT_INSET))
	return r
