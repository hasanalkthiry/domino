extends Screen
var code_edit: LineEdit
var list: VBoxContainer
func _setup(_a: Dictionary) -> void:
	title_label.text = "الانضمام لغرفة"
	body.add_child(UI.lbl("كود الغرفة", 34, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var row := UI.hbox(12)
	code_edit = UI.edit("مثال: ABC123", 8)
	code_edit.text_changed.connect(func(t): var p := code_edit.caret_column; code_edit.text = t.to_upper(); code_edit.caret_column = p)
	row.add_child(code_edit)
	var jb := UI.btn("انضمام", _join, "primary", 100)
	jb.size_flags_horizontal = Control.SIZE_SHRINK_END
	jb.custom_minimum_size = Vector2(260, 100)
	row.add_child(jb)
	body.add_child(row)
	var q := UI.hbox(12)
	q.add_child(UI.btn("سريع Classic Draw", func(): _quick("draw"), "secondary"))
	q.add_child(UI.btn("سريع Block", func(): _quick("block"), "secondary"))
	body.add_child(q)
	body.add_child(UI.btn("تحديث الغرف العامة", _load, "secondary", 90))
	list = UI.vbox(16)
	body.add_child(list)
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
	list.add_child(UI.lbl("الغرف العامة المفتوحة", 38, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
	if rooms.is_empty():
		list.add_child(UI.lbl("لا توجد غرف عامة الآن. أنشئ غرفة!", 34, UI.MUTED))
	for rm in rooms:
		var code := str(rm.code)
		var info := UI.lbl("%s\n%s · %d/%d لاعبين" % [str(rm.name), "Block" if str(rm.system) == "block" else "Classic Draw", int(rm.get("players", rm.get("count", 0))), int(rm.maxPlayers)], 34, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := UI.btn("انضمام", func(): await app.join_by_code(code), "primary", 90)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size = Vector2(240, 90)
		list.add_child(row_card([b, info]))
