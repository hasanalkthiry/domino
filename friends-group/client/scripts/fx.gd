extends Node
## الصوت والاهتزاز. الأصوات مولّدة برمجياً (نغمات قصيرة) فلا حاجة لملفات صوت خارجية.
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
	_streams["click"] = _make([[880.0, 0.04]], 0.35)
	_streams["place"] = _make([[196.0, 0.05], [147.0, 0.07]], 0.7)
	_streams["draw"] = _make([[330.0, 0.05], [392.0, 0.05]], 0.4)
	_streams["turn"] = _make([[660.0, 0.08], [880.0, 0.12]], 0.5)
	_streams["win"] = _make([[523.0, 0.12], [659.0, 0.12], [784.0, 0.12], [1047.0, 0.3]], 0.6)
	_streams["lose"] = _make([[392.0, 0.18], [330.0, 0.18], [262.0, 0.35]], 0.6)
	_streams["error"] = _make([[180.0, 0.12], [140.0, 0.16]], 0.5)
	_streams["msg"] = _make([[740.0, 0.06], [988.0, 0.08]], 0.4)

func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("s", "sound", sound_on)
	cf.set_value("s", "haptic", haptic_on)
	cf.set_value("s", "volume", volume)
	cf.save("user://settings.cfg")

func _make(notes: Array, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	for n in notes:
		var f: float = n[0]
		var d: float = n[1]
		var count := int(rate * d)
		for i in count:
			var t := float(i) / rate
			var env := 1.0 - float(i) / count
			var s := sin(TAU * f * t) * env * env * vol
			var v := int(clampf(s, -1.0, 1.0) * 32000.0)
			data.append(v & 0xFF)
			data.append((v >> 8) & 0xFF)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w

func play(name: String) -> void:
	if not sound_on or not _streams.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[name]
			p.volume_db = linear_to_db(maxf(volume, 0.01))
			p.play()
			return

func buzz(ms: int = 30) -> void:
	if haptic_on:
		Input.vibrate_handheld(ms)

func tap() -> void:
	play("click")
	buzz(15)
