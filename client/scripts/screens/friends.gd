extends Screen
var invite_code := ""
var tag_edit: LineEdit
var list: VBoxContainer
func _init() -> void:
	nav_key = "friends"
	show_back = false

func _setup(a: Dictionary) -> void:
	title_label.text = "الأصدقاء" if not a.has("invite_code") else "دعوة صديق"
	invite_code = str(a.get("invite_code", ""))
	var add := UI.hbox(12)
	tag_edit = UI.field("معرّف اللاعب (٦ أرقام)", 6)
	tag_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	add.add_child(tag_edit)
	var ab := UI.btn("إضافة", _add, "primary", 100)
	ab.size_flags_horizontal = Control.SIZE_SHRINK_END
	ab.custom_minimum_size = Vector2(220, 100)
	add.add_child(ab)
	body.add_child(_panel(add, 12))
	list = UI.vbox(14)
	body.add_child(list)
	_load()

func _add() -> void:
	var t := tag_edit.text.strip_edges()
	if t.length() != 6 or not t.is_valid_int():
		app.toast("المعرّف ٦ أرقام", "error")
		return
	var r := await Net.req("friend:add", {"playerTag": t})
	if r.ok:
		tag_edit.text = ""
		app.toast("تم صار صديقاً" if r.data.status == "friend" else "أُرسل الطلب", "ok")
		_load()
	else:
		app.toast(r.error, "error")

func _load() -> void:
	var r := await Net.req("friends")
	if not is_instance_valid(list):
		return
	UI.clear(list)
	if not r.ok:
		list.add_child(UI.lbl(r.error, 36, UI.RED))
		return
	var fs: Array = r.data.friends
	if fs.is_empty():
		list.add_child(UI.lbl("لا أصدقاء بعد. أضف صديقاً بمعرّفه.", 38, UI.MUTED))
		return
	var groups := [["طلبات الصداقة", []], ["متصل الآن", []], ["غير متصل", []]]
	for f in fs:
		var st := str(f.status)
		if st == "incoming":
			groups[0][1].append(f)
		elif st == "friend" and f.online:
			groups[1][1].append(f)
		else:
			groups[2][1].append(f)
	for g in groups:
		var items: Array = g[1]
		if items.is_empty():
			continue
		# W6: عنوان المجموعة عبر UI.section_label المشترك (توحيد مصنع موثّق في
		# W6_SOCIAL: كان GOLD_L عريض 34، والمصنع يعطي MUTED — نفس توحيد W3).
		var hd := UI.section_label("%s (%d)" % [g[0], items.size()], 34)
		list.add_child(hd)
		for f in items:
			list.add_child(_card(f))

func _panel(inner: Control, pad := 16) -> Control:
	# W6: بطاقة المصنع المشتركة بدل الصندوق المحلي (توحيد نصف القطر 28←30
	# كما في W4/W5؛ نفس الألوان والحد).
	var c := UI.card_panel("standard")
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, pad)
	m.add_child(inner)
	c.add_child(m)
	return c

## زر إجراء بأيقونة ActionIcon معبّأة + تسمية نصية تحتها (نمط بلاطات W3 في
## Home): منطقة لمس 144×144 على الأقل (48dp) وتوزيع متساوٍ للعرض داخل الصف،
## فلا فيض عند 360dp مهما بلغ عدد الإجراءات. الأيقونة والتسمية بلون يباين نوع
## الزر (داكن على الذهبي، ذهبي على الداكن). meta: action/uid لأدوات QA.
func _act(action: String, icon: String, text: String, uid: String, cb: Callable, kind := "secondary") -> Button:
	var b := UI.btn("", cb, kind, 144)
	b.tooltip_text = text
	b.set_meta("action", action)
	b.set_meta("uid", uid)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	var ic := ActionIcon.new(icon)
	ic.custom_minimum_size = Vector2(56, 56)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if kind == "primary":
		ic.col = Color("1a1408")
	col.add_child(ic)
	var l := UI.lbl(text, 26, Color("1a1408") if kind == "primary" else UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	b.add_child(col)
	return b

func _card(f: Dictionary) -> Control:
	var uid := str(f.id)
	var nm := str(f.displayName)
	var v := UI.vbox(10)
	var c := _panel(v, 16)
	var top := UI.hbox(16)
	top.add_child(UI.avatar(nm, 88))
	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.lbl(nm, 40, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
	var st := str(f.status)
	var line := "#%s" % str(f.playerTag)
	if st == "friend":
		line += "  ·  " + ("متصل" if f.online else "غير متصل")
	elif st == "incoming":
		line += "  ·  أرسل لك طلب صداقة"
	else:
		line += "  ·  بانتظار قبوله"
	info.add_child(UI.lbl(line, 30, UI.GREEN if (st == "friend" and f.online) else UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	top.add_child(info)
	v.add_child(top)
	var row := UI.hbox(10)
	if st == "incoming":
		row.add_child(_act("accept", "check", "قبول", uid, func():
			var r := await Net.req("friend:accept", {"userId": uid})
			if not r.ok: app.toast(r.error, "error")
			_load(), "primary"))
		row.add_child(_act("decline", "x", "رفض", uid, func(): await _remove(uid)))
	elif st == "sent":
		row.add_child(_act("cancel", "x", "إلغاء الطلب", uid, func(): await _remove(uid)))
	else:
		if invite_code != "":
			row.add_child(_act("invite", "send", "دعوة", uid, func():
				var r := await Net.req("room:invite", {"code": invite_code, "userId": uid})
				app.toast("أُرسلت الدعوة" if r.ok else r.error, "ok" if r.ok else "error"), "primary"))
		else:
			row.add_child(_act("chat", "chat", "دردشة", uid, func(): app.go("dm", {"userId": uid, "name": nm}), "primary"))
		row.add_child(_act("block", "block", "حظر", uid, func():
			app.confirm("حظر %s؟ سيُحذف من أصدقائك ولن تصلك رسائله." % nm, func():
				var r := await Net.req("block", {"userId": uid})
				app.toast("تم الحظر" if r.ok else r.error, "ok" if r.ok else "error")
				_load())))
		row.add_child(_act("report", "flag", "إبلاغ", uid, func(): app.go("report", {"userId": uid, "name": nm})))
		row.add_child(_act("remove", "x", "إزالة", uid, func(): app.confirm("إزالة %s من الأصدقاء؟" % nm, func(): await _remove(uid))))
	v.add_child(row)
	return c

func _remove(uid: String) -> void:
	var r := await Net.req("friend:remove", {"userId": uid})
	if not r.ok:
		app.toast(r.error, "error")
	_load()

func on_evt(e: String, _d) -> void:
	if e == "friends:changed" or e == "friend:request" or e == "friend:presence":
		_load()

func _rank(f: Dictionary) -> int:
	return (0 if str(f.status) == "incoming" else 1) * 2 + (0 if f.online else 1)
