extends ColorRect

const NetworkManager = preload("res://scripts/networking/network_manager.gd")
@onready var network: NetworkManager = $NetworkManager


func _ready() -> void:
	$Center/Card.add_theme_stylebox_override("panel", _box("412953", 26))
	for button in [%Host, %Join, %Start, %Leave, %Exit]:
		button.add_theme_stylebox_override("normal", _box("ffbad6", 10))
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
	network.roster_changed.connect(_refresh)
	network.status_changed.connect(%Status.set_text)
	%Username.grab_focus()


func _box(hex: String, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(hex)
	box.set_corner_radius_all(padding)
	box.set_content_margin_all(padding)
	return box


func _connect_lobby(hosting: bool) -> void:
	network.connect_lobby(hosting, %Username.text, %Address.text.strip_edges())


func _refresh() -> void:
	var count := network.players.size()
	%Menu.visible = network.peer == null
	%Lobby.visible = count > 0
	%Leave.visible = not %Menu.visible
	%Leave.text = "Cancel" if count == 0 else "Disconnect"
	%Start.visible = count == network.CAPACITY and multiplayer.is_server() and not network.started
	if count == 0:
		if %Menu.visible:
			%Username.grab_focus()
		return

	%Count.text = "LAN Lobby    %d / %d" % [count, network.CAPACITY]
	var rows := PackedStringArray()
	for id in network.players:
		var label := str(network.players[id])
		if id == network.SERVER:
			label += "   (Host)"
		if id == multiplayer.get_unique_id():
			label += "   (You)"
		rows.append(label)
	while rows.size() < network.CAPACITY:
		rows.append("—   Open slot")
	%Roster.text = "\n".join(rows)
	if network.started:
		%Status.text = "Start confirmed! Game setup arrives in Milestone 2."
	elif count == network.CAPACITY:
		%Status.text = "Everyone is here!" if multiplayer.is_server() else "Waiting for the host to start."
	else:
		var state := "Hosting" if multiplayer.is_server() else "Connected"
		%Status.text = state + "   /   Waiting for five players..."
