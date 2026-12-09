extends Screen
var status: Label
var bar: ProgressBar
var _v: VBoxContainer
func _init() -> void:
	scaffold = false

func _setup(_a: Dictionary) -> void:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var v := UI.vbox(30)
	v.custom_minimum_size = Vector2(900, 0)
	c.add_child(v)
	_v = v
	var logo := TextureRect.new()
	logo.texture = load("res://brand/logo_official.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(800, 700)
	v.add_child(logo)
	v.add_child(UI.lbl("اجمع أصحابك والطاولة جاهزة", 40, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	# W3: شريط تقدم حقيقي (لا حلقة وهمية): UI.progress_bar بملء متدرج ذهبي،
	# وقيمته تقودها مراحل الإقلاع الفعلية في _boot عبر _set_progress.
	bar = UI.progress_bar(0, 1000)
	bar.add_theme_stylebox_override("fill", UI.grad_box(UI.GOLD_L, UI.GOLD, 13))
	v.add_child(bar)
	status = UI.lbl("جارٍ الاتصال بالخادم…", 34, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(status)
	var ver := UI.lbl("v" + str(ProjectSettings.get_setting("application/config/version", "")), 26, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	ver.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	ver.offset_top = -110
	ver.offset_left = -200
	ver.offset_right = 200
	add_child(ver)
	_boot()

## مراحل التقدم الحقيقية (W3 — ربط الشريط بتقدم فعلي لا ادعاء):
## 0.05 دخلنا الإقلاع؛ محاولات إيقاظ الخادم تتقدم داخل 0.05..0.55
## (كل محاولة فاشلة i من 16 في Net.wake_server)؛ نجاح الإيقاظ 0.60؛
## بدء اتصال WS ‏0.70؛ WS متصل 0.85؛ اكتمال refresh_me ‏1.00.
## عند فشل الإيقاظ يبقى الشريط عند آخر مرحلة حقيقية ولا يُستكمل وهميًا.
func _set_progress(f: float) -> void:
	if bar != null:
		bar.value = clampf(f, 0.0, 1.0) * 1000.0

func _boot() -> void:
	_set_progress(0.05)
	var ok := await Net.wake_server(func(i):
		status.text = "الخادم يستيقظ… (قد يأخذ دقيقة) %d" % (i + 1)
		_set_progress(0.05 + 0.5 * float(i + 1) / 16.0))
	if not ok:
		status.text = "تعذر الوصول للخادم"
		# W3: زر إعادة المحاولة داخل تدفق التخطيط (كان مُطلق الموضع — خطر
		# قص/تداخل B3 عند 360×640). السلوك نفسه: إعادة الإقلاع من الصفر.
		var b := UI.btn("إعادة المحاولة", func(): app.reset_to("splash"))
		_v.add_child(b)
		return
	_set_progress(0.6)
	if Net.token == "":
		_set_progress(1.0)
		app.reset_to("login")
		return
	Net.connect_ws()
	_set_progress(0.7)
	var t := Time.get_ticks_msec()
	while not Net.online and Time.get_ticks_msec() - t < 15000 and Net.token != "":
		await get_tree().process_frame
	if not Net.online:
		app.reset_to("login", {"note": "تعذر استعادة الجلسة"})
		return
	_set_progress(0.85)
	await Net.refresh_me()
	_set_progress(1.0)
	if Net.lobby.is_empty() and Net.match_state.is_empty():
		app.reset_to("home")
	else:
		await get_tree().create_timer(0.4).timeout
		app.reset_to("home")
		if not Net.match_state.is_empty():
			app.go("match")
		elif not Net.lobby.is_empty():
			app.go("lobby")
