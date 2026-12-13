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
	host.clock.durations.merge({"task": 600, "discussion": 90, "voting": 60, "results": 60}, true)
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
	check(fake == 3 and tasks.jobs.size() == 15, "Wrong task counts")

	# After checking the random deal, use a reproducible set of adjacent rooms.
	# This makes the first haunt and duplicate-room assignments deterministic.
	for id in by_id:
		var rooms := ["Entrance", "Checkout", "Snack Aisles"]
		for key in tasks.personal(id):
			tasks.jobs[key].room = rooms.pop_front()
		host._send_list(id)
	await create_timer(0.1).timeout
	var ids: Array = tasks.jobs.keys()
	var credited := 0
	var saw_multiple := false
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
			var panel = menu.board_view.get_node("Panel/Job")
			var picker = panel.get_node("Picker")
			check(panel.is_visible_in_tree() and picker.item_count > 0, "Missing task panel")
			check(menu.board_view.size.y <= 648 and menu.board_view.size.x <= 1152, "Panel overflow")
			if picker.item_count > 1:
				saw_multiple = true
				picker.select(1)
			var key: int = picker.get_selected_id()
			var other: int = ghost if actor != ghost else victim
			net.complete_task(-1)
			net.complete_task(tasks.personal(other).keys().front())
			by_id[other].network.complete_task(key)
			for wrong in net.my_tasks:
				if net.my_tasks[wrong].room != room:
					net.complete_task(wrong)
			await create_timer(0.07).timeout
			check(host.clock.phase == "task" and not tasks.jobs[key].done, "Invalid request accepted")
			if step < 5 and actor == customers[1]:
				panel.get_node("Skip").pressed.emit()
			elif step < 5 and actor == customers[2]:
				await create_timer(0.55).timeout
				net.complete_task(key)
			else:
				panel.get_node("Complete").pressed.emit()
				net.complete_task(key)
				if actor != ghost:
					credited += 1
			await create_timer(0.11).timeout
			check(tasks.jobs[key].done == (step >= 5 or actor not in [customers[1], customers[2]]), "Skip or completion")
			check(net.my_tasks == tasks.personal(actor), "Owner update")
			if host.meeting.phase != "over":
				check(host.clock.phase != "task", "Task phase repeated")
				check(menu.board_view.get_node("Map/Store").marked.has(room) == tasks.pending(actor, room), "Marker")
		for session in menus:
			check(session.network.readiness == credited, "Shared progress mismatch")
		if host.meeting.phase == "over":
			break
		if step < 5:
			check(host.clock.phase == "selection", "Question skipped after task")
		if host.clock.phase == "selection":
			var target: int = host.board.questions.eligible(host.board, actor).front()
			net.ask_question(target)
			await create_timer(0.08).timeout
			by_id[target].network.submit_answer("Sweet")
			await create_timer(0.08).timeout
		if host.board.blackout:
			for id in host.board.locations:
				by_id[id].network.submit_blackout(victim if step == 4 and id == ghost else 0)
			await create_timer(0.55).timeout
			if step == 4:
				check(not host.board.locations.has(victim), "Haunt missing")
				check(tasks.personal(victim).size() == 1, "Completed task lost")
				check(tasks.jobs.keys() == ids and tasks.personal(ghost).size() == 3, "Ownership")
				for id in by_id:
					check(by_id[id].network.my_tasks == tasks.personal(id), "Private redistribution")
					for job in tasks.personal(id).values():
						check(job.done or id != victim, "Stranded task")
	check(saw_multiple and credited == 12, "Incomplete readiness run")
	for menu in menus:
		var net = menu.network
		check(net.meeting.phase == "over" and net.clock.deadline == 0, "Match did not stop")
		check(net.meeting.finale.get("humans", false) and net.meeting.finale.get("reason", "").contains("morning shift"), "Wrong victory")
		check(menu.meeting_view.readiness.bar.value == 12, "Final bar")
	host.meeting.return_lobby()
	await create_timer(0.2).timeout
	for menu in menus:
		check(menu.network.my_tasks.is_empty() and menu.network.readiness == 0, "Stale progress")
	print("FAIL" if failed else "PASS private tasks, skips, timeout, redistribution, spectator sync and 12/12 victory")
	quit(1 if failed else 0)
