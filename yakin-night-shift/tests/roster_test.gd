extends SceneTree
# One ENet host, up to four registered clients, plus a connection probe.
# Run with -- --websocket to repeat the same scenarios with a seatless server.
var websocket := "--websocket" in OS.get_cmdline_user_args()
var address := "ws://127.0.0.1:7101" if websocket else "127.0.0.1"
var menus := []
var by_id := {}
var host
var size_now := 0
var yokai: int
var customers := []
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("%d players: %s" % [size_now, message])
		failed = true


func run() -> void:
	for i in (7 if websocket else 6):
		var menu = preload("res://scenes/menus/main_menu.tscn").instantiate()
		menu.name = "RosterTest" + str(i)
		set_multiplayer(SceneMultiplayer.new(), NodePath("/root/" + str(menu.name)))
		root.add_child(menu)
		menus.append(menu)
		menu.get_node("%Username").text = "Player" + str(i)
	host = menus[0].network
	if websocket:
		menus.pop_front()
		check(host.listen_websocket(7101) == OK, "Cannot open WebSocket test listener")
	host.clock.durations.merge({"discussion": 110, "voting": 1200, "results": 100,
		"task": 2000, "selection": 60, "response": 90}, true)
	for count in range(1, 6):
		size_now = count
		menus[count - 1].get_node("%Address").text = address
		menus[count - 1].get_node("%Host" if count == 1 and not websocket else "%Join").pressed.emit()
		await create_timer(0.35).timeout
		check(host.players.size() == count, "Lobby registration")
		check(menus[0].get_node("%Start").disabled == (count < 3), "Start gate")
		if count < 3:
			menus[0].network.start_game()
			check(host.setup == null, "Underfilled start")
			continue
		if count == 5:
			await probe()
		await deal(true)
		await turns()
		await midnight(yokai, host.employee_id)
		await result("banished", true)
		await deal()
		await turns()
		await midnight(0, host.employee_id)
		await result("employee", false)
		await deal()
		for human in customers:
			await turns()
			await midnight(human, 0)
		await result("one human", false)
		await task_victory()
		print("Checked ", count, " players, ", (count - 1) * 3, " tasks, all four victory paths")
		if failed:
			quit(1)
			return
	# Reduce the roster and check interrupted-match recovery.
	menus[4].network.leave()
	menus[3].network.leave()
	await create_timer(0.45).timeout
	size_now = 3
	await deal()
	menus[0 if websocket else 2].network.leave()
	await create_timer(0.4).timeout
	check(host.players.size() == 2 and not host.can_start() and host.board == null, "Disconnect recovery")
	if websocket:
		check(menus[1].network.is_leader() and not menus[2].network.is_leader(), "Leader succession")
	print("FAIL" if failed else "PASS flexible roster, changing rematches and recovery")
	quit(1 if failed else 0)


func probe() -> void:
	var extra = menus[5].network
	extra.connect_lobby(false, "Late", address)
	await create_timer(0.4).timeout
	check(extra.players.is_empty() and extra.card.is_empty() and host.players.size() == size_now, "Extra join")
	extra.leave()


func deal(check_lock := false) -> void:
	by_id.clear()
	for menu in menus.slice(0, size_now):
		by_id[menu.multiplayer.get_unique_id()] = menu
	if websocket:
		menus[1].network._request_start.rpc_id(1)
		await create_timer(0.10).timeout
	else:
		menus[1].network.start_game()
	check(host.setup == null, "Client start")
	menus[0].network.start_game()
	await create_timer(0.12).timeout
	if check_lock:
		await probe()
	if websocket:
		check(not host.players.has(1) and not host.turn_order.has(1) and host.card.is_empty() and host.my_tasks.is_empty(), "Server took a seat")
	var roles: Dictionary = host.setup.roles
	yokai = roles.find_key("Yokai")
	customers = roles.keys().filter(func(id): return roles[id] == "Human Customer")
	check(customers.size() == size_now - 2 and roles.values().count("Employee") == 1 and roles.values().count("Yokai") == 1, "Roles")
	var target := (size_now - 1) * 3
	check(host.setup.tasks.required == target and host.setup.tasks.jobs.size() == target + 3, "Deal totals")
	for id in by_id:
		var menu = by_id[id]
		var net = menu.network
		check(net.turn_order == host.turn_order and net.match_size == size_now and net.turn_order.has(id), "Order")
		check(net.card == host.setup.card_for(id) and net.my_tasks == host.setup.tasks.personal(id), "Private deal")
		check(net.my_tasks.size() == 3 and net.required_tasks == target, "Task count")
		check(id == 1 or net.setup == null, "Host-only state")
		check(net.card.has("special") == (id != yokai), "Food visibility")
		if menu != menus[0]:
			net.mark_ready()
	await create_timer(0.1).timeout
	check(host.board == null and host.ready_count == size_now - 1, "Early start")
	menus[0].network.mark_ready()
	await create_timer(0.1).timeout
	for menu in by_id.values():
		check(menu.network.board.locations.size() == size_now, "Missing seat")
		check(menu.board_view.readiness.bar.max_value == target, "Bar scale")
	if check_lock:
		await probe()


func turns(room := "Entrance", work := false) -> void:
	var total: int = host.board.questions.history.size()
	var expected_questions := 0
	for id in host.turn_order:
		if not host.board.locations.has(id):
			continue
		check(host.active_id() == id and host.clock.phase == "movement", "Living turn rotation")
		# Predict eligibility independently from the roster before this move.
		for other in host.board.locations:
			if other != id and host.board.locations[other] == room:
				expected_questions += 1
				break
		var net = by_id[id].network
		if host.board.locations[id] == room:
			net.stay()
		else:
			net.request_move(room)
		await create_timer(0.075).timeout
		if host.clock.phase == "task":
			if work:
				await solve(id)
			else:
				net.puzzles.act(0, true)
		if host.meeting.phase == "over":
			return
		await create_timer(0.21).timeout
	check(host.board.blackout and host.board.questions.history.size() == total + expected_questions, "Question timeouts or round boundary")


func midnight(candidate: int, haunt: int) -> void:
	var living: Array = host.board.locations.keys()
	for id in living:
		by_id[id].network.submit_blackout(haunt if id == yokai else 0)
	await create_timer(0.2).timeout
	check(host.meeting.phase == "voting" and host.meeting.required == floori(living.size() / 2.0) + 1, "Majority")
	for id in living:
		by_id[id].network.meeting.vote(0 if id == candidate else candidate)
	await create_timer(0.23).timeout
	if host.meeting.phase != "over":
		for menu in by_id.values():
			check(menu.network.events.current != "" and menu.network.active_id() == host.active_id(), "Next round")


func result(reason: String, humans: bool) -> void:
	for menu in by_id.values():
		var net = menu.network
		check(net.meeting.phase == "over" and net.meeting.finale.get("humans") == humans, "Wrong team")
		check(net.meeting.finale.get("reason", "").contains(reason), "Wrong reason: " + reason)
		check(menu.meeting_view.lobby.visible == (menu == menus[0]), "Host-only return")
	if websocket:
		menus[1].network.meeting._request_return.rpc_id(1, host.shift_id)
		await create_timer(0.10).timeout
	else:
		menus[1].network.meeting.return_lobby()
	check(host.meeting.phase == "over", "Unauthorized lobby return")
	menus[0].network.meeting.return_lobby()
	await create_timer(0.13).timeout
	check(host.match_size == 0 and host.required_tasks == 0 and host.players.size() == size_now, "Reset")


func task_victory() -> void:
	await deal()
	var target := 3 * (size_now - 1)
	for id in by_id:
		var rooms := ["Entrance", "Checkout", "Snack Aisles"]
		for key in host.setup.tasks.personal(id):
			host.setup.tasks.jobs[key].room = rooms.pop_front()
		host._send_list(id)
	await create_timer(0.1).timeout
	await turns("Entrance", true)
	check(host.readiness == size_now - 1, "First batch")
	var ghost: int = customers[0] if size_now > 3 else 0
	await midnight(0, ghost)
	for menu in by_id.values():
		check(menu.board_view.readiness.caption.text.contains("33%"), "Percentage")
	if ghost != 0:
		check(not host.board.locations.has(ghost), "Ghost remained alive")
		var spirit = by_id[ghost].network
		for key in spirit.my_tasks:
			if not spirit.my_tasks[key].done:
				spirit.puzzles.travel(key)
				await create_timer(0.09).timeout
				await solve(ghost)
		check(host.readiness == size_now - 1 and host.required_tasks == target, "Ghost privacy or denominator")
	await turns("Checkout", true)
	await midnight(0, 0)
	await turns("Snack Aisles", true)
	for menu in by_id.values():
		check(menu.network.readiness == target and menu.meeting_view.readiness.caption.text.contains("100%"), "Final readiness")
	await result("morning shift", true)


func solve(player: int) -> void:
	var menu = by_id[player]
	var session = menu.network.puzzles
	for i in 10:
		if session.view.is_empty():
			return
		var p = host.puzzles.attempts[player]
		var rev: int = p.revision
		var action := 0
		match p.room:
			"Entrance":
				action = p.buttons.find("Stack" if p.carrying else "Basket")
			"Checkout":
				action = i
			"Snack Aisles":
				action = p.answers[p.done]
		menu.puzzle_view.grid.get_child(action).pressed.emit()
		await create_timer(0.08).timeout
		host.puzzles._accept(player, host.shift_id, p.token, rev, action, false)
		check(p.revision == rev + 1, "Repeated revision accepted")
	check(session.view.is_empty(), "Puzzle did not finish")
