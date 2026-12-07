extends Screen
func _init() -> void:
	show_back = false
func _setup(_a: Dictionary) -> void:
	var r: Dictionary = Net.last_result
	var me := str(Net.user.id)
	var won := str(r.get("winnerId", "")) == me
	var my_team_won := false
	for p in r.get("players", []):
		if str(p.id) == me and str(p.result) == "WIN":
			my_team_won = true
	var win := won or my_team_won
	title_label.text = "فزت!" if win else "انتهت المباراة"
	Fx.play("win" if win else "lose")
	Fx.buzz(120 if win else 60)
	var names := {}
	for p in Net.match_state.get("players", []):
		names[str(p.id)] = str(p.displayName)
	var c := UI.card()
	var v := UI.vbox(10)
	c.add_child(v)
	v.add_child(UI.lbl("مبروك لك!" if win else "حظ أوفر، العبها مرة ثانية", 54, UI.GREEN if win else UI.GOLD_L, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UI.lbl(_reason(str(r.get("winReason", ""))), 32, UI.MUTED))
	body.add_child(c)
	for p in r.get("players", []):
		var pid := str(p.id)
		var res := str(p.result)
		body.add_child(row_card([
			UI.lbl("%d نقطة\n%d متبقية" % [int(p.finalScore), int(p.pipsLeft)], 32, UI.GOLD_L, HORIZONTAL_ALIGNMENT_LEFT, true),
			UI.lbl("%s%s" % [("أنت" if pid == me else names.get(pid, "لاعب")), "  (فائز)" if res == "WIN" else ("  (انسحب)" if res == "QUIT" else "")], 40, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true)]))
	var code := str(Net.lobby.get("code", ""))
	body.add_child(UI.btn("إعادة اللعب (نفس الغرفة)", func():
		var rr := await Net.req("match:rematch", {"code": code})
		if rr.ok:
			app.toast("بانتظار بقية اللاعبين…", "ok")
		else:
			app.toast(rr.error, "error")))
	body.add_child(UI.btn("الرجوع للغرفة", func(): app.go("lobby", {}, true), "secondary"))
	body.add_child(UI.btn("القائمة الرئيسية", func():
		await Net.req("room:leave", {"code": code})
		Net.lobby = {}
		Net.match_state = {}
		app.reset_to("home"), "secondary"))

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
