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
	# الجانب الفعلي: SHRINK وحده لا يحرّك الفقاعة داخل صف HBox — بلا EXPAND
	# تُحزم الفقاعة عند جهة البداية مهما كانت قيمة SHRINK، فارتكزت الصادرة
	# والواردة معًا إلى الحافة اليمنى (قياس Instinct عند 1080×1920: الذهبية
	# 120u من x=920 والداكنة 264u من x=776 وكلتاهما تنتهي عند x=1040).
	# SIZE_EXPAND (بلا FILL — فـFILL يمدّ الفقاعة لعرض الصف كاملًا ويهزم
	# SHRINK، قِيس فعليًا: فقاعة 1000u) يخصّص مساحة الصف الزائدة للفقاعة
	# وSHRINK يبقيها عند حدّها الأدنى محاذاةً لجهتها: BEGIN = يمين في جذر
	# RTL (الصادر)، END = يسار (الوارد) — ويُتحقق من حدود المستطيل
	# الفعلية في اختبار الفقاعات لا من قيم الأعلام.
	p.size_flags_horizontal = Control.SIZE_EXPAND | (Control.SIZE_SHRINK_BEGIN if mine else Control.SIZE_SHRINK_END)
	var l := UI.lbl(text, 36, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
	# إصلاح مقروئية الفقاعة (موافقة حسن الصريحة 2026-12-10 — فرع منفصل،
	# خارج W9 المعلّقة): كانت التسمية ذات الالتفاف التلقائي (UI.lbl) بلا
	# حد أدنى للعرض داخل حاوية تنكمش لمحتواها، فانهار عرض النص إلى ~1u
	# (فقاعة 57u = حشوة 56 + نص 1) والتفّت الرسائل القصيرة حرفًا حرفًا
	# في عمود ضيق (قياس Instinct: 23 و29 سطرًا لرسالتين قصيرتين).
	# الآن: عرض التسمية يستند لقياس النص الفعلي بخط الثيم، بحد أدنى
	# مقروء وسقف نسبي من عرض الصف المتاح يترك هامشًا (72% شاملًا حشوة
	# الفقاعة 28+28)، فيبقى القصير بحجمه الطبيعي ويلتف الطويل عند
	# السقف دون قصّ. الجوانب والألوان والمحاذاة كما هي حرفيًا.
	var row_w := msgs.size.x if msgs != null and msgs.size.x > 0.0 else get_viewport_rect().size.x - 80.0
	var cap := maxf(120.0, row_w * 0.72 - 56.0)
	var font := l.get_theme_font("font")
	var fsize := l.get_theme_font_size("font_size")
	var text_w := 0.0
	for line in text.split("\n"):
		text_w = maxf(text_w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)
	l.custom_minimum_size = Vector2(clampf(text_w + 2.0, 60.0, cap), 0)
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
