extends Screen
func _setup(_a: Dictionary) -> void:
	title_label.text = "المحظورون"
	_load()
func _load() -> void:
	UI.clear(body)
	var r := await Net.req("blocks")
	if not r.ok:
		body.add_child(UI.lbl(r.error, 36, UI.RED))
		return
	var bl: Array = r.data.blocked
	if bl.is_empty():
		body.add_child(UI.lbl("لا أحد محظور.", 38, UI.MUTED))
	for b in bl:
		var uid := str(b.id)
		var nm := UI.lbl("%s  #%s" % [str(b.display_name), str(b.player_tag)], 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# W6 — إصلاح العيب المسجّل (قرار الحَكَم، نقطة التفويض 3): كان التجاوز
		# الصريح (300, 90) يهزم حد المصنع الأدنى فيرسم الزر بارتفاع 101u
		# (33.7dp عند 360). صار الحد (300, 144) فمنطقة اللمس ≥48dp في
		# الأحجام المعتمدة الثلاثة؛ العرض والنص والرجعة كما هي.
		var ub := UI.btn("إلغاء الحظر", func():
			var rr := await Net.req("unblock", {"userId": uid})
			if rr.ok: app.toast("تم إلغاء الحظر", "ok")
			_load(), "secondary", 144)
		ub.size_flags_horizontal = Control.SIZE_SHRINK_END
		ub.custom_minimum_size = Vector2(300, UI.TOUCH)
		# W6: صف القائمة المشترك UI.list_row بدل Screen.row_card (نفس ترتيب
		# الأطفال [الزر، الاسم] ونفس تمدد التسمية).
		body.add_child(UI.list_row([ub, nm]))
