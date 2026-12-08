extends Screen
func _setup(_a: Dictionary) -> void:
	title_label.text = "إحصائياتي"
	await Net.refresh_me()
	var s: Dictionary = Net.stats
	var lvl := int(s.get("level", 1))
	var xp := int(s.get("xp", 0))
	var c := UI.card()
	var v := UI.vbox(12)
	c.add_child(v)
	v.add_child(UI.lbl("المستوى %d" % lvl, 70, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true))
	var pb := ProgressBar.new()
	pb.min_value = 0
	pb.max_value = 250
	pb.value = xp % 250
	pb.custom_minimum_size = Vector2(0, 40)
	pb.show_percentage = false
	v.add_child(pb)
	v.add_child(UI.lbl("خبرة %d  (%d / 250 للمستوى التالي)" % [xp, xp % 250], 32, UI.MUTED))
	body.add_child(c)
	var played := int(s.get("matchesPlayed", 0))
	var wins := int(s.get("wins", 0))
	var rows := [["المباريات", played], ["الانتصارات", wins], ["الخسائر", int(s.get("losses", 0))],
			["نسبة الفوز", ("%d%%" % int(round(100.0 * wins / played))) if played > 0 else "—"],
			["السلسلة الحالية", int(s.get("winStreak", 0))], ["أفضل سلسلة", int(s.get("bestWinStreak", 0))],
			["مجموع النقاط", int(s.get("totalPoints", 0))]]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.layout_direction = Control.LAYOUT_DIRECTION_LTR
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	body.add_child(grid)
	for row in rows:
		var t := PanelContainer.new()
		t.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 28, Color(UI.GOLD, 0.3), 2))
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tv := UI.vbox(2)
		var a := UI.lbl(str(row[1]), 60, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
		a.autowrap_mode = TextServer.AUTOWRAP_OFF
		var b := UI.lbl(str(row[0]), 30, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		tv.add_child(a)
		tv.add_child(b)
		t.add_child(tv)
		grid.add_child(t)
