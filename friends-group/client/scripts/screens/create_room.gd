extends Screen
var name_edit: LineEdit
var mode_opt := "classic"
var players := 2
var layout := "default"
var teams := false
var private_room := true
var turn := 30
var target := 100
var bots := 0
var lbls := {}
func _setup(_a: Dictionary) -> void:
	title_label.text = "إنشاء غرفة"
	name_edit = UI.edit("اسم الغرفة", 30)
	name_edit.text = "غرفة %s" % str(Net.user.get("displayName", ""))
	body.add_child(name_edit)
	_choice("نوع اللعب", [["كلاسيكي", "classic"], ["يمني", "yemeni"]], func(v):
		mode_opt = v
		if v == "yemeni": players = 4; teams = true; _refresh())
	_choice("نظام اللاعبين", [["٢ لاعبين", "2"], ["٤ فردي", "4"], ["٢ ضد ٢", "2v2"], ["١ ضد ٣", "1v3"]], func(v):
		match v:
			"2": players = 2; teams = false; layout = "default"
			"4": players = 4; teams = false; layout = "default"
			"2v2": players = 4; teams = true; layout = "default"
			"1v3": players = 4; teams = false; layout = "1v3"
		_refresh())
	_choice("الخصوصية", [["خاصة (بالكود)", "p"], ["عامة (تظهر بالقائمة)", "o"]], func(v): private_room = v == "p")
	_choice("مؤقت الدور", [["بلا", "0"], ["٢٠ ث", "20"], ["٣٠ ث", "30"], ["٦٠ ث", "60"]], func(v): turn = int(v), 2)
	_choice("نقاط الفوز", [["٥٠", "50"], ["١٠٠", "100"], ["١٥١", "151"], ["٢٠٠", "200"]], func(v): target = int(v), 1)
	var bl := UI.lbl("", 32, UI.MUTED)
	lbls["bots"] = bl
	body.add_child(_bots_row(bl))
	var note := UI.lbl("", 30, UI.MUTED)
	lbls["note"] = note
	body.add_child(note)
	body.add_child(UI.btn("إنشاء الغرفة", _create))
	_refresh()

func _choice(label: String, opts: Array, cb: Callable, default_idx := 0) -> void:
	body.add_child(UI.lbl(label, 34, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var row := UI.hbox(10)
	var grp := ButtonGroup.new()
	for i in opts.size():
		var o: Array = opts[i]
		var b := Button.new()
		b.text = o[0]
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0, 100)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 30)
		b.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0.4), 24, UI.GOLD, 2))
		b.add_theme_stylebox_override("hover", UI.box(Color(0, 0, 0, 0.4), 24, UI.GOLD, 2))
		b.add_theme_stylebox_override("pressed", UI.box(UI.GOLD, 24))
		b.add_theme_color_override("font_color", UI.GOLD_L)
		b.add_theme_color_override("font_hover_color", UI.GOLD_L)
		b.add_theme_color_override("font_pressed_color", Color("1a1408"))
		b.button_pressed = (i == default_idx)
		var val: String = o[1]
		b.pressed.connect(func(): Fx.tap(); cb.call(val))
		row.add_child(b)
	body.add_child(row)

func _bots_row(bl: Label) -> Control:
	var row := UI.hbox(10)
	var minus := UI.btn("−", func(): bots = maxi(0, bots - 1); _refresh(), "secondary", 90)
	var plus := UI.btn("+", func(): bots = mini(players - 1, bots + 1); _refresh(), "secondary", 90)
	minus.custom_minimum_size = Vector2(120, 90)
	plus.custom_minimum_size = Vector2(120, 90)
	minus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(plus)
	row.add_child(bl)
	row.add_child(minus)
	return row

func _refresh() -> void:
	bots = mini(bots, players - 1)
	lbls.bots.text = "بوتات الخادم: %d  (تملأ المقاعد الفارغة)" % bots
	var s := "اللاعبون: %d" % players
	if layout == "1v3":
		s += " · لاعب واحد (المقعد الأول) ضد الثلاثة الباقين"
	elif teams:
		s += " · فريقان متقابلان"
	lbls.note.text = s

func _create() -> void:
	var opts := {"name": name_edit.text.strip_edges() if name_edit.text.strip_edges() != "" else "غرفة", "mode": mode_opt, "maxPlayers": players,
		"isPrivate": private_room, "turnSeconds": turn, "targetScore": target, "bots": bots, "teams": teams, "layout": layout}
	var r := await Net.req("room:create", {"opts": opts})
	if not r.ok:
		app.toast(r.error, "error")
		return
	Net.lobby = r.data.lobby
	app.go("lobby", {}, true)
