extends SceneTree
# Run from the project root with Godot --headless --script res://tests/game_setup_test.gd

var menus := []
var host
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func run() -> void:
	# Each branch has its own multiplayer API, ENet peer and scene.
	var scene := preload("res://scenes/menus/main_menu.tscn")
	for i in 5:
		var menu = scene.instantiate()
		menu.name = "Session" + str(i)
		set_multiplayer(SceneMultiplayer.new(), NodePath("/root/" + str(menu.name)))
		root.add_child(menu)
		menus.append(menu)
		menu.get_node("%Username").text = "Player" + str(i)
		menu.get_node("%Host" if i == 0 else "%Join").pressed.emit()
	host = menus[0].network
	await create_timer(1.0).timeout
	if host.players.size() != 5:
		push_error("Could not form lobby. Check UDP port 7000.")
		quit(1)
		return

	var client_yokai := false
	for attempt in 10:
		menus[0].get_node("%Start").pressed.emit()
		await create_timer(0.25).timeout
		if host.setup == null:
			push_error("Host did not start")
			quit(1)
			return
		check_deal()
		client_yokai = host.card.role != "Yokai"
		if client_yokai and attempt > 0:
			break
		menus[1].get_node("%Game/Ready").pressed.emit()
		await create_timer(0.15).timeout
		await replace_player()
	check(client_yokai, "Remote yokai case not exercised")
	if host.setup == null:
		quit(1)
		return

	for i in 4:
		menus[i].get_node("%Game/Ready").pressed.emit()
	menus[2].network.mark_ready()
	await create_timer(0.3).timeout
	for menu in menus:
		check(menu.network.ready_count == 4, "Duplicate Ready counted")
		check(not menu.board_view.visible, "Round opened early")
	menus[4].get_node("%Game/Ready").pressed.emit()
	await create_timer(0.3).timeout
	for menu in menus:
		check(menu.network.ready_count == 5, "Missing Ready")
		check(menu.board_view.get_node("Panel/Order").is_visible_in_tree(), "Round missing")
		check(menu.board_view.get_node("Panel/Active").text.ends_with(host.players[host.turn_order[0]]), "Wrong turn")
		check(menu.board_view.get_node("Panel/Order").text.count("EMP ") == 1, "Employee label")
		check(menu.board_view.size.y <= 648, "Game panel too tall")
	print("Checked Ready barrier, round and active player")
	await replace_player()
	menus[0].get_node("%Start").pressed.emit()
	await create_timer(0.25).timeout
	check_deal()
	menus[0].get_node("%Leave").pressed.emit()
	await create_timer(0.6).timeout
	for menu in menus:
		check(menu.get_node("%Menu").is_visible_in_tree(), "Host loss did not return to menu")
		check(menu.network.card.is_empty(), "Card retained after host loss")
	print("FAILED" if failed else "PASS including disconnects and new deals")
	quit(1 if failed else 0)


func check_deal() -> void:
	var roles := []
	var ids: Array = host.turn_order.duplicate()
	ids.sort()
	var players: Array = host.players.keys()
	players.sort()
	check(ids == players, "Turn order must contain each ID once")
	check(host.setup.FOODS.has(host.setup.special), "Invalid special")
	for menu in menus:
		var net = menu.network
		var id = menu.multiplayer.get_unique_id()
		check(menu.get_node("%Game").is_visible_in_tree(), "Missing game scene")
		check(not menu.get_node("%Lobby").visible, "Lobby still visible")
		check(net.ready_count == 0, "Stale readiness")
		check(net.turn_order == host.turn_order and net.players == host.players, "Public state mismatch")
		check(net.employee_id == host.setup.employee, "Wrong public employee")
		check(net.card.role == host.setup.roles[id], "Wrong private role")
		check(menu.get_node("%Game/Role").text == net.card.role, "Wrong reveal")
		if id != 1:
			check(net.setup == null, "Host state on client")
		roles.append(net.card.role)
		var food = menu.get_node("%Game/Special")
		if net.card.role == "Yokai":
			check(net.card.keys() == ["role"], "Unexpected yokai payload")
			check(not food.visible and food.text.is_empty(), "Yokai sees special")
		else:
			check(net.card.size() == 2 and net.card.special == host.setup.special, "Wrong human card")
			check(food.visible and food.text.ends_with(host.setup.special), "Missing food")
	check(roles.count("Employee") == 1 and roles.count("Human Customer") == 3 and roles.count("Yokai") == 1, "Bad role counts")
	print("Checked five reveals, public state and private cards. Remote yokai = ", host.card.role != "Yokai")


func replace_player() -> void:
	menus[4].get_node("%Leave").pressed.emit()
	await create_timer(0.45).timeout
	for menu in menus:
		check(menu.network.card.is_empty() and menu.network.setup == null, "Stale secrets")
		check(not menu.get_node("%Game").visible, "Game still visible")
	check(host.players.size() == 4, "Lobby did not recover")
	menus[4].get_node("%Join").pressed.emit()
	await create_timer(0.5).timeout
	check(host.players.size() == 5, "Rejoin failed")
