extends Screen
var name_edit: LineEdit
func _init() -> void:
	nav_key = "profile"
	show_back = false

func _setup(_a: Dictionary) -> void:
	title_label.text = "ملفي"
	var u: Dictionary = Net.user
	var c := UI.card()
	var v := UI.vbox(14)
	c.add_child(v)
	v.add_child(UI.avatar(str(u.get("displayName", "")), 180))
	v.add_child(UI.lbl("معرّف اللاعب (شاركه ليضيفك أصدقاؤك)", 32, UI.MUTED))
	v.add_child(UI.lbl(str(u.get("playerTag", "")), 80, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UI.btn("نسخ المعرّف", func():
		DisplayServer.clipboard_set(str(u.get("playerTag", "")))
		app.toast("تم نسخ المعرّف", "ok"), "secondary", 90))
	body.add_child(c)
	body.add_child(UI.lbl("الاسم الظاهر", 34, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	name_edit = UI.edit("الاسم", 30)
	name_edit.text = str(u.get("displayName", ""))
	body.add_child(name_edit)
	body.add_child(UI.btn("حفظ الاسم", _save))
	body.add_child(UI.spacer(30))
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
