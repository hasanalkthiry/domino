extends Screen
var status: Label
func _init() -> void:
	scaffold = false

func _setup(_a: Dictionary) -> void:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var v := UI.vbox(30)
	v.custom_minimum_size = Vector2(900, 0)
	c.add_child(v)
	var logo := TextureRect.new()
	logo.texture = load("res://brand/logo_official.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(800, 800)
	v.add_child(logo)
	status = UI.lbl("جارٍ الاتصال بالخادم…", 40, UI.MUTED)
	v.add_child(status)
	_boot()

func _boot() -> void:
	var ok := await Net.wake_server(func(i): status.text = "الخادم يستيقظ… (قد يأخذ دقيقة) %d" % (i + 1))
	if not ok:
		status.text = "تعذر الوصول للخادم"
		var b := UI.btn("إعادة المحاولة", func(): app.reset_to("splash"))
		add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		b.offset_top = -300
		b.offset_bottom = -180
		b.offset_left = -300
		b.offset_right = 300
		return
	if Net.token == "":
		app.reset_to("login")
		return
	Net.connect_ws()
	var t := Time.get_ticks_msec()
	while not Net.online and Time.get_ticks_msec() - t < 15000 and Net.token != "":
		await get_tree().process_frame
	if not Net.online:
		app.reset_to("login", {"note": "تعذر استعادة الجلسة"})
		return
	await Net.refresh_me()
	if Net.lobby.is_empty() and Net.match_state.is_empty():
		app.reset_to("home")
	else:
		await get_tree().create_timer(0.4).timeout
		app.reset_to("home")
		if not Net.match_state.is_empty():
			app.go("match")
		elif not Net.lobby.is_empty():
			app.go("lobby")
