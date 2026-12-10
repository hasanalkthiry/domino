extends Screen
var name_edit: LineEdit
func _init() -> void:
	nav_key = "profile"
	show_back = false

func _tile(val: String, cap: String) -> Control:
	# W1: UI.stat_tile المشترك (نفس القيم 50/24 ونفس البطاقة القياسية بحاشية 12).
	return UI.stat_tile(val, cap)

func _setup(_a: Dictionary) -> void:
	title_label.text = "الملف الشخصي"
	var u: Dictionary = Net.user
	var hero := UI.vbox(8)
	var av := UI.avatar(str(u.get("displayName", "")), 200)
	hero.add_child(av)
	hero.add_child(UI.lbl(str(u.get("displayName", "")), 58, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true))
	var tag := UI.btn("المعرّف  %s   نسخ" % str(u.get("playerTag", "")), func():
		DisplayServer.clipboard_set(str(u.get("playerTag", "")))
		app.toast("تم نسخ المعرّف", "ok"), "secondary", 76)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.custom_minimum_size = Vector2(520, UI.TOUCH)
	hero.add_child(tag)
	body.add_child(hero)
	await Net.refresh_me()
	if not is_instance_valid(body):
		return
	var st: Dictionary = Net.stats
	var xp := int(st.get("xp", 0))
	var lv := UI.vbox(8)
	var top := UI.hbox(10)
	var xl := UI.lbl("%d / 250 خبرة" % (xp % 250), 26, UI.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	xl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ll := UI.lbl("المستوى %d" % int(st.get("level", 1)), 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true)
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ll)
	top.add_child(xl)
	lv.add_child(top)
	# W1: UI.progress_bar المشترك (نفس الأسلوب حرفيًا).
	lv.add_child(UI.progress_bar(xp % 250, 250))
	# W7: UI.card_panel("standard") المشترك بدل بطاقة _card المحلية المحذوفة
	# (نفس StyleBox حرفيًا: لون/نصف قطر 30/حدّ — وحاشية 18 كما كانت).
	var xcard := UI.card_panel("standard")
	var xm := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		xm.add_theme_constant_override("margin_" + k, 18)
	xm.add_child(lv)
	xcard.add_child(xm)
	body.add_child(xcard)
	var played := int(st.get("matchesPlayed", 0))
	var wins := int(st.get("wins", 0))
	var tiles := UI.hbox(10)
	tiles.add_child(_tile(str(played), "مباريات"))
	tiles.add_child(_tile(str(wins), "فوز"))
	tiles.add_child(_tile(str(int(st.get("losses", 0))), "خسارة"))
	tiles.add_child(_tile(("%d%%" % int(round(100.0 * wins / played))) if played > 0 else "—", "نسبة الفوز"))
	body.add_child(tiles)
	body.add_child(UI.lbl("آخر المباريات", 36, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
	var hr := await Net.req("history")
	if not is_instance_valid(body):
		return
	var ms: Array = hr.data.matches if hr.ok else []
	if ms.is_empty():
		# W7: UI.empty_state المشترك لفرع الفراغ الخاص بهذه الشاشة (نفس النص
		# حرفيًا؛ ونفس نمط فرع فراغ history في W5). لا فرع خطأ منفصل: فشل
		# الطلب يعطي قائمة فارغة فيُعرض فرع الفراغ نفسه — كما كان قبل W7.
		body.add_child(UI.empty_state("empty", "لا توجد مباريات منتهية بعد."))
	for m in ms.slice(0, 3):
		var res := str(m.get("result", ""))
		var win := res == "WIN"
		var info := UI.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UI.lbl("فوز" if win else ("انسحاب" if res == "QUIT" else "خسارة"), 38, UI.GREEN if win else UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, true))
		info.add_child(UI.lbl("%s · %s" % ["Block" if str(m.mode) == "block" else "Classic Draw", ("فريقان" if str(m.get("layout", "")) == "2v2" else "لاعبان")], 26, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
		var pts := UI.lbl("%d نقطة" % int(m.get("final_score", 0)), 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_LEFT, true)
		pts.autowrap_mode = TextServer.AUTOWRAP_OFF
		# W1: UI.list_row المشترك لصفوف آخر المباريات (يبقى _card لبطاقة المستوى/البطل).
		body.add_child(UI.list_row([info, pts]))
	var more := UI.hbox(10)
	more.add_child(UI.btn("السجل الكامل", func(): app.go("history"), "secondary", 84))
	more.add_child(UI.btn("الإحصائيات", func(): app.go("stats"), "secondary", 84))
	body.add_child(more)
	# W7: UI.section_label المشترك (مطابق بصريًا: MUTED/يمين/30) وUI.field
	# المشترك (مطابق تمامًا لـ edit: نفس العنصر النائب وحدّ الطول 30).
	body.add_child(UI.section_label("الاسم الظاهر", 30))
	name_edit = UI.field("الاسم", 30)
	name_edit.text = str(u.get("displayName", ""))
	body.add_child(name_edit)
	body.add_child(UI.btn("حفظ الاسم", _save))
	body.add_child(UI.btn("المحظورون", func(): app.go("blocked"), "secondary"))
	body.add_child(UI.btn("تسجيل الخروج", _logout, "danger"))

func _save() -> void:
	var n := name_edit.text.strip_edges()
	if n.length() < 1:
		app.toast("اكتب اسماً", "error")
		return
	var r := await Net.req("profile:update", {"displayName": n})
	if r.ok:
		Net.user = r.data.user
		app.toast("تم حفظ الاسم", "ok")
	else:
		app.toast(r.error, "error")

func _logout() -> void:
	app.confirm("تسجيل الخروج من هذا الجهاز؟", func():
		await Net.logout()
		app.reset_to("login"))
