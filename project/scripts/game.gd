class_name DominoGame
extends RefCounted
## محرك قواعد الدومينو — منقول من shared/game-rules و server/game-engine/match.ts

const CLASSIC := {
	"mode": "classic", "players": 2, "hand": 7, "draw": true, "draw_until": true,
	"target": 100, "starter": "highest-double", "blocked": "difference",
	"teams": false, "turn_seconds": 30, "on_timeout": "auto-play",
}
const YEMENI := {
	"mode": "yemeni", "players": 4, "hand": 7, "draw": false, "draw_until": false,
	"target": 151, "starter": "double-six", "blocked": "all-pips",
	"teams": true, "turn_seconds": 30, "on_timeout": "pass",
}

var rules: Dictionary
var hands: Array = []          # Array[Array[Vector2i]]
var board: Array = []          # Array[Vector2i] موجّهة (يسار -> يمين)
var left_end := -1
var right_end := -1
var boneyard: Array = []
var turn := 0
var scores: Array = []
var round_no := 0
var round_starter := 0
var passed := {}
var status := "playing"        # playing | round_end | finished
var last_result := {}
var match_winner := -1
var last_placed := -1          # فهرس آخر حجر في board (للإبراز)
var last_side := ""
var rng := RandomNumberGenerator.new()

func _init(r: Dictionary, seed_value := -1) -> void:
	rules = r
	if seed_value >= 0: rng.seed = seed_value
	else: rng.randomize()
	scores = []
	for i in rules.players: scores.append(0)
	start_round()

static func pips(t: Vector2i) -> int: return t.x + t.y
static func is_double(t: Vector2i) -> bool: return t.x == t.y
static func hand_pips(h: Array) -> int:
	var s := 0
	for t in h: s += pips(t)
	return s

func make_deck() -> Array:
	var d: Array = []
	for a in range(7):
		for b in range(a, 7): d.append(Vector2i(a, b))
	return d

func shuffled(arr: Array) -> Array:
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]; a[i] = a[j]; a[j] = tmp
	return a

func start_round() -> void:
	round_no += 1
	board = []; left_end = -1; right_end = -1
	passed = {}; status = "playing"; last_placed = -1; last_side = ""
	var deck := shuffled(make_deck())
	hands = []
	for i in rules.players:
		hands.append(deck.slice(0, rules.hand))
		deck = deck.slice(rules.hand)
	boneyard = deck
	if round_no == 1: turn = starting_player()
	else: turn = (round_starter + 1) % rules.players
	round_starter = turn

func starting_player() -> int:
	if rules.starter == "random": return rng.randi_range(0, rules.players - 1)
	var lo := 0
	var hi := 6
	if rules.starter == "double-six": lo = 6
	for v in range(hi, lo - 1, -1):
		for i in rules.players:
			for t in hands[i]:
				if is_double(t) and t.x == v: return i
	return 0

static func can_place_on(t: Vector2i, end: int) -> bool:
	return end == -1 or t.x == end or t.y == end

func legal_tiles(seat: int) -> Array:
	var out: Array = []
	for t in hands[seat]:
		if board.is_empty() or can_place_on(t, left_end) or can_place_on(t, right_end): out.append(t)
	return out

## الأطراف التي يمكن وضع الحجر عليها
func legal_sides(t: Vector2i) -> Array:
	if board.is_empty(): return ["right"]
	var s: Array = []
	if can_place_on(t, left_end): s.append("left")
	if can_place_on(t, right_end): s.append("right")
	return s

func play(seat: int, t: Vector2i, side: String) -> bool:
	if status != "playing" or seat != turn: return false
	var idx := -1
	for i in hands[seat].size():
		if hands[seat][i] == t: idx = i; break
	if idx < 0: return false
	if board.is_empty():
		board.append(t); left_end = t.x; right_end = t.y; last_placed = 0; last_side = "right"
	else:
		if not (side in legal_sides(t)): return false
		if side == "left":
			var placed := t if t.y == left_end else Vector2i(t.y, t.x)
			board.push_front(placed); left_end = placed.x; last_placed = 0
		else:
			var placed2 := t if t.x == right_end else Vector2i(t.y, t.x)
			board.append(placed2); right_end = placed2.y; last_placed = board.size() - 1
		last_side = side
	hands[seat].remove_at(idx)
	passed.erase(seat)
	if hands[seat].is_empty():
		_end_round(seat, "domino")
	else:
		turn = (turn + 1) % rules.players
	return true

func can_draw(seat: int) -> bool:
	return rules.draw and not boneyard.is_empty() and legal_tiles(seat).is_empty()

func draw(seat: int) -> bool:
	if status != "playing" or seat != turn or not can_draw(seat): return false
	if rules.draw_until:
		while not boneyard.is_empty() and legal_tiles(seat).is_empty():
			hands[seat].append(boneyard.pop_back())
	else:
		hands[seat].append(boneyard.pop_back())
	if legal_tiles(seat).is_empty() and boneyard.is_empty():
		pass_turn(seat)
	return true

func can_pass(seat: int) -> bool:
	if not legal_tiles(seat).is_empty(): return false
	if rules.draw and not boneyard.is_empty(): return false
	return true

func pass_turn(seat: int) -> bool:
	if status != "playing" or seat != turn or not can_pass(seat): return false
	passed[seat] = true
	if passed.size() == rules.players:
		_end_round(-1, "blocked")
	else:
		turn = (turn + 1) % rules.players
	return true

func _end_round(domino_by: int, reason: String) -> void:
	var res := score_round(domino_by)
	if rules.teams:
		var w: int = res.winner
		var team: int = w % 2
		scores[team] += res.points
		scores[team + 2] = scores[team]
		res.team = team
	else:
		scores[res.winner] += res.points
		res.team = res.winner
	res.hands = hands.duplicate(true)
	res.scores = scores.duplicate()
	last_result = res
	status = "round_end"
	for i in rules.players:
		if scores[i] >= rules.target:
			match_winner = i
			status = "finished"
			break

func score_round(domino_by: int) -> Dictionary:
	var totals: Array = []
	for h in hands: totals.append(hand_pips(h))
	if rules.teams and hands.size() == 4:
		var tt := [totals[0] + totals[2], totals[1] + totals[3]]
		if domino_by >= 0:
			return {"reason": "domino", "winner": domino_by, "points": tt[1 - (domino_by % 2)]}
		var win_team := 0 if tt[0] <= tt[1] else 1
		var pts: int = tt[1 - win_team] if rules.blocked == "all-pips" else tt[1 - win_team] - tt[win_team]
		return {"reason": "blocked", "winner": win_team, "points": maxi(pts, 0)}
	if domino_by >= 0:
		var p := 0
		for i in totals.size():
			if i != domino_by: p += totals[i]
		return {"reason": "domino", "winner": domino_by, "points": p}
	var mn: int = totals.min()
	var wi: int = totals.find(mn)
	var others := 0
	for i in totals.size():
		if i != wi: others += totals[i]
	var p2: int = others if rules.blocked == "all-pips" else others - mn
	return {"reason": "blocked", "winner": wi, "points": maxi(p2, 0)}

func next_round() -> void:
	if status == "round_end": start_round()

## ذكاء اصطناعي بسيط: يلعب أثقل حجر، ويفضّل الأطراف التي تُبقي له خيارات
func bot_move(seat: int) -> void:
	var legal := legal_tiles(seat)
	if legal.is_empty():
		if can_draw(seat): draw(seat)
		else: pass_turn(seat)
		return
	var best := Vector2i.ZERO; var best_side := "right"; var best_score := -1000
	for t in legal:
		for s in legal_sides(t):
			var sc := pips(t) * 2 + (6 if is_double(t) else 0)
			# إبقاء أرقام موجودة في اليد كأطراف مفتوحة
			var new_end: int
			if board.is_empty(): new_end = t.y
			elif s == "left": new_end = t.y if t.x == left_end else t.x
			else: new_end = t.x if t.y == right_end else t.y
			for h in hands[seat]:
				if h != t and (h.x == new_end or h.y == new_end): sc += 2
			if sc > best_score: best_score = sc; best = t; best_side = s
	play(seat, best, best_side)
