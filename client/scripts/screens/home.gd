extends Screen
var info: Label
func _init() -> void:
	nav_key = "home"
	show_back = false

func _setup(_a: Dictionary) -> void:
	title_label.text = "قروب الأصدقاء"
	_fill()

func _fill() -> void:
	UI.clear(body)
	var u: Dictionary = Net.user
	var hd := UI.hbox(24)
	hd.add_child(UI.avatar(str(u.get("displayName", "")), 130))
	var v := UI.vbox(6)
	hd.add_child(v)
	v.add_child(UI.lbl(str(u.get("displayName", "")), 48, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
	info = UI.lbl("المعرف: %s   ·   المستوى %d" % [str(u.get("playerTag", "")), int(Net.stats.get("level", 1))], 30, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	v.add_child(info)
	body.add_child(hd)
	# بطاقة البطل — W3: تدرج زمردي UI.grad_box بدل لون FELT_D المسطح
	# (الحد الذهبي نفسه؛ المحتوى والزر نفسهما).
	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", UI.grad_box(UI.FELT, UI.FELT_D, 40, Color(UI.GOLD, 0.55), 3))
	var hv := UI.vbox(14)
	hero.add_child(hv)
	hv.add_child(UI.lbl("جاهز للطاولة؟", 56, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
	hv.add_child(UI.lbl("العب مباراة سريعة لاعبين اثنين مع لاعب متاح، أو أنشئ غرفتك مع أصحابك.", 30, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT))
	hv.add_child(UI.btn("العب الحين", _quick, "primary", 120))
	body.add_child(hero)
	# ثلاث بطاقات سريعة — W3: أيقونات ActionIcon المعبأة بدل الرموز النصية
	# ("+" / "#" / "♟"). الوجهات والترتيب كما هما.
	var row := UI.hbox(16)
	row.add_child(_tile("إنشاء غرفة", "plus", func(): app.go("create")))
	row.add_child(_tile("انضمام بكود", "code", func(): app.go("join")))
	row.add_child(_tile("الأصدقاء", "users", func(): app.go("friends")))
	body.add_child(row)
	# W3: عنوان القسم عبر المصنع المشترك UI.section_label (المقاس 34 نفسه).
	body.add_child(UI.section_label("اختصارات", 34))
	var r2 := UI.hbox(16)
	r2.add_child(UI.btn("إحصائياتي", func(): app.go("stats"), "secondary", 96))
	r2.add_child(UI.btn("سجلّ المباريات", func(): app.go("history"), "secondary", 96))
	body.add_child(r2)
	var r3 := UI.hbox(16)
	r3.add_child(UI.btn("ملفي", func(): app.go("profile"), "secondary", 96))
	r3.add_child(UI.btn("الإعدادات", func(): app.go("settings"), "secondary", 96))
	body.add_child(r3)
	if not Net.online:
		body.add_child(UI.lbl("غير متصل بالخادم، جارٍ إعادة الاتصال…", 32, UI.RED))

func _tile(text: String, icon: String, cb: Callable) -> Button:
	var b := UI.btn("", cb, "secondary", 190)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	var ic := ActionIcon.new(icon)
	ic.custom_minimum_size = Vector2(76, 76)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ic)
	var l := UI.lbl(text, 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	b.add_child(col)
	return b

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
