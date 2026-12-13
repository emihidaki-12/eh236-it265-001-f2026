extends SceneTree
# Run with Godot --headless --script res://tests/question_test.gd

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
		menu.name = "QuestionTest" + str(i)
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

	var customers: Array = host.turn_order.duplicate()
	customers.erase(host.employee_id)
	for serial in 5:
		var active: int = host.active_id()
		var asker = by_id[active].network
		var panel = by_id[active].board_view.get_node("Panel")
		var target: int = customers[(customers.find(active) + 1) % 4]
		var respondent = by_id[target].network
		var reply = by_id[target].board_view.get_node("Panel")
		asker.ask_question(active)
		respondent.ask_question(customers[(customers.find(target) + 1) % 4])
		if active == host.employee_id:
			check(panel.get_node("Ask").disabled, "Solo ask available")
			asker.ask_question(target)
		await create_timer(0.12).timeout
		check(host.board.questions.target == 0, "Invalid question accepted")
		if active == host.employee_id:
			asker.request_move("Entrance")
		else:
			asker.stay()
		await create_timer(0.12).timeout

		asker.ask_question(active)
		respondent.ask_question(customers[(customers.find(target) + 1) % 4])
		asker.stay()
		await create_timer(0.09).timeout
		check(host.clock.phase == "selection", "Selection bypassed")
		var picker = panel.get_node("Target")
		check(picker.get_item_index(target) >= 0, "Missing eligible player")
		picker.select(picker.get_item_index(target))
		panel.get_node("Ask").pressed.emit()
		await create_timer(0.15).timeout
		var q = host.board.questions
		check(q.target == target and q.prompt in q.CARDS, "Question failed")
		var prompt: String = q.prompt
		for id in by_id:
			var view = by_id[id].board_view
			check(view.size.y <= 648 and view.size.x <= 1152, "Panel overflow")
			check(view.get_node("Panel/Card").text == prompt, "Prompt mismatch")
			check(view.get_node("Panel/Answer").visible == (id == target), "Input permissions")
			check(view.get_node("Panel/Stay").disabled, "End enabled")
		asker.ask_question(target)
		asker.request_move("Snack Aisles")
		asker.stay()
		asker.submit_answer("Unauthorized")
		respondent.submit_answer("")
		respondent.submit_answer("   ")
		respondent.submit_answer("x".repeat(151))
		await create_timer(0.15).timeout
		check(q.target == target and q.prompt == prompt and q.history.size() == serial, "Pending validation")
		check(host.board.turn == serial and host.board.locations[active] == "Entrance", "Pending lock")
		var answer := "x".repeat(150) if serial == 0 else "A bluff [b] %d" % serial
		reply.get_node("Answer").text = answer
		reply.get_node("Answer").text_changed.emit(answer)
		reply.get_node("Submit").pressed.emit()
		respondent.submit_answer("Duplicate")
		await create_timer(0.15).timeout
		asker.ask_question(target)
		asker.request_move("Snack Aisles")
		await create_timer(0.12).timeout
		check(q.target == 0 and q.history.size() == serial + 1, "Duplicate action")
		check(host.board.locations[active] == "Entrance", "Moved after answer")
		for id in by_id:
			var net = by_id[id].network
			var history = net.board.questions.history
			check(history == q.history, "History mismatch")
			check(history.back() == {"round": 1, "asker": host.players[active],
				"respondent": host.players[target], "question": prompt, "answer": answer}, "Public fields")
			check(by_id[id].board_view.get_node("Map/Logs/History").get_parsed_text().contains(answer), "History UI")
			check(net.card == host.setup.card_for(id), "Private card changed")
			if id != 1:
				check(net.setup == null, "Private setup leaked")
			if host.setup.roles[id] == "Yokai":
				check(not net.card.has("special"), "Food leaked")
		asker.stay()
		await create_timer(0.15).timeout
		if host.board.blackout:
			for session in menus:
				session.network.submit_blackout()
			await create_timer(0.55).timeout
		check(host.board.turn == serial + 1, "Turn stalled")
	print("Checked five interactions including human and yokai responses")
	for menu in menus:
		check(menu.network.board.round_number(5) == 2, "Round stalled")
		check(menu.network.board.questions.history.size() == 5, "History lost")
	by_id[host.active_id()].network.stay()
	await create_timer(0.1).timeout
	by_id[host.active_id()].network.ask_question(host.turn_order[1])
	await create_timer(0.15).timeout
	check(host.board.questions.target != 0, "No pending question")
	menus[3].network.leave()
	await create_timer(0.5).timeout
	for menu in menus:
		check(menu.network.board == null and not menu.board_view.visible, "Disconnect recovery")
		check(menu.board_view.displayed == 0, "History cleanup")
	print("FAIL" if failed else "PASS questions, synchronization, privacy and recovery")
	quit(1 if failed else 0)
