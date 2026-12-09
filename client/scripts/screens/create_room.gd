extends Screen
var name_edit: LineEdit
var system_opt := "draw"
var players := 2
var private_room := true
var turn := 30
var target := 100
var bots := 0
var lbls := {}
func _setup(_a: Dictionary) -> void:
	title_label.text = "إنشاء غرفة"
	body.add_child(UI.section_label("اسم الغرفة"))
	name_edit = UI.field("اسم الغرفة", 30)
	name_edit.text = "غرفة %s" % str(Net.user.get("displayName", ""))
	body.add_child(name_edit)
	var top := UI.hbox(14)
	top.add_child(UI.segmented("النمط", [["Classic", "draw"], ["Block", "block"]], 0, func(v):
		system_opt = v
		_refresh()))
	top.add_child(UI.segmented("اللاعبون", [["2", "2"], ["4", "4"]], 0, func(v):
		players = int(v)
		_refresh()))
	body.add_child(top)
	body.add_child(UI.section_label("هدف النقاط  ·  الافتراضي 100"))
	body.add_child(UI.chip_flow(TARGETS, TARGETS.find(target), func(v): target = v))
	body.add_child(UI.segmented("مؤقت الدور", [["بلا", "0"], ["20 ث", "20"], ["30 ث", "30"], ["60 ث", "60"]], 2, func(v): turn = int(v)))
	var bl := UI.lbl("", 32, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
	lbls["bots"] = bl
	body.add_child(_bots_card(bl))
	body.add_child(_privacy_card())
	var note := UI.lbl("", 28, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	lbls["note"] = note
	body.add_child(note)
	body.add_child(UI.btn("إنشاء الغرفة  +", _create, "primary", 124))
	_refresh()

# قيم الهدف الثابتة فقط (D-10). لا إدخال حر. الافتراضي 100
# (W1: الدوال المحلية للشريط المقطعي ورقائق الهدف حُذفت — حلّت محلها
# مصانع UI.segmented/UI.chip_flow المشتركة بنفس القيم الأسلوبية والسلوك.)
const TARGETS := [20, 50, 100, 150, 200, 250, 300, 350, 400, 450, 500]

func _row_card(inner: Control) -> Control:
	# W4: بطاقة الصف على UI.card_panel("standard") المشترك (نفس الألوان
	# والحد؛ نصف القطر موحّد 28->30 كما في بقية بطاقات standard).
	var c := UI.card_panel("standard")
	c.add_child(inner)
	return c

func _bots_card(bl: Label) -> Control:
	var row := UI.hbox(10)
	var minus := UI.btn("−", func(): bots = maxi(0, bots - 1); _refresh(), "secondary", 84)
	var plus := UI.btn("+", func(): bots = mini(players - 1, bots + 1); _refresh(), "secondary", 84)
	minus.custom_minimum_size = Vector2(UI.TOUCH, UI.TOUCH)
	plus.custom_minimum_size = Vector2(UI.TOUCH, UI.TOUCH)
	minus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(plus)
	row.add_child(bl)
	row.add_child(minus)
	return _row_card(row)

func _privacy_card() -> Control:
	var row := UI.hbox(12)
	# W1: UI.switch المشترك (نفس المسار 130x70 والخط 44 والألوان) داخل hit_wrap.
	var sw := UI.switch(private_room, func(on): Fx.tap(); private_room = on; _refresh())
	var col := UI.vbox(2)
	var t := UI.lbl("غرفة خاصة", 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	var sub := UI.lbl("", 26, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	lbls["priv"] = sub
	col.add_child(t)
	col.add_child(sub)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sw)
	row.add_child(col)
	return _row_card(row)

func _refresh() -> void:
	bots = mini(bots, players - 1)
	lbls.bots.text = "بوتات الخادم: %d  (تملأ المقاعد الفارغة)" % bots
	if lbls.has("priv"):
		lbls.priv.text = "الدخول بالكود أو الدعوة فقط" if private_room else "تظهر في قائمة الغرف العامة"
	var s := "اللاعبون: %d" % players
	if players == 4:
		s += " · فريقان متقابلان (المقعدان ١ و٣ ضد ٢ و٤)"
		if system_opt == "draw":
			s += "\nلا سحب فعلي في الأربعة: تمرّر عند عدم وجود حركة"
	elif system_opt == "block":
		s += " · Block: بلا سحب، والأحجار غير الموزعة خارج اللعب"
	lbls.note.text = s

func _create() -> void:
	var opts := {"name": name_edit.text.strip_edges() if name_edit.text.strip_edges() != "" else "غرفة", "system": system_opt, "maxPlayers": players,
		"isPrivate": private_room, "turnSeconds": turn, "targetScore": target, "bots": bots}
	var r := await Net.req("room:create", {"opts": opts})
	if not r.ok:
		app.toast(r.error, "error")
		return
	Net.lobby = r.data.lobby
	app.go("lobby", {}, true)
