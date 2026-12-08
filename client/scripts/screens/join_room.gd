extends Screen
var code_edit: LineEdit
var list: VBoxContainer
func _setup(_a: Dictionary) -> void:
	title_label.text = "الانضمام لغرفة"
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(0.12, 0.10, 0.07, 0.95), 30, Color(0.84, 0.63, 0.24, 0.3), 2))
	var cv := UI.vbox(14)
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 20)
	m.add_child(cv)
	card.add_child(m)
	cv.add_child(UI.lbl("أدخل كود الغرفة (6 خانات)", 28, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	code_edit = UI.edit("ABC123", 6)
	code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_edit.add_theme_font_size_override("font_size", 72)
	code_edit.custom_minimum_size = Vector2(0, 130)
	code_edit.text_changed.connect(func(t): var p := code_edit.caret_column; code_edit.text = t.to_upper(); code_edit.caret_column = p)
	cv.add_child(code_edit)
	var row := UI.hbox(12)
	var paste := UI.btn("لصق", func():
		var t := DisplayServer.clipboard_get().strip_edges().to_upper()
		code_edit.text = t.substr(0, 6), "secondary", 96)
	var jb := UI.btn("انضم", _join, "primary", 96)
	row.add_child(jb)
	row.add_child(paste)
	cv.add_child(row)
	body.add_child(card)
	var hdr := UI.hbox(10)
	var rf := UI.btn("تحديث", _load, "secondary", 70)
	rf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rf.custom_minimum_size = Vector2(170, UI.TOUCH)
	var ht := UI.lbl("الغرف العامة", 38, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true)
	ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(ht)
	hdr.add_child(rf)
	body.add_child(hdr)
	list = UI.vbox(14)
	body.add_child(list)
	var q := UI.hbox(12)
	q.add_child(UI.btn("لعب سريع Classic", func(): _quick("draw"), "secondary", 100))
	q.add_child(UI.btn("لعب سريع Block", func(): _quick("block"), "primary", 100))
	body.add_child(q)
	_load()

func _join() -> void:
	var c := code_edit.text.strip_edges().to_upper()
	if c.length() < 4:
		app.toast("اكتب كود الغرفة", "error")
		return
	await app.join_by_code(c)

func _quick(system: String) -> void:
	var r := await Net.req("room:quick", {"system": system, "maxPlayers": 2})
	if not r.ok:
		app.toast(r.error, "error")
		return
	Net.lobby = r.data.lobby
	app.go("lobby", {}, true)

func _load() -> void:
	var r := await Net.req("room:list")
	if not is_instance_valid(list):
		return
	UI.clear(list)
	if not r.ok:
		list.add_child(UI.lbl(r.error, 34, UI.RED))
		return
	var rooms: Array = r.data.rooms
	if rooms.is_empty():
		list.add_child(UI.lbl("لا توجد غرف عامة الآن. أنشئ غرفة!", 34, UI.MUTED))
	for rm in rooms:
		var code := str(rm.code)
		var cnt := int(rm.get("players", rm.get("count", 0)))
		var mx := int(rm.maxPlayers)
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", UI.box(Color(0.12, 0.10, 0.07, 0.95), 28, Color(0.84, 0.63, 0.24, 0.3), 2))
		var h := UI.hbox(14)
		var mg := MarginContainer.new()
		for k in ["left", "right", "top", "bottom"]:
			mg.add_theme_constant_override("margin_" + k, 16)
		mg.add_child(h)
		c.add_child(mg)
		var info := UI.vbox(4)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UI.lbl(str(rm.name), 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
		info.add_child(UI.lbl("%s · هدف %d" % ["Block" if str(rm.system) == "block" else "Classic Draw", int(rm.get("targetScore", 100))], 26, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT))
		var cv2 := UI.vbox(0)
		var n1 := UI.lbl("%d/%d" % [cnt, mx], 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
		n1.autowrap_mode = TextServer.AUTOWRAP_OFF
		var n2 := UI.lbl("اللاعبون", 22, UI.MUTED)
		n2.autowrap_mode = TextServer.AUTOWRAP_OFF
		cv2.add_child(n1)
		cv2.add_child(n2)
		var b := UI.btn("انضم", func(): await app.join_by_code(code), "primary", 84)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size = Vector2(190, 84)
		h.add_child(info)
		h.add_child(cv2)
		h.add_child(b)
		list.add_child(c)
