extends SceneTree
# Run with Godot --headless --script res://tests/shift_event_test.gd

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
		menu.name = "EventTest" + str(i)
		set_multiplayer(SceneMultiplayer.new(), NodePath("/root/" + str(menu.name)))
		root.add_child(menu)
		menus.append(menu)
		menu.get_node("%Username").text = "Guest" + str(i)
		menu.get_node("%Host" if i == 0 else "%Join").pressed.emit()
	host = menus[0].network
	var defaults: Dictionary = host.clock.durations.duplicate()
	host.clock.durations.merge({"discussion": 110, "voting": 110, "results": 110}, true)
	await create_timer(1.0).timeout
	if host.players.size() != 5:
		push_error("Could not form lobby")
		quit(1)
		return
	host.start_game()
	await create_timer(0.1).timeout
	for menu in menus:
		by_id[menu.multiplayer.get_unique_id()] = menu
		menu.get_node("%Game/Ready").pressed.emit()
	await create_timer(0.1).timeout
	if host.board == null:
		push_error("Board missing")
		quit(1)
		return


	# Use a deterministic room layout, leaving event draws and roles random.
	for id in by_id:
		var rooms := ["Entrance", "Checkout", "Snack Aisles"]
		for key in host.setup.tasks.personal(id):
			host.setup.tasks.jobs[key].room = rooms.pop_front()
		host._send_list(id)
	var events = host.events
	var seen := []
	var previous := ""
	for number in range(1, 9):
		var event: String = events.current
		check(host.board.round_number(5) == number, "Round")
		if number == 1:
			check(event.is_empty(), "Event in opening round")
		else:
			check(event != previous and event in events.DESCRIPTIONS, "Invalid draw")
			seen.append(event)
		previous = event
		for id in by_id:
			var menu = by_id[id]
			var local = menu.network.events
			check(local.current == event, "Different events")
			check(menu.notices.labels[0].text.contains("ROUND %d " % number), "Announcement")
			if event == events.CAMERA and id == host.employee_id:
				var correct := false
				for candidate in host.board.locations:
					if candidate == id:
						continue
					var answer := "Yes" if host.setup.roles[candidate] == "Yokai" else "No"
					if local.clue == "Camera • Is %s the yokai? %s" % [host.players[candidate], answer]:
						correct = true
				check(correct, "Camera truth")
			else:
				check(local.clue.is_empty(), "Clue leaked")
		for seat in 5:
			var actor: int = host.active_id()
			check(host.clock.duration == (8000 if event == events.FREEZE else 15000), "Movement length")
			if number == 1 and actor == host.employee_id:
				by_id[actor].network.request_move("Entrance")
				await create_timer(0.09).timeout
			else:
				await expire_now()
				for menu in menus:
					check(menu.notices.labels[1].text.contains("Movement timeout"), "Movement notice")
			check(host.clock.phase == "task" and host.clock.duration == (30000 if event == events.DELIVERY else 20000), "Task length")
			check(host.clock.durations.task == 20000, "Ghost duration changed")
			await expire_now()
			for id in by_id:
				var text: String = by_id[id].notices.labels[1].text
				check(text.contains("Task timeout") == (id == actor), "Private timeout")
			check(host.clock.phase == "selection", "Mandatory selection lost")
			await expire_now()
			var q = host.board.questions
			check(host.clock.duration == (5000 if event == events.SPEED else 15000), "Response length")
			var target: int = q.target
			if event == events.BINARY and seat < 2:
				check(q.prompt in events.YES_NO, "Incompatible card")
				var respondent = by_id[target]
				respondent.network.submit_answer("Maybe")
				await create_timer(0.07).timeout
				check(q.target == target, "Accepted invalid answer")
				var answer := "Yes" if seat == 0 else "No"
				var button = respondent.board_view.get_node("Panel/Binary/" + answer)
				check(button.is_visible_in_tree(), "Missing answer button")
				button.pressed.emit()
				await create_timer(0.08).timeout
				check(q.history.back().answer == answer, "Valid answer rejected")
			else:
				await expire_now()
				check(q.history.back().answer == "No Response", "Missing timeout")
				for menu in menus:
					check(menu.notices.labels[1].text.contains("Response timeout"), "Response notice")
		check(host.clock.phase == "blackout", "Round stalled")
		for menu in menus:
			check(menu.network.events.current.is_empty() and menu.network.events.clue.is_empty(), "Event persisted")
		for menu in menus:
			menu.network.submit_blackout()
		await create_timer(0.55).timeout
		print("Checked round ", number, " ", event)
	check(seen.count(events.CAMERA) == 1, "Camera repeated")
	for key in events.DESCRIPTIONS:
		check(key in seen, "Missing event")
	for stage in ["task", "movement", "response"]:
		check(defaults[stage] == host.clock.durations[stage], "Defaults modified")
	for i in 100:
		var last: String = events.previous
		var next: String = events.draw()
		check(last != next and next != events.CAMERA, "Deck refill")
	# Use the connected lobby reset and start another match.
	host._return_to_lobby()
	host._publish()
	await create_timer(0.1).timeout
	host.start_game()
	await create_timer(0.1).timeout
	for menu in menus:
		menu.network.mark_ready()
	await create_timer(0.1).timeout
	for menu in menus:
		var local = menu.network.events
		check(not local.camera_used and local.deck.is_empty() and local.current.is_empty() and local.clue.is_empty(), "Stale rematch")
	print("FAIL" if failed else "PASS synchronized events, privacy, penalties, defaults and rematch")
	quit(1 if failed else 0)


func expire_now() -> void:
	# Exercise the actual expiration callback without waiting up to 30 seconds.
	host.clock.deadline = Time.get_ticks_msec()
	await create_timer(0.07).timeout
