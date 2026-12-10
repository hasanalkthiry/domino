extends Node
## W9 — زوج لقطتي B1 لعيب قصّ التمرير في الملف الشخصي (توثيق الحالة، لا إصلاح):
## يُشغَّل على حساب جُهّزت مبارياته خارجيًا (0 أو 3 عبر w7_probe profile3)
## عند 1080×1920: يلتقط زر «السجل الكامل» عند التمرير 0 (القصّ عند حدّ إطار
## التمرير ظاهر في حالة 3 مباريات) ثم بعد تمرير ≥61u (السطر كاملًا داخل
## الإطار). الأسماء: lam_<FG_TAG>_scroll0.png و lam_<FG_TAG>_scrolled.png
## داخل FG_SHOTS. يطبع عدد مباريات الحساب من طلب history الحقيقي.
var main: Control

func _ready() -> void:
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(1080, 1920)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	get_tree().quit(0)

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "" and img:
		DirAccess.make_dir_recursive_absolute(sd)
		img.save_png("%s/%s.png" % [sd, name])

func run() -> void:
	await wait_until(func(): return main.current_name() == "home", 40)
	var hr = await Net.req("history")
	var n := -1
	if hr.ok and hr.data.get("matches") is Array:
		n = (hr.data.matches as Array).size()
	var tag := OS.get_environment("FG_TAG")
	if tag == "":
		tag = "state"
	main.go("profile")
	await get_tree().create_timer(1.5).timeout
	var scr = main.top()
	var scroller: ScrollContainer = null
	var p = scr.body
	while p != null:
		if p is ScrollContainer:
			scroller = p
			break
		p = p.get_parent()
	if scroller != null:
		scroller.scroll_vertical = 0
	await get_tree().create_timer(0.6).timeout
	await shot("lam_%s_scroll0" % tag)
	if scroller != null:
		scroller.scroll_vertical = 200
	await get_tree().create_timer(0.8).timeout
	await shot("lam_%s_scrolled" % tag)
	print("W9SHOTS tag=%s history_count=%d scroller=%s" % [tag, n, str(scroller != null)])
