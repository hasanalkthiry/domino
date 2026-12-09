extends Node
## W1 — مسبار A5 للشاشات التمثيلية:
## (1) settings مُصطنَعة: قلب مفتاح الصوت عبر مسار hit_wrap الحقيقي -> تغيّر
##     Fx.sound_on + حفظ فعلي في user://settings.cfg (إعادة قراءة).
## (2) create_room مُصطنَعة: ضغط زري Block و4 الحقيقيين -> system_opt/players.
## (3) profile ضد خادم التطوير (FG_SERVER/FG_TOKEN): بلاطات UI.stat_tile تعرض
##     قيم Net.stats الفعلية (مباريات/فوز/خسارة).
## يطبع PROBE|... و W1_PROBE SUMMARY ويخرج 1 عند أي فشل.
class FakeApp:
	extends RefCounted
	func toast(_m: String, _k := "info") -> void:
		pass
	func confirm(_m: String, _cb: Callable) -> void:
		pass
	func go(_n: String, _a := {}, _r := false) -> void:
		pass
	func back() -> void:
		pass
	func reset_to(_n: String) -> void:
		pass

var checks := 0
var fails := 0

func ok(cond: bool, name: String, detail := "") -> void:
	checks += 1
	if not cond:
		fails += 1
	print("PROBE|%s|%s|%s" % [name, "PASS" if cond else "FAIL", detail])

func _ev_pos(c: Control) -> Vector2:
	var s: Vector2 = Vector2(get_window().size) / get_viewport().get_visible_rect().size
	return c.get_global_rect().get_center() * s

func _click(c: Control) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = _ev_pos(c)
		Input.parse_input_event(ev)
		await get_tree().create_timer(0.15).timeout

func _collect(n: Node, pred: Callable, out: Array) -> void:
	for ch in n.get_children():
		if pred.call(ch):
			out.append(ch)
		_collect(ch, pred, out)

func _labels_in_order(n: Node, out: Array) -> void:
	for ch in n.get_children():
		if ch is Label:
			out.append((ch as Label).text)
		_labels_in_order(ch, out)

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	UI.make_theme()
	await run()
	print("W1_PROBE SUMMARY checks=%d fails=%d" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func run() -> void:
	Net.user = {"id": "me", "displayName": "qa"}
	# ---- (1) settings ----
	var sscr = load("res://scripts/screens/settings.gd").new()
	add_child(sscr)
	sscr.build(FakeApp.new(), {})
	await get_tree().create_timer(0.4).timeout
	var wraps: Array = []
	_collect(sscr, func(n): return n is Control and n.is_in_group("touch"), wraps)
	ok(wraps.size() >= 2, "settings_switches_found", "n=%d" % wraps.size())
	if wraps.size() >= 1:
		var before: bool = Fx.sound_on
		await _click(wraps[0])
		ok(Fx.sound_on == (not before), "settings_sound_flip", "before=%s after=%s" % [str(before), str(Fx.sound_on)])
		var cf := ConfigFile.new()
		var lerr := cf.load("user://settings.cfg")
		ok(lerr == OK and bool(cf.get_value("s", "sound", before)) == Fx.sound_on, "settings_sound_persisted", "cfg=%s" % str(cf.get_value("s", "sound", "?")) if lerr == OK else "load_err=%d" % lerr)
		# إعادة الحالة الأصلية حتى لا يلوث المسبار بقية الحزمة
		await _click(wraps[0])
	sscr.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	# ---- (2) create_room ----
	var cscr = load("res://scripts/screens/create_room.gd").new()
	add_child(cscr)
	cscr.build(FakeApp.new(), {})
	await get_tree().create_timer(0.4).timeout
	var btns: Array = []
	_collect(cscr, func(n): return n is Button, btns)
	var block_btn: Button = null
	var four_btn: Button = null
	for b in btns:
		if (b as Button).text == "Block":
			block_btn = b
		elif (b as Button).text == "4":
			four_btn = b
	ok(block_btn != null and four_btn != null, "create_seg_buttons_found", "")
	if block_btn != null:
		await _click(block_btn)
		ok(str(cscr.get("system_opt")) == "block", "create_segmented_block", "system_opt=%s" % str(cscr.get("system_opt")))
	if four_btn != null:
		await _click(four_btn)
		ok(int(cscr.get("players")) == 4, "create_segmented_4p", "players=%s" % str(cscr.get("players")))
	cscr.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	# ---- (3) profile ضد الخادم ----
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	var t := Time.get_ticks_msec()
	var home := false
	while Time.get_ticks_msec() - t < 30000:
		if main.current_name() == "home":
			home = true
			break
		await get_tree().process_frame
	ok(home, "profile_reaches_home", "")
	if home:
		main.go("profile")
		await get_tree().create_timer(2.5).timeout
		ok(main.current_name() == "profile", "profile_opens", "")
		var tiles: Array = []
		_collect(main.top(), func(n): return n is PanelContainer, tiles)
		var pairs := {}
		for p in tiles:
			var texts: Array = []
			_labels_in_order(p, texts)
			if texts.size() == 2:
				pairs[texts[1]] = texts[0]
		var st: Dictionary = Net.stats
		ok(str(pairs.get("مباريات", "?")) == str(int(st.get("matchesPlayed", 0))), "profile_tile_matches", "tile=%s stats=%s" % [str(pairs.get("مباريات", "?")), str(st.get("matchesPlayed", 0))])
		ok(str(pairs.get("فوز", "?")) == str(int(st.get("wins", 0))), "profile_tile_wins", "tile=%s stats=%s" % [str(pairs.get("فوز", "?")), str(st.get("wins", 0))])
		ok(str(pairs.get("خسارة", "?")) == str(int(st.get("losses", 0))), "profile_tile_losses", "tile=%s stats=%s" % [str(pairs.get("خسارة", "?")), str(st.get("losses", 0))])
