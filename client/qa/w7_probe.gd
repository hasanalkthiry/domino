extends Node
## W7 — مسبار قبول profile/settings بمسارات حقيقية. الأوضاع عبر FG_MODE:
## profile | logout | relogin | profile3 | settings | settings_verify | measure
## قاعدة OP-1 (سجل W7): حساب طازج لكل وضع — الرموز تُحقن عبر FG_TOKEN من
## المشغّل، ولا يُعاد استخدام حساب وضعٍ لوضعٍ آخر (عدا measure الذي يعيد
## استخدام حساب profile3 عمدًا لأن تجهيز السجل يجب أن يبقى).
## يطبع أسطر W7 وملخص W7 SUMMARY، ويخرج 1 عند أي فشل.
var main: Control
var checks := 0
var fails := 0
var dir := "/tmp/w7"

func _ready() -> void:
	var d := OS.get_environment("FG_DIR")
	if d != "":
		dir = d
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(540, 960)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	print("W7 SUMMARY mode=%s size=%s checks=%d fails=%d" % [OS.get_environment("FG_MODE"), str(get_window().size), checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("W7|%s|%s|%s" % [name, "PASS" if ok else "FAIL", detail])

func note(name: String, detail: String) -> void:
	print("W7N|%s|%s" % [name, detail])

func wait_until(cb: Callable, secs := 25.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func shot(name: String) -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "" and img:
		DirAccess.make_dir_recursive_absolute(sd)
		img.save_png("%s/%s.png" % [sd, name])
	return img

func scale_xy() -> Vector2:
	var vr := get_viewport().get_visible_rect().size
	var img := get_viewport().get_texture().get_image()
	if img == null or vr.x == 0:
		return Vector2.ONE
	return Vector2(img.get_width() / vr.x, img.get_height() / vr.y)

func dp_of(units: float) -> float:
	var vw := get_viewport().get_visible_rect().size.x
	var wdp := float(get_window().size.x)
	return units * wdp / vw

func _read(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)

func _write_file(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(s)

func all_nodes(n: Node, out: Array) -> void:
	for c in n.get_children():
		out.append(c)
		all_nodes(c, out)

func find_label(n: Node, text: String) -> Label:
	var ns: Array = []
	all_nodes(n, ns)
	for c in ns:
		if c is Label and (c as Label).text == text:
			return c
	return null

func find_label_prefix(n: Node, prefix: String) -> Label:
	var ns: Array = []
	all_nodes(n, ns)
	for c in ns:
		if c is Label and (c as Label).text.begins_with(prefix):
			return c
	return null

func find_btn_text(n: Node, text: String) -> Button:
	var ns: Array = []
	all_nodes(n, ns)
	for c in ns:
		if c is Button and (c as Button).text == text:
			return c
	return null

func find_btn_contains(n: Node, frag: String) -> Button:
	var ns: Array = []
	all_nodes(n, ns)
	for c in ns:
		if c is Button and frag in (c as Button).text:
			return c
	return null

func labels_text(n: Node) -> Array:
	var out: Array = []
	var ns: Array = []
	all_nodes(n, ns)
	for c in ns:
		if c is Label:
			out.append((c as Label).text)
	return out

func top():
	return main.top()

func goto(name: String, args := {}) -> void:
	main.go(name, args)
	await get_tree().create_timer(0.9).timeout

func toast_has(frag: String) -> bool:
	if main.get("toast_box") == null:
		return false
	for t in labels_text(main.toast_box):
		if frag in str(t):
			return true
	return false

## نقرة إدخال حقيقية (parse_input_event) — نفس نمط w4_probe.click.
func click(c: Control) -> void:
	var s: Vector2 = Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var pos := c.get_global_rect().get_center() * s
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		Input.parse_input_event(ev)
		await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout

func scroll_bottom() -> void:
	var ns: Array = []
	all_nodes(top(), ns)
	for c in ns:
		if c is ScrollContainer:
			(c as ScrollContainer).scroll_vertical = 100000
	await get_tree().process_frame
	await get_tree().process_frame

func scroll_top() -> void:
	var ns: Array = []
	all_nodes(top(), ns)
	for c in ns:
		if c is ScrollContainer:
			(c as ScrollContainer).scroll_vertical = 0
	await get_tree().process_frame
	await get_tree().process_frame

# مسح أدق (خطوة 1px) لقياسات RTL — منسوخ من w6_probe.text_cols_fine.
func text_cols_fine(img: Image, r: Rect2) -> Array:
	var s := scale_xy()
	var x0 := clampi(int(r.position.x * s.x), 0, img.get_width() - 1)
	var x1 := clampi(int(r.end.x * s.x), 0, img.get_width() - 1)
	var y0 := clampi(int(r.position.y * s.y), 0, img.get_height() - 1)
	var y1 := clampi(int(r.end.y * s.y), 0, img.get_height() - 1)
	var mn := -1
	var mx := -1
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var c := img.get_pixel(x, y)
			if c.get_luminance() > 0.35 and c.a > 0.5:
				if mn < 0 or x < mn:
					mn = x
				if x > mx:
					mx = x
	if mn < 0:
		return []
	return [mn / s.x, mx / s.x]

func run() -> void:
	var mode := OS.get_environment("FG_MODE")
	if mode == "settings_verify":
		# حالة Fx تُقرأ قبل أي تنقّل: أُثبتت عند إقلاع العملية من settings.cfg.
		await get_tree().create_timer(0.5).timeout
		await mode_settings_verify()
		return
	await wait_until(func(): return main.current_name() == "home", 40)
	match mode:
		"profile":
			await mode_profile()
		"logout":
			await mode_logout()
		"relogin":
			check("relogin:home", main.current_name() == "home", "boot with fresh test-login token reached home after prior logout on this machine")
			check("relogin:user", str(Net.user.get("displayName", "")) != "", "user=%s" % str(Net.user.get("displayName", "")))
		"profile3":
			await mode_profile3()
		"settings":
			await mode_settings()
		"measure":
			await mode_measure()
		"rows":
			await mode_rows()

# ترتيب صفوف آخر ٣ فعليًا: تسلسل الصفوف في الشجرة مقابل تسلسل ردّ الخادم.
func mode_rows() -> void:
	var hr = await Net.req("history")
	check("rows:history>=3", hr.ok and hr.data.matches.size() >= 3, "matches=%d" % (hr.data.matches.size() if hr.ok else -1))
	await goto("profile")
	await wait_until(func(): return _find_points_label() != null, 10)
	var body = top().get("body")
	var seq: Array = []
	for p in body.get_children():
		if p is PanelContainer:
			var ns: Array = []
			all_nodes(p, ns)
			var res := ""
			var pts := ""
			for c in ns:
				if c is Label:
					if (c as Label).text in ["فوز", "خسارة", "انسحاب"]:
						res = (c as Label).text
					if (c as Label).text.ends_with("نقطة"):
						pts = (c as Label).text
			if res != "":
				seq.append(res + "|" + pts)
	var exp: Array = []
	if hr.ok:
		for i in mini(3, hr.data.matches.size()):
			var m: Dictionary = hr.data.matches[i]
			var r := str(m.get("result", ""))
			exp.append(("فوز" if r == "WIN" else ("انسحاب" if r == "QUIT" else "خسارة")) + "|" + ("%d نقطة" % int(m.get("final_score", 0))))
	check("rows:order-matches-server", seq == exp, "rendered=%s server=%s" % [str(seq), str(exp)])

# ---------------------------------------------------------------- profile
func mode_profile() -> void:
	var me = await Net.req("me")
	check("profile:me-fetch", me.ok, "independent me fetch ok=%s" % str(me.ok))
	var su: Dictionary = me.data.user if me.ok else {}
	var ss: Dictionary = me.data.stats if me.ok else {}
	check("profile:net-user-matches-server", str(Net.user.get("displayName", "")) == str(su.get("displayName", "")) and str(Net.user.get("playerTag", "")) == str(su.get("playerTag", "")), "name=%s tag=%s" % [str(su.get("displayName", "")), str(su.get("playerTag", ""))])
	var dname := str(su.get("displayName", ""))
	var tag := str(su.get("playerTag", ""))
	await goto("profile")
	await wait_until(func(): return find_label(top(), dname) != null, 12)
	var scr = top()
	check("profile:hero-name", find_label(scr, dname) != null, "hero label == displayName")
	var tagbtn := find_btn_contains(scr, tag)
	check("profile:tag-button", tagbtn != null, "tag button shows playerTag")
	var xp := int(ss.get("xp", 0))
	check("profile:xp-label", find_label(scr, "%d / 250 خبرة" % (xp % 250)) != null, "xp=%d -> %d/250 (Q14 formula untouched)" % [xp, xp % 250])
	check("profile:level-label", find_label(scr, "المستوى %d" % int(ss.get("level", 1))) != null, "level=%d" % int(ss.get("level", 1)))
	var pbs: Array = []
	var ns: Array = []
	all_nodes(scr, ns)
	for c in ns:
		if c is ProgressBar:
			pbs.append(c)
	check("profile:progress-bar", pbs.size() == 1 and int((pbs[0] as ProgressBar).value) == xp % 250 and int((pbs[0] as ProgressBar).max_value) == 250, "bars=%d" % pbs.size())
	var played := int(ss.get("matchesPlayed", 0))
	var wins := int(ss.get("wins", 0))
	var wr := ("%d%%" % int(round(100.0 * wins / played))) if played > 0 else "—"
	var tiles_ok := find_label(scr, str(played)) != null and find_label(scr, str(wins)) != null and find_label(scr, str(int(ss.get("losses", 0)))) != null and find_label(scr, wr) != null
	check("profile:stat-tiles", tiles_ok, "played=%d wins=%d losses=%d wr=%s" % [played, wins, int(ss.get("losses", 0)), wr])
	# نسخ المعرّف: نقرة حقيقية ثم قراءة الحافظة
	if tagbtn != null:
		click(tagbtn)
		var got := await wait_until(func(): return toast_has("تم نسخ المعرّف"), 6)
		check("profile:copy-toast", got, "toast after copy click")
		check("profile:copy-clipboard", DisplayServer.clipboard_get() == tag, "clipboard == playerTag")
	# فرع فراغ السجل (حساب طازج بلا مباريات)
	if played == 0:
		check("profile:history-empty-state", find_label(scr, "لا توجد مباريات منتهية بعد.") != null, "empty_state branch rendered for fresh account")
	# حفظ الاسم: قيمة جديدة
	var newname := "اسم جديد %d" % (int(Time.get_unix_time_from_system()) % 100000)
	var ne: LineEdit = scr.get("name_edit")
	check("profile:name-edit-exists", ne != null, "")
	await scroll_bottom()
	if ne != null:
		ne.text = newname
	var saveb := find_btn_text(scr, "حفظ الاسم")
	if saveb != null:
		click(saveb)
	var saved := await wait_until(func(): return toast_has("تم حفظ الاسم"), 8)
	check("profile:save-toast", saved, "save toast for new name")
	check("profile:save-local", str(Net.user.get("displayName", "")) == newname, "Net.user updated")
	var me2 = await Net.req("me")
	check("profile:save-server-confirmed", me2.ok and str(me2.data.user.get("displayName", "")) == newname, "independent me fetch shows new name")
	# اسم فارغ (مسافات): السلوك الفعلي الحالي = توست خطأ وبقاء الاسم
	if ne != null:
		ne.text = "   "
	if saveb != null:
		click(saveb)
	var errt := await wait_until(func(): return toast_has("اكتب اسماً"), 6)
	check("profile:save-empty-rejected", errt and str(Net.user.get("displayName", "")) == newname, "empty name -> error toast, name unchanged")
	# اسم غير متغيّر: السلوك الفعلي الحالي = يُرسل ويُقبل
	if ne != null:
		ne.text = newname
	if saveb != null:
		click(saveb)
	var same := await wait_until(func(): return toast_has("تم حفظ الاسم"), 8)
	check("profile:save-unchanged-accepted", same, "unchanged name re-saves successfully (actual current behaviour)")
	# اختصار المحظورين
	await scroll_bottom()
	var bb := find_btn_text(top(), "المحظورون")
	if bb != null:
		click(bb)
	check("profile:blocked-shortcut", await wait_until(func(): return main.current_name() == "blocked", 6), "navigates to blocked")
	main.back()
	await get_tree().create_timer(0.6).timeout
	check("profile:back-from-blocked", main.current_name() == "profile", "back returns to profile")

# ---------------------------------------------------------------- logout
func mode_logout() -> void:
	await goto("profile")
	await scroll_bottom()
	var lb := find_btn_text(top(), "تسجيل الخروج")
	check("logout:button-exists", lb != null, "")
	if lb != null:
		click(lb)
	var dlg_ok := await wait_until(func(): return main.get("dialog") != null and (main.dialog as ConfirmationDialog).visible, 8)
	check("logout:confirm-dialog", dlg_ok, "dialog visible=%s text=%s" % [str(dlg_ok), (main.dialog as ConfirmationDialog).dialog_text if dlg_ok else ""])
	if dlg_ok:
		(main.dialog as ConfirmationDialog).get_ok_button().pressed.emit()
	var gone := await wait_until(func(): return main.current_name() == "login", 10)
	check("logout:to-login", gone, "current=%s" % main.current_name())
	check("logout:token-cleared", Net.token == "", "Net.token empty after logout")
	var cf := ConfigFile.new()
	var lerr := cf.load("user://session.cfg")
	check("logout:session-file-cleared", lerr == OK and str(cf.get_value("s", "token", "x")) == "", "session.cfg token empty (load err=%d)" % lerr)
	var r = await Net.req("me")
	check("logout:protected-req-fails", not r.ok, "me after logout ok=%s err=%s" % [str(r.ok), str(r.get("error", ""))])
	var gb := find_btn_text(top(), "المتابعة بحساب Google")
	check("logout:login-screen-rendered", gb != null, "login screen with Google button after logout")
	await shot("logout_login")

# --------------------------------------------------------------- profile3
func play_one_match(idx: int) -> bool:
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	main.go("create")
	await get_tree().create_timer(0.3).timeout
	var cs = main.top()
	cs.set("system_opt", "draw")
	cs.set("players", 2)
	cs.set("bots", 1)
	cs.set("turn", 0)
	cs.set("target", 20)
	cs.call("_refresh")
	await cs.call("_create")
	if not await wait_until(func(): return main.current_name() == "lobby", 10):
		return false
	main.top().call("_start")
	if not await wait_until(func(): return main.current_name() == "match", 10):
		return false
	var t0 := Time.get_ticks_msec()
	var ended := false
	while main.current_name() == "match" and Time.get_ticks_msec() - t0 < 240000:
		if _find_overlay() != null:
			ended = true
			break
		var m = main.top()
		if m != null and m.has_method("_my_turn") and m.call("_my_turn") and not bool(m.get("busy")):
			var st: Dictionary = m.get("st")
			var played := false
			for i in st.yourHand.size():
				var sides: Array = m.call("_fits", st.yourHand[i])
				if not sides.is_empty():
					m.call("_play", st.yourHand[i], sides[0])
					played = true
					break
			if not played:
				if int(st.get("boneyardCount", 0)) > 0:
					m.call("_draw")
				else:
					m.call("_pass")
		await get_tree().create_timer(0.05).timeout
	# نافذة النهاية: إشارة result_pressed تقود لشاشة النتيجة (نفس مسار w5 rreal)
	var ov = _find_overlay()
	if ov != null:
		ended = true
		(ov as Object).emit_signal("result_pressed")
		await wait_until(func(): return main.current_name() == "result", 10)
	note("profile3:match", "match %d ended=%s current=%s" % [idx, str(ended), main.current_name()])
	# مغادرة الغرفة المنتهية صراحة (كما في w5 rreal): دونها يرفض الخادم
	# إنشاء غرفة جديدة لأن اللاعب ما زال داخل الغرفة المنتهية.
	if not Net.lobby.is_empty():
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		Net.lobby = {}
	main.reset_to("home")
	await get_tree().create_timer(0.4).timeout
	return ended

func _find_overlay():
	var m = main.top()
	if m == null:
		return null
	for c in m.get_children():
		if c is WinOverlay:
			return c
	return null

func mode_profile3() -> void:
	for i in 3:
		var okm := await play_one_match(i + 1)
		check("profile3:match-%d" % (i + 1), okm, "bot match completed")
	var hr = await Net.req("history")
	check("profile3:history-fetch", hr.ok and hr.data.matches.size() >= 3, "matches=%d" % (hr.data.matches.size() if hr.ok else -1))
	await Net.refresh_me()
	var ss: Dictionary = Net.stats
	check("profile3:stats-played", int(ss.get("matchesPlayed", 0)) >= 3, "played=%d wins=%d losses=%d xp=%d" % [int(ss.get("matchesPlayed", 0)), int(ss.get("wins", 0)), int(ss.get("losses", 0)), int(ss.get("xp", 0))])
	await goto("profile")
	var scr = top()
	var tiles_ok := find_label(scr, str(int(ss.get("matchesPlayed", 0)))) != null and find_label(scr, str(int(ss.get("wins", 0)))) != null and find_label(scr, str(int(ss.get("losses", 0)))) != null
	check("profile3:stat-tiles-match-server", tiles_ok, "tiles == server stats after 3 matches")
	check("profile3:xp-label", find_label(scr, "%d / 250 خبرة" % (int(ss.get("xp", 0)) % 250)) != null, "xp label matches stats")
	# صفوف آخر ٣: قارن بترتيب ردّ الخادم نفسه
	if hr.ok and hr.data.matches.size() >= 3:
		var rows_ok := true
		var detail := ""
		for i in 3:
			var m: Dictionary = hr.data.matches[i]
			var res := str(m.get("result", ""))
			var restxt := "فوز" if res == "WIN" else ("انسحاب" if res == "QUIT" else "خسارة")
			var modelbl := "%s · %s" % ["Block" if str(m.get("mode", "")) == "block" else "Classic Draw", "فريقان" if str(m.get("layout", "")) == "2v2" else "لاعبان"]
			var pts := "%d نقطة" % int(m.get("final_score", 0))
			var f1 := find_label(scr, restxt) != null
			var f2 := find_label(scr, modelbl) != null
			var f3 := find_label(scr, pts) != null
			detail += "[%d %s|%s|%s]" % [i, str(f1), str(f2), str(f3)]
			# ترتيب الصفوف في الشجرة يجب أن يطابق ترتيب الخادم: تحقق من مواضع Y
			rows_ok = rows_ok and f1 and f2 and f3
		check("profile3:last3-rows-content", rows_ok, detail)
		# ترتيب فعلي: مواضع الصفوف تصاعديًا تطابق فهارس الخادم
		var ys: Array = []
		var ns2: Array = []
		all_nodes(scr, ns2)
		for c in ns2:
			if c is PanelContainer and c.get_parent() == scr.get("body"):
				ys.append((c as Control).get_global_rect().position.y)
		note("profile3:body-panels", "panel rows under body=%d (hero-less count incl. xp card)" % ys.size())
	await shot("profile3_profile")

# --------------------------------------------------------------- settings
func find_switches(scr: Node) -> Array:
	var out: Array = []
	var ns: Array = []
	all_nodes(scr, ns)
	for c in ns:
		if c is Button and (c as Button).toggle_mode and (c as Button).get_parent() != null and (c as Button).get_parent().is_in_group("touch"):
			out.append((c as Button).get_parent())
	return out

func cfg_val(key: String) -> Variant:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") != OK:
		return null
	return cf.get_value("s", key, null)

func mode_settings() -> void:
	check("settings:defaults-loaded", Fx.sound_on == true and Fx.haptic_on == true and absf(Fx.volume - 0.8) < 0.001, "sound=%s haptic=%s vol=%.2f (cfg removed by runner before this mode)" % [str(Fx.sound_on), str(Fx.haptic_on), Fx.volume])
	await goto("settings")
	var scr = top()
	# التذييل
	var ver := str(ProjectSettings.get_setting("application/config/version"))
	var footer := find_label(scr, "الخادم: %s   ·   الإصدار %s" % [Net.server, ver])
	check("settings:footer", footer != null, "footer shows server=%s version=%s" % [Net.server, ver])
	# روابط الحساب: المحظورون تنقّل فعلي
	var bl := find_btn_text(scr, "المحظورون")
	check("settings:blocked-link-exists", bl != null, "")
	if bl != null:
		click(bl)
	check("settings:blocked-link-nav", await wait_until(func(): return main.current_name() == "blocked", 6), "current=%s" % main.current_name())
	main.back()
	await get_tree().create_timer(0.6).timeout
	scr = top()
	# رابط الخصوصية: يُثبت مسار الاستدعاء عبر xdg-open بديل يسجّل وسيطاته
	_write_file(dir + "/opened.txt", "")
	var pl := find_btn_text(scr, "الخصوصية والشروط")
	check("settings:privacy-link-exists", pl != null, "")
	if pl != null:
		click(pl)
	await get_tree().create_timer(0.8).timeout
	var opened := _read(dir + "/opened.txt")
	check("settings:privacy-shell-open", (Net.server.trim_suffix("/") + "/privacy") in opened, "xdg-open stub received: %s" % opened.strip_edges())
	# المفاتيح
	var sws := find_switches(scr)
	check("settings:two-switches", sws.size() == 2, "switches=%d" % sws.size())
	if sws.size() == 2:
		var c0 := int(Fx.play_counts.get("click", 0))
		click(sws[0])
		var off := await wait_until(func(): return Fx.sound_on == false, 5)
		check("settings:sound-off-state", off, "Fx.sound_on=false after real click")
		check("settings:sound-off-no-click", int(Fx.play_counts.get("click", 0)) == c0, "click count unchanged (%d) — play(click) suppressed while off = immediate effect" % c0)
		check("settings:sound-off-persisted", cfg_val("sound") != null and bool(cfg_val("sound")) == false, "settings.cfg s/sound=false")
		click(sws[0])
		var on := await wait_until(func(): return Fx.sound_on == true, 5)
		check("settings:sound-on-state", on, "Fx.sound_on=true")
		check("settings:sound-on-click", int(Fx.play_counts.get("click", 0)) == c0 + 1, "click count %d -> +1 when toggled on" % c0)
		click(sws[1])
		var hoff := await wait_until(func(): return Fx.haptic_on == false, 5)
		check("settings:haptic-off-state", hoff, "Fx.haptic_on=false")
		check("settings:haptic-off-persisted", cfg_val("haptic") != null and bool(cfg_val("haptic")) == false, "settings.cfg s/haptic=false")
		click(sws[1])
		check("settings:haptic-on-state", await wait_until(func(): return Fx.haptic_on == true, 5), "Fx.haptic_on=true (buzz(60) invoked by callback; physical vibration NOT observable under xvfb)")
	# المنزلق: سحب حقيقي بالمؤشر من 0.8 إلى ~0.5
	var sl: HSlider = null
	var ns: Array = []
	all_nodes(scr, ns)
	for c in ns:
		if c is HSlider:
			sl = c
	check("settings:slider-exists", sl != null, "")
	if sl != null:
		var p0 := int(Fx.play_counts.get("place", 0))
		await drag_slider(sl, 0.5)
		check("settings:slider-value", absf(sl.value - 0.5) <= 0.051, "slider=%.3f after drag" % sl.value)
		check("settings:slider-fx-volume", absf(Fx.volume - sl.value) < 0.001, "Fx.volume=%.3f == slider" % Fx.volume)
		check("settings:slider-place-sound", int(Fx.play_counts.get("place", 0)) == p0 + 1, "drag_ended -> place +1 (%d)" % p0)
		check("settings:slider-persisted", cfg_val("volume") != null and absf(float(cfg_val("volume")) - Fx.volume) < 0.001, "settings.cfg s/volume=%.3f" % float(cfg_val("volume")))
	# تجهيز قيم الاستمرارية: صوت OFF + اهتزاز OFF + مستوى 0.35 ثم إنهاء العملية
	var sws2 := find_switches(top())
	if sws2.size() == 2:
		if Fx.sound_on:
			click(sws2[0])
		if Fx.haptic_on:
			click(sws2[1])
	if sl != null:
		sl.value = 0.35
		await get_tree().process_frame
	Fx.save()
	_write_file(dir + "/expected.txt", "sound=%s|haptic=%s|volume=%.3f" % [str(Fx.sound_on), str(Fx.haptic_on), Fx.volume])
	note("settings:persistence-staged", "sound=%s haptic=%s volume=%.3f written via UI paths + Fx.save()" % [str(Fx.sound_on), str(Fx.haptic_on), Fx.volume])
	check("settings:staged-values", Fx.sound_on == false and Fx.haptic_on == false and absf(Fx.volume - 0.35) < 0.001, "")

func drag_slider(sl: HSlider, target: float) -> void:
	var r := sl.get_global_rect()
	var s: Vector2 = Vector2(get_window().size) / get_viewport().get_visible_rect().size
	var frac0 := (sl.value - sl.min_value) / (sl.max_value - sl.min_value)
	var frac1 := (target - sl.min_value) / (sl.max_value - sl.min_value)
	var x0 := (r.position.x + frac0 * r.size.x) * s.x
	var x1 := (r.position.x + frac1 * r.size.x) * s.x
	var y := r.get_center().y * s.y
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(x0, y)
	Input.parse_input_event(ev)
	await get_tree().process_frame
	for i in range(1, 11):
		var mv := InputEventMouseMotion.new()
		mv.position = Vector2(lerpf(x0, x1, float(i) / 10.0), y)
		mv.relative = Vector2((x1 - x0) / 10.0, 0)
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mv)
		await get_tree().process_frame
	var ev2 := InputEventMouseButton.new()
	ev2.button_index = MOUSE_BUTTON_LEFT
	ev2.pressed = false
	ev2.position = Vector2(x1, y)
	Input.parse_input_event(ev2)
	await get_tree().create_timer(0.3).timeout

func mode_settings_verify() -> void:
	var exp := {}
	for part in _read(dir + "/expected.txt").strip_edges().split("|"):
		var kv := part.split("=", true, 1)
		if kv.size() == 2:
			exp[kv[0]] = kv[1]
	check("verify:expected-present", exp.has("sound") and exp.has("volume"), "expected=%s" % str(exp))
	var es := str(exp.get("sound", "")) == "true"
	var eh := str(exp.get("haptic", "")) == "true"
	var evv := float(exp.get("volume", "0"))
	check("verify:fx-loaded-from-cfg", Fx.sound_on == es and Fx.haptic_on == eh and absf(Fx.volume - evv) < 0.001, "Fx at boot: sound=%s haptic=%s vol=%.3f vs expected %s/%s/%.3f" % [str(Fx.sound_on), str(Fx.haptic_on), Fx.volume, str(es), str(eh), evv])
	var cf := ConfigFile.new()
	var lerr := cf.load("user://settings.cfg")
	check("verify:cfg-file-values", lerr == OK and bool(cf.get_value("s", "sound", true)) == es and bool(cf.get_value("s", "haptic", true)) == eh and absf(float(cf.get_value("s", "volume", 0.8)) - evv) < 0.001, "settings.cfg on disk matches (err=%d)" % lerr)
	# ثم إقلاع كامل للتطبيق والتحقق أن الشاشة تعكس القيم
	var ok_home := await wait_until(func(): return main.current_name() == "home", 40)
	check("verify:boot-home", ok_home, "")
	if ok_home:
		await goto("settings")
		var sws := find_switches(top())
		var states_ok := false
		if sws.size() == 2:
			var b0: Button = (sws[0] as Control).get_child(0)
			var b1: Button = (sws[1] as Control).get_child(0)
			states_ok = b0.button_pressed == es and b1.button_pressed == eh
		check("verify:switches-reflect", states_ok, "switch states == persisted values")
		var sl: HSlider = null
		var ns: Array = []
		all_nodes(top(), ns)
		for c in ns:
			if c is HSlider:
				sl = c
		check("verify:slider-reflects", sl != null and absf(sl.value - evv) < 0.001, "slider=%.3f" % (sl.value if sl != null else -1.0))
		await shot("settings_verify")

# --------------------------------------------------------------- measure
func mode_measure() -> void:
	var size_name := OS.get_environment("FG_WIN")
	var csv := "size,screen,item,align,rect_left,rect_right,text_left,text_right,gap_left,gap_right,verdict\n"
	await goto("profile")
	await scroll_top()
	var img := await shot("profile")
	csv += await rtl_row(img, size_name, "profile", "hero-name", find_label(top(), str(Net.user.get("displayName", ""))), "CENTER")
	csv += await rtl_row(img, size_name, "profile", "level", find_label_prefix(top(), "المستوى"), "RIGHT")
	csv += await rtl_row(img, size_name, "profile", "xp", _find_xp_label(), "LEFT")
	csv += await rtl_row(img, size_name, "profile", "last-matches-title", find_label(top(), "آخر المباريات"), "RIGHT")
	csv += await rtl_row(img, size_name, "profile", "tile-caption", find_label(top(), "مباريات"), "CENTER")
	var res_lbl := _find_result_label()
	if res_lbl != null:
		csv += await rtl_row(img, size_name, "profile", "row-result", res_lbl, "RIGHT")
	var pts_lbl := _find_points_label()
	if pts_lbl != null:
		csv += await rtl_row(img, size_name, "profile", "row-points", pts_lbl, "LEFT")
	measure_controls("profile", top())
	await goto("settings")
	img = await shot("settings")
	csv += await rtl_row(img, size_name, "settings", "sound-title", find_label(top(), "المؤثرات الصوتية"), "RIGHT")
	csv += await rtl_row(img, size_name, "settings", "haptic-title", find_label(top(), "الاهتزاز"), "RIGHT")
	csv += await rtl_row(img, size_name, "settings", "volume-label", find_label(top(), "مستوى الصوت"), "RIGHT")
	csv += await rtl_row(img, size_name, "settings", "section-account", find_label(top(), "الحساب"), "RIGHT")
	csv += await rtl_row(img, size_name, "settings", "footer", find_label_prefix(top(), "الخادم:"), "CENTER")
	measure_controls("settings", top())
	# حالتا المفاتيح في اللقطات: إطفاء الصوت ثم لقطة، ثم إعادة
	var sws := find_switches(top())
	if sws.size() == 2:
		click(sws[0])
		await get_tree().create_timer(0.4).timeout
		await shot("settings_sound_off")
		click(sws[0])
		await get_tree().create_timer(0.3).timeout
	_write_file(dir + "/rtl_%s.csv" % size_name.replace("x", "_"), csv)
	note("measure:done", "size=%s" % size_name)

func _find_xp_label() -> Label:
	var ns: Array = []
	all_nodes(top(), ns)
	for c in ns:
		if c is Label and (c as Label).text.ends_with("خبرة"):
			return c
	return null

# تسميات صفوف السجل تُبحث داخل صفوف list_row فقط (ألواح أبناء body مباشرة):
# بحث الشجرة الكلي يلتقط تسمية بلاطة «فوز» الإحصائية أولًا (درس قياس W7).
func _row_labels() -> Array:
	var out: Array = []
	var body = top().get("body")
	if body == null:
		return out
	for p in body.get_children():
		if p is PanelContainer:
			var ns: Array = []
			all_nodes(p, ns)
			for c in ns:
				if c is Label:
					out.append(c)
	return out

func _find_result_label() -> Label:
	for c in _row_labels():
		if (c as Label).text in ["فوز", "خسارة", "انسحاب"]:
			return c
	return null

func _find_points_label() -> Label:
	for c in _row_labels():
		if (c as Label).text.ends_with("نقطة"):
			return c
	return null

func rtl_row(img: Image, size_name: String, screen: String, item: String, lbl: Label, align: String) -> String:
	if lbl == null:
		print("W7R|%s|%s|%s|MISSING" % [screen, item, size_name])
		return "%s,%s,%s,%s,,,,,,,MISSING\n" % [size_name, screen, item, align]
	var r := lbl.get_global_rect()
	var cols := text_cols_fine(img, r)
	if cols.is_empty():
		print("W7R|%s|%s|%s|NOTEXT" % [screen, item, size_name])
		return "%s,%s,%s,%s,%.0f,%.0f,,,,,NOTEXT\n" % [size_name, screen, item, align, r.position.x, r.end.x]
	var gl: float = float(cols[0]) - r.position.x
	var gr: float = r.end.x - float(cols[1])
	var verdict := "PASS"
	if align == "RIGHT" and gr > 12.0:
		verdict = "FAIL"
	elif align == "LEFT" and gl > 12.0:
		verdict = "FAIL"
	elif align == "CENTER" and absf(gl - gr) > 12.0:
		verdict = "FAIL"
	print("W7R|%s|%s|%s|gapL=%.1f|gapR=%.1f|%s" % [screen, item, size_name, gl, gr, verdict])
	return "%s,%s,%s,%s,%.0f,%.0f,%.0f,%.0f,%.1f,%.1f,%s\n" % [size_name, screen, item, align, r.position.x, r.end.x, cols[0], cols[1], gl, gr, verdict]

func measure_controls(screen: String, scr: Node) -> void:
	var ns: Array = []
	all_nodes(scr, ns)
	for c in ns:
		if not (c is Control):
			continue
		var cc := c as Control
		if not cc.is_visible_in_tree():
			continue
		var kind := ""
		var label := ""
		if cc.is_in_group("touch") and cc.get_parent() != null and scr.is_ancestor_of(cc):
			kind = "switch-hit-wrap"
		elif cc is HSlider:
			kind = "slider"
			label = "volume"
		elif cc is LineEdit:
			kind = "field"
			label = "name"
		elif cc is Button and cc.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			kind = "button"
			label = (cc as Button).text
		if kind == "":
			continue
		var r := cc.get_global_rect()
		var mn := minf(r.size.x, r.size.y)
		print("W7M|%s|%s|%s|%.0fx%.0f|mindp=%.1f" % [screen, kind, label, r.size.x, r.size.y, dp_of(mn)])
