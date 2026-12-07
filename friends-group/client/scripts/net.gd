extends Node
## الاتصال بالخادم الحقيقي: HTTP لتسجيل Google + WebSocket لكل شيء آخر.
## لا توجد أي محاكاة: كل أمر يمرّ إلى الخادم ويرجع منه.
signal evt(e: String, d: Variant)
signal online_changed(is_online: bool)

const DEFAULT_SERVER := "https://friends-group-server.onrender.com"
var server := DEFAULT_SERVER
var token := ""
var user: Dictionary = {}
var stats: Dictionary = {}
var lobby: Dictionary = {}
var match_state: Dictionary = {}
var last_result: Dictionary = {}
var online := false
var clock_offset_ms := 0.0
var want_connection := false

var _ws := WebSocketPeer.new()
var _ws_state := -1
var _rid := 0
var _results := {}
var _seq := 0
var _retry_at := 0.0
var _backoff := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cf := ConfigFile.new()
	if cf.load("user://session.cfg") == OK:
		token = str(cf.get_value("s", "token", ""))
		server = str(cf.get_value("s", "server", DEFAULT_SERVER))
	if OS.has_environment("FG_SERVER"):
		server = OS.get_environment("FG_SERVER")
	if OS.has_environment("FG_TOKEN"):
		token = OS.get_environment("FG_TOKEN")

func save_session() -> void:
	var cf := ConfigFile.new()
	cf.set_value("s", "token", token)
	cf.set_value("s", "server", server)
	cf.save("user://session.cfg")

func ws_url() -> String:
	return server.replace("https://", "wss://").replace("http://", "ws://") + "/ws"

func http(method: int, path: String, body: Dictionary = {}) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = 70
	add_child(req)
	var headers := PackedStringArray(["content-type: application/json"])
	if token != "":
		headers.append("Authorization: Bearer " + token)
	var payload := JSON.stringify(body) if method == HTTPClient.METHOD_POST else ""
	var err := req.request(server + path, headers, method, payload)
	if err != OK:
		req.queue_free()
		return {"ok": false, "code": 0, "data": {}}
	var r: Array = await req.request_completed
	req.queue_free()
	var parsed = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	return {"ok": r[0] == HTTPRequest.RESULT_SUCCESS and int(r[1]) < 300, "code": int(r[1]), "data": parsed if parsed is Dictionary else {}}

## الخادم المجاني ينام؛ نكرر الفحص حتى يستيقظ. يرجع true إن استجاب.
func wake_server(on_status: Callable = Callable()) -> bool:
	for i in 16:
		var r := await http(HTTPClient.METHOD_GET, "/health")
		if r.ok:
			return true
		if on_status.is_valid():
			on_status.call(i)
		await get_tree().create_timer(4.0).timeout
	return false

## يبدأ تسجيل Google: يفتح المتصفح ثم ينتظر تسليم الرمز من الخادم (مرة واحدة).
func google_login(on_status: Callable) -> Dictionary:
	var old := token
	token = ""
	var f := await http(HTTPClient.METHOD_POST, "/auth/flow", {})
	token = old
	if not f.ok or not f.data.has("url"):
		return {"ok": false, "error": str(f.data.get("error", "تعذر بدء تسجيل الدخول"))}
	OS.shell_open(str(f.data.url))
	var state := str(f.data.state)
	for i in 150:
		await get_tree().create_timer(2.0).timeout
		var p := await http(HTTPClient.METHOD_GET, "/auth/flow/poll?state=" + state.uri_encode())
		if p.code == 404:
			return {"ok": false, "error": "انتهت صلاحية الطلب"}
		var st := str(p.data.get("status", "pending"))
		if on_status.is_valid():
			on_status.call(st)
		if st == "done":
			token = str(p.data.token)
			save_session()
			return {"ok": true}
		if st == "error":
			return {"ok": false, "error": str(p.data.get("error", "فشل"))}
	return {"ok": false, "error": "انتهت المهلة"}

func logout() -> void:
	if token != "":
		await http(HTTPClient.METHOD_POST, "/auth/logout", {})
	token = ""
	user = {}
	lobby = {}
	match_state = {}
	save_session()
	disconnect_ws()

func connect_ws() -> void:
	want_connection = true
	_open()

func disconnect_ws() -> void:
	want_connection = false
	if _ws_state != -1:
		_ws.close()
	_set_online(false)

func _open() -> void:
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 262144
	var err := _ws.connect_to_url(ws_url())
	_ws_state = WebSocketPeer.STATE_CONNECTING if err == OK else -1
	_retry_at = Time.get_ticks_msec() / 1000.0 + _backoff

func _set_online(v: bool) -> void:
	if online != v:
		online = v
		online_changed.emit(v)

func _process(_dt: float) -> void:
	if _ws_state == -1:
		if want_connection and Time.get_ticks_msec() / 1000.0 > _retry_at:
			_backoff = minf(_backoff * 2.0, 10.0)
			_open()
		return
	_ws.poll()
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if _ws_state != WebSocketPeer.STATE_OPEN:
			_ws_state = WebSocketPeer.STATE_OPEN
			_send({"t": "auth", "token": token})
		while _ws.get_available_packet_count() > 0:
			var txt := _ws.get_packet().get_string_from_utf8()
			var m = JSON.parse_string(txt)
			if m is Dictionary:
				_on_msg(m)
	elif st == WebSocketPeer.STATE_CLOSED:
		_ws_state = -1
		_set_online(false)
		_retry_at = Time.get_ticks_msec() / 1000.0 + _backoff
		# أي طلبات معلّقة تفشل صراحةً
		for k in _results.keys():
			if _results[k] == null:
				_results[k] = {"ok": false, "error": "انقطع الاتصال"}

func _send(m: Dictionary) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(m))

func _on_msg(m: Dictionary) -> void:
	match str(m.get("t", "")):
		"auth":
			if m.get("ok", false):
				user = m.user
				_backoff = 1.0
				_set_online(true)
				_sync_clock()
			else:
				want_connection = false
				token = ""
				save_session()
				evt.emit("auth:failed", str(m.get("error", "")))
		"res":
			var rid := int(m.get("rid", -1))
			if _results.has(rid):
				_results[rid] = {"ok": m.get("ok", false), "data": m.get("data", {}), "error": str(m.get("error", ""))}
		"evt":
			var e := str(m.e)
			var d = m.get("d")
			match e:
				"match:state": match_state = d
				"room:lobby": lobby = d
				"room:resume":
					lobby = d.lobby
					match_state = d.state if d.state != null else {}
				"match:ended": last_result = d
			evt.emit(e, d)

func _sync_clock() -> void:
	var t0 := Time.get_unix_time_from_system() * 1000.0
	var r := await req("ping")
	if r.ok:
		var t1 := Time.get_unix_time_from_system() * 1000.0
		clock_offset_ms = float(r.data.now) - (t0 + t1) / 2.0

func server_now_ms() -> float:
	return Time.get_unix_time_from_system() * 1000.0 + clock_offset_ms

func next_seq() -> int:
	_seq = maxi(_seq + 1, int(Time.get_unix_time_from_system()))
	return _seq

## أمر إلى الخادم ينتظر ردّه الحقيقي. يرجع {ok, data, error}.
func req(t: String, data: Dictionary = {}, timeout_s := 20.0) -> Dictionary:
	if _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return {"ok": false, "data": {}, "error": "غير متصل بالخادم"}
	_rid += 1
	var rid := _rid
	_results[rid] = null
	var m := data.duplicate()
	m["t"] = t
	m["rid"] = rid
	_send(m)
	var deadline := Time.get_ticks_msec() + int(timeout_s * 1000)
	while _results[rid] == null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var r = _results[rid]
	_results.erase(rid)
	if r == null:
		return {"ok": false, "data": {}, "error": "انتهت مهلة الخادم"}
	return r

func refresh_me() -> void:
	var r := await req("me")
	if r.ok:
		user = r.data.user
		stats = r.data.stats
