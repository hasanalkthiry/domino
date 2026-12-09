extends Node
## W3 — مسبار A5 + قياسات لشاشات splash/login/home (إعادة بناء W3).
## أوضاع التشغيل عبر FG_W3_MODE:
##   boot      : إقلاع حقيقي ضد خادم التطوير (FG_TOKEN) — عينات شريط تقدم
##               splash الحقيقي، ثم مسارات home: لعب سريع/بلاطات/اختصارات/
##               انقطاع وبانر/تحديث on_resume (دليل قابل للملاحظة).
##   retry     : FG_SERVER ميت — splash يفشل في الإيقاظ، زر إعادة المحاولة
##               داخل تدفق التخطيط (قياس rect/dp)، ثم «عودة الخادم»
##               (Net.server -> FG_LIVE_SERVER) وضغط الزر فعليًا -> login.
##   login     : بلا جلسة — boot -> login، حالة الملاحظة، ثم ضغط Google
##               وحالة انتظار المتصفح (إتمام OAuth الحقيقي NOT PROVEN).
##   loginfail : boot -> login، ثم Net.server ميت وضغط Google -> حالة
##               الفشل (تعذر بدء التدفق) وزر مُعاد تفعيله.
##   overlap   : توصيف ملاحظة الحَكَم — شريط تنبيه الجذر (offset مباراة
##               560 كما في لقطة W2) فوق زر «العب الحين» الذهبي في home:
##               قياس تقاطع rect × rect + تداخل عناصر home ذاتها.
##   rtl       : قياسات بكسل R1/R9 لتسميات الشاشات الثلاث -> CSV في FG_SHOTS.
## يطبع W3|... و W3 SUMMARY mode=.. checks=.. fails=.. ويخرج 1 عند أي فشل
## (عدا خطوات NOT PROVEN الموثقة صراحة في W3_ENTRY — لا تُحسب PASS).
var main: Control
var checks := 0
var fails := 0
var mode := ""
var shots := "/tmp/w3-shots"
var size_name := ""
var csv_rows: Array = []

func ok(cond: bool, name: String, detail := "") -> void:
	checks += 1
	if not cond:
		fails += 1
	print("W3|%s|%s|%s|%s" % [mode, name, "PASS" if cond else "FAIL", detail])

func note(name: String, detail := "") -> void:
	print("W3|%s|%s|NOTE|%s" % [mode, name, detail])

func wait_until(cb: Callable, secs := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cb.call():
			return true
		await get_tree().process_frame
	return false

func _capture() -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()

func shot(name: String) -> Image:
	var img := await _capture()
	if img:
		img.save_png("%s/%s.png" % [shots, name])
	return img

func _find_label(n: Node, text: String) -> Label:
	if n is Label and (n as Label).text == text:
		return n
	for c in n.get_children():
		var r := _find_label(c, text)
		if r != null:
			return r
	return null

func _find_label_prefix(n: Node, prefix: String) -> Label:
	if n is Label and (n as Label).text.begins_with(prefix):
		return n
	for c in n.get_children():
		var r := _find_label_prefix(c, prefix)
		if r != null:
			return r
	return null

func _find_button_text(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n
	for c in n.get_children():
		var r := _find_button_text(c, text)
		if r != null:
			return r
	return null

func _find_tile(n: Node, label_text: String) -> Button:
	if n is Button:
		if _find_label(n, label_text) != null:
			return n
	for c in n.get_children():
		var r := _find_tile(c, label_text)
		if r != null:
			return r
	return null

func _ready() -> void:
	mode = OS.get_environment("FG_W3_MODE")
	if mode == "":
		mode = "boot"
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
		size_name = w
	else:
		get_window().size = Vector2i(540, 960)
		size_name = "540x960"
	var sd := OS.get_environment("FG_SHOTS")
	if sd != "":
		shots = sd
	DirAccess.make_dir_recursive_absolute(shots)
	if mode in ["retry", "login", "loginfail"]:
		Net.token = ""
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await run()
	if mode == "rtl":
		_write_csv()
	print("W3 SUMMARY mode=%s size=%s checks=%d fails=%d" % [mode, size_name, checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	match mode:
		"boot":
			await _mode_boot()
		"retry":
			await _mode_retry()
		"login":
			await _mode_login()
		"loginfail":
			await _mode_loginfail()
		"overlap":
			await _mode_overlap()
		"rtl":
			await _mode_rtl()

# ---------------- boot + home A5 ----------------

func _mode_boot() -> void:
	# عينات تقدم splash الحقيقي أثناء الإقلاع
	var samples: Array = []
	var t0 := Time.get_ticks_msec()
	var snapped := false
	while Time.get_ticks_msec() - t0 < 30000:
		if main.current_name() == "splash":
			var sp = main.top()
			if sp != null:
				var b = sp.get("bar")
				if b != null:
					var val := int(b.value)
					if samples.is_empty() or samples[-1] != val:
						samples.append(val)
				if not snapped:
					snapped = true
					await shot("splash_boot")
		if main.current_name() != "splash":
			break
		await get_tree().process_frame
	# التوجيه بعد الإقلاع: home مباشرة، أو استعادة جلسة -> lobby (تصميم
	# splash نفسه) — نطبع المسار الفعلي ثم نطبع إلى home بترك الغرفة.
	var routed: String = str(main.current_name())
	if routed == "lobby":
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		Net.lobby = {}
		main.reset_to("home")
		await wait_until(func(): return main.current_name() == "home", 10)
	ok(main.current_name() == "home", "splash_boot_to_home", "routed_via=%s samples=%s" % [routed, str(samples)])
	var mono := true
	for i in range(1, samples.size()):
		if samples[i] < samples[i - 1]:
			mono = false
	ok(samples.size() >= 2 and mono, "splash_progress_monotonic", "distinct_values=%s" % str(samples))
	ok(samples.size() > 0 and samples[-1] >= 850, "splash_progress_reached_late_milestone", "last=%d (850=WS online, 1000=refresh_me done; routing may cut the last frame)" % (samples[-1] if samples.size() > 0 else -1))
	await get_tree().create_timer(0.6).timeout
	await shot("home")
	await _home_paths()

func _home_paths() -> void:
	# لعب سريع -> lobby
	var qb := _find_button_text(main.top(), "العب الحين")
	ok(qb != null, "home_quick_button_found")
	if qb != null:
		qb.pressed.emit()
		var reached := await wait_until(func(): return main.current_name() == "lobby", 20)
		ok(reached, "home_quickplay_to_lobby", "room:quick real req against dev server")
		if reached:
			main.reset_to("home")
			await wait_until(func(): return main.current_name() == "home", 10)
			await get_tree().create_timer(0.5).timeout
	# البلاطات
	for pair in [["إنشاء غرفة", "create"], ["انضمام بكود", "join"], ["الأصدقاء", "friends"]]:
		var tb := _find_tile(main.top(), pair[0])
		ok(tb != null, "home_tile_found_" + pair[1])
		if tb != null:
			tb.pressed.emit()
			var r := await wait_until(func(): return main.current_name() == pair[1], 10)
			ok(r, "home_tile_to_" + pair[1])
			if r:
				main.back()
				await wait_until(func(): return main.current_name() == "home", 10)
				await get_tree().create_timer(0.4).timeout
	# الاختصارات
	for pair in [["إحصائياتي", "stats"], ["سجلّ المباريات", "history"], ["ملفي", "profile"], ["الإعدادات", "settings"]]:
		var sb := _find_button_text(main.top(), pair[0])
		ok(sb != null, "home_shortcut_found_" + pair[1])
		if sb != null:
			sb.pressed.emit()
			var r := await wait_until(func(): return main.current_name() == pair[1], 10)
			ok(r, "home_shortcut_to_" + pair[1])
			if r:
				main.back()
				await wait_until(func(): return main.current_name() == "home", 10)
				await get_tree().create_timer(0.4).timeout
	# on_resume: إفساد النسخة المحلية ثم الاستئناف عبر back() الحقيقي
	main.go("profile")
	await get_tree().create_timer(0.6).timeout
	Net.user = {}
	main.back()
	var restored := await wait_until(func(): return str(Net.user.get("displayName", "")) != "", 15)
	ok(restored, "on_resume_refresh_me_restores_user", "Net.user.displayName repopulated by refresh_me after back()")
	if restored:
		await get_tree().create_timer(0.5).timeout
		var nm := _find_label(main.top(), str(Net.user.get("displayName", "")))
		ok(nm != null, "home_name_label_refreshed")

# ---------------- splash retry ----------------

	# الانقطاع الحقيقي: قتل خادم التطوير (يسقط الـWS وwant_connection يبقى
	# true — مسار البانر الفعلي؛ disconnect_ws المتعمد يخفي البانر تصميميًا).
	# ثم إعادة تشغيل الخادم فيعود الاتصال عبر حلقة Net نفسها (backoff ≤10s).
	OS.execute("pkill", ["-f", "test/devserver.ts"])
	var banner = main.get("conn_banner")
	var bvis := await wait_until(func(): return banner != null and banner.visible and not Net.online, 20)
	ok(bvis, "offline_conn_banner_visible", "real server kill -> WS drop -> banner (ever_online && !online && want_connection)")
	await shot("home_offline_banner")
	main.go("stats")
	await get_tree().create_timer(0.6).timeout
	main.back()
	await get_tree().create_timer(0.8).timeout
	var off_lbl := _find_label_prefix(main.top(), "غير متصل بالخادم")
	ok(off_lbl != null, "home_offline_label_after_resume_refill")
	await shot("home_offline_label")
	# إعادة الاتصال: نوقف حلقة إعادة المحاولة أولًا (حتى لا يسبقنا اتصال
	# بالرمز القديم)، نعيد تشغيل الخادم، ننتظر /health، ثم جلسة test-login
	# جديدة (قاعدة الخادم التطويري ذاكرية — الرمز القديم لا يعرفه الخادم
	# الجديد؛ قيد بيئة تطوير موثق لا سلوك إنتاج)، ثم connect_ws.
	Net.disconnect_ws()
	OS.create_process("/bin/bash", ["-c", "cd /home/hatch/workspace/fg-handover/work/friends-group/server && nohup npx tsx test/devserver.ts >> /home/hatch/workspace/fg-handover/logs/w3/devserver-restart.log 2>&1 &"])
	var healthy := false
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 90000:
		var hr: Dictionary = await Net.http(HTTPClient.METHOD_GET, "/health")
		if hr.get("ok", false):
			healthy = true
			break
		await get_tree().create_timer(2.0).timeout
	ok(healthy, "devserver_restarted_health_ok")
	var back_on := false
	if healthy:
		var lr: Dictionary = await Net.http(HTTPClient.METHOD_POST, "/auth/test-login", {"name": "qa"})
		if lr.get("ok", false):
			Net.token = str(lr.data.get("token", ""))
			Net.connect_ws()
			back_on = await wait_until(func(): return Net.online, 30)
	ok(back_on, "reconnect_online_after_server_restart", "fresh test-login session on the restarted dev server")
	await get_tree().create_timer(0.5).timeout
	ok(banner != null and not banner.visible, "conn_banner_hidden_after_reconnect")

func _mode_retry() -> void:
	# الخادم ميت (FG_SERVER): الإيقاظ يفشل بعد 16 محاولة (~70 ثانية)
	var failed := await wait_until(func():
		if main.current_name() != "splash":
			return false
		var sp = main.top()
		if sp == null:
			return false
		var st = sp.get("status")
		return st != null and st.text == "تعذر الوصول للخادم", 150)
	ok(failed, "splash_wake_failure_state")
	if not failed:
		return
	var sp2 = main.top()
	var st2 = sp2.get("status")
	var bar2 = sp2.get("bar")
	ok(bar2 != null and int(bar2.value) < 600, "splash_progress_stops_at_real_milestone", "bar=%d (<600: لم يكتمل وهميًا عند الفشل)" % int(bar2.value))
	var rb := _find_button_text(sp2, "إعادة المحاولة")
	ok(rb != null, "retry_button_exists")
	if rb != null:
		var r := rb.get_global_rect()
		var vp := get_viewport().get_visible_rect().size
		var inw := OS.get_environment("FG_WIN")
		var wdp := float(inw.split("x")[0]) if inw != "" else 360.0
		var hdp := r.size.y * wdp / vp.x
		ok(r.position.x >= 0 and r.position.y >= 0 and r.end.x <= vp.x + 1 and r.end.y <= vp.y + 1, "retry_button_inside_viewport", "rect=%s vp=%s" % [str(r), str(vp)])
		ok(hdp >= 47.9, "retry_button_hit_height_dp", "h=%.0fu = %.1fdp at win_w=%s" % [r.size.y, hdp, inw])
		# داخل تدفق التخطيط: الأب VBoxContainer، ولا تقاطع مع التسمية/الشريط
		ok(rb.get_parent() is VBoxContainer, "retry_button_in_layout_flow", "parent=%s" % rb.get_parent().get_class())
		var overlap := 0.0
		if st2 != null:
			overlap = r.intersection(st2.get_global_rect()).get_area()
		ok(overlap == 0.0, "retry_button_no_overlap_status", "intersection_area=%.0f" % overlap)
		await shot("splash_retry")
		# «عودة الخادم»: توجيه العميل للعنوان الحي ثم ضغط الزر فعليًا
		Net.server = OS.get_environment("FG_LIVE_SERVER")
		rb.pressed.emit()
		var routed := await wait_until(func(): return main.current_name() == "login", 30)
		ok(routed, "retry_press_reboots_to_login", "no token -> login after successful wake")
		if routed:
			await get_tree().create_timer(0.5).timeout
			await shot("login_after_retry")

# ---------------- login ----------------

func _to_login() -> bool:
	return await wait_until(func(): return main.current_name() == "login", 30)

func _mode_login() -> void:
	ok(await _to_login(), "boot_no_session_to_login")
	await get_tree().create_timer(0.5).timeout
	await shot("login_initial")
	var scr = main.top()
	var card = scr.get("_status_card")
	ok(card != null and not card.visible, "login_status_card_hidden_when_empty")
	main.reset_to("login", {"note": "تعذر استعادة الجلسة"})
	await get_tree().create_timer(0.6).timeout
	scr = main.top()
	card = scr.get("_status_card")
	var st = scr.get("status")
	ok(card != null and card.visible and st != null and st.text == "تعذر استعادة الجلسة", "login_note_state_in_card")
	await shot("login_note")
	var gb := _find_button_text(scr, "المتابعة بحساب Google")
	ok(gb != null, "login_google_button_found")
	if gb != null:
		var r := gb.get_global_rect()
		var vp := get_viewport().get_visible_rect().size
		var inw := OS.get_environment("FG_WIN")
		var wdp := float(inw.split("x")[0]) if inw != "" else 360.0
		ok(r.size.y * wdp / vp.x >= 47.9, "login_google_hit_height_dp", "h=%.0fu = %.1fdp" % [r.size.y, r.size.y * wdp / vp.x])
		gb.pressed.emit()
		var waiting := await wait_until(func():
			var s2 = main.top().get("status")
			return gb.disabled and s2 != null and (s2.text == "افتح المتصفح وأكمل تسجيل الدخول…" or s2.text == "بانتظار تأكيدك في المتصفح…"), 15)
		ok(waiting, "login_browser_wait_state", "status=%s disabled=%s" % [str(main.top().get("status").text), str(gb.disabled)])
		await shot("login_waiting")
	note("login_oauth_completion", "NOT PROVEN — real Google OAuth completion requires a real browser account flow (M3); only the client wait state was exercised against the dev server flow endpoint")

func _mode_loginfail() -> void:
	ok(await _to_login(), "boot_no_session_to_login")
	await get_tree().create_timer(0.5).timeout
	Net.server = "http://127.0.0.1:9"
	var scr = main.top()
	var gb := _find_button_text(scr, "المتابعة بحساب Google")
	ok(gb != null, "login_google_button_found")
	if gb != null:
		gb.pressed.emit()
		var failed := await wait_until(func():
			var s2 = main.top().get("status")
			return s2 != null and s2.text == "تعذر بدء تسجيل الدخول" and not gb.disabled, 20)
		ok(failed, "login_flow_start_failure_state", "unreachable /auth/flow -> error status + button re-enabled (post-browser poll failure remains NOT PROVEN)")
		await shot("login_failure")

# ---------------- overlap characterization ----------------

func _mode_overlap() -> void:
	ok(await wait_until(func(): return main.current_name() == "home", 30), "boot_to_home")
	await get_tree().create_timer(0.6).timeout
	# إعادة إنتاج شرط لقطة W2 عبر المسار الحقيقي: مباراة بوت فعلية ->
	# toast() أثناء شاشة المباراة (يضع offset_top=560 بنفسه) -> انتقال
	# فوري إلى home والتنبيه ما زال ظاهرًا (يعيش 3.2s على جذر main).
	var cr: Dictionary = await Net.req("room:create", {"opts": {"name": "t", "system": "draw", "maxPlayers": 2, "isPrivate": true, "turnSeconds": 0, "targetScore": 20, "bots": 1}})
	ok(cr.get("ok", false), "overlap_stage_room_created")
	if cr.get("ok", false):
		Net.lobby = cr.data.lobby
		main.go("lobby")
		await get_tree().create_timer(0.8).timeout
		main.top()._start()
		var in_match := await wait_until(func(): return main.current_name() == "match", 15)
		ok(in_match, "overlap_stage_match_reached")
		if in_match:
			await get_tree().create_timer(0.8).timeout
			# تنظيف تنبيهات سابقة في الصندوق حتى يُقاس موضع تنبيهنا وحده
			# (الصندوق يكدّس التنبيهات عموديًا — تنبيه سابق يزيح التالي).
			for c in main.toast_box.get_children():
				c.queue_free()
			await get_tree().process_frame
			await get_tree().process_frame
			main.toast("المباراة انتهت", "error")
			main.reset_to("home")
			await wait_until(func(): return main.current_name() == "home", 10)
			await get_tree().create_timer(0.4).timeout
	var toast_panel: Control = null
	if main.toast_box.get_child_count() > 0:
		toast_panel = main.toast_box.get_child(main.toast_box.get_child_count() - 1)
	var qb := _find_button_text(main.top(), "العب الحين")
	ok(toast_panel != null and qb != null, "overlap_subjects_found")
	if toast_panel != null and qb != null:
		var tr := toast_panel.get_global_rect()
		var br := qb.get_global_rect()
		var inter := tr.intersection(br)
		print("W3|overlap|toast_rect=%s|hero_btn_rect=%s|intersection=%.0fx%.0f area=%.0f" % [str(tr), str(br), inter.size.x, inter.size.y, inter.get_area()])
		note("toast_over_hero", "toast_rect=%s hero_btn_rect=%s intersection_area=%.0f" % [str(tr), str(br), inter.get_area()])
		await shot("home_toast_overlap")
	# تداخل عناصر home التفاعلية ذاتها (باستثناء التنبيه الجذري)
	var btns: Array = []
	_collect_buttons(main.top(), btns)
	var pairs := 0
	for i in btns.size():
		for j in range(i + 1, btns.size()):
			var a: Rect2 = btns[i].get_global_rect()
			var b2: Rect2 = btns[j].get_global_rect()
			if (btns[i] as Node).is_ancestor_of(btns[j]) or (btns[j] as Node).is_ancestor_of(btns[i]):
				continue
			var inter2 := a.intersection(b2)
			if inter2.size.x > 6 and inter2.size.y > 6:
				pairs += 1
				print("W3|overlap|HOME_OVERLAP|%s|%s|%.0fx%.0f" % [btns[i].name, btns[j].name, inter2.size.x, inter2.size.y])
	ok(pairs == 0, "home_own_controls_zero_overlap", "interactive_pairs_overlapping=%d (toast overlay excluded: root chrome, mouse-ignore, auto-dismiss)" % pairs)
	if not Net.lobby.is_empty():
		await Net.req("room:leave", {"code": str(Net.lobby.get("code", ""))})
		Net.lobby = {}

func _collect_buttons(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Control and not (c as Control).is_visible_in_tree():
			continue
		if c is BaseButton and (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			out.append(c)
		_collect_buttons(c, out)

# ---------------- RTL measurements ----------------

func _scan_text(img: Image, rect: Rect2) -> Array:
	# يعيد [text_start, text_end] بوحدات قماش العرض المرئي (أو [-1,-1] إن
	# لا نص). ملاحظة تقنية: عند 412x915 نسبة العرض تختلف عن 1080x1920
	# فالقماش المرئي يتمدد عموديًا (1080x2398) — التحويل من المستطيل
	# المرئي الفعلي لا من 1920 الثابتة، وإلا انزاحت نطاقات المسح.
	var vis := get_viewport().get_visible_rect().size
	var sx := img.get_width() / vis.x
	var sy := img.get_height() / vis.y
	var x0 := clampi(int(rect.position.x * sx), 0, img.get_width() - 1)
	var x1 := clampi(int(rect.end.x * sx), 0, img.get_width() - 1)
	var y0 := clampi(int(rect.position.y * sy), 0, img.get_height() - 1)
	var y1 := clampi(int(rect.end.y * sy), 0, img.get_height() - 1)
	var mn := -1
	var mx := -1
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := img.get_pixel(x, y)
			var lum := (p.r + p.g + p.b) / 3.0
			if lum > 0.32 and p.r >= p.g - 0.02 and p.r > p.b:
				if mn < 0 or x < mn:
					mn = x
				if x > mx:
					mx = x
	if mn < 0:
		return [-1, -1]
	return [mn / sx, mx / sx]

func _measure(case: String, screen: String, lbl: Label, img: Image, criterion: String) -> void:
	if lbl == null:
		csv_rows.append([case, screen, size_name, "", "", "", "", "0", "0", "NA", "label not found"])
		print("W3|rtl|%s|%s|NA|label not found" % [case, screen])
		return
	var r := lbl.get_global_rect()
	var cols := _scan_text(img, r)
	if cols[0] < 0:
		csv_rows.append([case, screen, size_name, "", "", str(int(r.position.x)), str(int(r.end.x)), "0", "0", "FAIL", "no text pixels found in label band"])
		ok(false, "rtl_%s_%s" % [case, screen], "no text pixels")
		return
	var gap_r := int(r.end.x - cols[1])
	var gap_l := int(cols[0] - r.position.x)
	var dc := int(abs((cols[0] + cols[1]) / 2.0 - (r.position.x + r.end.x) / 2.0))
	var passed := false
	var detail := ""
	if criterion == "RIGHT":
		passed = gap_r <= 8
		detail = "gap_right=%d gap_left=%d" % [gap_r, gap_l]
	else:
		passed = dc <= 12
		detail = "centre_delta=%d gap_left=%d gap_right=%d" % [dc, gap_l, gap_r]
	csv_rows.append([case, screen, size_name, str(cols[0]), str(cols[1]), str(int(r.position.x)), str(int(r.end.x)), "0", "0", "PASS" if passed else "FAIL", detail])
	ok(passed, "rtl_%s_%s" % [case, screen], detail + " text=%d..%d container=%d..%d" % [cols[0], cols[1], int(r.position.x), int(r.end.x)])

func _mode_rtl() -> void:
	# splash: التسميات CENTER (معيار R9 للوسط). نلتقط من أول إطار متاح —
	# الإقلاع المحلي سريع؛ وفشل الجولة الأولى عند 412 كان سببه تحويل
	# القماش المرئي في _scan_text لا خفوت التلاشي (وُثّق في W3_ENTRY).
	await get_tree().create_timer(0.1).timeout
	var t0 := Time.get_ticks_msec()
	var img: Image = null
	while Time.get_ticks_msec() - t0 < 20000 and main.current_name() == "splash":
		img = await _capture()
		if img != null:
			break
		await get_tree().process_frame
	if img != null and main.current_name() == "splash":
		var sp = main.top()
		_measure("R9-centre", "splash", _find_label(sp, "اجمع أصحابك والطاولة جاهزة"), img, "CENTER")
		_measure("R9-centre", "splash-status", sp.get("status"), img, "CENTER")
		await shot("rtl_splash")
	ok(await wait_until(func(): return main.current_name() == "home", 30), "rtl_boot_to_home")
	await get_tree().create_timer(0.6).timeout
	img = await shot("rtl_home")
	var hm = main.top()
	_measure("R1", "home-name", _find_label(hm, str(Net.user.get("displayName", ""))), img, "RIGHT")
	_measure("R1", "home-info", _find_label_prefix(hm, "المعرف:"), img, "RIGHT")
	_measure("R1", "home-hero", _find_label(hm, "جاهز للطاولة؟"), img, "RIGHT")
	_measure("R1", "home-section", _find_label(hm, "اختصارات"), img, "RIGHT")
	# login: العنوان CENTER
	main.reset_to("login", {"note": "تعذر استعادة الجلسة"})
	await get_tree().create_timer(0.6).timeout
	img = await shot("rtl_login")
	var lg = main.top()
	_measure("R9-centre", "login", _find_label(lg, "أهلاً بك في قروب الأصدقاء"), img, "CENTER")
	_measure("R9-centre", "login-status", lg.get("status"), img, "CENTER")

func _write_csv() -> void:
	var f := FileAccess.open("%s/rtl_rows_%s.csv" % [shots, size_name], FileAccess.WRITE)
	f.store_line("case,screen,size,text_start,text_end,container_left,container_right,pad_left,pad_right,result,detail")
	for row in csv_rows:
		var parts: Array = []
		for cell in row:
			parts.append(str(cell).replace(",", ";"))
		f.store_line(",".join(parts))
	f.close()
