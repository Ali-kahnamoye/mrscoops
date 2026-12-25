extends Node
## v13 LAN co-op autoload (up to 4 players on 4 machines, host-authoritative).
## Host runs the real simulation (scoops AI, mission state, pickups) and broadcasts
## snapshots; clients run their own player + world, apply snapshots and send requests.

signal lobby_changed
signal game_started(chars: Dictionary)
signal net_error(text: String)
signal joined_ok
signal left_session
# in-game signals (listened by game.gd)
signal state_in(peer: int, pos: Vector3, yaw: float, flags: int)
signal interact_in(peer: int, id: String)
signal noise_in(peer: int, pos: Vector3, radius: float)
signal ability_in(peer: int, cid: int, pos: Vector3, fwd: Vector3)
signal snapshot_in(s: Dictionary)
signal event_in(ev: String, arg)
signal pause_in(v: bool)
signal restart_in

const PORT := 7777
const MAX_PLAYERS := 4

var mode := "off"            # off | host | client
var players := {}            # peer_id -> char index (-1 = not chosen yet)
var my_char := 0
var in_game := false
var last_error := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_conn_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func active() -> bool:
	return mode != "off"

func is_host() -> bool:
	return mode == "host"

func my_id() -> int:
	return multiplayer.get_unique_id()

# ------------------------------------------------------------------ session
func host(port: int = PORT) -> bool:
	leave()
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		last_error = "Could not open UDP port %d (error %d)" % [port, err]
		net_error.emit(last_error)
		return false
	multiplayer.multiplayer_peer = p
	mode = "host"
	players = {1: my_char}
	lobby_changed.emit()
	return true

func join(ip: String, port: int = PORT) -> bool:
	leave()
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(ip.strip_edges(), port)
	if err != OK:
		last_error = "Could not connect to %s:%d" % [ip, port]
		net_error.emit(last_error)
		return false
	multiplayer.multiplayer_peer = p
	mode = "client"
	players = {}
	lobby_changed.emit()
	return true

func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	mode = "off"
	players.clear()
	in_game = false
	left_session.emit()

func _on_peer_connected(id: int) -> void:
	if mode == "host":
		players[id] = -1
		_broadcast_lobby()

func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	if mode == "host":
		_broadcast_lobby()

func _on_connected() -> void:
	joined_ok.emit()
	rpc_id(1, "_c_hello", my_char)

func _on_conn_failed() -> void:
	last_error = "Connection failed"
	net_error.emit(last_error)
	leave()

func _on_server_disconnected() -> void:
	last_error = "Host closed the session"
	net_error.emit(last_error)
	leave()

# ------------------------------------------------------------------ lobby
func set_my_char(idx: int) -> void:
	my_char = idx
	if mode == "host":
		players[1] = idx
		_broadcast_lobby()
	elif mode == "client":
		rpc_id(1, "_c_hello", idx)

@rpc("any_peer", "call_remote", "reliable")
func _c_hello(idx: int) -> void:
	if mode != "host":
		return
	players[multiplayer.get_remote_sender_id()] = idx
	_broadcast_lobby()

func _broadcast_lobby() -> void:
	if mode == "host":
		rpc("_s_lobby", players)
	lobby_changed.emit()

@rpc("authority", "call_remote", "reliable")
func _s_lobby(p: Dictionary) -> void:
	players = p
	lobby_changed.emit()

func can_start() -> bool:
	if mode != "host":
		return false
	var n := 0
	for k in players:
		if int(players[k]) < 0:
			return false
		n += 1
	return n >= 1

func start_game() -> void:
	if mode != "host":
		return
	in_game = true
	rpc("_s_start", players)
	game_started.emit(players)

@rpc("authority", "call_remote", "reliable")
func _s_start(chars: Dictionary) -> void:
	players = chars
	in_game = true
	game_started.emit(chars)

# ------------------------------------------------------------------ in-game: client -> host
func send_state(pos: Vector3, yaw: float, flags: int) -> void:
	if mode == "client":
		rpc_id(1, "_c_state", pos, yaw, flags)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _c_state(pos: Vector3, yaw: float, flags: int) -> void:
	if mode == "host":
		state_in.emit(multiplayer.get_remote_sender_id(), pos, yaw, flags)

func request_interact(id: String) -> void:
	if mode == "client":
		rpc_id(1, "_c_interact", id)

@rpc("any_peer", "call_remote", "reliable")
func _c_interact(id: String) -> void:
	if mode == "host":
		interact_in.emit(multiplayer.get_remote_sender_id(), id)

func send_noise(pos: Vector3, radius: float) -> void:
	if mode == "client":
		rpc_id(1, "_c_noise", pos, radius)

@rpc("any_peer", "call_remote", "reliable")
func _c_noise(pos: Vector3, radius: float) -> void:
	if mode == "host":
		noise_in.emit(multiplayer.get_remote_sender_id(), pos, radius)

func request_ability(cid: int, pos: Vector3, fwd: Vector3) -> void:
	if mode == "client":
		rpc_id(1, "_c_ability", cid, pos, fwd)

@rpc("any_peer", "call_remote", "reliable")
func _c_ability(cid: int, pos: Vector3, fwd: Vector3) -> void:
	if mode == "host":
		ability_in.emit(multiplayer.get_remote_sender_id(), cid, pos, fwd)

# ------------------------------------------------------------------ in-game: host -> clients
func send_snapshot(s: Dictionary) -> void:
	if mode == "host":
		rpc("_s_snapshot", s)

@rpc("authority", "call_remote", "unreliable_ordered")
func _s_snapshot(s: Dictionary) -> void:
	if mode == "client":
		snapshot_in.emit(s)

func send_event(ev: String, arg = null) -> void:
	if mode == "host":
		rpc("_s_event", ev, arg)

@rpc("authority", "call_remote", "reliable")
func _s_event(ev: String, arg) -> void:
	if mode == "client":
		event_in.emit(ev, arg)

# ------------------------------------------------------------------ pause / restart
func set_paused(v: bool) -> void:
	if mode == "host":
		rpc("_s_pause", v)

@rpc("authority", "call_remote", "reliable")
func _s_pause(v: bool) -> void:
	if mode == "client":
		pause_in.emit(v)

func request_pause() -> void:
	if mode == "client":
		rpc_id(1, "_c_pause_req")

@rpc("any_peer", "call_remote", "reliable")
func _c_pause_req() -> void:
	if mode == "host":
		pause_in.emit(true)   # host's pause menu opens it and broadcasts

func request_restart() -> void:
	if mode == "client":
		rpc_id(1, "_c_restart_req")

@rpc("any_peer", "call_remote", "reliable")
func _c_restart_req() -> void:
	if mode == "host":
		restart_all()

func restart_all() -> void:
	if mode == "host":
		rpc("_s_restart")
		restart_in.emit()

@rpc("authority", "call_remote", "reliable")
func _s_restart() -> void:
	if mode == "client":
		restart_in.emit()
