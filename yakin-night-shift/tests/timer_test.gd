extends SceneTree
# Run with Godot --headless --script res://tests/timer_test.gd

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
		menu.name = "TimerTest" + str(i)
		set_multiplayer(SceneMultiplayer.new(), NodePath("/root/" + str(menu.name)))
		root.add_child(menu)
		menus.append(menu)
		menu.get_node("%Username").text = "Guest" + str(i)
		menu.get_node("%Host" if i == 0 else "%Join").pressed.emit()
	host = menus[0].network
	host.clock.durations.merge({"task": 20,
		"movement": 420, "selection": 230, "response": 270, "blackout": 320,
		"discussion": 350, "voting": 330, "results": 270
	}, true)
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


	# Run two rounds with idle clients, except for entering the Staff Room.
	for serial in 10:
		await synced("movement")
		var actor: int = host.active_id()
		check(host.board.turn == serial, "Turn advanced twice")
		var old_room: String = host.board.locations[actor]
		if actor == host.employee_id:
			if serial < 5:
				by_id[actor].network.request_move("Staff Room")
				await create_timer(0.15).timeout
				check(host.board.locations[actor] == "Staff Room", "Move before deadline")
			else:
				by_id[actor].network.stay()
				await create_timer(host.clock.remaining / 1000.0 + 0.1).timeout
				check(host.board.locations[actor] == "Checkout", "Forced exit")
			check(host.board.turn != serial or host.board.blackout, "Solo question")
		else:
			await synced("selection")
			check(host.board.locations[actor] == old_room, "Timeout moved customer")
			by_id[actor].network.request_move("Checkout")
			by_id[actor].network.stay()
			await synced("response")
			var target: int = host.board.questions.target
			check(target != actor and host.board.locations.get(target) == old_room, "Random target")
			var previous: int = host.board.questions.history.size()
			# Simulate a packet arriving at the deadline before the next process frame.
			if serial < 5:
				host.clock.deadline = Time.get_ticks_msec()
				host._try_answer(target, host.shift_id, serial, "Late")
				await create_timer(0.08).timeout
			else:
				await create_timer(host.clock.remaining / 1000.0 + 0.06).timeout
			by_id[target].network.submit_answer("Late again")
			for menu in menus:
				var q = menu.network.board.questions
				check(q.history.size() == previous + 1 and q.history.back().answer == "No Response", "Timeout record")
				check(not menu.board_view.get_node("Panel/Answer").visible, "Stale input")
		if serial % 5 == 4:
			await synced("blackout")
			await synced("discussion")
			check(host.setup.blackout.choices.size() == 5, "Missing automatic passes")
			check(host.setup.blackout.choices.values().count(0) == 5, "Unexpected haunt")
			await synced("voting")
			await synced("results")
			check(host.meeting.tally.contains("SKIP 5"), "Vote timeout")
	await synced("movement")
	check(host.board.turn == 10, "Round 3")
	menus[2].network.leave()
	await create_timer(0.65).timeout
	for menu in menus:
		check(menu.network.clock.phase == "" and menu.network.clock.deadline == 0, "Clock survived disconnect")
	print("FAIL" if failed else "PASS timed turns, deadlines, staff exit, automatic passes, reset")
	quit(1 if failed else 0)


func synced(stage: String) -> void:
	var limit := Time.get_ticks_msec() + 1700
	while host.clock.phase != stage and Time.get_ticks_msec() < limit:
		await process_frame
	await create_timer(0.04).timeout
	for menu in menus:
		var clock = menu.network.clock
		check(clock.phase == stage, "Expected " + stage + " got " + clock.phase)
		check(clock.duration == host.clock.duration and abs(clock.remaining - host.clock.remaining) < 250, "Countdown mismatch")
		if menu.network != host:
			check(clock.deadline == 0, "Client running authoritative deadline")
