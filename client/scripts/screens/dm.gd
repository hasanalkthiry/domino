extends Screen
var uid := ""
var msgs: VBoxContainer
var input: LineEdit
var scroller: ScrollContainer
func _setup(a: Dictionary) -> void:
	uid = str(a.userId)
	title_label.text = str(a.name)
	scroller = body.get_parent()
	msgs = UI.vbox(12)
	body.add_child(msgs)
	var bar := UI.hbox(12)
	input = UI.edit("اكتب رسالة…", 300)
	input.text_submitted.connect(func(_t): _send())
	bar.add_child(input)
	var sb := UI.btn("إرسال", _send, "primary", 100)
	sb.size_flags_horizontal = Control.SIZE_SHRINK_END
	# W6: كان التجاوز (230, 100) يهزم حد المصنع الأدنى فيرسم الزر بارتفاع
	# 101u (33.7dp عند 360) — نفس فئة عيب blocked المسجّل. صار الارتفاع 144
	# (48dp)؛ العرض والنص والرجعة كما هي.
	sb.custom_minimum_size = Vector2(230, UI.TOUCH)
	bar.add_child(sb)
	var root: VBoxContainer = scroller.get_parent()
	root.add_child(bar)
	_load()

func _bubble(text: String, mine: bool) -> void:
	var p := PanelContainer.new()
	# W6: فقاعات grad_box بدل الصندوق المسطح — رسائلي متدرجة بصبغة ذهبية
	# ورسائل الطرف الآخر متدرجة داكنة، بنفس تعيين الجوانب والألوان المرجعية
	# (mine ذهبي/بداية، other داكن/نهاية) كما كان قبل إعادة البناء حرفيًا.
	if mine:
		p.add_theme_stylebox_override("panel", UI.grad_box(Color(0.32, 0.25, 0.10, 0.98), Color(0.20, 0.15, 0.06, 0.98), 28, UI.GOLD, 2))
	else:
		p.add_theme_stylebox_override("panel", UI.grad_box(Color(0.11, 0.10, 0.09, 0.98), Color(0.05, 0.05, 0.04, 0.98), 28, Color(1, 1, 1, 0.15), 2))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if mine else Control.SIZE_SHRINK_END
	var l := UI.lbl(text, 36, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
	l.custom_minimum_size = Vector2(0, 0)
	p.add_child(l)
	var h := UI.hbox(0)
	h.add_child(p)
	msgs.add_child(h)

func _load() -> void:
	var r := await Net.req("chat:dm-history", {"userId": uid})
	if not r.ok:
		msgs.add_child(UI.lbl(r.error, 34, UI.RED))
		return
	for m in r.data.messages:
		_bubble(str(m.body), str(m.sender) == str(Net.user.id))
	await get_tree().process_frame
	scroller.scroll_vertical = 100000

func _send() -> void:
	var t := input.text.strip_edges()
	if t == "":
		return
	var r := await Net.req("chat:dm", {"userId": uid, "body": t})
	if r.ok:
		input.text = ""
		_bubble(t, true)
		await get_tree().process_frame
		scroller.scroll_vertical = 100000
	else:
		app.toast(r.error, "error")

func on_evt(e: String, d) -> void:
	if e == "chat:dm" and str(d.fromId) == uid:
		_bubble(str(d.body), false)
		Fx.play("msg")
