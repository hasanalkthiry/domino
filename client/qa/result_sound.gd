extends Node
## اختبار قبول T1: صوت النتيجة يُشغَّل مرة واحدة بالضبط لكل نتيجة.
## يُشغَّل: xvfb-run -a godot --path client qa/result_sound.tscn
## يطبع RESULT_SOUND SUMMARY checks=N fails=M ويخرج 1 عند أي فشل.
## العدّ عبر Fx.play_counts / Fx.result_plays (يزيد عند الاستدعاء الفعلي للتشغيل
## فقط، لا عند محاولة التشغيل المكررة) — لا يعتمد على سماع الصوت.
var fails := 0
var checks := 0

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
	func reset_to(_n: String, _a := {}) -> void:
		pass

func check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("PASS " + label)
	else:
		fails += 1
		print("FAIL " + label)

func _win_result() -> Dictionary:
	return {
		"winReason": "score",
		"players": [
			{"id": "me", "seat": 0, "result": "WIN", "finalScore": 100},
			{"id": "bot", "seat": 1, "result": "LOSS", "finalScore": 40},
		],
		"rounds": [],
	}

func _loss_result() -> Dictionary:
	return {
		"winReason": "domino",
		"players": [
			{"id": "me", "seat": 0, "result": "LOSS", "finalScore": 30},
			{"id": "bot", "seat": 1, "result": "WIN", "finalScore": 100},
		],
		"rounds": [],
	}

func _players_state() -> Dictionary:
	return {"players": [
		{"id": "me", "seat": 0, "displayName": "أنت", "score": 100, "tileCount": 0, "connected": true},
		{"id": "bot", "seat": 1, "displayName": "بوت", "score": 40, "tileCount": 0, "connected": true},
	]}

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	Net.user = {"id": "me", "displayName": "أنت"}
	Net.lobby = {"code": "TEST", "targetScore": 100}
	Net.match_state = _players_state()
	await run()
	print("RESULT_SOUND SUMMARY checks=%d fails=%d" % [checks, fails])
	get_tree().quit(0 if fails == 0 else 1)

func run() -> void:
	# 1) الحماية نفسها: نفس المفتاح مرتين = تشغيل واحد؛ مفتاح جديد = تشغيل واحد.
	Fx.reset_result_sound()
	var w0 := int(Fx.play_counts.get("win", 0))
	var l0 := int(Fx.play_counts.get("lose", 0))
	check(Fx.play_result(true, "k1") == true, "dedup: first play_result(win,k1) plays")
	check(int(Fx.play_counts.get("win", 0)) == w0 + 1, "dedup: win count +1 after first play")
	check(Fx.play_result(true, "k1") == false, "dedup: second play_result(win,k1) suppressed")
	check(int(Fx.play_counts.get("win", 0)) == w0 + 1, "dedup: win count unchanged after repeat")
	check(Fx.play_result(false, "k1") == false, "dedup: lose with same key suppressed")
	check(Fx.play_result(false, "k2") == true, "dedup: new key plays lose once")
	check(int(Fx.play_counts.get("lose", 0)) == l0 + 1, "dedup: lose count +1 for new key")
	check(Fx.result_plays == 2, "dedup: result_plays == 2 (one win + one lose)")

	# 2) مسار الفوز الفعلي: نافذة النهاية ثم شاشة النتائج = صوت فوز واحد.
	Fx.reset_result_sound()
	Net.last_result = _win_result()
	w0 = int(Fx.play_counts.get("win", 0))
	var m = load("res://scripts/screens/match.gd").new()
	m.app = FakeApp.new()
	m.code = "TEST"
	add_child(m)
	m.show_end_overlay()
	await get_tree().process_frame
	check(Fx.result_plays == 1, "win flow: overlay plays once (result_plays==1)")
	check(int(Fx.play_counts.get("win", 0)) == w0 + 1, "win flow: win count +1 after overlay")
	var res = load("res://scripts/screens/result.gd").new()
	res.build(FakeApp.new(), {})
	await get_tree().process_frame
	check(Fx.result_plays == 1, "win flow: result screen does NOT replay (result_plays still 1)")
	check(int(Fx.play_counts.get("win", 0)) == w0 + 1, "win flow: win count unchanged after result screen")
	m.queue_free()
	res.queue_free()

	# 3) مسار الخسارة الفعلي: نافذة النهاية ثم شاشة النتائج = صوت خسارة واحد.
	Fx.reset_result_sound()
	Net.last_result = _loss_result()
	l0 = int(Fx.play_counts.get("lose", 0))
	var m2 = load("res://scripts/screens/match.gd").new()
	m2.app = FakeApp.new()
	m2.code = "TEST"
	add_child(m2)
	m2.show_end_overlay()
	await get_tree().process_frame
	check(Fx.result_plays == 1, "lose flow: overlay plays once (result_plays==1)")
	check(int(Fx.play_counts.get("lose", 0)) == l0 + 1, "lose flow: lose count +1 after overlay")
	var res2 = load("res://scripts/screens/result.gd").new()
	res2.build(FakeApp.new(), {})
	await get_tree().process_frame
	check(Fx.result_plays == 1, "lose flow: result screen does NOT replay (result_plays still 1)")
	check(int(Fx.play_counts.get("lose", 0)) == l0 + 1, "lose flow: lose count unchanged after result screen")
	m2.queue_free()
	res2.queue_free()

	# 4) المسار الصحيح لا يُمنع: شاشة نتائج مباشرة دون نافذة = تشغيل واحد.
	Fx.reset_result_sound()
	Net.last_result = _win_result()
	w0 = int(Fx.play_counts.get("win", 0))
	var res3 = load("res://scripts/screens/result.gd").new()
	res3.build(FakeApp.new(), {})
	await get_tree().process_frame
	check(Fx.result_plays == 1, "direct result: plays once without overlay")
	check(int(Fx.play_counts.get("win", 0)) == w0 + 1, "direct result: win count +1")
	res3.queue_free()
