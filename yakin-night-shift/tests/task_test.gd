extends SceneTree
# Run with Godot --headless --script res://tests/task_test.gd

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
		menu.name = "TaskTest" + str(i)
		set_multiplayer(SceneMultiplayer.new(), NodePath("/root/" + str(menu.name)))
		root.add_child(menu)
		menus.append(menu)
		menu.get_node("%Username").text = "Guest" + str(i)
		menu.get_node("%Host" if i == 0 else "%Join").pressed.emit()
	host = menus[0].network
	host.clock.durations.merge({"task": 1400, "discussion": 90, "voting": 60, "results": 60}, true)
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

	var tasks = host.setup.tasks
	var ghost: int = host.setup.roles.find_key("Yokai")
	var customers: Array = host.turn_order.duplicate()
	customers.erase(host.employee_id)
	customers.erase(ghost)
	var victim: int = customers.front()
	var fake := 0
	for id in by_id:
		var net = by_id[id].network
		var rooms := []
		check(net.my_tasks == tasks.personal(id) and net.my_tasks.size() == 3, "Private deal")
		if net != host:
			check(net.setup == null, "Host ledger leaked")
		for key in net.my_tasks:
			var job = tasks.jobs[key]
			check(job.room not in rooms, "Repeated initial room")
			check(job.room != "Staff Room" or id == host.employee_id, "Staff assignment")
			check(job.fake == (id == ghost), "Fake flag")
			rooms.append(job.room)
			if job.fake:
				fake += 1
	check(fake == 3 and tasks.jobs.size() == host.match_size * tasks.PER_PLAYER, "Wrong task counts")

	# After checking the random deal, use a reproducible set of adjacent rooms.
	# This makes the first haunt and private ghost route deterministic.
	for id in by_id:
		var rooms := ["Entrance", "Checkout", "Snack Aisles"]
		for key in tasks.personal(id):
			tasks.jobs[key].room = rooms.pop_front()
		host._send_list(id)
	await create_timer(0.1).timeout
	var ids: Array = tasks.jobs.keys()
	var credited := 0
	var published := 0
	for step in 40:
		if host.meeting.phase == "over":
			break
		var actor: int = host.active_id()
		var menu = by_id[actor]
		var net = menu.network
		var room := "Entrance"
		for job in net.my_tasks.values():
			if not job.done:
				room = job.room
				break
		var expected: bool = tasks.pending(actor, room)
		if net.board.locations[actor] == room:
			net.stay()
		else:
			net.request_move(room)
		await create_timer(0.09).timeout
		check((host.clock.phase == "task") == expected, "Wrong phase for room")
		if expected:
			var session = net.puzzles
			check(menu.puzzle_view.is_visible_in_tree(), "Missing task panel")
			check(menu.puzzle_view.size.x <= 550 and menu.puzzle_view.size.y <= 540, "Puzzle overflow")
			var attempt = host.puzzles.attempts[actor]
			var key: int = attempt.job
			var other: int = ghost if actor != ghost else victim
			for id in by_id:
				if id != actor:
					check(by_id[id].network.puzzles.view.is_empty(), "Private puzzle leaked")
			host.puzzles._accept(other, host.shift_id, attempt.token, 0, 0, false)
			host.puzzles._accept(actor, host.shift_id - 1, attempt.token, 0, 0, false)
			session.act(999)
			await create_timer(0.07).timeout
			check(attempt.revision == 0 and not tasks.jobs[key].done, "Invalid request accepted")
			if step < host.match_size and actor == customers[1]:
				menu.puzzle_view.skip.pressed.emit()
			elif step < host.match_size and actor == customers[2]:
				await create_timer(1.45).timeout
				host.puzzles._accept(actor, host.shift_id, attempt.token, 0, 0, false)
			else:
				await solve(actor)
				if actor != ghost:
					credited += 1
			await create_timer(0.1).timeout
			check(tasks.jobs[key].done == (step >= host.match_size or actor not in [customers[1], customers[2]]), "Skip or completion")
			check(net.my_tasks == tasks.personal(actor), "Owner update")
			if host.meeting.phase != "over":
				check(host.clock.phase != "task", "Task phase repeated")
				check(menu.board_view.get_node("Map/Store").marked.has(room) == tasks.pending(actor, room), "Marker")
		for session in menus:
			check(session.network.readiness == (credited if credited == tasks.required or host.board.blackout else published), "Intermediate count leaked")
		if host.meeting.phase == "over":
			break
		if step < host.match_size:
			check(host.clock.phase == "selection", "Question skipped after task")
		if host.clock.phase == "selection":
			var target: int = host.board.questions.eligible(host.board, actor).front()
			net.ask_question(target)
			await create_timer(0.08).timeout
			by_id[target].network.submit_answer("Yes" if host.events.current == host.events.BINARY else "Sweet")
			await create_timer(0.08).timeout
		if host.board.blackout:
			published = credited
			check(host.readiness == published, "Blackout snapshot")
			for id in host.board.locations:
				by_id[id].network.submit_blackout(victim if step == host.match_size - 1 and id == ghost else 0)
			await create_timer(0.55).timeout
			if step == host.match_size - 1:
				check(not host.board.locations.has(victim), "Haunt missing")
				check(tasks.personal(victim).size() == 3, "Lost ghost ownership")
				check(tasks.jobs.keys() == ids and tasks.personal(ghost).size() == 3, "Ownership")
				var spirit = by_id[victim].network
				var remaining := []
				for key in spirit.my_tasks:
					if not spirit.my_tasks[key].done:
						remaining.append(key)
				check(remaining.size() == 2, "Completed task lost")
				var live_turn: int = host.board.turn
				var deadline: int = host.clock.deadline
				spirit.puzzles.travel(tasks.personal(ghost).keys().front())
				await create_timer(0.06).timeout
				check(spirit.puzzles.view.is_empty(), "Foreign ghost task")
				spirit.puzzles.travel(remaining[0])
				await create_timer(1.55).timeout
				check(spirit.puzzles.view.is_empty() and not spirit.my_tasks[remaining[0]].done, "Ghost timeout")
				for key in remaining:
					spirit.puzzles.travel(key)
					await create_timer(0.09).timeout
					check(spirit.puzzles.view.get("ghost", false), "Ghost travel")
					spirit.stay()
					spirit.ask_question(ghost)
					await solve(victim)
					credited += 1
					check(host.clock.deadline == deadline and host.board.turn == live_turn, "Ghost blocked living turn")
					check(not host.board.locations.has(victim) and host.readiness == published, "Ghost leaked")
	check(credited == tasks.required, "Incomplete readiness run")
	for menu in menus:
		var net = menu.network
		check(net.meeting.phase == "over" and net.clock.deadline == 0, "Match did not stop")
		check(net.meeting.finale.get("humans", false) and net.meeting.finale.get("reason", "").contains("morning shift"), "Wrong victory")
		check(menu.meeting_view.readiness.bar.value == tasks.required, "Final bar")
	host.meeting.return_lobby()
	await create_timer(0.2).timeout
	for menu in menus:
		check(menu.network.my_tasks.is_empty() and menu.network.readiness == 0, "Stale progress")
	host.start_game()
	await create_timer(0.2).timeout
	for menu in menus:
		check(menu.network.puzzles.view.is_empty() and menu.network.my_tasks.size() == 3, "Rematch reset")
		check(menu.network.readiness == 0, "Stale snapshot")
	print("FAIL" if failed else "PASS private tasks, skips, timeout, ghosts, batching, rematch and full readiness victory")
	quit(1 if failed else 0)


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
