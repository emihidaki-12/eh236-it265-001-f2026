extends SceneTree
# Run with Godot --headless --script res://tests/blackout_test.gd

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
		menu.name = "NightTest" + str(i)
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

	var yokai: int = host.setup.roles.find_key("Yokai")
	var ghost = by_id[yokai].network
	var humans: Array = host.turn_order.duplicate()
	humans.erase(yokai)
	humans.erase(host.employee_id)
	var victim: int = humans[0]
	var second: int = humans[1]
	var rules = host.setup.blackout
	var staff := {1: "Staff Room", 2: "Staff Room"}
	check(rules.targets(staff, 1).is_empty(), "Staff Room protection")
	for night in range(1, 6):
		var living: Array = host.board.locations.keys()
		for id in living:
			check(host.active_id() == id, "Wrong surviving player")
			by_id[id].network.stay()
			await create_timer(0.1).timeout
			await answer_if_needed(id)
		for menu in menus:
			var net = menu.network
			check(net.board.blackout and net.active_id() == 0, "Phase mismatch")
			check(menu.board_view.get_node("Map/Store/Dark").is_visible_in_tree(), "Overlay")
			check(menu.board_view.size.y <= 648, "Overflow")
			check(menu.board_view.get_node("Panel/Stay").disabled, "End enabled")
			if net != ghost:
				check(not menu.board_view.get_node("Panel/Night/Haunt").visible, "Haunt exposed")
			if net != host:
				check(net.setup == null, "Host data leaked")
			net.stay()
			net.request_move("Snack Aisles")
			net.ask_question(second)
		ghost.submit_blackout(yokai)
		ghost.submit_blackout(host.employee_id)
		by_id[second].network.submit_blackout(yokai)
		if night > 1:
			by_id[victim].network.submit_blackout()
			ghost.submit_blackout(victim)
		if night == 2:
			ghost.submit_blackout(second)
		await create_timer(0.15).timeout
		check(rules.choices.is_empty(), "Illegal choice accepted")
		check(host.board.questions.target == 0 and host.board.locations[yokai] == "Entrance", "Turn lock")
		var panel = by_id[yokai].board_view.get_node("Panel/Night")
		check(panel.get_node("Haunt").visible == (night == 1 or night == 3 or night == 5), "Cooldown UI")
		if night == 1 or night == 3:
			var target: int = victim if night == 1 else second
			var picker = panel.get_node("Targets")
			picker.select(picker.get_item_index(target))
			panel.get_node("Haunt").pressed.emit()
		else:
			panel.get_node("Pass").pressed.emit()
		ghost.submit_blackout()
		await create_timer(0.15).timeout
		check(rules.choices.size() == 1 and ghost.board.submitted, "Private acknowledgment")
		for id in living:
			if id != yokai:
				check(not by_id[id].network.board.submitted, "Another choice exposed")
				by_id[id].network.submit_blackout()
		await create_timer(0.55).timeout
		for menu in menus:
			var state = menu.network.board
			check(not state.blackout and state.round_number(5) == night + 1, "Round mismatch")
			check(state.locations == host.board.locations and not state.locations.has(victim), "Victim sync")
			check(state.result == host.board.result, "Result mismatch")
			check(menu.board_view.get_node("Map/Logs/History").get_parsed_text().contains(state.result), "Result UI")
			if night in [2, 4, 5]:
				check(state.result.contains("Everyone survived"), "Survival message")
			else:
				check(not state.result.contains(host.players[yokai]), "Attacker named")
		check(not ghost.card.has("special"), "Special leaked")
		print("Checked blackout ", night, " survivors ", host.board.locations.size())
	check(not host.board.locations.has(second), "Second elimination missing")
	menus[2].network.leave()
	await create_timer(0.5).timeout
	check(host.board == null, "Cleanup")
	print("FAIL" if failed else "PASS blackout")
	quit(1 if failed else 0)


func answer_if_needed(id: int) -> void:
	if host.clock.phase == "selection":
		var target: int = host.board.questions.eligible(host.board, id).front()
		by_id[id].network.ask_question(target)
		await create_timer(0.08).timeout
		by_id[target].network.submit_answer("Yes" if host.events.current == host.events.BINARY else "Soft")
		await create_timer(0.08).timeout
