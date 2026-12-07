extends Control
## دومينو بشير — Godot. هوية Luxury Classic: طاولة زمردية بإطار جوز، أحجار عاج، ذهبي.

const F_REG := preload("res://fonts/IBMPlexSansArabic-Regular.ttf")
const F_BOLD := preload("res://fonts/IBMPlexSansArabic-Bold.ttf")

const C_BG := Color("12110d")
const C_PANEL := Color("211d17")
const C_LINE := Color("55432c")
const C_GOLD := Color("d6a13d")
const C_GOLD_L := Color("e9bd68")
const C_GOLD_D := Color("8f6a24")
const C_FELT := Color("174b35")
const C_FELT_L := Color("1d5a41")
const C_FELT_D := Color("103624")
const C_IVORY := Color("f1e7d2")
const C_TEXT := Color("f5f0e7")
const C_MUTE := Color("a99f8e")

var scene := "menu"
var game: DominoGame
var sel := -1
var bot_wait := 0.0
var t := 0.0
var turn_left := 30.0
var message := ""
var msg_time := 0.0
var btns: Array = []        # {rect, label, id, enabled, kind}
var hand_rects: Array = []
var end_rects := {}
var muted := false
var snd := {}
var players: Array = []
var prev := {"board": 0, "yard": 0, "turn": -1, "status": "", "round": 0}
var names := ["أنت", "سعد", "فهد", "ناصر"]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_sounds()
	for i in 4:
		var pl := AudioStreamPlayer.new()
		pl.bus = "Master"
		add_child(pl)
		players.append(pl)
	_auto_args()

var demo := false
var shot_prefix := ""
var shot_times: Array = []
var shot_i := 0
var clock := 0.0

func _auto_args() -> void:
	var a := OS.get_cmdline_user_args()
	demo = "--demo" in a
	for x in a:
		if x.begins_with("--shot="): shot_prefix = x.substr(7)
		if x.begins_with("--at="):
			for v in x.substr(5).split(","): shot_times.append(float(v))
	if shot_prefix == "" and not demo: return
	if "--menu" in a: return
	if "--yemeni" in a: start_game(DominoGame.YEMENI)
	else: start_game(DominoGame.CLASSIC)

func start_game(rules: Dictionary) -> void:
	game = DominoGame.new(rules)
	scene = "play"; sel = -1
	_begin_turn()

func _begin_turn() -> void:
	sel = -1
	turn_left = float(game.rules.turn_seconds)
	bot_wait = 0.9
	if game.turn == 0 and game.status == "playing":
		var tip := ""
		if game.legal_tiles(0).is_empty():
			tip = "اسحب من الكومة" if game.can_draw(0) else "ما عندك حجر — مرّر"
		else: tip = "دورك"
		flash(tip)

func flash(m: String) -> void:
	message = m; msg_time = 2.2

func _process(d: float) -> void:
	t += d
	clock += d
	if shot_prefix != "" and shot_i < shot_times.size() and clock >= shot_times[shot_i]:
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [shot_prefix, shot_i])
		shot_i += 1
		if shot_i >= shot_times.size(): get_tree().quit()
	if demo and scene == "play" and game.status == "playing" and game.turn == 0:
		bot_wait -= d
		if bot_wait <= 0.0:
			game.bot_move(0); _after_my_move()
	msg_time = maxf(0.0, msg_time - d)
	if scene == "play" and game.status == "playing":
		if game.turn != 0:
			bot_wait -= d
			if bot_wait <= 0.0:
				var seat := game.turn
				var before := game.board.size()
				game.bot_move(seat)
				if game.status == "playing": _begin_turn()
				else: _on_round_over()
		elif game.rules.turn_seconds > 0:
			turn_left -= d
			if turn_left <= 0.0: _timeout()
	_track_sounds()
	queue_redraw()

func _timeout() -> void:
	var legal := game.legal_tiles(0)
	if game.rules.on_timeout == "auto-play" and not legal.is_empty():
		var tl: Vector2i = legal[0]
		game.play(0, tl, game.legal_sides(tl)[0])
	elif game.can_draw(0): game.draw(0)
	elif game.can_pass(0): game.pass_turn(0)
	else: turn_left = 5.0; return
	_after_my_move()

func _after_my_move() -> void:
	if game.status == "playing": _begin_turn()
	else: _on_round_over()

func _on_round_over() -> void:
	sel = -1

# ───────────────────────── إدخال ─────────────────────────
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_click(e.position)

func _click(p: Vector2) -> void:
	for b in btns:
		if b.enabled and (b.rect as Rect2).has_point(p):
			_button(b.id); return
	if scene != "play" or game.status != "playing" or game.turn != 0: return
	# أطراف الطاولة
	if sel >= 0:
		for side in end_rects:
			if (end_rects[side] as Rect2).grow(10).has_point(p):
				var tl: Vector2i = game.hands[0][sel]
				if game.play(0, tl, side): _after_my_move()
				return
	for i in range(hand_rects.size() - 1, -1, -1):
		if (hand_rects[i] as Rect2).has_point(p):
			_pick(i); return
	sel = -1

func _pick(i: int) -> void:
	var tl: Vector2i = game.hands[0][i]
	var sides := game.legal_sides(tl)
	if sides.is_empty():
		flash("هذا الحجر ما يطابق أي طرف"); sel = -1; return
	if sides.size() == 1 or _same_ends(tl):
		if game.play(0, tl, sides[0]): _after_my_move()
		return
	sel = i
	flash("اختر الطرف")

func _same_ends(_tl: Vector2i) -> bool:
	return game.board.is_empty() or game.left_end == game.right_end

func _button(id: String) -> void:
	match id:
		"classic": start_game(DominoGame.CLASSIC)
		"yemeni": start_game(DominoGame.YEMENI)
		"menu": scene = "menu"
		"mute": muted = not muted
		"draw":
			if game.draw(0): _after_my_move_draw()
		"pass":
			if game.pass_turn(0): _after_my_move()
		"next":
			game.next_round(); _begin_turn()
		"again": start_game(game.rules)

func _after_my_move_draw() -> void:
	if game.status != "playing": _on_round_over(); return
	if game.turn == 0: _begin_turn()
	else: _begin_turn()

# ───────────────────────── رسم: عناصر أساسية ─────────────────────────
func box(r: Rect2, bg: Color, rad: float, bw := 0, bc := Color.TRANSPARENT, sh := 0, so := Vector2.ZERO, shc := Color(0, 0, 0, .45)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(int(rad))
	sb.anti_aliasing = true
	if bw > 0:
		sb.set_border_width_all(bw); sb.border_color = bc
	if sh > 0:
		sb.shadow_size = sh; sb.shadow_offset = so; sb.shadow_color = shc
	draw_style_box(sb, r)

func txt(s: String, pos: Vector2, size: int, col: Color, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(F_BOLD if bold else F_REG, pos, s, align, width, size, col)

func ctext(s: String, center: Vector2, size: int, col: Color, bold := false) -> void:
	var f := F_BOLD if bold else F_REG
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, Vector2(center.x - w / 2.0, center.y + size * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

const PIPS := {
	0: [], 1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]],
	4: [[-1, -1], [1, -1], [-1, 1], [1, 1]], 5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]],
	6: [[-1, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [1, 1]],
}

## حجر عاجي بسمك وحواف مشطوفة ونقاط محفورة. c = مركز، s = ضلع نصف الحجر
func tile(c: Vector2, s: float, a: int, b: int, horiz := true, glow := 0.0, dim := false) -> void:
	var w := s * 2.0 if horiz else s
	var h := s if horiz else s * 2.0
	var r := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h))
	var rad := s * 0.17
	var th := maxf(2.0, s * 0.09)
	# ظل على الخشب/اللباد
	box(Rect2(r.position + Vector2(s * 0.05, th + s * 0.1), r.size), Color(0, 0, 0, .0), rad, 0, Color.TRANSPARENT, int(s * 0.5), Vector2(0, s * 0.05), Color(0, 0, 0, .5))
	# سمك الحجر (الحافة السفلية)
	box(Rect2(r.position + Vector2(0, th), r.size), Color("a99565"), rad)
	box(Rect2(r.position + Vector2(0, th * 0.5), r.size), Color("c9b78b"), rad)
	# الجسم
	var body_col := Color("d8c8a2")
	if dim: body_col = body_col.darkened(.28)
	box(r, body_col, rad, 1, Color("b7a47a") if not dim else Color("8a7a58"))
	# الوجه العاجي: طبقة أساسية ثم لمعة علوية يسارية = شطف
	var face := r.grow(-s * 0.05)
	var base := Color("ebdfc3") if not dim else Color("a89c80")
	box(face, base, rad * 0.8)
	var hl := Rect2(face.position, face.size * Vector2(0.94, 0.9))
	var hlc := Color("f7f0df") if not dim else Color("bdb298")
	box(hl, hlc, rad * 0.75)
	var hl2 := Rect2(face.position + face.size * 0.04, face.size * Vector2(0.7, 0.55))
	box(hl2, Color(1, 1, 0.95, .35 if not dim else .12), rad * 0.7)
	# الخط الفاصل المحفور
	var gc := c
	var gl := (h if horiz else w) * 0.0
	if horiz:
		var gy0 := r.position.y + s * 0.16
		var gy1 := r.end.y - s * 0.16
		draw_line(Vector2(gc.x, gy0), Vector2(gc.x, gy1), Color("4b3d2a"), maxf(1.6, s * 0.045), true)
		draw_line(Vector2(gc.x + maxf(1.2, s * .035), gy0), Vector2(gc.x + maxf(1.2, s * .035), gy1), Color(1, .98, .9, .85), maxf(1.0, s * 0.03), true)
	else:
		var gx0 := r.position.x + s * 0.16
		var gx1 := r.end.x - s * 0.16
		draw_line(Vector2(gx0, gc.y), Vector2(gx1, gc.y), Color("4b3d2a"), maxf(1.6, s * 0.045), true)
		draw_line(Vector2(gx0, gc.y + maxf(1.2, s * .035)), Vector2(gx1, gc.y + maxf(1.2, s * .035)), Color(1, .98, .9, .85), maxf(1.0, s * 0.03), true)
	# النقاط
	var ca := c + (Vector2(-s / 2.0, 0) if horiz else Vector2(0, -s / 2.0))
	var cb := c + (Vector2(s / 2.0, 0) if horiz else Vector2(0, s / 2.0))
	_pips(ca, s, a, dim)
	_pips(cb, s, b, dim)
	if glow > 0.0:
		box(r.grow(2), Color.TRANSPARENT, rad + 2, 3, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, glow), 10, Vector2.ZERO, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, glow * .55))

func _pips(c: Vector2, s: float, v: int, dim: bool) -> void:
	var pitch := s * 0.27
	var pr := s * 0.108
	for p in PIPS[v]:
		var pc := c + Vector2(p[0], p[1]) * pitch
		# حفرة: حلقة داكنة، ثم قاع محفور، ثم لمعة سفلية على الحافة
		draw_circle(pc, pr * 1.18, Color(.35, .28, .18, .55))
		draw_circle(pc, pr, Color("0f0b07"))
		draw_circle(pc + Vector2(pr * 0.1, pr * 0.12), pr * 0.72, Color("2a2218"))
		draw_circle(pc + Vector2(-pr * 0.2, -pr * 0.25), pr * 0.4, Color("120d08"))
		draw_arc(pc, pr * 1.14, PI * 0.12, PI * 0.88, 10, Color(1, .98, .88, .75 if not dim else .3), maxf(1.0, s * 0.03), true)

func tile_back(c: Vector2, s: float, horiz: bool) -> void:
	var w := s * 2.0 if horiz else s
	var h := s if horiz else s * 2.0
	var r := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h))
	box(r, Color("2c1f12"), s * 0.17, 1, C_LINE, int(s * 0.3), Vector2(0, s * 0.06))
	box(r.grow(-s * 0.1), Color("3a2a18"), s * 0.12, 1, C_GOLD_D)
	var d := s * 0.16
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), C_GOLD)

# ───────────────────────── الرسم الرئيسي ─────────────────────────
func _draw() -> void:
	btns.clear(); hand_rects.clear(); end_rects.clear()
	draw_rect(Rect2(Vector2.ZERO, size), C_BG)
	# إضاءة محيطية دافئة
	for i in 6:
		var k := i / 6.0
		draw_circle(Vector2(size.x / 2.0, -60), 700 - k * 500, Color(C_LINE.r, C_LINE.g, C_LINE.b, 0.035))
	if scene == "menu": _draw_menu()
	else: _draw_play()
	_draw_toast()

func button(r: Rect2, label: String, id: String, enabled := true, primary := true) -> void:
	btns.append({"rect": r, "id": id, "enabled": enabled})
	var hover := r.has_point(get_local_mouse_position()) and enabled
	if primary:
		var top := C_GOLD_L if not hover else Color("f5d089")
		box(Rect2(r.position + Vector2(0, 3), r.size), C_GOLD_D if enabled else Color("3a342a"), 12)
		box(r, top if enabled else Color("55503f"), 12, 1, Color("f5dfa8") if enabled else Color("6a644f"))
		ctext(label, r.get_center() - Vector2(0, 1), 20, C_BG if enabled else C_MUTE, true)
	else:
		box(r, Color("2b2519") if not hover else Color("36301f"), 12, 1, C_LINE)
		ctext(label, r.get_center(), 18, C_TEXT if enabled else C_MUTE, true)

func _draw_menu() -> void:
	var c := Vector2(size.x / 2.0, 0)
	# بطاقة رئيسية
	var card := Rect2(c.x - 360, 70, 720, 580)
	box(card, Color("1e1a13"), 22, 1, C_LINE, 40, Vector2(0, 16))
	# أحجار زينة
	tile(Vector2(c.x - 150, 160), 54, 6, 6, false)
	tile(Vector2(c.x - 40, 160), 54, 3, 5, false)
	tile(Vector2(c.x + 70, 160), 54, 1, 4, false)
	tile(Vector2(c.x + 180, 160), 54, 0, 2, false)
	ctext("دومينو بشير", Vector2(c.x, 290), 56, C_GOLD_L, true)
	ctext("Luxury Classic  ·  Godot", Vector2(c.x, 335), 20, C_MUTE)
	button(Rect2(c.x - 280, 390, 560, 78), "كلاسيكي  ·  لاعبان  ·  الهدف 100", "classic")
	button(Rect2(c.x - 280, 490, 560, 78), "يمني  ·  4 لاعبين فريقان  ·  الهدف 151", "yemeni", true, false)
	ctext("العب ضد اللاعبين الآليين", Vector2(c.x, 610), 17, C_MUTE)

func _seat_pos(seat: int) -> String:
	if game.rules.players == 2: return "bottom" if seat == 0 else "top"
	return ["bottom", "right", "top", "left"][seat]

func _draw_play() -> void:
	var W := size.x
	var H := size.y
	# الشريط العلوي
	box(Rect2(0, 0, W, 54), Color("17150f"), 0, 0)
	draw_line(Vector2(0, 54), Vector2(W, 54), C_LINE, 1)
	button(Rect2(14, 8, 96, 38), "القائمة", "menu", true, false)
	button(Rect2(W - 482, 8, 84, 38), "الصوت" if not muted else "صامت", "mute", true, false)
	var mode_name := "كلاسيكي" if game.rules.mode == "classic" else "يمني"
	ctext("دومينو بشير · " + mode_name, Vector2(W / 2.0, 27), 22, C_GOLD_L, true)
	var us := int(game.scores[0]); var them := int(game.scores[1])
	var lbl_us: String = "نحن" if game.rules.teams else "أنت"
	var lbl_th: String = "هم" if game.rules.teams else names[1]
	box(Rect2(W - 390, 8, 376, 38), Color("211d17"), 10, 1, C_LINE)
	txt("%s %d" % [lbl_us, us], Vector2(W - 380, 34), 18, C_GOLD_L, true)
	txt("/ %d" % game.rules.target, Vector2(W - 270, 34), 16, C_MUTE)
	txt("%s %d" % [lbl_th, them], Vector2(W - 205, 34), 18, C_TEXT, true)
	txt("جولة %d" % game.round_no, Vector2(124, 34), 17, C_MUTE)
	# الطاولة
	var tr := Rect2(60, 150, W - 120, 372)
	_draw_table(tr)
	_draw_board(tr)
	_draw_opponents(tr)
	_draw_hand()
	_draw_actions()
	if game.status != "playing": _draw_overlay()

func _draw_table(r: Rect2) -> void:
	# إطار جوز بحبيبات
	var fr := r.grow(18)
	box(fr, Color("2c1f12"), 38, 0, Color.TRANSPARENT, 40, Vector2(0, 14))
	box(fr, Color("4a3520"), 38, 2, Color("6e5940"))
	for i in 16:
		var y := fr.position.y + 6 + i * (fr.size.y - 12) / 16.0
		draw_line(Vector2(fr.position.x + 30, y), Vector2(fr.end.x - 30, y + sin(i * 1.7) * 3), Color(0, 0, 0, .09), 1)
	box(r.grow(3), Color("1c130a"), 30)
	box(r, C_FELT_D, 28)
	# لباد بإضاءة شعاعية
	var c := r.get_center()
	var steps := 14
	for i in steps:
		var k := float(i) / steps
		var rr := r.size * (1.0 - k * 0.8) * 0.5
		var col := C_FELT_D.lerp(C_FELT_L, k)
		var rect := Rect2(c - rr, rr * 2.0)
		box(rect, col, 28 * (1.0 - k * 0.5))
	box(r.grow(-7), Color.TRANSPARENT, 22, 1, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, .28))

func _layout_board(tr: Rect2) -> Dictionary:
	var n := game.board.size()
	var avail_w := tr.size.x - 150
	var avail_h := tr.size.y - (170 if game.rules.players == 4 else 130)
	var s := 46.0
	var rows: Array = []
	while s >= 20.0:
		rows = _rows_for(s, avail_w)
		if rows.size() * (2 * s + 10) <= avail_h: break
		s -= 2.0
	return {"s": s, "rows": rows}

func _tile_w(i: int, s: float) -> float:
	return s if DominoGame.is_double(game.board[i]) else 2.0 * s

func _rows_for(s: float, avail_w: float) -> Array:
	var rows: Array = []
	var cur: Array = []
	var wsum := 0.0
	for i in game.board.size():
		var w := _tile_w(i, s) + 4.0
		if wsum + w > avail_w and not cur.is_empty():
			rows.append(cur); cur = []; wsum = 0.0
		cur.append(i); wsum += w
	if not cur.is_empty(): rows.append(cur)
	return rows

func _draw_board(tr: Rect2) -> void:
	var n := game.board.size()
	var c := tr.get_center()
	if game.status == "playing" and n == 0:
		ctext("ابدأ بأي حجر", c, 24, Color(C_IVORY.r, C_IVORY.g, C_IVORY.b, .55))
		return
	if n == 0: return
	var L := _layout_board(tr)
	var s: float = L.s
	var rows: Array = L.rows
	var pitch := 2 * s + 10
	var total_h := rows.size() * pitch
	var y0 := c.y - total_h / 2.0 + pitch / 2.0 - (20 if game.rules.players == 4 else 6)
	var rects := {}
	for ri in rows.size():
		var row: Array = rows[ri]
		var rw := 0.0
		for i in row: rw += _tile_w(i, s) + 4.0
		var cy := y0 + ri * pitch
		var rev := ri % 2 == 1
		var x := c.x - rw / 2.0 if not rev else c.x + rw / 2.0
		for i in row:
			var tw := _tile_w(i, s)
			var cx := x + tw / 2.0 if not rev else x - tw / 2.0
			var tl: Vector2i = game.board[i]
			var dbl := DominoGame.is_double(tl)
			var a := tl.x; var b := tl.y
			if rev and not dbl: a = tl.y; b = tl.x
			var glow := 0.0
			if i == game.last_placed: glow = 0.55 + 0.35 * sin(t * 4.0)
			tile(Vector2(cx, cy), s, a, b, not dbl, glow)
			rects[i] = Rect2(Vector2(cx - tw / 2.0, cy - (s if dbl else s / 2.0)), Vector2(tw, 2 * s if dbl else s))
			x += (tw + 4.0) if not rev else -(tw + 4.0)
	# علامات الأطراف
	if sel >= 0 and game.turn == 0 and game.status == "playing":
		var tl2: Vector2i = game.hands[0][sel]
		var sides := game.legal_sides(tl2)
		var first: Rect2 = rects[0]
		var last: Rect2 = rects[n - 1]
		var last_rev: bool = (rows.size() - 1) % 2 == 1
		for side in sides:
			var mc: Vector2
			if side == "left": mc = Vector2(first.position.x - 34, first.get_center().y)
			else: mc = Vector2((last.position.x - 34) if last_rev else (last.end.x + 34), last.get_center().y)
			var mr := Rect2(mc - Vector2(26, 26), Vector2(52, 52))
			end_rects[side] = mr
			var pulse := 0.6 + 0.4 * sin(t * 6.0)
			box(mr, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, .22 * pulse + .1), 14, 2, C_GOLD_L)
			ctext("◂" if side == "left" else "▸", mc, 26, C_GOLD_L, true)

func _draw_opponents(tr: Rect2) -> void:
	for seat in range(1, game.rules.players):
		var pos := _seat_pos(seat)
		var cnt: int = game.hands[seat].size()
		var active: bool = game.turn == seat and game.status == "playing"
		var col := C_GOLD_L if active else C_MUTE
		var sz := 17.0
		var label: String = names[seat] + ("  (شريكك)" if game.rules.teams and seat == 2 else "")
		match pos:
			"top":
				var cx := tr.get_center().x
				var y := tr.position.y - 78 if game.rules.players == 2 else tr.position.y - 84
				y = maxf(y, 62)
				_player_chip(Vector2(cx, y), label, cnt, active)
				var sbk := 17.0
				var tw := cnt * (sbk + 5)
				for i in cnt:
					tile_back(Vector2(cx - tw / 2.0 + i * (sbk + 5) + sbk / 2.0, tr.position.y + 34), sbk, false)
			"left", "right":
				var cx2 := tr.position.x + 70 if pos == "left" else tr.end.x - 70
				var cy := tr.get_center().y
				_player_chip(Vector2(cx2, cy - 100), label, cnt, active)
				var sbk2 := 15.0
				for i in mini(cnt, 14):
					tile_back(Vector2(cx2, cy - 60 + i * 15), sbk2, true)
	# الكومة
	if game.rules.draw:
		var bc := Vector2(tr.end.x - 62, tr.end.y - 52)
		for i in mini(3, game.boneyard.size()):
			tile_back(bc + Vector2(-i * 3, -i * 3), 17, false)
		ctext("الكومة %d" % game.boneyard.size(), Vector2(bc.x, bc.y + 44), 14, Color(C_IVORY.r, C_IVORY.g, C_IVORY.b, .7))

func _player_chip(c: Vector2, label: String, cnt: int, active: bool) -> void:
	var r := Rect2(c - Vector2(86, 18), Vector2(172, 36))
	box(r, Color("211d17"), 18, 2 if active else 1, C_GOLD_L if active else C_LINE, 10 if active else 0, Vector2.ZERO, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, .4))
	var dot := C_GOLD_L if active else Color("55432c")
	draw_circle(Vector2(r.position.x + 18, c.y), 5 + (1.5 * sin(t * 6.0) if active else 0.0), dot)
	txt(label, Vector2(r.position.x + 32, c.y + 6), 16, C_TEXT, true)
	ctext(str(cnt), Vector2(r.end.x - 20, c.y), 17, C_GOLD_L, true)

func _draw_hand() -> void:
	var hand: Array = game.hands[0]
	var n := hand.size()
	var s := minf(50.0, (size.x - 120.0) / maxf(n, 1) - 12.0)
	s = maxf(s, 24.0)
	var gap := 12.0
	var total := n * (s + gap) - gap
	var x0 := size.x / 2.0 - total / 2.0 + s / 2.0
	var base_y := size.y - 2 * s / 2.0 - 34
	var mine: bool = game.turn == 0 and game.status == "playing"
	var legal := game.legal_tiles(0) if game.status == "playing" else []
	# رف خشبي
	var shelf := Rect2(x0 - s / 2.0 - 26, base_y + s - 6, total + 52, 20)
	box(shelf, Color("3a2a18"), 10, 1, C_LINE, 14, Vector2(0, 6))
	for i in n:
		var tl: Vector2i = hand[i]
		var playable := mine and tl in legal
		var lift := 0.0
		if i == sel: lift = -22.0
		elif playable: lift = -8.0
		var c := Vector2(x0 + i * (s + gap), base_y + lift)
		var glow := 0.0
		if playable: glow = 0.35 + 0.2 * sin(t * 4.0 + i)
		if i == sel: glow = 1.0
		tile(c, s, tl.x, tl.y, false, glow, mine and not playable)
		hand_rects.append(Rect2(c - Vector2(s / 2.0, s), Vector2(s, 2 * s)))
	# اسم + مؤشر الدور
	var tr := Rect2(0, 0, 0, 0)
	if mine:
		var frac := clampf(turn_left / float(game.rules.turn_seconds), 0.0, 1.0) if game.rules.turn_seconds > 0 else 1.0
		var bw := 220.0
		var bx := size.x / 2.0 - bw / 2.0
		var by := shelf.end.y + 6
		box(Rect2(bx, by, bw, 6), Color("2b2519"), 3)
		box(Rect2(bx, by, bw * frac, 6), C_GOLD if frac > .25 else Color("c4533a"), 3)

func _draw_actions() -> void:
	var mine: bool = game.turn == 0 and game.status == "playing"
	var W := size.x
	var y := size.y - 104
	button(Rect2(40, y, 150, 50), "اسحب", "draw", mine and game.can_draw(0), true)
	button(Rect2(40, y + 58, 150, 42), "مرّر", "pass", mine and game.can_pass(0), false)

func _draw_toast() -> void:
	if msg_time <= 0.0 or message == "" or scene != "play": return
	var a := minf(1.0, msg_time * 2.0)
	var f := F_BOLD
	var w := f.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 48
	var r := Rect2(size.x / 2.0 - w / 2.0, size.y - 214, w, 40)
	box(r, Color(.13, .11, .08, .94 * a), 20, 1, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, a))
	ctext(message, r.get_center(), 20, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, a), true)

func _draw_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .62))
	var c := size / 2.0
	var R := game.last_result
	var panel := Rect2(c.x - 380, c.y - 250, 760, 500)
	box(panel, Color("1e1a13"), 22, 1, C_GOLD_D, 40, Vector2(0, 14))
	var finished := game.status == "finished"
	var title := ""
	if finished:
		var won := (game.match_winner % 2 == 0) if game.rules.teams else game.match_winner == 0
		title = "🏆 فزت بالمباراة!" if won else "انتهت المباراة"
		if game.rules.teams: title = "فاز فريقنا! 🏆" if won else "فاز الفريق الخصم"
		elif not won: title = "فاز %s بالمباراة" % names[game.match_winner]
	else:
		var who: String = ("دومينو! " if R.reason == "domino" else "إقفال! ")
		if game.rules.teams: who += ("فريقنا" if R.team == 0 else "الفريق الخصم")
		else: who += ("أنت" if R.winner == 0 else names[R.winner])
		who += " يكسب %d" % R.points
		title = who
	ctext(title, Vector2(c.x, panel.position.y + 52), 34, C_GOLD_L, true)
	# أحجار الخصوم المتبقية
	var yy := panel.position.y + 110
	for seat in game.rules.players:
		var h: Array = R.hands[seat]
		var label: String = names[seat] + (" (%d)" % DominoGame.hand_pips(h))
		txt(label, Vector2(panel.end.x - 170, yy + 8), 16, C_MUTE)
		var x := panel.position.x + 44.0
		for tl in h:
			tile(Vector2(x + 20, yy), 19, tl.x, tl.y, true)
			x += 50
		yy += 52
	var sc := "نحن %d  —  هم %d" % [game.scores[0], game.scores[1]] if game.rules.teams else "أنت %d  —  %s %d" % [game.scores[0], names[1], game.scores[1]]
	ctext(sc, Vector2(c.x, panel.end.y - 90), 24, C_TEXT, true)
	if finished:
		button(Rect2(c.x - 230, panel.end.y - 62, 220, 48), "مباراة جديدة", "again")
		button(Rect2(c.x + 10, panel.end.y - 62, 220, 48), "القائمة", "menu", true, false)
	else:
		button(Rect2(c.x - 110, panel.end.y - 62, 220, 48), "الجولة التالية", "next")


# ───────────────────────── الصوت (مولّد برمجياً) ─────────────────────────
const RATE := 22050

func _wav(f: PackedFloat32Array) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var b := PackedByteArray()
	b.resize(f.size() * 2)
	for i in f.size():
		b.encode_s16(i * 2, int(clampf(f[i], -1.0, 1.0) * 32000.0))
	w.data = b
	return w

func _tone(f: PackedFloat32Array, start: float, dur: float, hz: float, vol: float, decay: float) -> void:
	var i0 := int(start * RATE)
	for i in int(dur * RATE):
		if i0 + i >= f.size(): break
		var tt := float(i) / RATE
		f[i0 + i] += sin(TAU * hz * tt) * exp(-tt * decay) * vol

func _noise(f: PackedFloat32Array, start: float, dur: float, vol: float, decay: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var i0 := int(start * RATE)
	var lp := 0.0
	for i in int(dur * RATE):
		if i0 + i >= f.size(): break
		var tt := float(i) / RATE
		lp = lp * 0.55 + rng.randf_range(-1.0, 1.0) * 0.45
		f[i0 + i] += lp * exp(-tt * decay) * vol

func _buf(sec: float) -> PackedFloat32Array:
	var f := PackedFloat32Array()
	f.resize(int(sec * RATE))
	return f

func _build_sounds() -> void:
	var f := _buf(0.18)
	_noise(f, 0.0, 0.1, 0.7, 70.0); _tone(f, 0.0, 0.15, 170.0, 0.55, 38.0); _tone(f, 0.0, 0.08, 420.0, 0.15, 60.0)
	snd["place"] = _wav(f)
	f = _buf(0.2)
	_noise(f, 0.0, 0.12, 0.35, 40.0); _noise(f, 0.07, 0.1, 0.3, 45.0)
	snd["draw"] = _wav(f)
	f = _buf(0.22)
	_tone(f, 0.0, 0.2, 110.0, 0.5, 14.0)
	snd["pass"] = _wav(f)
	f = _buf(0.2)
	_tone(f, 0.0, 0.18, 880.0, 0.25, 22.0); _tone(f, 0.0, 0.18, 1320.0, 0.1, 26.0)
	snd["turn"] = _wav(f)
	f = _buf(0.9)
	var notes := [523.25, 659.25, 783.99, 1046.5]
	for i in 4: _tone(f, i * 0.12, 0.5, notes[i], 0.3, 6.0)
	snd["win"] = _wav(f)
	f = _buf(0.8)
	var ln := [392.0, 329.63, 261.63]
	for i in 3: _tone(f, i * 0.16, 0.4, ln[i], 0.3, 7.0)
	snd["lose"] = _wav(f)
	f = _buf(0.35)
	_tone(f, 0.0, 0.3, 660.0, 0.25, 9.0); _tone(f, 0.08, 0.25, 990.0, 0.2, 10.0)
	snd["round"] = _wav(f)

func sfx(n: String) -> void:
	if muted or not snd.has(n) or players.is_empty(): return
	for pl in players:
		if not pl.playing:
			pl.stream = snd[n]; pl.play(); return
	players[0].stream = snd[n]; players[0].play()

func _track_sounds() -> void:
	if scene != "play": return
	if game.round_no != prev.round:
		prev.round = game.round_no; prev.board = game.board.size(); prev.yard = game.boneyard.size()
		prev.turn = game.turn; prev.status = game.status
		return
	if game.board.size() > prev.board: sfx("place")
	elif game.boneyard.size() < prev.yard: sfx("draw")
	elif game.turn != prev.turn and game.status == "playing" and game.board.size() == prev.board: sfx("pass")
	if game.status != prev.status:
		if game.status == "finished":
			var won := (game.match_winner % 2 == 0) if game.rules.teams else game.match_winner == 0
			sfx("win" if won else "lose")
		elif game.status == "round_end": sfx("round")
	elif game.turn == 0 and prev.turn != 0 and game.status == "playing": sfx("turn")
	prev.board = game.board.size(); prev.yard = game.boneyard.size(); prev.turn = game.turn; prev.status = game.status
