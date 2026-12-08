extends Node
## الصوت والاهتزاز. أصوات مسجلة CC0 من Kenney — بلا نغمات مولّدة برمجياً.
## الملفات في res://audio/ والتراخيص لكل ملف في res://audio/LICENCES.md.
## التعيين: click/pickup/place/win/lose ملفات مخصصة؛ draw يستخدم pickup،
## وturn/error/msg تستخدم click (أصوات تنبيه قصيرة — لا ملف منفصل لها في الحزمة).
var sound_on := true
var haptic_on := true
var volume := 0.8
var _streams := {}
var _players: Array[AudioStreamPlayer] = []

func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		sound_on = cf.get_value("s", "sound", true)
		haptic_on = cf.get_value("s", "haptic", true)
		volume = cf.get_value("s", "volume", 0.8)
	for i in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_streams["click"] = load("res://audio/click.ogg")
	_streams["pickup"] = load("res://audio/pickup.ogg")
	_streams["place"] = load("res://audio/place.ogg")
	_streams["draw"] = _streams["pickup"]
	_streams["turn"] = _streams["click"]
	_streams["win"] = load("res://audio/win.ogg")
	_streams["lose"] = load("res://audio/lose.ogg")
	_streams["error"] = _streams["click"]
	_streams["msg"] = _streams["click"]

func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("s", "sound", sound_on)
	cf.set_value("s", "haptic", haptic_on)
	cf.set_value("s", "volume", volume)
	cf.save("user://settings.cfg")

func play(name: String) -> void:
	if not sound_on or not _streams.has(name):
		return
	var stream = _streams[name]
	if stream == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.volume_db = linear_to_db(maxf(volume, 0.01))
			p.play()
			return

func buzz(ms: int = 30) -> void:
	if haptic_on:
		Input.vibrate_handheld(ms)

func tap() -> void:
	play("click")
	buzz(15)
