extends Node
## مسبار تشخيص قصّ عناوين شاشة إنشاء الغرفة (مؤقت — للتشخيص فقط).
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

func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	UI.make_theme()
	Net.user = {"displayName": "probe"}
	var scr = load("res://scripts/screens/create_room.gd").new()
	add_child(scr)
	scr.build(FakeApp.new(), {})
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_dump(scr, 0)
	get_tree().quit(0)

func _dump(n: Node, d: int) -> void:
	if n is Label:
		var l := n as Label
		print("PROBE label '%s' rect=%s align=%d clip=%s parent=%s" % [l.text.left(24), str(l.get_global_rect()), l.horizontal_alignment, str(l.clip_text), str(l.get_parent().get_class())])
	if n is ScrollContainer:
		var sc := n as ScrollContainer
		print("PROBE scroll rect=%s h_scroll=%d v_scroll=%d h_mode=%d" % [str(sc.get_global_rect()), sc.scroll_horizontal, sc.scroll_vertical, sc.horizontal_scroll_mode])
	if n is VBoxContainer and (n as VBoxContainer).get_parent() is ScrollContainer:
		print("PROBE body rect=%s min_size=%s" % [str((n as Control).get_global_rect()), str((n as Control).get_combined_minimum_size())])
	if d < 6:
		for c in n.get_children():
			_dump(c, d + 1)
