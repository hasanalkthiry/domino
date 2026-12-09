extends Screen
func _init() -> void:
	show_back = false
class Crown extends Control:
	var col := Color("e9bd68")
	func _init() -> void:
		custom_minimum_size = Vector2(220, 170)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		var w := 200.0
		var o := Vector2((size.x - w) / 2.0, 10)
		var pts := PackedVector2Array([Vector2(0, 150), Vector2(0, 40), Vector2(50, 90), Vector2(100, 0), Vector2(150, 90), Vector2(200, 40), Vector2(200, 150)])
		var p2 := PackedVector2Array()
		for p in pts:
			p2.append(o + p)
		p2.append(o + pts[0])
		draw_circle(o + Vector2(100, 80), 120, Color(0.84, 0.63, 0.24, 0.10))
		draw_polyline(p2, col, 8.0, true)
		draw_line(o + Vector2(0, 150), o + Vector2(200, 150), col, 8.0, true)
		for c in [Vector2(0, 40), Vector2(100, 0), Vector2(200, 40)]:
			draw_circle(o + c, 9, col)

func _setup(_a: Dictionary) -> void:
	title_label.visible = false
	var r: Dictionary = Net.last_result
	var me := str(Net.user.id)
	var my_seat := 0
	var pc: int = (r.get("players", []) as Array).size()
	for p in r.get("players", []):
		if str(p.id) == me:
			my_seat = int(p.seat)
	var my_side := my_seat if pc == 2 else my_seat % 2
	var win := false
	for p in r.get("players", []):
		if str(p.id) == me and str(p.result) == "WIN":
			win = true
	# T1: لا تشغيل مباشر هنا — الصوت مملوك لنافذة النهاية (match.gd) عبر
	# Fx.play_result؛ الاستدعاء هنا بنفس المفتاح يُتجاهل إن سبق التشغيل،
	# ويشغّل مرة واحدة فقط إن فُتحت شاشة النتائج مباشرة دون النافذة.
	var names := {}
	for p in Net.match_state.get("players", []):
		names[str(p.id)] = str(p.displayName)
	# W5 (Q4): التاج للفوز المُحرَز باللعب فقط. الخسارة والانسحاب بنفس الهيكل
	# ونبرة هادئة وبلا تاج. إشارة الانسحاب الموثوقة هي علامة QUIT في الحمولة
	# نفسها (الخادم يضعها لمقعد المنسحب في finishBySide) — لا نص winReason:
	# قيمه الحقيقية عربية حرة («انسحاب <اسم>» / «وصل لنقاط الهدف …») فلا
	# تطابق مفاتيح إنجليزية أبدًا، والفوز بانسحاب الخصم له QUIT في الحمولة.
	var withdrawal := false
	for p in r.get("players", []):
		if str(p.result) == "QUIT":
			withdrawal = true
	if win and not withdrawal:
		body.add_child(Crown.new())
	body.add_child(UI.lbl(("فزتم!" if pc == 4 else "فزت!") if win else "انتهت المباراة", 96, UI.GOLD_L if win else UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true))
	var partner := ""
	if win and pc == 4:
		for p in r.players:
			if int(p.seat) % 2 == my_side and str(p.id) != me:
				partner = str(names.get(str(p.id), ""))
	var sub := ("أنت و%s فزتم بالمباراة" % partner) if partner != "" else ("مبروك لك!" if win else "حظ أوفر، العبها مرة ثانية")
	body.add_child(UI.lbl(sub, 34, UI.MUTED))
	body.add_child(UI.lbl(_reason(str(r.get("winReason", ""))), 28, UI.MUTED))
	# بطاقة النتيجة: نحن ضد هم
	var us := 0
	var them := 0
	for p in r.get("players", []):
		var sd := int(p.seat) if pc == 2 else int(p.seat) % 2
		if sd == my_side:
			us = int(p.finalScore)
		else:
			them = int(p.finalScore)
	# W5: بطاقة النتيجة على UI.card_panel المشترك (الهوية الموحدة).
	var sc := UI.card_panel("standard")
	var sr := UI.hbox(12)
	sc.add_child(sr)
	# T1: التشغيل الوحيد المسموح من هذه الشاشة — بنفس مفتاح نافذة النهاية.
	Fx.play_result(win, str(Net.lobby.get("code", "")) + "|" + str(Net.last_result))
	var cu := UI.vbox(2)
	cu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cu.add_child(UI.lbl("نحن" if pc == 4 else "أنت", 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_LEFT, true))
	cu.add_child(UI.lbl(str(us), 110, UI.GOLD_L if us >= them else UI.IVORY, HORIZONTAL_ALIGNMENT_LEFT, true))
	var ct := UI.vbox(2)
	ct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ct.add_child(UI.lbl("هم" if pc == 4 else "الخصم", 34, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
	ct.add_child(UI.lbl(str(them), 110, UI.GOLD_L if them > us else UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
	var mid := UI.lbl("الهدف %d" % int(Net.lobby.get("targetScore", 100)), 28, UI.MUTED)
	mid.autowrap_mode = TextServer.AUTOWRAP_OFF
	sr.add_child(cu)
	sr.add_child(mid)
	sr.add_child(ct)
	body.add_child(sc)
	# سجل الجولات
	var rounds: Array = r.get("rounds", [])
	if rounds.size() > 0:
		var lc := UI.card_panel("standard")
		var lv := UI.vbox(6)
		lc.add_child(lv)
		lv.add_child(UI.lbl("سجل الجولات", 32, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true))
		for rd in rounds:
			var side = rd.get("winnerSide")
			var us_pts := 0
			var th_pts := 0
			if side != null:
				if int(side) == my_side:
					us_pts = int(rd.points)
				else:
					th_pts = int(rd.points)
			var line := UI.hbox(8)
			var l1 := UI.lbl(str(th_pts), 34, UI.IVORY, HORIZONTAL_ALIGNMENT_LEFT, true)
			l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var l2 := UI.lbl(str(us_pts), 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true)
			l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var l3 := UI.lbl("الجولة %d%s" % [int(rd.roundNo), "  (تعادل)" if side == null else ""], 30, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
			l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(l3)
			line.add_child(l2)
			line.add_child(l1)
			lv.add_child(line)
		body.add_child(lc)
	for p in r.get("players", []):
		if str(p.result) == "QUIT":
			body.add_child(UI.lbl("%s انسحب" % ("أنت" if str(p.id) == me else names.get(str(p.id), "لاعب")), 30, UI.RED))
	var code := str(Net.lobby.get("code", ""))
	var bar := UI.hbox(12)
	var home := UI.btn("الرئيسية", func():
		await Net.req("room:leave", {"code": code})
		Net.lobby = {}
		Net.match_state = {}
		app.reset_to("home"), "secondary", 124)
	var again := UI.btn("إعادة اللعب", func():
		var rr := await Net.req("match:rematch", {"code": code})
		if rr.ok:
			app.toast("بانتظار بقية اللاعبين…", "ok")
		else:
			app.toast(rr.error, "error"), "primary", 124)
	bar.add_child(home)
	bar.add_child(again)
	body.add_child(bar)
	body.add_child(UI.btn("الرجوع للغرفة", func(): app.go("lobby", {}, true), "secondary"))

func _reason(r: String) -> String:
	match r:
		"domino": return "انتهت بدومينو (أنهى أحدهم أحجاره)"
		"blocked": return "اللعب مقفل"
		"score": return "وصل الهدف"
		"quit": return "انسحب لاعب"
		"disconnect": return "انقطاع لاعب"
	return r

func on_evt(e: String, d) -> void:
	if e == "room:lobby" and str(d.get("status", "")) == "lobby":
		Net.match_state = {}
		app.go("lobby", {}, true)
	elif e == "match:started":
		pass
