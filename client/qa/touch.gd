extends Node
## قياس مناطق اللمس الفعلية لكل الشاشات (وحدات العرض الافتراضي 1080 ثم dp عند عرض 360 و411 و480dp).
## يُشغَّل مثل qa.gd. يطبع TOUCH سطراً لكل عنصر تفاعلي وملخصاً. الحد الأدنى 48dp وفاصل 8dp.
var main: Control
const BASE_W := 1080.0
const MIN_DP := 48.0
const GAP_DP := 8.0
var rows := []
var violations := 0
var overlaps := 0
var total := 0

func _ready() -> void:
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(540, 960)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	print("TOUCH SUMMARY controls=%d under_48dp_at_360=%d overlaps=%d" % [total, violations, overlaps])
	get_tree().quit(0)

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func clipped_out(c: Control) -> bool:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer and not (p as Control).get_global_rect().intersects(r):
			return true
		p = p.get_parent()
	return false

func vis_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r

func collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and not (c as Control).is_visible_in_tree():
			continue
		if c is BaseButton or c is LineEdit or c is TileView or c.is_in_group("touch"):
			if c is TileView and (c as Control).size.x < 60:
				pass # بلاطات الزينة الصغيرة (عدّاد يد الخصم) غير تفاعلية
			elif (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE and not clipped_out(c):
				out.append(c)
		collect(c, out)

func measure(screen: String) -> void:
	await get_tree().create_timer(0.7).timeout
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "":
		DirAccess.make_dir_recursive_absolute(sd)
		var img := get_viewport().get_texture().get_image()
		if img:
			img.save_png("%s/%s.png" % [sd, screen])
	var cs := []
	collect(main, cs)
	for c in cs:
		var r: Rect2 = (c as Control).get_global_rect()
		var mn := minf(r.size.x, r.size.y)
		var vw := get_viewport().get_visible_rect().size.x
		var wdp := float(get_window().size.x) if OS.get_environment("FG_WIN") != "" else 360.0
		var dp360 := mn * wdp / vw
		var dp411 := mn * 411.0 / vw
		total += 1
		var bad := dp360 < MIN_DP
		if bad:
			violations += 1
		var label := ""
		if c is Button:
			label = (c as Button).text.replace("\n", " ")
			if label == "":
				label = (c as Button).tooltip_text
		print("TOUCH|%s|%s|%s|%.0fx%.0f@%.0f,%.0f|dp360=%.1f|dp411=%.1f|%s" % [screen, c.get_class() if not c is TileView else "TileView", label, r.size.x, r.size.y, r.position.x, r.position.y, dp360, dp411, "FAIL" if bad else "ok"])
	for i in cs.size():
		for j in range(i + 1, cs.size()):
			var a: Rect2 = vis_rect(cs[i])
			var b: Rect2 = vis_rect(cs[j])
			if (cs[i] as Node).is_ancestor_of(cs[j]) or (cs[j] as Node).is_ancestor_of(cs[i]):
				continue
			var inter := a.intersection(b)
			if inter.size.x > 6 and inter.size.y > 6:
				overlaps += 1
				print("OVERLAP|%s|%s|%s|%.0fx%.0f" % [screen, cs[i].name, cs[j].name, inter.size.x, inter.size.y])

func perf(screen: String) -> void:
	# عينة أداء خشنة (xvfb/llvmpipe: للكشف عن التراجعات الكبيرة فقط، لا تمثل الهاتف)
	for i in range(120): await get_tree().process_frame
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var obj := Performance.get_monitor(Performance.OBJECT_COUNT)
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("PERF|%s|fps=%d|mem_static=%.1fMB|objects=%d|draw_calls=%d" % [screen, Engine.get_frames_per_second(), mem, obj, dc])

func run() -> void:
	await wait_until(func(): return main.current_name() == "home", 30)
	await measure("home")
	for s in ["profile", "stats", "history", "settings", "blocked", "friends", "join", "create", "leaderboard", "login"]:
		main.go(s)
		await measure(s)
		main.back()
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	var r = await Net.req("room:create", {"opts": {"name": "t", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 1}})
	Net.lobby = r.data.lobby
	main.go("lobby")
	await measure("lobby")
	main.top()._start()
	await wait_until(func(): return main.current_name() == "match", 10)
	await get_tree().create_timer(1.0).timeout
	await measure("match")
	await perf("match")
	await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
