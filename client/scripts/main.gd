extends Control
## الجذر: مكدّس الشاشات + الإشعارات + أحداث الخادم العامة (دعوات، صداقة، بدء مباراة).
const SCREENS := {
	"splash": "res://scripts/screens/splash.gd", "login": "res://scripts/screens/login.gd",
	"home": "res://scripts/screens/home.gd", "leaderboard": "res://scripts/screens/leaderboard.gd", "profile": "res://scripts/screens/profile.gd",
	"stats": "res://scripts/screens/stats.gd", "history": "res://scripts/screens/history.gd",
	"friends": "res://scripts/screens/friends.gd", "dm": "res://scripts/screens/dm.gd",
	"create": "res://scripts/screens/create_room.gd", "join": "res://scripts/screens/join_room.gd",
	"lobby": "res://scripts/screens/lobby.gd", "match": "res://scripts/screens/match.gd",
	"result": "res://scripts/screens/result.gd", "settings": "res://scripts/screens/settings.gd",
	"blocked": "res://scripts/screens/blocked.gd", "report": "res://scripts/screens/report.gd",
}
var stack: Array = []  # [{name, node}]
var layer: Control
var toast_box: VBoxContainer
var dialog: ConfirmationDialog
var conn_banner: PanelContainer
var ever_online := false

func _ready() -> void:
	theme = UI.make_theme()
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	layer = Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	toast_box = UI.vbox(10)
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	# W8: كانت التنبيهات عند offset_top 50 فتغطي زر الخروج وشريط النقاط في شاشة المباراة
	# (وأيضاً ترويسة الشاشات الأخرى) — نزلت إلى 230، أسفل الترويسة مباشرة.
	toast_box.offset_top = 230
	toast_box.offset_left = 40
	toast_box.offset_right = -40
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.z_index = 100
	add_child(toast_box)
	dialog = ConfirmationDialog.new()
	dialog.ok_button_text = "نعم"
	dialog.cancel_button_text = "لا"
	dialog.exclusive = true
	add_child(dialog)
	get_tree().set_auto_accept_quit(false)
	conn_banner = PanelContainer.new()
	conn_banner.add_theme_stylebox_override("panel", UI.box(Color("3a1610"), 20, UI.RED, 3))
	conn_banner.add_child(UI.lbl("انقطع الاتصال، جارٍ إعادة الاتصال… مباراتك محفوظة", 32, UI.IVORY, HORIZONTAL_ALIGNMENT_CENTER, true))
	conn_banner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	conn_banner.offset_top = -170
	conn_banner.offset_bottom = -70
	conn_banner.offset_left = 40
	conn_banner.offset_right = -40
	conn_banner.z_index = 120
	conn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conn_banner.visible = false
	add_child(conn_banner)
	Net.online_changed.connect(func(v: bool):
		if v:
			ever_online = true
		conn_banner.visible = ever_online and not v and Net.want_connection)
	Net.evt.connect(_on_evt)
	go("splash", {}, true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if stack.size() > 1:
			back()
		else:
			confirm("الخروج من التطبيق؟", func(): get_tree().quit())
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()

func top() -> Screen:
	return stack[-1].node if stack.size() > 0 else null

func go(name: String, args := {}, replace := false) -> void:
	var node: Screen = load(SCREENS[name]).new()
	if replace and stack.size() > 0:
		var old = stack.pop_back()
		old.node.queue_free()
	elif stack.size() > 0:
		stack[-1].node.visible = false
	layer.add_child(node)
	stack.append({"name": name, "node": node})
	node.build(self, args)
	node.modulate.a = 0.0
	create_tween().tween_property(node, "modulate:a", 1.0, 0.18)

## يمسح المكدّس ويفتح شاشة جذرية
func reset_to(name: String, args := {}) -> void:
	for s in stack:
		s.node.queue_free()
	stack.clear()
	go(name, args)

func back() -> void:
	if stack.size() <= 1:
		return
	var s = stack.pop_back()
	s.node.queue_free()
	stack[-1].node.visible = true
	stack[-1].node.on_resume()

func current_name() -> String:
	return stack[-1].name if stack.size() > 0 else ""

func toast(text: String, kind := "info") -> void:
	# W8: على شاشة المباراة تظهر التنبيهات فوق الجوخ (y 560) بدل تغطية بطاقة الخصم؛
	# في باقي الشاشات تبقى أسفل الترويسة (y 230). في الحالتين لا تغطي زر الخروج.
	toast_box.offset_top = 560 if current_name() == "match" else 230
	var p := PanelContainer.new()
	var col := UI.GOLD if kind == "info" else (UI.RED if kind == "error" else UI.GREEN)
	p.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.067, 0.05, 0.95), 28, col, 3))
	var l := UI.lbl(text, 36)
	p.add_child(l)
	toast_box.add_child(p)
	if kind == "error":
		Fx.play("error")
	else:
		Fx.play("msg")
	var t := create_tween()
	t.tween_interval(3.2)
	t.tween_property(p, "modulate:a", 0.0, 0.4)
	t.tween_callback(p.queue_free)

func confirm(text: String, on_yes: Callable) -> void:
	dialog.dialog_text = text
	for c in dialog.get_signal_connection_list("confirmed"):
		dialog.confirmed.disconnect(c.callable)
	dialog.confirmed.connect(on_yes, CONNECT_ONE_SHOT)
	dialog.popup_centered(Vector2i(900, 360))

func _on_evt(e: String, d) -> void:
	match e:
		"auth:failed":
			reset_to("login", {"note": "انتهت جلستك، سجّل الدخول من جديد"})
			return
		"friend:request":
			toast("طلب صداقة جديد من %s" % str(d.from.displayName))
		"room:invite":
			Fx.play("turn")
			var code := str(d.code)
			confirm("%s يدعوك إلى غرفة «%s». تنضم؟" % [str(d.from.displayName), str(d.roomName)], func(): join_by_code(code))
		"match:started":
			if current_name() != "match":
				go("match", {}, current_name() == "lobby")
		"chat:dm":
			if current_name() != "dm":
				toast("%s: %s" % [str(d.fromId if false else d.from), str(d.body)])
		"match:ended":
			# نافذة الفوز/الخسارة فوق الطاولة داخل شاشة المباراة (قرار ملزم 2) —
			# لا تنقّل فوري لشاشة النتيجة؛ أزرار النافذة تقود للخطوة التالية.
			if current_name() == "match" and top() != null and top().has_method("show_end_overlay"):
				top().show_end_overlay()
	if top():
		top().on_evt(e, d)

func join_by_code(code: String) -> void:
	var r := await Net.req("room:join", {"code": code})
	if not r.ok:
		toast(r.error, "error")
		return
	Net.lobby = r.data.lobby
	go("lobby", {}, current_name() == "lobby")
