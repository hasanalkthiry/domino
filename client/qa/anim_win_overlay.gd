extends Node
## T4 (مقطع الفوز) — نافذة فوز حقيقية عبر المسار الحقيقي show_end_overlay +
## Fx.play_result، لكن حمولة النتيجة مُصطنَعة (Net.last_result) لأن 4 مباريات
## بوت حقيقية متتالية انتهت كلها بخسارة أمام البوت (سجلات T4 runs 2/4/5/6)،
## فتعذّر التقاط فوز حقيقي. النافذة والصوت والمسار حقيقية؛ المُصطنَع فقط هو
## حمولة النتيجة — نفس تقنية W9 في anim_video.gd. يُوثَّق ذلك في t4-animations.md.
## يُلتقط إطار كل 0.12s ويُسجَّل تشغيل win.ogg مع زمنه في /tmp/t4-triggers-winclip.txt.
## يُشغَّل: xvfb-run -a godot --path client qa/anim_win_overlay.tscn
class FakeApp:
	extends RefCounted
	func toast(_m: String, _k := "info") -> void:
		pass
	func confirm(_m: String, _cb: Callable) -> void:
		pass
	func go(_n: String, _a := {}, _r := false) -> void:
		pass
	func back() -> void:
		pass
	func reset_to(_n: String) -> void:
		pass

var _frame := 0
var _cap := false
var _acc := 0.0
var _t_start := 0
var _counts := {}
var _logf: FileAccess

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	UI.make_theme()
	DirAccess.make_dir_recursive_absolute("/tmp/t4-frames-winclip")
	_logf = FileAccess.open("/tmp/t4-triggers-winclip.txt", FileAccess.WRITE)
	_t_start = Time.get_ticks_msec()
	_cap = true
	await run()
	_cap = false
	_logf.close()
	print("T4WIN_SUMMARY frames=%d" % _frame)
	get_tree().quit(0)

func _process(dt: float) -> void:
	if _cap:
		_acc += dt
		if _acc >= 0.12:
			_acc = 0.0
			_frame += 1
			var img := get_viewport().get_texture().get_image()
			if img:
				img.save_png("/tmp/t4-frames-winclip/f%04d.png" % _frame)
	for k in Fx.play_counts:
		var now: int = int(Fx.play_counts[k])
		var prev: int = int(_counts.get(k, 0))
		if now > prev:
			_counts[k] = now
			for i in range(now - prev):
				var t: int = Time.get_ticks_msec() - _t_start
				_logf.store_line("%d %s" % [t, str(k)])
				print("SND|t=%d|%s|count=%d" % [t, str(k), now])

func _state() -> Dictionary:
	return {
		"rules": {"playerCount": 2, "targetScore": 20},
		"system": "draw",
		"status": "playing",
		"roundNo": 2,
		"yourSeat": 0,
		"currentTurnSeat": 0,
		"boneyardCount": 6,
		"board": [{"tile": [6, 6]}, {"tile": [6, 3]}, {"tile": [3, 4]}, {"tile": [4, 4]}],
		"leftEnd": 6,
		"rightEnd": 4,
		"yourHand": [[0, 0], [1, 1], [2, 2], [5, 5]],
		"players": [
			{"seat": 0, "displayName": "أنت", "score": 18, "tileCount": 4, "connected": true},
			{"seat": 1, "displayName": "بوت", "score": 8, "tileCount": 5, "connected": true},
		],
	}

func run() -> void:
	Net.lobby = {"code": "TEST"}
	Net.user = {"id": "me"}
	Net.match_state = _state()
	var scr = load("res://scripts/screens/match.gd").new()
	add_child(scr)
	scr.build(FakeApp.new(), {})
	await get_tree().process_frame
	await get_tree().process_frame
	# حركة توزيع (بلا صوت — لا يوجد تشغيل Fx في مسار التوزيع أصلاً)
	scr.st = _state()
	scr.st["board"] = []
	scr._deal_done = false
	scr._deal_round = -1
	scr._render()
	await get_tree().create_timer(2.0).timeout
	scr.st = _state()
	scr._render()
	await get_tree().create_timer(1.0).timeout
	# نافذة الفوز: حمولة نتيجة مُصطنَعة، المسار والصوت حقيقيان.
	Fx.reset_result_sound()
	for k in Fx.play_counts:
		_counts[k] = int(Fx.play_counts[k])
	Net.last_result = {
		"winReason": "domino",
		"players": [
			{"id": "me", "seat": 0, "result": "WIN", "finalScore": 20},
			{"id": "bot", "seat": 1, "result": "LOSS", "finalScore": 8},
		],
		"rounds": [],
	}
	scr.show_end_overlay()
	print("T4WIN_OVERLAY_SHOWN win=%s" % str(true))
	await get_tree().create_timer(3.0).timeout
