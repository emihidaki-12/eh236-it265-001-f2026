extends SceneTree
# Run with Godot --headless --script res://tests/board_test.gd

var menus := []
var by_id := {}
var host
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func run() -> void:
	for i in 5:
		var menu = preload("res://scenes/menus/main_menu.tscn").instantiate()
		menu.name = "BoardTest" + str(i)
		set_multiplayer(SceneMultiplayer.new(), NodePath("/root/" + str(menu.name)))
		root.add_child(menu)
		menus.append(menu)
		menu.get_node("%Username").text = "Guest" + str(i)
		menu.get_node("%Host" if i == 0 else "%Join").pressed.emit()
	host = menus[0].network
	host.clock.durations.merge({"task": 20,"discussion": 60, "voting": 60, "results": 60}, true)
	await create_timer(1.0).timeout
	if host.players.size() != 5:
		push_error("Could not form lobby")
		quit(1)
		return
	host.start_game()
	await create_timer(0.3).timeout
	for menu in menus:
		by_id[menu.multiplayer.get_unique_id()] = menu
		menu.get_node("%Game/Ready").pressed.emit()
	await create_timer(0.3).timeout
	if host.board == null:
		push_error("Board missing")
		quit(1)
		return

	for id in by_id:
		var start := "Checkout" if id == host.employee_id else "Entrance"
		check(host.board.locations[id] == start, "Spawn")
	verify_all(0)
	for serial in 10:
		var id: int = host.active_id()
		var menu = by_id[id]
		var net = menu.network
		var other = by_id[host.turn_order[(serial + 1) % 5]].network
		var before: Dictionary = host.board.locations.duplicate()
		other.request_move("Snack Aisles")
		other.stay()
		net.request_move("Restroom")
		await create_timer(0.12).timeout
		check(host.board.locations == before and host.board.turn == serial, "Illegal action")
		if serial < 5:
			# Drive a real map click for the employee and all four customers.
			var store = menu.board_view.get_node("Map/Store")
			var target := "Staff Room" if id == host.employee_id else "Checkout"
			check(target in store.valid, "Missing highlight")
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = store.ROOMS[target].get_center()
			store._gui_input(click)
			await create_timer(0.12).timeout
			check(host.board.locations[id] == target, "Click move failed")
			net.request_move("Checkout" if id == host.employee_id else "Entrance")
			await create_timer(0.12).timeout
			check(host.board.locations[id] == target, "Double move")
		elif id == host.employee_id:
			check(menu.board_view.get_node("Panel/Stay").disabled, "Must leave")
			net.stay()
			await create_timer(0.12).timeout
			check(host.board.turn == serial, "Employee stayed")
			net.request_move("Checkout")
			await create_timer(0.12).timeout
			check(host.board.locations[id] == "Checkout", "Employee exit")
		else:
			net.request_move("Staff Room")
			await create_timer(0.12).timeout
			check(host.board.locations[id] == "Checkout", "Unauthorized Staff Room entry")
		if host.board.turn == serial and host.clock.phase == "movement":
			menu.board_view.get_node("Panel/Stay").pressed.emit()
			await create_timer(0.1).timeout
		await answer_if_needed(id)
		if host.board.blackout:
			for session in menus:
				session.network.submit_blackout()
			await create_timer(0.55).timeout
		verify_all(serial + 1)
	print("Checked 10 turns, rounds 1-3, Staff Room, movement and private state")
	menus[3].board_view.get_node("Panel/Leave").pressed.emit()
	await create_timer(0.5).timeout
	for menu in menus:
		check(menu.network.board == null and not menu.board_view.visible, "Board cleanup")
		check(menu.board_view.get_node("Panel/Private").text.is_empty(), "Private UI cleanup")
	print("FAIL" if failed else "PASS board and recovery")
	quit(1 if failed else 0)


func verify_all(serial: int) -> void:
	for id in by_id:
		var menu = by_id[id]
		var net = menu.network
		var view = menu.board_view
		check(view.is_visible_in_tree(), "Board hidden")
		check(view.size.x <= 1152 and view.size.y <= 648, "Board overflow")
		check(net.board.turn == serial and net.active_id() == host.turn_order[serial % 5], "Turn mismatch")
		check(net.board.round_number(5) == 1 + floori(serial / 5.0), "Round mismatch")
		check(view.get_node("Map/Store").positions == host.board.locations, "Locations differ")
		check(net.board.moved == host.board.moved, "Movement mismatch")
		check(net.card == host.setup.card_for(id), "Private card mismatch")
		if id != 1:
			check(net.setup == null, "Unexpected private state")
		if host.setup.roles[id] == "Yokai":
			check(not net.card.has("special"), "Yokai payload")
			check(not view.get_node("Panel/Private").text.contains(host.setup.special), "Food leak")
		if id != net.active_id():
			check(view.get_node("Map/Store").valid.is_empty(), "Inactive highlights")
			check(view.get_node("Panel/Stay").disabled, "Inactive End Turn")


func answer_if_needed(id: int) -> void:
	if host.clock.phase == "selection":
		var target: int = host.board.questions.eligible(host.board, id).front()
		by_id[id].network.ask_question(target)
		await create_timer(0.08).timeout
		by_id[target].network.submit_answer("Yes" if host.events.current == host.events.BINARY else "Soft")
		await create_timer(0.08).timeout
