extends Screen
var status: Label
var btn: Button
var _status_card: PanelContainer
func _init() -> void:
	scaffold = false

func _setup(a: Dictionary) -> void:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for sd in ["left", "right"]:
		m.add_theme_constant_override("margin_" + sd, 48)
	m.add_theme_constant_override("margin_top", 150)
	m.add_theme_constant_override("margin_bottom", 90)
	add_child(m)
	var v := UI.vbox(22)
	m.add_child(v)
	var logo := TextureRect.new()
	logo.texture = load("res://brand/logo_official.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 520)
	v.add_child(logo)
	v.add_child(UI.lbl("أهلاً بك في قروب الأصدقاء", 60, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UI.lbl("سجّل دخولك وابدأ العب مع أصحابك في غرف خاصة أو عامة", 36, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	# W3: حالات الشاشة (ملاحظة الجلسة / انتظار المتصفح / فشل / نجاح) تُعرض
	# داخل بطاقة مشتركة UI.card_panel بدل تسمية عارية؛ النصوص والتدفق كما هي،
	# والبطاقة مخفية ما دامت الحالة فارغة. لا حالة «محظور» منفصلة في الكود —
	# أخطاء الخادم (بما فيها الحظر) تصل عبر حالة الفشل نفسها في r.error.
	_status_card = UI.card_panel("standard")
	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 28)
	mg.add_theme_constant_override("margin_right", 28)
	mg.add_theme_constant_override("margin_top", 20)
	mg.add_theme_constant_override("margin_bottom", 20)
	_status_card.add_child(mg)
	status = UI.lbl(str(a.get("note", "")), 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER)
	mg.add_child(status)
	_status_card.visible = status.text != ""
	v.add_child(_status_card)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	btn = UI.btn("المتابعة بحساب Google", _login, "ivory", 130)
	v.add_child(btn)
	v.add_child(UI.lbl("يفتح الدخول في المتصفح ثم يرجع للتطبيق. لا نحفظ كلمة مرور Google.", 28, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.lbl("بالمتابعة توافق على الشروط وسياسة الخصوصية", 26, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func _set_status(t: String) -> void:
	status.text = t
	_status_card.visible = t != ""

func _login() -> void:
	btn.disabled = true
	_set_status("افتح المتصفح وأكمل تسجيل الدخول…")
	var r := await Net.google_login(func(s): _set_status("بانتظار تأكيدك في المتصفح…") if s == "pending" else null)
	if not r.ok:
		_set_status(str(r.error))
		btn.disabled = false
		return
	_set_status("تم. جارٍ الدخول…")
	Net.connect_ws()
	var t := Time.get_ticks_msec()
	while not Net.online and Time.get_ticks_msec() - t < 15000:
		await get_tree().process_frame
	if Net.online:
		await Net.refresh_me()
		app.reset_to("home")
	else:
		_set_status("تعذر الاتصال بعد تسجيل الدخول")
		btn.disabled = false
