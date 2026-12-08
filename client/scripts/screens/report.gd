extends Screen
var reason := ""
var details: TextEdit
var uid := ""
const REASONS := ["إساءة في الدردشة", "غش أو تلاعب", "اسم أو صورة مسيئة", "إزعاج متكرر", "سبب آخر"]
func _setup(a: Dictionary) -> void:
	title_label.text = "إبلاغ عن لاعب"
	uid = str(a.get("userId", ""))
	body.add_child(UI.lbl("الإبلاغ عن: %s" % str(a.get("name", "")), 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
	var grp := ButtonGroup.new()
	for rs in REASONS:
		var cb := CheckBox.new()
		cb.text = rs
		cb.button_group = grp
		cb.custom_minimum_size = Vector2(0, UI.TOUCH)
		cb.add_theme_font_size_override("font_size", 38)
		cb.toggled.connect(func(on): if on: reason = rs)
		body.add_child(cb)
	details = TextEdit.new()
	details.placeholder_text = "تفاصيل إضافية (اختياري)"
	details.custom_minimum_size = Vector2(0, 260)
	details.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0.45), 24, UI.GOLD, 2))
	details.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0.55), 24, UI.GOLD_L, 3))
	details.add_theme_color_override("font_color", UI.IVORY)
	body.add_child(details)
	body.add_child(UI.btn("إرسال البلاغ", _send))
	body.add_child(UI.lbl("تصل البلاغات إلى مشرف اللعبة ويراجعها.", 28, UI.MUTED))

func _send() -> void:
	if reason == "":
		app.toast("اختر سبباً", "error")
		return
	var r := await Net.req("report", {"userId": uid, "reason": reason, "details": details.text.substr(0, 500)})
	if r.ok:
		app.toast("تم إرسال البلاغ، شكراً", "ok")
		app.back()
	else:
		app.toast(r.error, "error")
