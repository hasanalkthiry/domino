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
	body.add_child(UI.lbl("اسم الغرفة", 30, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	name_edit = UI.edit("اسم الغرفة", 30)
	name_edit.text = "غرفة %s" % str(Net.user.get("displayName", ""))
	body.add_child(name_edit)
	var top := UI.hbox(14)
	top.add_child(_seg("النمط", [["Classic", "draw"], ["Block", "block"]], 0, func(v):
		system_opt = v
		_refresh()))
	top.add_child(_seg("اللاعبون", [["2", "2"], ["4", "4"]], 0, func(v):
		players = int(v)
		_refresh()))
	body.add_child(top)
	body.add_child(UI.lbl("هدف النقاط  ·  الافتراضي 100", 30, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	_target_chips()
	body.add_child(_seg("مؤقت الدور", [["بلا", "0"], ["20 ث", "20"], ["30 ث", "30"], ["60 ث", "60"]], 2, func(v): turn = int(v)))
	var bl := UI.lbl("", 32, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
	lbls["bots"] = bl
	body.add_child(_bots_card(bl))
	body.add_child(_privacy_card())
	var note := UI.lbl("", 28, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	lbls["note"] = note
	body.add_child(note)
	body.add_child(UI.btn("إنشاء الغرفة  +", _create, "primary", 124))
	_refresh()

# شريط مقاطع (Segmented): مسار داكن وزر ذهبي للمحدد، كما في الموكاب 06
func _seg(label: String, opts: Array, default_idx: int, cb: Callable) -> Control:
	var col := UI.vbox(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UI.lbl(label, 30, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var track := PanelContainer.new()
	track.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.55), 30, Color(0.84, 0.63, 0.24, 0.35), 2))
	var row := UI.hbox(6)
	track.add_child(row)
	var grp := ButtonGroup.new()
	for i in opts.size():
		var o: Array = opts[i]
		var b := Button.new()
		b.text = o[0]
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0, UI.TOUCH)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 34 if opts.size() <= 2 else 28)
		_seg_style(b, 24)
		b.button_pressed = (i == default_idx)
		var val: String = o[1]
		b.pressed.connect(func(): Fx.tap(); cb.call(val))
		row.add_child(b)
	col.add_child(track)
	return col

func _seg_style(b: Button, r: int) -> void:
	var off := UI.box(Color(0, 0, 0, 0), r)
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", off)
	b.add_theme_stylebox_override("focus", off)
	var on := UI.box(UI.GOLD_L, r)
	on.shadow_color = Color(0, 0, 0, 0.45)
	on.shadow_size = 8
	on.shadow_offset = Vector2(0, 4)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", UI.MUTED)
	b.add_theme_color_override("font_hover_color", UI.MUTED)
	b.add_theme_color_override("font_pressed_color", Color("1a1408"))
	b.add_theme_color_override("font_hover_pressed_color", Color("1a1408"))

# قيم الهدف الثابتة فقط (D-10). لا إدخال حر. الافتراضي 100
const TARGETS := [20, 50, 100, 150, 200, 250, 300, 350, 400, 450, 500]
func _target_chips() -> void:
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	g.alignment = FlowContainer.ALIGNMENT_CENTER
	var grp := ButtonGroup.new()
	for t in TARGETS:
		var b := Button.new()
		b.text = str(t)
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(172, UI.TOUCH)
		b.add_theme_font_size_override("font_size", 32)
		var off := UI.box(Color(0.23, 0.17, 0.08, 0.9), 42, Color(0.84, 0.63, 0.24, 0.45), 2)
		b.add_theme_stylebox_override("normal", off)
		b.add_theme_stylebox_override("hover", off)
		b.add_theme_stylebox_override("focus", off)
		var on := UI.box(UI.GOLD_L, 42)
		on.shadow_color = Color(0, 0, 0, 0.45)
		on.shadow_size = 8
		on.shadow_offset = Vector2(0, 4)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_color_override("font_color", UI.GOLD_L)
		b.add_theme_color_override("font_hover_color", UI.GOLD_L)
		b.add_theme_color_override("font_pressed_color", Color("1a1408"))
		b.add_theme_color_override("font_hover_pressed_color", Color("1a1408"))
		b.button_pressed = (t == target)
		var val: int = t
		b.pressed.connect(func(): Fx.tap(); target = val)
		g.add_child(b)
	body.add_child(g)

func _row_card(inner: Control) -> Control:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UI.box(Color(0.12, 0.10, 0.07, 0.95), 28, Color(0.84, 0.63, 0.24, 0.3), 2))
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
	var sw := Button.new()
	sw.toggle_mode = true
	sw.custom_minimum_size = Vector2(130, 70)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track_off := UI.box(Color(0.08, 0.07, 0.05, 1), 35, Color(0.84, 0.63, 0.24, 0.35), 2)
	var track_on := UI.box(Color(0.12, 0.42, 0.30, 1), 35, Color(0.30, 0.68, 0.48, 0.8), 2)
	for st in ["normal", "hover", "focus"]:
		sw.add_theme_stylebox_override(st, track_off)
	for st in ["pressed", "hover_pressed"]:
		sw.add_theme_stylebox_override(st, track_on)
	sw.text = "●"
	sw.add_theme_font_size_override("font_size", 44)
	sw.add_theme_color_override("font_color", UI.MUTED)
	sw.add_theme_color_override("font_hover_color", UI.MUTED)
	sw.add_theme_color_override("font_pressed_color", UI.GOLD_L)
	sw.add_theme_color_override("font_hover_pressed_color", UI.GOLD_L)
	sw.alignment = HORIZONTAL_ALIGNMENT_LEFT
	sw.button_pressed = private_room
	sw.toggled.connect(func(on): Fx.tap(); private_room = on; sw.alignment = HORIZONTAL_ALIGNMENT_RIGHT if on else HORIZONTAL_ALIGNMENT_LEFT; _refresh())
	sw.alignment = HORIZONTAL_ALIGNMENT_RIGHT if private_room else HORIZONTAL_ALIGNMENT_LEFT
	var col := UI.vbox(2)
	var t := UI.lbl("غرفة خاصة", 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	var sub := UI.lbl("", 26, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	lbls["priv"] = sub
	col.add_child(t)
	col.add_child(sub)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(UI.hit_wrap(sw))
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
