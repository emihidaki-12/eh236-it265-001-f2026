extends Node

# Only the host runs deadlines, stores ballots and checks victory.
@onready var net = get_parent()
var voters := []
var ballots := {}
var last_chat := {}

# Shared phase data and local receipt. No choices or pending target here.
var phase := ""
var required := 0
var voted := false
var chat := PackedStringArray()
var history := PackedStringArray()
var tally := ""
var banished := 0
var finale := {}


func reset() -> void:
	phase = ""
	required = 0
	voted = false
	voters.clear()
	ballots.clear()
	last_chat.clear()
	chat.clear()
	history.clear()
	tally = ""
	banished = 0
	finale = {}


func start_discussion() -> void:
	_start("discussion")


func _start(stage: String) -> void:
	net.clock.start(stage)
	_stage.rpc(stage, required)


@rpc("authority", "call_local", "reliable")
func _stage(stage: String, threshold: int) -> void:
	phase = stage
	required = threshold
	if phase == "discussion":
		voted = false
		chat.clear()
		last_chat.clear()
		tally = ""
		banished = 0
		net.board.result = ""
	net.game_changed.emit()


func expire(stage: String) -> void:
	match stage:
		"discussion":
			voters = net.board.locations.keys()
			required = floori(voters.size() / 2.0) + 1
			_start("voting")
		"voting":
			_count_votes()
		"results":
			_resolve_haunt()


func send_chat(text: String) -> void:
	_request("discussion", text, 0)


func vote(candidate: int) -> void:
	_request("voting", "", candidate)


func _request(stage: String, text: String, candidate: int) -> void:
	if net.board == null or phase != stage:
		return
	if multiplayer.is_server():
		_accept(1, net.shift_id, net.board.turn, stage, text, candidate)
	else:
		_submit.rpc_id(1, net.shift_id, net.board.turn, stage, text, candidate)


@rpc("any_peer", "call_remote", "reliable")
func _submit(shift: int, turn: int, stage: String, text: String, candidate: int) -> void:
	if multiplayer.is_server():
		_accept(multiplayer.get_remote_sender_id(), shift, turn, stage, text, candidate)


func _accept(id: int, shift: int, turn: int, stage: String, text: String, candidate: int) -> void:
	var now := Time.get_ticks_msec()
	if shift != net.shift_id or stage != phase or not net.clock.accepts(stage):
		return
	if net.board == null or turn != net.board.turn or not net.board.locations.has(id):
		return
	if stage == "discussion":
		if text.length() > 150 or now - last_chat.get(id, -1000) < 1000:
			return
		var clean := text.replace("\n", " ").replace("\r", " ").strip_edges()
		if clean.is_empty():
			return
		last_chat[id] = now
		_message.rpc(net.players[id] + "  /  " + clean)
	elif stage == "voting":
		if id not in voters or ballots.has(id):
			return
		if candidate != 0 and (candidate not in voters or candidate == id or candidate == net.employee_id):
			return
		ballots[id] = candidate
		if id == 1:
			_receipt()
		else:
			_receipt.rpc_id(id)
		if ballots.size() == voters.size():
			_count_votes()


@rpc("authority", "call_local", "reliable")
func _message(line: String) -> void:
	chat.append(line)
	net.game_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receipt() -> void:
	voted = true
	net.game_changed.emit()


func _count_votes() -> void:
	var counts := {0: 0}
	for id in voters:
		if id != net.employee_id:
			counts[id] = 0
	for id in voters:
		# Missing ballots are skips. The original threshold never changes.
		counts[ballots.get(id, 0)] += 1
	var out := 0
	var lines := PackedStringArray(["Majority %d   /   SKIP %d" % [required, counts[0]]])
	for id in voters:
		if id != net.employee_id:
			lines.append("%s   %d" % [net.players[id], counts[id]])
			if counts[id] >= required:
				out = id
	lines.append("Nobody was banished." if out == 0 else "%s was banished!" % net.players[out])
	ballots.clear()
	voters.clear()
	_outcome.rpc(out, "\n".join(lines))
	if not check_victory():
		_start("results")


@rpc("authority", "call_local", "reliable")
func _outcome(id: int, summary: String) -> void:
	banished = id
	net.board.locations.erase(id)
	tally = summary
	history.append("Round %d  /  %s" % [net.board.round_number(net.match_size), summary])


func _resolve_haunt() -> void:
	var night: int = net.board.round_number(net.match_size)
	var actions = net.setup.blackout
	var victim: int = actions.resolve(night, net.board.locations)
	var result := "The lights are back on... Everyone survived!"
	if victim != 0:
		result = "%s was eliminated! %s" % [net.players[victim], actions.EVENTS.pick_random()]
	elif banished != 0:
		result = "The lights are back on. No further eliminations."
	_haunt_result.rpc(victim, result)
	if not check_victory():
		net.resume_round(night * net.match_size)


@rpc("authority", "call_local", "reliable")
func _haunt_result(victim: int, result: String) -> void:
	net.board.locations.erase(victim)
	net.board.result = result
	net.board.cooldown = victim != 0 and net.card.get("role", "") == "Yokai"
	history.append(result)
	if victim != 0:
		net.events.notice.emit(result.replace("! ", "!\n"), false)


func check_victory() -> bool:
	if not multiplayer.is_server():
		return false
	if phase == "over":
		return true
	var living = net.board.locations
	var humans_win: bool = not living.has(net.setup.roles.find_key("Yokai"))
	var reason := ""
	if humans_win:
		reason = "The yokai has been banished! The convenience store is safe... for now."
	elif net.setup.tasks.completed == net.setup.tasks.required:
		net._progress.rpc(net.setup.tasks.completed)
		humans_win = true
		reason = "The convenience store is ready for the morning shift!"
	elif not living.has(net.employee_id):
		reason = "The employee was eliminated."
	elif living.size() - 1 <= 1:  # The yokai is still alive.
		reason = "Only one human remains."
	else:
		return false
	net.setup.blackout.choices.clear()
	ballots.clear()
	voters.clear()
	phase = "over"
	_finish.rpc(humans_win, reason, net.setup.roles, net.setup.special)
	return true


@rpc("authority", "call_local", "reliable")
func _finish(humans: bool, reason: String, roles: Dictionary, food: String) -> void:
	net.puzzles.reset()
	net.clock.reset()
	net.events.reset()
	phase = "over"
	net.board.questions.target = 0
	net.board.questions.prompt = ""
	finale = {"humans": humans, "reason": reason, "roles": roles, "food": food}
	net.game_changed.emit()


func return_lobby() -> void:
	if phase != "over" or not net.is_leader():
		return
	if multiplayer.is_server():
		_return_if_leader(1, net.shift_id)
	else:
		_request_return.rpc_id(1, net.shift_id)


@rpc("any_peer", "call_remote", "reliable")
func _request_return(shift: int) -> void:
	if multiplayer.is_server():
		_return_if_leader(multiplayer.get_remote_sender_id(), shift)


func _return_if_leader(sender: int, shift: int) -> void:
	if phase == "over" and sender == net.leader_id and shift == net.shift_id:
		net._return_to_lobby()
		net._publish()
		net.status_changed.emit("Everyone is here! Ready for another shift.")
