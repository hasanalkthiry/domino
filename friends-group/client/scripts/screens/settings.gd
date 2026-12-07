extends Screen
func _init() -> void:
	nav_key = "settings"
	show_back = false

func _setup(_a: Dictionary) -> void:
	title_label.text = "الإعدادات"
	var c := UI.card()
	var v := UI.vbox(18)
	c.add_child(v)
	var sb := UI.btn("", func(): pass, "secondary", 100)
	var hb := UI.btn("", func(): pass, "secondary", 100)
	var upd := func():
		sb.text = "الأصوات: " + ("مفعّلة" if Fx.sound_on else "مغلقة")
		hb.text = "الاهتزاز: " + ("مفعّل" if Fx.haptic_on else "مغلق")
	for conn in sb.pressed.get_connections():
		sb.pressed.disconnect(conn.callable)
	for conn in hb.pressed.get_connections():
		hb.pressed.disconnect(conn.callable)
	sb.pressed.connect(func(): Fx.sound_on = not Fx.sound_on; Fx.save(); upd.call(); Fx.play("click"))
	hb.pressed.connect(func(): Fx.haptic_on = not Fx.haptic_on; Fx.save(); upd.call(); Fx.buzz(60))
	upd.call()
	v.add_child(sb)
	v.add_child(hb)
	v.add_child(UI.lbl("مستوى الصوت", 34, UI.MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var sl := HSlider.new()
	sl.min_value = 0.1
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = Fx.volume
	sl.custom_minimum_size = Vector2(0, 60)
	sl.value_changed.connect(func(x): Fx.volume = x; Fx.save())
	sl.drag_ended.connect(func(_c): Fx.play("place"))
	v.add_child(sl)
	body.add_child(c)
	body.add_child(UI.btn("المحظورون", func(): app.go("blocked"), "secondary"))
	body.add_child(UI.lbl("الخادم: %s\nالإصدار %s" % [Net.server, str(ProjectSettings.get_setting("application/config/version"))], 28, UI.MUTED))
	body.add_child(UI.lbl("الخادم المجاني قد ينام بعد دقائق من عدم الاستخدام وتُفقد الغرف المفتوحة عند إعادة تشغيله.", 28, UI.MUTED))
