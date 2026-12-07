extends Screen
var status: Label
var btn: Button
func _init() -> void:
	scaffold = false

func _setup(a: Dictionary) -> void:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var v := UI.vbox(28)
	v.custom_minimum_size = Vector2(900, 0)
	c.add_child(v)
	var logo := TextureRect.new()
	logo.texture = load("res://brand/logo_official.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(700, 700)
	v.add_child(logo)
	v.add_child(UI.lbl("العب مع أصدقائك أونلاين. سجّل دخولك بحساب Google ليحفظ التقدّم والصداقات.", 38, UI.IVORY))
	btn = UI.btn("الدخول بحساب Google", _login)
	v.add_child(btn)
	status = UI.lbl(str(a.get("note", "")), 34, UI.GOLD_L)
	v.add_child(status)
	v.add_child(UI.lbl("سيفتح المتصفح لتأكيد الحساب ثم ارجع إلى اللعبة. لا نحفظ كلمة مرور Google.", 30, UI.MUTED))

func _login() -> void:
	btn.disabled = true
	status.text = "افتح المتصفح وأكمل تسجيل الدخول…"
	var r := await Net.google_login(func(s): status.text = "بانتظار تأكيدك في المتصفح…" if s == "pending" else status.text)
	if not r.ok:
		status.text = str(r.error)
		btn.disabled = false
		return
	status.text = "تم. جارٍ الدخول…"
	Net.connect_ws()
	var t := Time.get_ticks_msec()
	while not Net.online and Time.get_ticks_msec() - t < 15000:
		await get_tree().process_frame
	if Net.online:
		await Net.refresh_me()
		app.reset_to("home")
	else:
		status.text = "تعذر الاتصال بعد تسجيل الدخول"
		btn.disabled = false
