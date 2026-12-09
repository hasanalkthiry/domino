extends Node
## W1 — بوابة A1: انحدار شاشة المباراة بالبكسل (حالة مُصطنَعة حتمية، بلا خادم).
## يُبنى مشهد المباراة الحقيقي بحالة ثابتة (كما في anim_win_overlay)، تُجمَّد
## العناصر النابضة، وتُلتقط حالتان: منتصف المباراة + تراكب النهاية.
## وضع الالتقاط المرجعي: FG_CAPTURE_REF=1 -> يحفظ mid_match.png و end_overlay.png
##   في FG_REF_DIR (الافتراضي: docs/phase3/evidence/match-reference بجانب المشروع).
## وضع المقارنة (الافتراضي): يقارن بالمرجع بكسلًا ببكسل ويطبع MATCHREG أسطرًا،
##   ويخرج 1 عند أي اختلاف > 0. قائمة الحجب فارغة عمدًا: الحالة حتمية بالكامل.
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

var _failed := 0
var _scr = null

func _ref_dir() -> String:
	var d := OS.get_environment("FG_REF_DIR")
	if d != "":
		return d
	return ProjectSettings.globalize_path("res://") + "../docs/phase3/evidence/match-reference"

func _state() -> Dictionary:
	return {
		"rules": {"playerCount": 2, "targetScore": 20},
		"system": "draw",
		"status": "playing",
		"roundNo": 2,
		"yourSeat": 0,
		"currentTurnSeat": 0,
		"boneyardCount": 6,
		"board": [{"tile": [6, 6]}, {"tile": [6, 3]}, {"tile": [3, 4]}, {"tile": [4, 4]}],
		"leftEnd": 6,
		"rightEnd": 4,
		"yourHand": [[0, 0], [1, 1], [2, 2], [5, 5]],
		"players": [
			{"seat": 0, "displayName": "أنت", "score": 18, "tileCount": 4, "connected": true},
			{"seat": 1, "displayName": "بوت", "score": 8, "tileCount": 5, "connected": true},
		],
	}

func _freeze(n: Node) -> void:
	if n is BoardView:
		n.set_process(false)
		n.set("_pulse", 0.0)
		n.queue_redraw()
	if n is PulseRing:
		n.set_process(false)
		n.set("_t", 0.3)
		n.queue_redraw()
	if n is WinOverlay:
		n.set_process(false)
		var ps = n.get("_particles")
		if ps is Array and not (ps as Array).is_empty():
			n.set("_particles", [])
		n.queue_redraw()
	for c in n.get_children():
		_freeze(c)

func _capture() -> Image:
	_freeze(self)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	return img

func _ready() -> void:
	# بيئة الالتقاط المثبتة (M1): نافذة 1080x1920 افتراضيًا (= viewport المشروع)،
	# أو ما يحدده FG_WIN بصيغة WxH.
	var w := OS.get_environment("FG_WIN")
	if w != "":
		var pr := w.split("x")
		get_window().size = Vector2i(int(pr[0]), int(pr[1]))
	else:
		get_window().size = Vector2i(1080, 1920)
	UI.make_theme()
	await run()
	print("MATCHREG SUMMARY states=2 failed=%d" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)

func run() -> void:
	var capture_ref := OS.get_environment("FG_CAPTURE_REF") == "1"
	var ref_dir := _ref_dir()
	DirAccess.make_dir_recursive_absolute(ref_dir)
	DirAccess.make_dir_recursive_absolute("/tmp/matchreg")
	Net.lobby = {"code": "TEST"}
	Net.user = {"id": "me"}
	Net.match_state = _state()
	_scr = load("res://scripts/screens/match.gd").new()
	add_child(_scr)
	_scr.build(FakeApp.new(), {})
	await get_tree().create_timer(2.5).timeout
	var mid := await _capture()
	await _handle_state("mid_match", mid, ref_dir, capture_ref)
	# تراكب النهاية: حمولة نتيجة ثابتة عبر المسار الحقيقي
	Fx.reset_result_sound()
	Net.last_result = {
		"winReason": "domino",
		"players": [
			{"id": "me", "seat": 0, "result": "WIN", "finalScore": 20},
			{"id": "bot", "seat": 1, "result": "LOSS", "finalScore": 8},
		],
		"rounds": [],
	}
	_scr.show_end_overlay()
	await get_tree().create_timer(1.6).timeout
	var ov := await _capture()
	print("MATCHREG|fx|win_count=%d result_plays=%d" % [int(Fx.play_counts.get("win", 0)), Fx.result_plays])
	await _handle_state("end_overlay", ov, ref_dir, capture_ref)

func _handle_state(state: String, img: Image, ref_dir: String, capture_ref: bool) -> void:
	if img == null:
		print("MATCHREG|%s|diff_pixels=-1|FAIL|no image" % state)
		_failed += 1
		return
	if capture_ref:
		var p := ref_dir + "/" + state + ".png"
		var err := img.save_png(p)
		print("MATCHREG|%s|saved=%s size=%dx%d err=%d" % [state, p, img.get_width(), img.get_height(), err])
		return
	var rp := ref_dir + "/" + state + ".png"
	if not FileAccess.file_exists(rp):
		print("MATCHREG|%s|diff_pixels=-1|FAIL|reference missing: %s" % [state, rp])
		_failed += 1
		return
	var ref := Image.load_from_file(rp)
	if ref.get_size() != img.get_size():
		print("MATCHREG|%s|diff_pixels=-1|FAIL|size mismatch ref=%s got=%s" % [state, str(ref.get_size()), str(img.get_size())])
		_failed += 1
		return
	if ref.get_format() != img.get_format():
		ref.convert(img.get_format())
	var diff := 0
	var diff_img := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			if ref.get_pixel(x, y) != img.get_pixel(x, y):
				diff += 1
				diff_img.set_pixel(x, y, Color(1, 0, 0, 1))
	diff_img.save_png("/tmp/matchreg/diff_%s.png" % state)
	img.save_png("/tmp/matchreg/got_%s.png" % state)
	var ok := diff == 0
	if not ok:
		_failed += 1
	print("MATCHREG|%s|diff_pixels=%d|%s" % [state, diff, "PASS" if ok else "FAIL"])
