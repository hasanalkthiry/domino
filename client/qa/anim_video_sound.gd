extends Node
## T4 — فيديو حركات المباراة الحقيقية مع الصوت (V8+V9).
## مباراة بوت حقيقية ضد خادم التطوير المحلي (draw، لاعبان، هدف 20)، تُقاد من
## الشاشات الفعلية (main.tscn) كما في qa.gd، مع التقاط إطار كل 0.12s إلى
## /tmp/t4-frames ومراقبة Fx.play_counts كل إطار: أي زيادة تُسجَّل مع زمنها
## (ms منذ بدء الالتقاط) في /tmp/t4-triggers.txt. بعد التشغيل تُركَّب ملفات
## الصوت الحقيقية للعبة (client/audio/*.ogg) عند أزمنة التشغيل المسجَّلة بـ
## ffmpeg (adelay + amix) — الجهاز الافتراضي بلا جهاز صوت، فالمسار الصوتي
## ليس تسجيل شاشة بل ملفات اللعبة نفسها ممزوجة عند أزمنة تشغيلها الفعلية.
## يُشغَّل: FG_SERVER=http://127.0.0.1:8787 FG_TOKEN=<test-login token>
##   xvfb-run -a godot --path client qa/anim_video_sound.tscn
var main: Control
var _frame := 0
var _cap := false
var _acc := 0.0
var _t_start := 0
var _counts := {}
var _logf: FileAccess
var _result := "?"
var _moves := 0

var _tag := ""
var _frames_dir := "/tmp/t4-frames"
var _trig_path := "/tmp/t4-triggers.txt"

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	_tag = OS.get_environment("FG_T4_TAG")
	if _tag != "":
		_frames_dir = "/tmp/t4-frames-" + _tag
		_trig_path = "/tmp/t4-triggers-" + _tag + ".txt"
	DirAccess.make_dir_recursive_absolute(_frames_dir)
	_logf = FileAccess.open(_trig_path, FileAccess.WRITE)
	await run()
	print("T4_SUMMARY result=%s moves=%d frames=%d" % [_result, _moves, _frame])
	get_tree().quit(0)

func _process(dt: float) -> void:
	if _cap:
		_acc += dt
		if _acc >= 0.12:
			_acc = 0.0
			_frame += 1
			var img := get_viewport().get_texture().get_image()
			if img:
				img.save_png("%s/f%04d.png" % [_frames_dir, _frame])
	# راقب كل تشغيل صوتي (Fx.play_counts يزيد عند الاستدعاء الفعلي فقط).
	# التقييد بـ _cap فقط: قبل بدء الالتقاط يكون _t_start = 0 فتُحسب أزمنة
	# خاطئة لأصوات التنقل (سُجّل turn قبل المباراة في التشغيل الأول).
	if not _cap:
		return
	for k in Fx.play_counts:
		var now: int = int(Fx.play_counts[k])
		var prev: int = int(_counts.get(k, 0))
		if now > prev:
			_counts[k] = now
			for i in range(now - prev):
				var t: int = Time.get_ticks_msec() - _t_start
				_logf.store_line("%d %s" % [t, str(k)])
				print("SND|t=%d|%s|count=%d" % [t, str(k), now])

func _has_overlay() -> bool:
	var m = main.top()
	if m == null:
		return false
	for c in m.get_children():
		if c is WinOverlay:
			return true
	return false

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func run() -> void:
	await _wait_home()
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	main.go("create")
	await get_tree().create_timer(0.3).timeout
	var cs = main.top()
	cs.system_opt = "draw"
	cs.players = 2
	cs.bots = 1
	cs.turn = 0
	cs.target = int(OS.get_environment("FG_T4_TARGET")) if OS.get_environment("FG_T4_TARGET") != "" else 20
	cs._refresh()
	await cs._create()
	if not await wait_until(func(): return main.current_name() == "lobby", 10):
		print("T4_FAIL no lobby")
		return
	await get_tree().create_timer(0.4).timeout
	main.top()._start()
	if not await wait_until(func(): return main.current_name() == "match", 10):
		print("T4_FAIL no match")
		return
	# بدء الالتقاط مع بداية المباراة (يشمل حركة التوزيع)
	_t_start = Time.get_ticks_msec()
	_counts = {}
	for k in Fx.play_counts:
		_counts[k] = int(Fx.play_counts[k])
	_cap = true
	await get_tree().create_timer(1.5).timeout
	var t0 := Time.get_ticks_msec()
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 180000:
		if _has_overlay():
			break
		var m = main.top()
		if m != null and m.has_method("_my_turn") and m._my_turn() and not m.busy:
			var st: Dictionary = m.st
			var played := false
			# FG_T4_STRAT=high: العب أعلى حجر صالح نقاطاً (استراتيجية البوت نفسها
			# في server/src/bots/bot.ts) بدل أول حجر صالح — الأول خسر 3 مرات.
			var strat: String = OS.get_environment("FG_T4_STRAT")
			var best_i := -1
			var best_pips := -1
			for i in st.yourHand.size():
				if not m._fits(st.yourHand[i]).is_empty():
					var pips: int = int(st.yourHand[i][0]) + int(st.yourHand[i][1])
					if strat == "high":
						if pips > best_pips:
							best_pips = pips
							best_i = i
					else:
						best_i = i
						break
			if best_i >= 0:
				var i: int = best_i
				m._tap_tile(i)
				await get_tree().create_timer(0.35).timeout
				if m.selected >= 0:
					var sides: Array = m._fits(st.yourHand[i])
					m._play(st.yourHand[i], sides[0])
				played = true
				_moves += 1
			if not played:
				if int(st.boneyardCount) > 0:
					m._draw()
				else:
					m._pass()
		await get_tree().create_timer(0.05).timeout
	if not await wait_until(func(): return _has_overlay(), 15):
		print("T4_FAIL no end overlay")
		_cap = false
		return
	# نتيجة المباراة الحقيقية من الخادم
	var r: Dictionary = Net.last_result
	_result = "?"
	for p in r.get("players", []):
		if str(p.get("id", "")) == str(Net.user.get("id", "")):
			_result = str(p.get("result", "?"))
	print("T4_RESULT %s last_result=%s" % [_result, str(r)])
	await get_tree().create_timer(2.5).timeout
	_cap = false
	_logf.close()

func _wait_home() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await wait_until(func(): return main.current_name() == "home", 30)
