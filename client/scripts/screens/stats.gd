extends Screen
func _setup(_a: Dictionary) -> void:
	title_label.text = "إحصائياتي"
	await Net.refresh_me()
	var s: Dictionary = Net.stats
	var lvl := int(s.get("level", 1))
	var xp := int(s.get("xp", 0))
	# W5: بطاقة المستوى على UI.card_panel وشريط الخبرة على UI.progress_bar
	# المشتركين (نفس قيم profile؛ الارتفاع 26 بدل 40 توحيد مصنع موثّق).
	# Q14: المعادلة xp % 250 كما هي — التغيير بصري فقط.
	var c := UI.card_panel("standard")
	var v := UI.vbox(12)
	c.add_child(v)
	v.add_child(UI.lbl("المستوى %d" % lvl, 70, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UI.progress_bar(xp % 250, 250))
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
		# W1: UI.stat_tile المشترك (القيم والتسميات كما هي؛ الأسلوب موحّد مع profile).
		grid.add_child(UI.stat_tile(str(row[1]), str(row[0])))
