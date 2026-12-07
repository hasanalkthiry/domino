extends Screen
var info: Label
func _init() -> void:
	show_back = false

func _setup(_a: Dictionary) -> void:
	title_label.text = "قروب الأصدقاء"
	_fill()

func _fill() -> void:
	UI.clear(body)
	var u: Dictionary = Net.user
	var card := UI.card()
	var h := UI.hbox(24)
	card.add_child(h)
	h.add_child(UI.avatar(str(u.get("displayName", "")), 130))
	var v := UI.vbox(6)
	h.add_child(v)
	v.add_child(UI.lbl(str(u.get("displayName", "")), 46, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
	info = UI.lbl("المعرف: %s   ·   المستوى %d" % [str(u.get("playerTag", "")), int(Net.stats.get("level", 1))], 32, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	v.add_child(info)
	body.add_child(card)
	body.add_child(UI.btn("لعب سريع (٢ لاعبين)", _quick))
	body.add_child(UI.btn("إنشاء غرفة", func(): app.go("create")))
	body.add_child(UI.btn("الانضمام لغرفة", func(): app.go("join"), "secondary"))
	body.add_child(UI.btn("الأصدقاء", func(): app.go("friends"), "secondary"))
	var row := UI.hbox(16)
	row.add_child(UI.btn("إحصائياتي", func(): app.go("stats"), "secondary"))
	row.add_child(UI.btn("سجلّ المباريات", func(): app.go("history"), "secondary"))
	body.add_child(row)
	var row2 := UI.hbox(16)
	row2.add_child(UI.btn("ملفي", func(): app.go("profile"), "secondary"))
	row2.add_child(UI.btn("الإعدادات", func(): app.go("settings"), "secondary"))
	body.add_child(row2)
	if not Net.online:
		body.add_child(UI.lbl("غير متصل بالخادم، جارٍ إعادة الاتصال…", 32, UI.RED))

func _quick() -> void:
	var r := await Net.req("room:quick", {"system": "draw", "maxPlayers": 2})
	if not r.ok:
		app.toast(r.error, "error")
		return
	Net.lobby = r.data.lobby
	app.go("lobby")

func on_resume() -> void:
	await Net.refresh_me()
	_fill()

func on_evt(e: String, _d) -> void:
	if e == "friend:request" or e == "friends:changed":
		pass
