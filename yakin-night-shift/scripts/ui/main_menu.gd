extends ColorRect

const NetworkManager = preload("res://scripts/networking/network_manager.gd")
@onready var network: NetworkManager = $NetworkManager


var board_view = preload("res://scenes/game/board.tscn").instantiate()


var meeting_view = preload("res://scripts/ui/meeting_screen.gd").new()


var notices = preload("res://scripts/ui/shift_notices.gd").new()
var puzzle_view = preload("res://scripts/ui/puzzle_panel.gd").new()


const Pixels = preload("res://assets/pixels.gd")
var shop = preload("res://assets/storefront.gd").new()
var audio = preload("res://assets/sound.gd").new()
var preview := Pixels.new("", 66)
var portrait := Pixels.new("", 66)


func _ready() -> void:
	if not OS.has_feature("web") and "--ws-server" in OS.get_cmdline_user_args():
		hide()
		var error := network.listen_websocket()
		if error != OK:
			push_error("Cannot listen on TCP 7001: " + error_string(error))
			get_tree().quit(1)
		else:
			print("Listening on ws://127.0.0.1:7001")
		return

	color = Pixels.INK
	add_child(shop)
	move_child(shop, 0)
	$Center.offset_left = 720
	%Lobby.add_child(preview)
	%Lobby.move_child(preview, 1)
	%Game.add_child(portrait)
	%Game.move_child(portrait, 1)
	$Center/Card/Content/Studio.text = "K O N B I N I   S T U D I O"
	$Center/Card/Content/Studio.modulate = Pixels.MINT
	%Count.modulate = Pixels.GOLD
	%Roster.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	%Roster.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(audio)
	audio.bind(network)
	%Menu.get_node("AddressLabel").text = "Host IP or WebSocket URL (joining only)"
	if OS.has_feature("web"):
		%Host.hide()
		%Exit.hide()
		%Join.text = "Connect"
		%Menu.get_node("AddressLabel").text = "WebSocket server URL"
		%Address.text = JavaScriptBridge.eval("new URLSearchParams(location.search).get('server') || 'ws://127.0.0.1:7001'")
		%Status.text = "3–5 players   /   Use wss:// on HTTPS pages."
	add_child(notices)
	network.events.notice.connect(notices.post)
	$Center.add_child(meeting_view)
	meeting_view.hide()
	meeting_view.bind(network)
	$Center.add_child(board_view)
	board_view.hide()
	board_view.bind(network)
	$Center.add_child(puzzle_view)
	puzzle_view.bind(network.puzzles)
	$Center/Card.add_theme_stylebox_override("panel", _box("493458", 24))
	for button in [board_view.get_node("Panel/Binary/Yes"), board_view.get_node("Panel/Binary/No"), board_view.get_node("Panel/Job/Travel"), puzzle_view.skip, meeting_view.send, meeting_view.submit, meeting_view.lobby, meeting_view.leave, %Host, %Join, %Start, %Leave, %Exit, %Game.get_node("Ready"), board_view.get_node("Panel/Night/Pass"), board_view.get_node("Panel/Night/Haunt"), board_view.get_node("Panel/Ask"), board_view.get_node("Panel/Submit"), board_view.get_node("Panel/Stay"), board_view.get_node("Panel/Leave")]:
		button.add_theme_stylebox_override("normal", _box("ffb9d7", 9))
		button.add_theme_stylebox_override("hover", _box("ffe0ee", 10))
		button.add_theme_stylebox_override("pressed", _box("d99cce", 10))
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, Color("321e48"))
	for field in [%Username, %Address]:
		field.add_theme_stylebox_override("normal", _box("261835", 10))

	%Host.pressed.connect(_connect_lobby.bind(true))
	%Join.pressed.connect(_connect_lobby.bind(false))
	%Exit.pressed.connect(get_tree().quit)
	%Start.pressed.connect(network.start_game)
	%Leave.pressed.connect(network.leave)
	%Game.get_node("Ready").pressed.connect(_on_ready_pressed)
	network.game_changed.connect(_refresh_game)
	network.roster_changed.connect(_refresh)
	network.status_changed.connect(%Status.set_text)
	%Username.grab_focus()


func _box(hex: String, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(hex)
	box.set_corner_radius_all(8)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	box.shadow_color = Color("130b2244")
	if padding == 24:
		box.set_border_width_all(3)
		box.border_color = Pixels.PINK
	box.set_content_margin_all(padding)
	return box


func _connect_lobby(hosting: bool) -> void:
	network.connect_lobby(hosting, %Username.text, %Address.text.strip_edges())


func _refresh() -> void:
	if network.peer != null and multiplayer.is_server() and not network.players.has(network.SERVER):
		return
	notices.clear()
	meeting_view.clear_screen()
	board_view.clear_board()
	$Center/Card.show()
	shop.show()
	$Center.offset_left = 720
	%Game.clear_game()
	var count := network.players.size()
	%Menu.visible = network.peer == null
	%Lobby.visible = count > 0
	%Leave.visible = not %Menu.visible
	%Leave.text = "Cancel" if count == 0 else "Disconnect"
	%Start.visible = count > 0 and network.is_leader()
	%Start.disabled = not network.can_start()
	if count == 0:
		if %Menu.visible:
			%Username.grab_focus()
		return

	preview.cast = [1, 2, 3, 4, 0].slice(0, count)
	preview.queue_redraw()
	%Count.text = "Lobby    %d / %d" % [count, network.CAPACITY]
	var rows := PackedStringArray()
	for id in network.players:
		var label := str(network.players[id])
		if id == network.leader_id:
			label += "   (Leader)"
		if id == multiplayer.get_unique_id():
			label += "   (You)"
		rows.append(label)
	while rows.size() < network.CAPACITY:
		rows.append("—   Open slot")
	%Roster.text = "\n".join(rows)
	if count < network.MIN_PLAYERS:
		%Status.text = "Waiting for players. Start with 3–5, including the leader."
	elif network.is_leader():
		%Status.text = "Start now or wait for more players. Starting locks the lobby." if count < network.CAPACITY else "Lobby full. Start Game locks the roster."
	else:
		%Status.text = "Waiting for the leader to start. Joining closes at game start."


func _on_ready_pressed() -> void:
	%Game.get_node("Ready").disabled = true
	network.mark_ready()


func _refresh_game() -> void:
	if network.card.is_empty():
		return  # A dedicated authority has no player view.
	# Swap the lobby for the game scene while keeping the same multiplayer connection.
	if network.board != null:
		shop.hide()
		$Center.offset_left = 0
	if network.meeting.phase == "over":
		notices.clear()
	if network.meeting.phase != "":
		board_view.hide()
		meeting_view.refresh()
		return
	meeting_view.hide()
	if not %Game.visible:
		%Lobby.hide()
		portrait.cast = [Pixels.style_for(multiplayer.get_unique_id(), network.employee_id, network.turn_order)]
		portrait.queue_redraw()
		%Game.reveal(network.card, network.players[network.employee_id])
	if network.board != null:
		$Center/Card.hide()
		board_view.show()
		board_view.refresh(network)
	else:
		%Status.text = "Lobby locked   /   Ready %d of %d" % [network.ready_count, network.match_size]
