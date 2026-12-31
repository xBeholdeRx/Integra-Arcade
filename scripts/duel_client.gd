class_name DuelClient
extends Node

## Локальный сетевой модуль для дуэлей по Wi-Fi / точке доступа телефона (LAN).
## Один игрок выступает Хостом (встроенный TCP + WebSocket сервер внутри игры),
## второй подключается автоматически через UDP-поиск или по IP-адресу хоста.

signal host_started(local_ip: String, port: int)
signal lan_host_found(host_ip: String, port: int, mode: String, curses: bool)
signal duel_started(match_seed: int, is_host: bool, label: String, mode: String, curses: bool)
signal opponent_state_received(state: Dictionary)
signal opponent_died(opp_score: int, reason: String)
signal opponent_rematch_ready()
signal opponent_left()
signal duel_event_received(event_type: String, payload: Dictionary)
signal error_occurred(message: String)

const DEFAULT_PORT: int = 8765
const DISCOVERY_PORT: int = 8766
const DISCOVERY_MAGIC: String = "INTEGRA_LAN_DUEL_V1"
const CONNECT_TIMEOUT_SEC: float = 10.0
const BEACON_INTERVAL_SEC: float = 0.75

const MODE_CLASSIC: String = "classic"
const MODE_BLITZ: String = "blitz"
const MODE_RUNNER: String = "runner"
const MODE_PVP_ARENA: String = "pvp_arena"

enum NetRole {
	NONE,
	HOST,
	GUEST,
}

var _role: NetRole = NetRole.NONE
var _host_mode: String = MODE_CLASSIC
var _host_curses: bool = true
var _tcp_server: TCPServer
var _pending_tcp: StreamPeerTCP
var _peer: WebSocketPeer
var _peer_connected: bool = false
var _connect_elapsed: float = 0.0

var _host_rematch_ready: bool = false
var _guest_rematch_ready: bool = false
var _match_active: bool = false

var _beacon_udp: PacketPeerUDP
var _beacon_timer: float = 0.0
var _broadcast_targets: PackedStringArray = PackedStringArray()

var _scan_udp: PacketPeerUDP
var _scanning: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _exit_tree() -> void:
	disconnect_from_server()
	stop_lan_discovery()


func _process(delta: float) -> void:
	if _scanning:
		_poll_lan_discovery()

	match _role:
		NetRole.HOST:
			_process_host(delta)
		NetRole.GUEST:
			_process_guest(delta)
		NetRole.NONE:
			pass


# ==================== ХОСТ (СЕРВЕР ВНУТРИ ИГРЫ) ====================

func host_lan_game(mode: String = MODE_CLASSIC, curses: bool = true, port: int = DEFAULT_PORT) -> void:
	disconnect_from_server()
	stop_lan_discovery()

	_host_mode = sanitize_mode(mode)
	_host_curses = curses
	_tcp_server = TCPServer.new()
	var err: Error = _tcp_server.listen(port, "*")
	if err != OK:
		_tcp_server = null
		error_occurred.emit("Не удалось открыть порт %d. Возможно, уже занят." % port)
		return

	_role = NetRole.HOST
	_peer = null
	_pending_tcp = null
	_peer_connected = false
	_match_active = false
	_host_rematch_ready = false
	_guest_rematch_ready = false

	_setup_beacon(port)
	var best_ip: String = get_primary_local_ip()
	host_started.emit(best_ip, port)


func set_host_mode(mode: String) -> void:
	_host_mode = sanitize_mode(mode)
	if _role == NetRole.HOST and _beacon_udp != null and not _peer_connected:
		_send_beacon_now(DEFAULT_PORT)


func set_host_curses(enabled: bool) -> void:
	_host_curses = enabled
	if _role == NetRole.HOST and _beacon_udp != null and not _peer_connected:
		_send_beacon_now(DEFAULT_PORT)


func is_host_role() -> bool:
	return _role == NetRole.HOST


static func sanitize_mode(mode: String) -> String:
	if mode == MODE_BLITZ or mode == MODE_RUNNER or mode == MODE_PVP_ARENA:
		return mode
	return MODE_CLASSIC


static func get_mode_title(mode: String) -> String:
	match mode:
		MODE_BLITZ:
			return Loc.tr_pair("Блиц", "Blitz")
		MODE_RUNNER:
			return Loc.tr_pair("Забег", "Runner")
		MODE_PVP_ARENA:
			return Loc.tr_pair("ПвП 12×12", "PvP 12×12")
	return Loc.tr_pair("Классика", "Classic")


func _setup_beacon(port: int) -> void:
	_stop_beacon()
	_beacon_udp = PacketPeerUDP.new()
	_beacon_udp.set_broadcast_enabled(true)
	_broadcast_targets = _collect_broadcast_targets()
	_beacon_timer = 0.0
	_send_beacon_now(port)


func _stop_beacon() -> void:
	if _beacon_udp != null:
		_beacon_udp.close()
		_beacon_udp = null
	_broadcast_targets = PackedStringArray()


func _send_beacon_now(port: int) -> void:
	if _beacon_udp == null:
		return
	var curses_flag: int = 1 if _host_curses else 0
	var payload: PackedByteArray = ("%s:%d:%s:%d" % [DISCOVERY_MAGIC, port, _host_mode, curses_flag]).to_utf8_buffer()
	for target: String in _broadcast_targets:
		_beacon_udp.set_dest_address(target, DISCOVERY_PORT)
		_beacon_udp.put_packet(payload)


func _process_host(delta: float) -> void:
	# Пока соперник не подключился — рассылаем маячок в Wi-Fi и ждём TCP-подключение
	if _peer == null and _tcp_server != null:
		_beacon_timer += delta
		if _beacon_timer >= BEACON_INTERVAL_SEC:
			_beacon_timer = 0.0
			_send_beacon_now(DEFAULT_PORT)

		if _tcp_server.is_connection_available():
			var tcp: StreamPeerTCP = _tcp_server.take_connection()
			if tcp != null:
				tcp.set_no_delay(true)
				var ws: WebSocketPeer = WebSocketPeer.new()
				var err: Error = ws.accept_stream(tcp)
				if err == OK:
					_pending_tcp = tcp
					_peer = ws
					_peer_connected = false
				else:
					tcp.disconnect_from_host()

	if _peer == null:
		return

	_peer.poll()
	var state: WebSocketPeer.State = _peer.get_ready_state()

	match state:
		WebSocketPeer.STATE_OPEN:
			if not _peer_connected:
				_peer_connected = true
				_stop_beacon()
				_start_match_as_host()
			while _peer.get_available_packet_count() > 0:
				var pkt: PackedByteArray = _peer.get_packet()
				_handle_host_message(pkt.get_string_from_utf8())
		WebSocketPeer.STATE_CLOSED:
			var was_conn: bool = _peer_connected
			_peer = null
			_pending_tcp = null
			_peer_connected = false
			_match_active = false
			if was_conn:
				opponent_left.emit()
				# Возобновляем маячок, если хост остался ждать
				if _tcp_server != null:
					_setup_beacon(DEFAULT_PORT)


func _start_match_as_host() -> void:
	_host_rematch_ready = false
	_guest_rematch_ready = false
	_match_active = true
	var match_seed: int = _rng.randi_range(1, 2147483640)
	var label: String = get_primary_local_ip()
	_send_raw({
		"type": "start",
		"seed": match_seed,
		"mode": _host_mode,
		"curses": _host_curses,
		"role": "guest",
		"label": label,
	})
	duel_started.emit(match_seed, true, label, _host_mode, _host_curses)


func _handle_host_message(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed as Dictionary
	var msg_type: String = String(msg.get("type", ""))

	match msg_type:
		"state":
			var data: Variant = msg.get("data", {})
			if data is Dictionary:
				opponent_state_received.emit(data as Dictionary)
		"duel_event":
			var ev_name: String = String(msg.get("event", ""))
			var ev_data: Variant = msg.get("data", {})
			if not ev_name.is_empty():
				duel_event_received.emit(ev_name, ev_data as Dictionary if ev_data is Dictionary else {})
		"dead":
			opponent_died.emit(int(msg.get("score", 0)), String(msg.get("reason", "")))
		"rematch":
			_guest_rematch_ready = true
			opponent_rematch_ready.emit()
			if _host_rematch_ready and _guest_rematch_ready:
				_start_match_as_host()


# ==================== ГОСТЬ (ПОДКЛЮЧЕНИЕ ПО IP) ====================

func join_lan_game(raw_address: String) -> void:
	disconnect_from_server()
	stop_lan_discovery()

	var url: String = normalize_lan_url(raw_address)
	if url.is_empty():
		error_occurred.emit("Введи IP-адрес хоста (например 192.168.43.1).")
		return

	_peer = WebSocketPeer.new()
	var err: Error = _peer.connect_to_url(url)
	if err != OK:
		_peer = null
		error_occurred.emit("Некорректный IP-адрес хоста.")
		return

	_role = NetRole.GUEST
	_peer_connected = false
	_connect_elapsed = 0.0
	_match_active = false


func _process_guest(delta: float) -> void:
	if _peer == null:
		return

	_peer.poll()
	var state: WebSocketPeer.State = _peer.get_ready_state()

	match state:
		WebSocketPeer.STATE_CONNECTING:
			_connect_elapsed += delta
			if _connect_elapsed >= CONNECT_TIMEOUT_SEC:
				disconnect_from_server()
				error_occurred.emit("Хост не ответил. Проверь Wi-Fi и IP-адрес.")
		WebSocketPeer.STATE_OPEN:
			if not _peer_connected:
				_peer_connected = true
			while _peer.get_available_packet_count() > 0:
				var pkt: PackedByteArray = _peer.get_packet()
				_handle_guest_message(pkt.get_string_from_utf8())
		WebSocketPeer.STATE_CLOSED:
			var was_conn: bool = _peer_connected
			_role = NetRole.NONE
			_peer_connected = false
			_peer = null
			_match_active = false
			if was_conn:
				opponent_left.emit()
			else:
				error_occurred.emit("Не удалось подключиться к хосту.")


func _handle_guest_message(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed as Dictionary
	var msg_type: String = String(msg.get("type", ""))

	match msg_type:
		"start":
			_match_active = true
			var seed_val: int = int(msg.get("seed", 1))
			var label: String = String(msg.get("label", "LAN"))
			var mode_val: String = sanitize_mode(String(msg.get("mode", MODE_CLASSIC)))
			var curses_val: bool = bool(msg.get("curses", true))
			duel_started.emit(seed_val, false, label, mode_val, curses_val)
		"state":
			var data: Variant = msg.get("data", {})
			if data is Dictionary:
				opponent_state_received.emit(data as Dictionary)
		"duel_event":
			var ev_name: String = String(msg.get("event", ""))
			var ev_data: Variant = msg.get("data", {})
			if not ev_name.is_empty():
				duel_event_received.emit(ev_name, ev_data as Dictionary if ev_data is Dictionary else {})
		"opponent_dead":
			opponent_died.emit(int(msg.get("score", 0)), String(msg.get("reason", "")))
		"opponent_rematch":
			opponent_rematch_ready.emit()


# ==================== АВТОПОИСК КОМНАТ В WI-FI (UDP) ====================

func start_lan_discovery() -> void:
	stop_lan_discovery()
	_scan_udp = PacketPeerUDP.new()
	var err: Error = _scan_udp.bind(DISCOVERY_PORT, "*")
	if err != OK:
		_scan_udp = null
		_scanning = false
		return
	_scanning = true


func stop_lan_discovery() -> void:
	_scanning = false
	if _scan_udp != null:
		_scan_udp.close()
		_scan_udp = null


func _poll_lan_discovery() -> void:
	if _scan_udp == null:
		return
	while _scan_udp.get_available_packet_count() > 0:
		var pkt: PackedByteArray = _scan_udp.get_packet()
		var sender_ip: String = _scan_udp.get_packet_ip()
		var msg: String = pkt.get_string_from_utf8().strip_edges()
		if msg.begins_with(DISCOVERY_MAGIC + ":"):
			var rest: String = msg.substr(DISCOVERY_MAGIC.length() + 1)
			var parts: PackedStringArray = rest.split(":")
			var port_str: String = parts[0] if parts.size() >= 1 else ""
			var mode_str: String = sanitize_mode(parts[1]) if parts.size() >= 2 else MODE_CLASSIC
			var curses_flag: bool = (parts[2] != "0") if parts.size() >= 3 else true
			var port: int = int(port_str) if port_str.is_valid_int() else DEFAULT_PORT
			if not sender_ip.is_empty():
				lan_host_found.emit(sender_ip, port, mode_str, curses_flag)


# ==================== ОТПРАВКА СОБЫТИЙ ДУЭЛИ ====================

func send_state(snapshot: Dictionary) -> void:
	if _peer == null or not _peer_connected:
		return
	_send_raw({"type": "state", "data": snapshot})


func send_duel_event(event_type: String, payload: Dictionary = {}) -> void:
	if _peer == null or not _peer_connected:
		return
	_send_raw({"type": "duel_event", "event": event_type, "data": payload})


func send_dead(score: int, reason: String) -> void:
	if _peer == null or not _peer_connected:
		return
	if _role == NetRole.HOST:
		_send_raw({"type": "opponent_dead", "score": score, "reason": reason})
	else:
		_send_raw({"type": "dead", "score": score, "reason": reason})


func send_rematch() -> void:
	if _peer == null or not _peer_connected:
		return
	if _role == NetRole.HOST:
		_host_rematch_ready = true
		_send_raw({"type": "opponent_rematch"})
		if _host_rematch_ready and _guest_rematch_ready:
			_start_match_as_host()
	else:
		_send_raw({"type": "rematch"})


func disconnect_from_server() -> void:
	_stop_beacon()
	_role = NetRole.NONE
	_peer_connected = false
	_match_active = false
	_host_rematch_ready = false
	_guest_rematch_ready = false
	if _peer != null:
		_peer.close()
		_peer = null
	if _pending_tcp != null:
		_pending_tcp.disconnect_from_host()
		_pending_tcp = null
	if _tcp_server != null:
		_tcp_server.stop()
		_tcp_server = null


func _send_raw(payload: Dictionary) -> void:
	if _peer == null or not _peer_connected:
		return
	_peer.send_text(JSON.stringify(payload))


# ==================== ПОМОЩНИКИ IP / URL ====================

static func normalize_lan_url(raw_input: String) -> String:
	var s: String = raw_input.strip_edges()
	if s.is_empty():
		return ""
	if s.begins_with("ws://") or s.begins_with("wss://"):
		return s
	if s.begins_with("http://"):
		return "ws://" + s.substr(7)
	if s.begins_with("https://"):
		return "wss://" + s.substr(8)
	if s.contains(":"):
		return "ws://" + s
	return "ws://%s:%d" % [s, DEFAULT_PORT]


static func get_local_ipv4_addresses() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for addr: String in IP.get_local_addresses():
		if addr.contains(":"):
			continue
		if addr.begins_with("127.") or addr.begins_with("169.254.") or addr == "0.0.0.0":
			continue
		if not result.has(addr):
			result.append(addr)
	return result


static func get_primary_local_ip() -> String:
	var addrs: PackedStringArray = get_local_ipv4_addresses()
	# Предпочитаем стандартные подсети Wi-Fi / мобильной точки доступа (192.168.*, 10.*, 172.*)
	for addr: String in addrs:
		if addr.begins_with("192.168."):
			return addr
	for addr: String in addrs:
		if addr.begins_with("10.") or addr.begins_with("172."):
			return addr
	if not addrs.is_empty():
		return addrs[0]
	return "127.0.0.1"


static func get_tailscale_ip() -> String:
	for addr: String in get_local_ipv4_addresses():
		var parts: PackedStringArray = addr.split(".")
		if parts.size() == 4 and int(parts[0]) == 100:
			var second: int = int(parts[1])
			if second >= 64 and second <= 127:
				return addr
	return ""


static func get_vpn_ip() -> String:
	var ts: String = get_tailscale_ip()
	if not ts.is_empty():
		return ts
	for addr: String in get_local_ipv4_addresses():
		if addr.begins_with("26."):
			return addr
	return ""


static func get_lobby_ip_display() -> String:
	var local_ip: String = get_primary_local_ip()
	var ts_ip: String = get_tailscale_ip()
	if not ts_ip.is_empty() and ts_ip != local_ip:
		return "LAN: %s\nTailscale: %s" % [local_ip, ts_ip]
	var vpn_ip: String = get_vpn_ip()
	if not vpn_ip.is_empty() and vpn_ip != local_ip:
		return "LAN: %s\nVPN: %s" % [local_ip, vpn_ip]
	return "IP: %s" % local_ip


static func _collect_broadcast_targets() -> PackedStringArray:
	var targets: PackedStringArray = PackedStringArray(["255.255.255.255"])
	for addr: String in get_local_ipv4_addresses():
		var parts: PackedStringArray = addr.split(".")
		if parts.size() == 4:
			var sub_bc: String = "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not targets.has(sub_bc):
				targets.append(sub_bc)
	return targets
