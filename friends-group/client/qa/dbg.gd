extends Node
func _ready() -> void:
	get_window().size = Vector2i(540, 960)
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(6.0).timeout
	var s = main.top()
	print("screen ", main.current_name(), " size ", s.size, " vis ", s.visible)
	if s.body:
		var sc = s.body.get_parent()
		print("sc ", sc.size, " pos ", sc.global_position, " body ", s.body.size, " children ", s.body.get_child_count(), " v ", sc.get_parent().size, " m ", sc.get_parent().get_parent().size)
		print("viewport ", get_viewport().get_visible_rect().size)
	get_tree().quit()
