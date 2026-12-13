extends Node

signal status_changed(message: String)
signal roster_changed

const PORT := 7000
const MIN_PLAYERS := 3
const CAPACITY := 5
const SERVER := 1

var players: Dictionary = {}
signal game_changed

const GameSetup = preload("res://scripts/managers/game_setup.gd")
const BoardState = preload("res://scripts/managers/board_state.gd")
var board: BoardState
var setup: GameSetup  # Host only
var shift_id := 0
var my_tasks := {}
var readiness := 0
var required_tasks := 0

# The turn order is the locked starting roster, including any later ghosts.
var match_size: int:
	get:
		return turn_order.size()

var card := {}
var turn_order: Array = []
var employee_id := 0
var ready_count := 0
var username := ""
var peer: MultiplayerPeer
# Dictionary insertion order follows successful registration. The server
# participates only when the native LAN host registered its own seat.
var leader_id: int:
	get:
		return 0 if players.is_empty() else players.keys()[0]


func is_leader() -> bool:
	return peer != null and not players.is_empty() and multiplayer.get_unique_id() == leader_id

var timeout := Timer.new()


var puzzles = preload("res://scripts/networking/puzzle_sessions.gd").new()
var events = preload("res://scripts/managers/shift_events.gd").new()
var clock = preload("res://scripts/managers/phase_clock.gd").new()
var meeting = preload("res://scripts/networking/meeting.gd").new()


func _ready() -> void:
	puzzles.name = "Puzzles"
	add_child(puzzles)
	events.name = "ShiftEvents"
	add_child(events)
	clock.name = "PhaseClock"
	add_child(clock)
	clock.expired.connect(_expire_phase)
	meeting.name = "Meeting"
	add_child(meeting)
	add_child(timeout)
	timeout.one_shot = true
	timeout.timeout.connect(_connection_failed)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_lost_host)
	multiplayer.peer_disconnected.connect(_player_left)


func listen_websocket(port := 7001) -> Error:
	if OS.has_feature("web") or peer != null:
		return ERR_UNAVAILABLE
	var socket := WebSocketMultiplayerPeer.new()
	var error := socket.create_server(port, "127.0.0.1")
	if error == OK:
		_attach_server(socket)
	return error


func _attach_server(listener: MultiplayerPeer) -> void:
	peer = listener
	# All game RPCs pass through authority, including private replies.
	if multiplayer is SceneMultiplayer:
		multiplayer.multiplayer_peer = null
		multiplayer.server_relay = false
	multiplayer.multiplayer_peer = peer


func connect_lobby(hosting: bool, nickname: String, address: String) -> void:
	if peer != null:
		return
	username = nickname.strip_edges()
	if username.is_empty():
		status_changed.emit("Enter a username first.")
		return
	var websocket := address.begins_with("ws://") or address.begins_with("wss://")
	if OS.has_feature("web"):
		if hosting or not websocket:
			status_changed.emit("Enter a ws:// or wss:// server URL.")
			return
		if JavaScriptBridge.eval("window.location.protocol") == "https:" and not address.begins_with("wss://"):
			status_changed.emit("This page requires a secure wss:// server.")
			return
	if hosting:
		var listener := ENetMultiplayerPeer.new()
		if listener.create_server(PORT, CAPACITY - 1) != OK:
			status_changed.emit("Cannot host. Check whether UDP port 7000 is in use.")
			return
		_attach_server(listener)
		players[SERVER] = username
		roster_changed.emit()
	else:
		var error: Error
		if websocket:
			var socket := WebSocketMultiplayerPeer.new()
			error = socket.create_client(address)
			peer = socket
		elif address.is_valid_ip_address():
			var lan := ENetMultiplayerPeer.new()
			error = lan.create_client(address, PORT)
			peer = lan
		else:
			status_changed.emit("Enter a host IP or ws:// or wss:// URL.")
			return
		if error != OK:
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
	if players.has(id):
		return
	# Also reject a registration already in flight when the host locked the lobby.
	if setup != null or players.size() >= CAPACITY:
		peer.disconnect_peer(id)
		return
	var clean := nickname.strip_edges().replace("\n", " ").replace("\r", " ").left(20)
	if clean.is_empty():
		peer.disconnect_peer(id)
		return
	players[id] = clean
	_publish()


func _player_left(id: int) -> void:
	if peer != null and multiplayer.is_server() and players.erase(id):
		_return_to_lobby()
		# Finish processing all disconnects before sending the surviving roster.
		_sync_after_leave.call_deferred(peer, shift_id, players.size())


func _sync_after_leave(session: MultiplayerPeer, shift: int, count: int) -> void:
	if peer == session and shift == shift_id and setup == null and players.size() == count:
		_sync_lobby.rpc(players)


func _return_to_lobby() -> void:
	if peer != null and multiplayer.is_server():
		peer.refuse_new_connections = false
	var interrupted: bool = not card.is_empty() and meeting.phase != "over"
	_clear_game()
	roster_changed.emit()
	if interrupted:
		status_changed.emit("A player left. Start a fresh shift with 3–5 players.")


func _clear_game() -> void:
	puzzles.reset()
	events.reset()
	clock.reset()
	meeting.reset()
	board = null
	setup = null
	my_tasks = {}
	readiness = 0
	required_tasks = 0
	card = {}
	turn_order = []
	employee_id = 0
	ready_count = 0


func _publish() -> void:
	_sync_lobby.rpc(players)
	roster_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _sync_lobby(roster: Dictionary) -> void:
	if not roster.has(multiplayer.get_unique_id()):
		return
	timeout.stop()
	players = roster
	_return_to_lobby()


func can_start() -> bool:
	return is_leader() and turn_order.is_empty() \
		and players.size() >= MIN_PLAYERS and players.size() <= CAPACITY


func start_game() -> void:
	if not can_start():
		return
	if multiplayer.is_server():
		_begin_shift(SERVER)
	else:
		_request_start.rpc_id(SERVER)


@rpc("any_peer", "call_remote", "reliable")
func _request_start() -> void:
	if multiplayer.is_server():
		_begin_shift(multiplayer.get_remote_sender_id())


func _begin_shift(sender: int) -> void:
	if sender != leader_id or setup != null or players.size() < MIN_PLAYERS or players.size() > CAPACITY:
		return
	peer.refuse_new_connections = true
	shift_id += 1
	setup = GameSetup.new(players.keys())
	for player in players:
		_send_list(player)
	# Only the employee ID and turn order are shared. Deliver each card directly.
	for id in players:
		if id != SERVER:
			_receive_card.rpc_id(id, shift_id, setup.employee, setup.order, setup.tasks.required, setup.card_for(id))
	_receive_card(shift_id, setup.employee, setup.order, setup.tasks.required, setup.card_for(SERVER) if players.has(SERVER) else {})


@rpc("authority", "call_remote", "reliable")
func _receive_card(shift: int, employee: int, order: Array, target: int, private_card: Dictionary) -> void:
	shift_id = shift
	employee_id = employee
	turn_order = order
	required_tasks = target
	card = private_card
	game_changed.emit()


func mark_ready() -> void:
	if card.is_empty():
		return
	if multiplayer.is_server():
		_record_ready(SERVER, shift_id)
	else:
		_request_ready.rpc_id(SERVER, shift_id)


@rpc("any_peer", "call_remote", "reliable")
func _request_ready(shift: int) -> void:
	if multiplayer.is_server():
		_record_ready(multiplayer.get_remote_sender_id(), shift)


func _record_ready(id: int, shift: int) -> void:
	# Ignore repeated clicks and delayed requests from an interrupted shift.
	if setup == null or shift != shift_id or not players.has(id) or setup.ready_players.has(id):
		return
	setup.ready_players[id] = true
	if setup.ready_players.size() == match_size:
		events.begin_round(1)
		clock.start("movement", events.factor("movement"))
	_sync_ready.rpc(setup.ready_players.size())


@rpc("authority", "call_local", "reliable")
func _sync_ready(count: int) -> void:
	ready_count = count
	if count == match_size:
		# All peers already know the same order and public employee ID.
		board = BoardState.new()
		board.spawn(turn_order, employee_id)
	game_changed.emit()


func _connection_failed() -> void:
	leave("Could not join. Check the server address. The lobby may be full or in a match.")


func _lost_host() -> void:
	leave("Disconnected from server." if not players.is_empty() else "Join refused. Check capacity and match status.")


func leave(message := "Disconnected.") -> void:
	timeout.stop()
	if peer != null:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		peer.close()
		peer = null
	players.clear()
	_clear_game()
	roster_changed.emit()
	status_changed.emit(message)


# The turn serial also rejects old clicks after the same player's next turn starts.
func request_move(room: String) -> void:
	_send_action(false, room)


func stay() -> void:
	_send_action(true, "")


func _send_action(staying: bool, room: String) -> void:
	if board == null:
		return
	if multiplayer.is_server():
		_apply_action(SERVER, shift_id, board.turn, staying, room)
	else:
		_request_action.rpc_id(SERVER, shift_id, board.turn, staying, room)


@rpc("any_peer", "call_remote", "reliable")
func _request_action(shift: int, serial: int, staying: bool, room: String) -> void:
	if multiplayer.is_server():
		_apply_action(multiplayer.get_remote_sender_id(), shift, serial, staying, room)


func active_id() -> int:
	return 0 if board.blackout else turn_order[board.turn % match_size]


func _apply_action(id: int, shift: int, serial: int, staying: bool, room: String) -> void:
	if setup == null or board == null or shift != shift_id:
		return
	if serial != board.turn or id != active_id() or ready_count != match_size:
		return
	if not clock.accepts("movement"):
		return
	if staying:
		if board.must_leave(id):
			return
		room = board.locations[id]
	elif room not in board.destinations(id, employee_id):
		return
	_confirm_move(id, room)


func _confirm_move(id: int, room: String) -> void:
	board.locations[id] = room
	board.moved = true
	if setup.tasks.pending(id, room):
		clock.start("task", events.factor("task"))
		_publish_board()
		puzzles.start_living(id, room)
	else:
		_after_task(id)


func _after_task(id: int) -> void:
	if board.questions.eligible(board, id).is_empty():
		_finish_turn()
	else:
		clock.start("selection")
		_publish_board()


func _publish_board() -> void:
	_sync_board.rpc(board.locations, board.turn, board.moved)
	game_changed.emit()


func _finish_turn() -> void:
	var next := _next_living(board.turn + 1)
	if next >= board.round_number(match_size) * match_size:
		_publish_board()
		_progress.rpc(setup.tasks.completed)
		clock.start("blackout")
		_lights_out.rpc()
		return
	board.turn = next
	board.moved = false
	clock.start("movement", events.factor("movement"))
	_publish_board()


func _expire_phase(stage: String) -> void:
	if board == null:
		return
	var id := active_id()
	match stage:
		"movement":
			events.penalty(id, "Movement timeout")
			var room: String = board.locations[id]
			if board.must_leave(id):
				room = board.destinations(id, employee_id).front()
			_confirm_move(id, room)
		"task":
			puzzles.expire(id)
			_after_task(id)
		"selection":
			_draw_question(board.questions.eligible(board, id).pick_random())
		"response":
			events.penalty(board.questions.target, "Response timeout")
			_record_answer.rpc("No Response")
			_finish_turn()
		"blackout":
			for player in board.locations:
				if not setup.blackout.choices.has(player):
					setup.blackout.choices[player] = 0
			meeting.start_discussion()
		_:
			meeting.expire(stage)


@rpc("authority", "call_remote", "reliable")
func _sync_board(positions: Dictionary, serial: int, moved: bool) -> void:
	if board == null:
		return
	board.locations = positions
	board.turn = serial
	board.moved = moved
	game_changed.emit()


func ask_question(target: int) -> void:
	if board == null:
		return
	if multiplayer.is_server():
		_try_ask(SERVER, shift_id, board.turn, target)
	else:
		_ask.rpc_id(SERVER, shift_id, board.turn, target)


@rpc("any_peer", "call_remote", "reliable")
func _ask(shift: int, serial: int, target: int) -> void:
	if multiplayer.is_server():
		_try_ask(multiplayer.get_remote_sender_id(), shift, serial, target)


func _try_ask(sender: int, shift: int, serial: int, target: int) -> void:
	if board == null or shift != shift_id or serial != board.turn or sender != active_id():
		return
	var questions = board.questions
	if not clock.accepts("selection") or target not in questions.eligible(board, sender):
		return
	_draw_question(target)


func _draw_question(target: int) -> void:
	clock.start("response", events.factor("response"))
	var cards: Array = events.YES_NO if events.current == events.BINARY else board.questions.CARDS
	_show_question.rpc(target, cards.pick_random())


@rpc("authority", "call_local", "reliable")
func _show_question(target: int, prompt: String) -> void:
	board.questions.begin(board.turn, target, prompt)
	game_changed.emit()


func submit_answer(text: String) -> void:
	if board == null:
		return
	if multiplayer.is_server():
		_try_answer(SERVER, shift_id, board.turn, text)
	else:
		_answer.rpc_id(SERVER, shift_id, board.turn, text)


@rpc("any_peer", "call_remote", "reliable")
func _answer(shift: int, serial: int, text: String) -> void:
	if multiplayer.is_server():
		_try_answer(multiplayer.get_remote_sender_id(), shift, serial, text)


func _try_answer(sender: int, shift: int, serial: int, text: String) -> void:
	if board == null or shift != shift_id or serial != board.turn:
		return
	if not clock.accepts("response") or sender != board.questions.target or not board.questions.valid_answer(text):
		return
	if events.current == events.BINARY and text not in ["Yes", "No"]:
		return
	# Player text is public. Keep each entry on its own lines.
	_record_answer.rpc(text.strip_edges().replace("\n", " ").replace("\r", " "))
	_finish_turn()


@rpc("authority", "call_local", "reliable")
func _record_answer(text: String) -> void:
	# Reliable ordered delivery lets each peer append just the new answer.
	var questions = board.questions
	questions.complete(board.round_number(match_size), players[active_id()], players[questions.target], text)
	game_changed.emit()


# Keep original seat numbers so token colors and round numbering stay stable.
func _next_living(serial: int) -> int:
	while not board.locations.has(turn_order[serial % match_size]):
		serial += 1
	return serial


@rpc("authority", "call_local", "reliable")
func _lights_out() -> void:
	events.current = ""
	events.clue = ""
	board.blackout = true
	board.submitted = false
	game_changed.emit()


func submit_blackout(target := 0) -> void:
	if meeting.phase != "" or board == null or not board.blackout:
		return
	if multiplayer.is_server():
		_accept_choice(SERVER, shift_id, board.turn, target)
	else:
		_send_choice.rpc_id(SERVER, shift_id, board.turn, target)


@rpc("any_peer", "call_remote", "reliable")
func _send_choice(shift: int, serial: int, target: int) -> void:
	if multiplayer.is_server():
		_accept_choice(multiplayer.get_remote_sender_id(), shift, serial, target)


func _accept_choice(id: int, shift: int, serial: int, target: int) -> void:
	if meeting.phase != "" or board == null or not board.blackout or shift != shift_id or serial != board.turn:
		return
	var night := board.round_number(match_size)
	var actions = setup.blackout
	if not clock.accepts("blackout") or not actions.accept(id, target, setup.roles, board.locations, night):
		return
	# Acknowledge only to the sender. No public counter or submission list.
	if id == SERVER:
		_choice_saved(target != 0)
	else:
		_choice_saved.rpc_id(id, target != 0)
	if actions.choices.size() != board.locations.size():
		return
	meeting.start_discussion()


@rpc("authority", "call_remote", "reliable")
func _choice_saved(_haunted: bool) -> void:
	board.submitted = true
	game_changed.emit()


func resume_round(next_round: int) -> void:
	if multiplayer.is_server() and meeting.phase == "results":
		events.begin_round(board.round_number(match_size) + 1)
		clock.start("movement", events.factor("movement"))
		_lights_on.rpc(_next_living(next_round))


@rpc("authority", "call_local", "reliable")
func _lights_on(serial: int) -> void:
	meeting.phase = ""
	board.blackout = false
	board.moved = false
	board.turn = serial
	game_changed.emit()


func _send_list(id: int) -> void:
	if id == SERVER:
		my_tasks = setup.tasks.personal(id)
	else:
		_private_list.rpc_id(id, setup.tasks.personal(id))


@rpc("authority", "call_remote", "reliable")
func _private_list(tasks: Dictionary) -> void:
	my_tasks = tasks


@rpc("authority", "call_local", "reliable")
func _progress(count: int) -> void:
	readiness = count
