class_name DuelClient
extends Node

## WebSocket-клиент для сетевых дуэлей через наш Render.com relay-сервер.
## Работает одинаково в Windows .exe и в браузерной HTML5-сборке (itch.io).

signal room_created(code: String)
signal duel_started(match_seed: int, is_host: bool, code: String)
signal opponent_state_received(state: Dictionary)
signal opponent_died(opp_score: int, reason: String)
signal opponent_rematch_ready()
signal opponent_left()
signal error_occurred(message: String)

const CONNECT_TIMEOUT_SEC: float = 45.0

var _socket: WebSocketPeer
var _was_open: bool = false
var _pending_payload: Dictionary = {}
var _connect_elapsed: float = 0.0
var _active: bool = false


func _process(delta: float) -> void:
	if not _active or _socket == null:
		return

	_socket.poll()
	var state: WebSocketPeer.State = _socket.get_ready_state()

	match state:
		WebSocketPeer.STATE_CONNECTING:
			_connect_elapsed += delta
			if _connect_elapsed >= CONNECT_TIMEOUT_SEC:
				disconnect_from_server()
				error_occurred.emit("Сервер не ответил. Проверь адрес!")
		WebSocketPeer.STATE_OPEN:
			if not _was_open:
				_was_open = true
				if not _pending_payload.is_empty():
					_send_raw(_pending_payload)
					_pending_payload.clear()
			while _socket.get_available_packet_count() > 0:
				var pkt: PackedByteArray = _socket.get_packet()
				_handle_message(pkt.get_string_from_utf8())
		WebSocketPeer.STATE_CLOSED:
			var was_connected: bool = _was_open
			_active = false
			_was_open = false
			_socket = null
			if was_connected:
				opponent_left.emit()
			else:
				error_occurred.emit("Не удалось подключиться к серверу.")


static func normalize_url(raw_url: String) -> String:
	var url: String = raw_url.strip_edges()
	if url.begins_with("https://"):
		url = "wss://" + url.substr(8)
	elif url.begins_with("http://"):
		url = "ws://" + url.substr(7)
	elif not url.begins_with("ws://") and not url.begins_with("wss://"):
		url = "wss://" + url
	while url.ends_with("/"):
		url = url.substr(0, url.length() - 1)
	return url


func create_room(server_url: String) -> void:
	_connect_and_send(server_url, {"type": "create"})


func join_room(server_url: String, code: String) -> void:
	_connect_and_send(server_url, {"type": "join", "code": code.strip_edges()})


func send_state(snapshot: Dictionary) -> void:
	if _socket == null or not _was_open:
		return
	_send_raw({"type": "state", "data": snapshot})


func send_dead(score: int, reason: String) -> void:
	if _socket == null or not _was_open:
		return
	_send_raw({"type": "dead", "score": score, "reason": reason})


func send_rematch() -> void:
	if _socket == null or not _was_open:
		return
	_send_raw({"type": "rematch"})


func disconnect_from_server() -> void:
	_active = false
	_was_open = false
	_pending_payload.clear()
	if _socket != null:
		_socket.close()
		_socket = null


func _connect_and_send(server_url: String, payload: Dictionary) -> void:
	disconnect_from_server()
	var url: String = normalize_url(server_url)
	_socket = WebSocketPeer.new()
	var err: Error = _socket.connect_to_url(url)
	if err != OK:
		_socket = null
		error_occurred.emit("Некорректный адрес сервера.")
		return

	_pending_payload = payload
	_connect_elapsed = 0.0
	_active = true


func _send_raw(payload: Dictionary) -> void:
	if _socket == null:
		return
	_socket.send_text(JSON.stringify(payload))


func _handle_message(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed as Dictionary
	var msg_type: String = String(msg.get("type", ""))

	match msg_type:
		"created":
			room_created.emit(String(msg.get("code", "")))
		"start":
			var seed_val: int = int(msg.get("seed", 1))
			var is_host: bool = String(msg.get("role", "")) == "host"
			var code: String = String(msg.get("code", ""))
			duel_started.emit(seed_val, is_host, code)
		"state":
			var data: Variant = msg.get("data", {})
			if data is Dictionary:
				opponent_state_received.emit(data as Dictionary)
		"opponent_dead":
			opponent_died.emit(int(msg.get("score", 0)), String(msg.get("reason", "")))
		"opponent_rematch":
			opponent_rematch_ready.emit()
		"opponent_left":
			opponent_left.emit()
		"error":
			error_occurred.emit(String(msg.get("message", "Ошибка сервера")))
