extends Screen
var reason := ""
var details: TextEdit
var uid := ""
const REASONS := ["إساءة في الدردشة", "غش أو تلاعب", "اسم أو صورة مسيئة", "إزعاج متكرر", "سبب آخر"]

## W6 — أيقونتا اختيار مولّدتان برمجيًا لهذه الشاشة فقط: ثيم التطبيق يفرّغ
## كل صناديق نمط CheckBox، وأيقونة الثيم الافتراضي الاحتياطي تُرسم فعليًا
## بمساحة ~12×12 وحدة عند حافة الصف (قياس خط الأساس في evidence/w6/baseline:
## ‏12 بكسلًا ساطعًا فقط عند 360×640، ولا علامة للخانة غير المختارة أصلًا) —
## أي لا مؤشر اختيار مقروء. هاتان الأيقونتان (قرص ذهبي مملوء بعلامة داكنة /
## حلقة ذهبية فارغة، 64×64) تُسندان لكل خانة على حدة دون مساس بالثيم أو
## المصانع، فيصير السبب المختار ظاهرًا بلا لبس.
func _radio_icon(checked: bool) -> Texture2D:
	var S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var c := Vector2(S / 2.0, S / 2.0)
	for y in S:
		for x in S:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if checked:
				if d <= 25.0:
					img.set_pixel(x, y, UI.GOLD)
			else:
				if d >= 21.0 and d <= 25.0:
					img.set_pixel(x, y, Color(UI.GOLD, 0.55))
	if checked:
		var dk := Color("1a1408")
		var pts := [Vector2(21, 33), Vector2(29, 42), Vector2(44, 23)]
		for si in 2:
			var a: Vector2 = pts[si]
			var b: Vector2 = pts[si + 1]
			var steps := int(a.distance_to(b)) * 2
			for i in steps + 1:
				var p: Vector2 = a.lerp(b, float(i) / float(maxi(steps, 1)))
				for dy in range(-4, 5):
					for dx in range(-4, 5):
						if Vector2(dx, dy).length() <= 4.0:
							var px := int(p.x) + dx
							var py := int(p.y) + dy
							if px >= 0 and px < S and py >= 0 and py < S:
								img.set_pixel(px, py, dk)
	return ImageTexture.create_from_image(img)

func _setup(a: Dictionary) -> void:
	title_label.text = "إبلاغ عن لاعب"
	uid = str(a.get("userId", ""))
	body.add_child(UI.lbl("الإبلاغ عن: %s" % str(a.get("name", "")), 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
	var grp := ButtonGroup.new()
	var icon_on := _radio_icon(true)
	var icon_off := _radio_icon(false)
	for rs in REASONS:
		var cb := CheckBox.new()
		cb.text = rs
		cb.button_group = grp
		cb.custom_minimum_size = Vector2(0, UI.TOUCH)
		cb.add_theme_font_size_override("font_size", 38)
		for ic_name in ["checked", "radio_checked"]:
			cb.add_theme_icon_override(ic_name, icon_on)
		for ic_name in ["unchecked", "radio_unchecked"]:
			cb.add_theme_icon_override(ic_name, icon_off)
		for ic_name in ["checked_disabled", "radio_checked_disabled"]:
			cb.add_theme_icon_override(ic_name, icon_on)
		for ic_name in ["unchecked_disabled", "radio_unchecked_disabled"]:
			cb.add_theme_icon_override(ic_name, icon_off)
		cb.toggled.connect(func(on): if on: reason = rs)
		body.add_child(cb)
	# W6: حقل التفاصيل عبر مصنع UI.field_area (نفس أسلوب الصندوقين العادي/
	# المركّز ونفس حد 500 حرف — المصنع يفرضه أثناء الكتابة و_send يقتطع
	# أيضًا كما كان)؛ الارتفاع الأدنى 260 كما كان قبل المصنع.
	details = UI.field_area("تفاصيل إضافية (اختياري)", 500)
	details.custom_minimum_size = Vector2(0, 260)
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
