extends Node

signal status_changed(message: String)
signal roster_changed

const PORT := 7000
const CAPACITY := 5
const SERVER := 1

var players: Dictionary = {}
var started := false
var username := ""
var peer: ENetMultiplayerPeer
var timeout := Timer.new()


func _ready() -> void:
	add_child(timeout)
	timeout.one_shot = true
	timeout.timeout.connect(_connection_failed)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_lost_host)
	multiplayer.peer_disconnected.connect(_player_left)


func connect_lobby(hosting: bool, nickname: String, address: String) -> void:
	if peer != null:
		return
	username = nickname.strip_edges()
	if username.is_empty():
		status_changed.emit("Enter a username first.")
		return
	if not hosting and not address.is_valid_ip_address():
		status_changed.emit("Enter a valid host IP address.")
		return

	peer = ENetMultiplayerPeer.new()
	if hosting:
		var error := peer.create_server(PORT, CAPACITY - 1)
		if error != OK:
			leave("Cannot host. Check whether UDP port 7000 is in use.")
			return
		multiplayer.multiplayer_peer = peer
		players[SERVER] = username
		roster_changed.emit()
	else:
		if peer.create_client(address, PORT) != OK:
			leave("Could not connect. Check the host address.")
			return
		multiplayer.multiplayer_peer = peer
		timeout.start(8.0)
		roster_changed.emit()
		status_changed.emit("Connecting to %s..." % address)


func _connected() -> void:
	_register.rpc_id(SERVER, username)


@rpc("any_peer", "call_remote", "reliable")
func _register(nickname: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if players.has(id) or players.size() >= CAPACITY:
		return
	var clean := nickname.strip_edges().replace("\n", " ").replace("\r", " ").left(20)
	if clean.is_empty():
		peer.disconnect_peer(id)
		return
	players[id] = clean
	_publish()


func _player_left(id: int) -> void:
	if peer != null and multiplayer.is_server() and players.erase(id):
		started = false
		_publish()


func start_game() -> void:
	if peer != null and multiplayer.is_server() and players.size() == CAPACITY and not started:
		started = true
		_publish()


func _publish() -> void:
	_sync_lobby.rpc(players, started)
	roster_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _sync_lobby(roster: Dictionary, confirmed: bool) -> void:
	if not roster.has(multiplayer.get_unique_id()):
		return
	timeout.stop()
	players = roster
	started = confirmed
	roster_changed.emit()


func _connection_failed() -> void:
	leave("Could not join. Check the IP and that the host is online with a free slot.")


func _lost_host() -> void:
	leave("Disconnected from the host.")


func leave(message := "Disconnected.") -> void:
	timeout.stop()
	if peer != null:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		peer.close()
		peer = null
	players.clear()
	started = false
	roster_changed.emit()
	status_changed.emit(message)
