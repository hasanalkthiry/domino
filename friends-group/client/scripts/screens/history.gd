extends Screen
func _setup(_a: Dictionary) -> void:
	title_label.text = "سجلّ المباريات"
	var l := UI.lbl("جارٍ التحميل…", 36, UI.MUTED)
	body.add_child(l)
	var r := await Net.req("history")
	UI.clear(body)
	if not r.ok:
		body.add_child(UI.lbl(r.error, 36, UI.RED))
		return
	var ms: Array = r.data.matches
	if ms.is_empty():
		body.add_child(UI.lbl("لا توجد مباريات منتهية بعد. العب أول مباراة!", 38, UI.MUTED))
		return
	for m in ms:
		var res := str(m.get("result", ""))
		var win := res == "WIN"
		var mode := "يمني" if str(m.mode) == "yemeni" else "كلاسيكي"
		var lay := " · ١ ضد ٣" if str(m.get("layout", "")) == "1v3" else ""
		var when := str(m.ended_at).substr(0, 16).replace("T", " ")
		var rc := UI.vbox(4)
		rc.add_child(UI.lbl("%s%s" % [mode, lay], 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
		rc.add_child(UI.lbl(when, 28, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
		rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(row_card([UI.lbl("%s\n%d نقطة" % ["فوز" if win else ("انسحاب" if res == "QUIT" else "خسارة"), int(m.get("final_score", 0))], 36, UI.GREEN if win else UI.RED, HORIZONTAL_ALIGNMENT_LEFT, true), rc]))
