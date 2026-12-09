extends Screen
func _setup(_a: Dictionary) -> void:
	title_label.text = "سجلّ المباريات"
	# W1: حالات التحميل/الخطأ/الفراغ عبر UI.empty_state (نفس النصوص حرفيًا).
	body.add_child(UI.empty_state("loading", "جارٍ التحميل…"))
	var r := await Net.req("history")
	UI.clear(body)
	if not r.ok:
		body.add_child(UI.empty_state("error", r.error))
		return
	var ms: Array = r.data.matches
	if ms.is_empty():
		body.add_child(UI.empty_state("empty", "لا توجد مباريات منتهية بعد. العب أول مباراة!"))
		return
	for m in ms:
		var res := str(m.get("result", ""))
		var win := res == "WIN"
		var col: Color = UI.GREEN if win else UI.RED
		var mode := "Block" if str(m.mode) == "block" else "Classic Draw"
		var lay := " · فريقان" if str(m.get("layout", "")) == "2v2" else " · لاعبان"
		var when := str(m.ended_at).substr(0, 16).replace("T", " ")
		# W5: حاوية الصف من UI.card_panel المشترك؛ حدّ لون الحالة (فوز/خسارة/
		# انسحاب) تجاوز بيانات كما هو — ألوان المصنع الثابتة لا تحمل لون النتيجة.
		var c := UI.card_panel("standard")
		c.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 28, Color(col, 0.55), 2))
		var hb := UI.hbox(18)
		c.add_child(hb)
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", UI.box(Color(col, 0.18), 22, col, 2))
		var bv := UI.vbox(0)
		var t1 := UI.lbl("فوز" if win else ("انسحاب" if res == "QUIT" else "خسارة"), 36, col, HORIZONTAL_ALIGNMENT_CENTER, true)
		t1.autowrap_mode = TextServer.AUTOWRAP_OFF
		var t2 := UI.lbl("%d نقطة" % int(m.get("final_score", 0)), 26, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		t2.autowrap_mode = TextServer.AUTOWRAP_OFF
		bv.add_child(t1)
		bv.add_child(t2)
		badge.add_child(bv)
		badge.custom_minimum_size = Vector2(200, 0)
		var rc := UI.vbox(4)
		rc.add_child(UI.lbl("%s%s" % [mode, lay], 38, UI.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, true))
		# W5: التاريخ سلسلة LTR خالصة («2026-12-09 18:51») — باتجاه نص RTL
		# تُبدّل خوارزمية Bidi ترتيب مقطعيها بصريًا (قاسه w5_probe بالبكسل:
		# ظهرت «18:51 2026-12-09»). تثبيت اتجاه نص التسمية LTR يعرضها
		# بترتيب ISO المقصود، والمحاذاة RIGHT واللون والحجم كما هي.
		var dl := UI.lbl(when, 28, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
		dl.text_direction = Control.TEXT_DIRECTION_LTR
		rc.add_child(dl)
		rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(rc)
		hb.add_child(badge)
		body.add_child(c)
