extends Screen
var name_edit: LineEdit
func _init() -> void:
	nav_key = "profile"
	show_back = false

func _card(inner: Control, pad := 18) -> Control:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UI.box(Color(0.12, 0.10, 0.07, 0.95), 30, Color(0.84, 0.63, 0.24, 0.3), 2))
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, pad)
	m.add_child(inner)
	c.add_child(m)
	return c

func _tile(val: String, cap: String) -> Control:
	var v := UI.vbox(2)
	var a := UI.lbl(val, 50, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
	a.autowrap_mode = TextServer.AUTOWRAP_OFF
	var b := UI.lbl(cap, 24, UI.MUTED)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(a)
	v.add_child(b)
	var t := _card(v, 12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return t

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
	var pb := ProgressBar.new()
	pb.min_value = 0
	pb.max_value = 250
	pb.value = xp % 250
	pb.custom_minimum_size = Vector2(0, 26)
	pb.show_percentage = false
	pb.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.6), 13, Color(0.84, 0.63, 0.24, 0.35), 2))
	pb.add_theme_stylebox_override("fill", UI.box(UI.GOLD_L, 13))
	lv.add_child(pb)
	body.add_child(_card(lv))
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
		body.add_child(UI.lbl("لا توجد مباريات منتهية بعد.", 30, UI.MUTED))
	for m in ms.slice(0, 3):
		var res := str(m.get("result", ""))
		var win := res == "WIN"
		var info := UI.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UI.lbl("فوز" if win else ("انسحاب" if res == "QUIT" else "خسارة"), 38, UI.GREEN if win else UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, true))
		info.add_child(UI.lbl("%s · %s" % ["Block" if str(m.mode) == "block" else "Classic Draw", ("فريقان" if str(m.get("layout", "")) == "2v2" else "لاعبان")], 26, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
		var pts := UI.lbl("%d نقطة" % int(m.get("final_score", 0)), 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_LEFT, true)
		pts.autowrap_mode = TextServer.AUTOWRAP_OFF
		var row := UI.hbox(12)
		row.add_child(info)
		row.add_child(pts)
		body.add_child(_card(row, 14))
	var more := UI.hbox(10)
	more.add_child(UI.btn("السجل الكامل", func(): app.go("history"), "secondary", 84))
	more.add_child(UI.btn("الإحصائيات", func(): app.go("stats"), "secondary", 84))
	body.add_child(more)
	body.add_child(UI.lbl("الاسم الظاهر", 30, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	name_edit = UI.edit("الاسم", 30)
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
