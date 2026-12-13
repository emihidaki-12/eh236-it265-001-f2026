extends SceneTree
# Run with Godot --headless --script res://tests/voting_test.gd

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
	await create_timer(1.0).timeout
	if host.players.size() != 5:
		push_error("Could not form lobby")
		quit(1)
		return
	host.clock.durations.merge({"task": 20,"discussion": 450, "voting": 650, "results": 350}, true)
	for menu in menus:
		by_id[menu.multiplayer.get_unique_id()] = menu
	await deal()
	await meeting(customers[0])
	await ballot(yokai)
	await victory(true)
	print("Checked human victory and canceled haunt")

	await deal()
	await meeting(host.employee_id)
	await ballot(0)
	await victory(false)
	print("Checked employee loss")

	await deal()
	await meeting(customers[0])
	await ballot(customers[0])
	await create_timer(0.45).timeout
	check(host.setup.blackout.last_haunt == -1, "Canceled haunt caused cooldown")
	check(host.board.locations.size() == 4, "Incorrect spectator count")
	await meeting(customers[1])
	await ballot(customers[2], true)
	await create_timer(0.85).timeout
	check(host.meeting.banished == 0 and host.board.locations.size() == 3, "Plurality or timeout")
	check(host.meeting.tally.contains("SKIP 2"), "Missing automatic skips")
	await meeting(0)
	await ballot(customers[2])
	await victory(false)
	print("Checked 4 and 3 voters, cancellation, timeout and last human")

	await deal()
	await meeting(0)
	menus[3].network.leave()
	await create_timer(0.5).timeout
	check(host.board == null and host.clock.deadline == 0, "Disconnect did not cancel timer")
	print("FAIL" if failed else "PASS voting and victory")
	quit(1 if failed else 0)


var yokai: int
var customers: Array


func deal() -> void:
	host.start_game()
	await create_timer(0.15).timeout
	for menu in menus:
		menu.network.mark_ready()
	await create_timer(0.15).timeout
	yokai = host.setup.roles.find_key("Yokai")
	customers = host.turn_order.duplicate()
	customers.erase(yokai)
	customers.erase(host.employee_id)


func meeting(target: int) -> void:
	for id in host.turn_order:
		if not host.board.locations.has(id):
			continue
		if id == host.employee_id and host.board.locations[id] == "Checkout":
			by_id[id].network.request_move("Entrance")
			await create_timer(0.08).timeout
		else:
			by_id[id].network.stay()
			await create_timer(0.08).timeout
		await answer_if_needed(id)
	for id in host.board.locations:
		by_id[id].network.submit_blackout(target if id == yokai else 0)
	await create_timer(0.14).timeout
	for menu in menus:
		var net = menu.network
		check(net.meeting.phase == "discussion" and menu.meeting_view.visible, "Meeting missing")
		check(net.meeting.finale.is_empty(), "Early reveal")
		net.meeting.send_chat(" ")
		net.meeting.send_chat("x".repeat(151))
		net.meeting.send_chat("Hello")
		net.meeting.send_chat("Spam")
		net.stay()
		net.request_move("Checkout")
	await create_timer(0.15).timeout
	for menu in menus:
		check(menu.network.meeting.chat.size() == host.board.locations.size(), "Chat validation")
		check(menu.meeting_view.size.x <= 1152 and menu.meeting_view.size.y <= 648, "Meeting overflow")
	await create_timer(0.27).timeout
	check(host.meeting.phase == "voting", "Vote deadline")
	check(host.meeting.required == floori(host.board.locations.size() / 2.0) + 1, "Threshold")


func ballot(candidate: int, partial := false) -> void:
	for id in by_id:
		var box = by_id[id].network.meeting
		box.vote(host.employee_id)
		box.vote(id)
		if not host.board.locations.has(id):
			box.vote(0)
		if not host.board.locations.has(customers[0]):
			box.vote(customers[0])
	await create_timer(0.09).timeout
	check(host.meeting.ballots.is_empty(), "Invalid ballot")
	var count := 0
	for id in host.board.locations:
		if partial and (id == candidate or count == 2):
			continue
		var screen = by_id[id].meeting_view
		var choice := candidate if id != candidate else 0
		screen.picker.select(screen.picker.get_item_index(choice))
		screen.submit.pressed.emit()
		by_id[id].network.meeting.vote(0)
		count += 1
	await create_timer(0.12).timeout
	if partial:
		check(host.meeting.ballots.size() == 2, "Duplicate votes")
	else:
		check(host.meeting.phase in ["results", "over"], "Early resolution")
		check(host.meeting.banished == candidate, "Wrong result")


func victory(humans: bool) -> void:
	await create_timer(0.42).timeout
	for menu in menus:
		var net = menu.network
		check(net.meeting.phase == "over" and net.clock.deadline == 0, "Game did not stop")
		check(net.meeting.finale.humans == humans, "Wrong winner")
		check(net.meeting.finale.roles == host.setup.roles and net.meeting.finale.food == host.setup.special, "Reveal")
		if humans:
			check(net.board.locations.has(customers[0]), "Haunt was not canceled")
		net.stay()
		net.submit_blackout()
		net.meeting.vote(0)
		if net != host:
			net.meeting.return_lobby()
	await create_timer(0.12).timeout
	check(host.meeting.phase == "over" and host.setup.blackout.choices.is_empty(), "Terminal lock")
	menus[0].meeting_view.lobby.pressed.emit()
	await create_timer(0.15).timeout
	for menu in menus:
		var net = menu.network
		check(net.players.size() == 5 and net.board == null and net.card.is_empty(), "Lobby reset")
		check(net.meeting.finale.is_empty() and net.meeting.history.is_empty(), "Meeting reset")


func answer_if_needed(id: int) -> void:
	if host.clock.phase == "selection":
		var target: int = host.board.questions.eligible(host.board, id).front()
		by_id[id].network.ask_question(target)
		await create_timer(0.08).timeout
		by_id[target].network.submit_answer("Yes" if host.events.current == host.events.BINARY else "Soft")
		await create_timer(0.08).timeout
