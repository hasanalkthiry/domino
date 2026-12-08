class_name BoardView
extends Control
## لوح الدومينو على شكل ثعبان: الصف الأول يمين، والثاني يسار، وهكذا. الدبل عمودي.
var board: Array = []
var tw := 62.0

func _init() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	resized.connect(_relayout)

func set_board(b: Array) -> void:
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
		cursor += w + 4.0
	rows.append(cur)
	for r in rows.size():
		var rev := r % 2 == 1
		var total := 0.0
		for i in rows[r]:
			var t: Array = board[i].tile
			total += (tw if int(t[0]) == int(t[1]) else tw * 2.0) + 4.0
		total -= 4.0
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
			tv.position = Vector2(cx, r * row_h + (row_h - h) / 2.0)
			tv.size = tv.custom_minimum_size
			add_child(tv)
			cx += tv.size.x + 4.0
	custom_minimum_size.y = rows.size() * row_h
