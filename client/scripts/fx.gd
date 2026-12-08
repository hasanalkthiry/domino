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
## T1: عدد مرات تشغيل كل صوت (للفحص) + حماية تشغيل صوت النتيجة مرة واحدة لكل نتيجة.
var play_counts := {}
var result_plays := 0
var _result_key := ""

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
	play_counts[name] = int(play_counts.get(name, 0)) + 1
	var stream = _streams[name]
	if stream == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.volume_db = linear_to_db(maxf(volume, 0.01))
			p.play()
			return

## T1: المالك الوحيد لصوت النتيجة (فوز/خسارة). يشغّل الصوت مرة واحدة فقط لكل
## نتيجة (المفتاح = رمز الغرفة + محتوى النتيجة). أي استدعاء ثانٍ بنفس المفتاح
## (مثلاً: نافذة النهاية ثم شاشة النتائج) لا يعيد التشغيل ولا الاهتزاز.
## نتيجة جديدة (مفتاح مختلف) تُشغَّل مرة واحدة كالمعتاد.
func play_result(win: bool, key: String) -> bool:
	if key == "" or key == _result_key:
		return false
	_result_key = key
	result_plays += 1
	play("win" if win else "lose")
	buzz(120 if win else 60)
	return true

## للفحص فقط: يعيد حالة حماية النتيجة (لا يُستدعى من كود اللعب).
func reset_result_sound() -> void:
	_result_key = ""
	result_plays = 0

func buzz(ms: int = 30) -> void:
	if haptic_on:
		Input.vibrate_handheld(ms)

func tap() -> void:
	play("click")
	buzz(15)
