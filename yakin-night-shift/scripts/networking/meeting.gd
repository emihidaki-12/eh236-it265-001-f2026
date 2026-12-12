extends Node

# Only the host runs deadlines, stores ballots and checks victory.
@onready var net = get_parent()
var durations := {"discussion": 30000, "voting": 20000, "results": 5000}
var deadline := 0
var voters := []
var ballots := {}
var last_chat := {}

# Shared phase data and local receipt. No choices or pending target here.
var phase := ""
var seconds := 0
var required := 0
var voted := false
var chat := PackedStringArray()
var history := PackedStringArray()
var tally := ""
var banished := 0
var finale := {}


func reset() -> void:
	phase = ""
	deadline = 0
	seconds = 0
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
	deadline = Time.get_ticks_msec() + durations[stage]
	_stage.rpc(stage, ceili(durations[stage] / 1000.0), required)


@rpc("authority", "call_local", "reliable")
func _stage(stage: String, remaining: int, threshold: int) -> void:
	phase = stage
	seconds = remaining
	required = threshold
	if phase == "discussion":
		voted = false
		chat.clear()
		last_chat.clear()
		tally = ""
		banished = 0
		net.board.result = ""
	net.game_changed.emit()


func _process(_delta: float) -> void:
	if deadline == 0 or not multiplayer.is_server():
		return
	var left := deadline - Time.get_ticks_msec()
	if left > 0:
		var tick := ceili(left / 1000.0)
		if tick != seconds:
			_tick.rpc(tick)
		return
	deadline = 0
	match phase:
		"discussion":
			voters = net.board.locations.keys()
			required = floori(voters.size() / 2.0) + 1
			_start("voting")
		"voting":
			_count_votes()
		"results":
			_resolve_haunt()


@rpc("authority", "call_local", "reliable")
func _tick(value: int) -> void:
	seconds = value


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
	if shift != net.shift_id or stage != phase or now >= deadline:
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
	deadline = 0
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
	if not _check_victory():
		_start("results")


@rpc("authority", "call_local", "reliable")
func _outcome(id: int, summary: String) -> void:
	banished = id
	net.board.locations.erase(id)
	tally = summary
	history.append("Round %d  /  %s" % [net.board.round_number(net.CAPACITY), summary])


func _resolve_haunt() -> void:
	var night: int = net.board.round_number(net.CAPACITY)
	var actions = net.setup.blackout
	var victim: int = actions.resolve(night, net.board.locations)
	var result := "The lights are back on... Everyone survived!"
	if victim != 0:
		result = "%s was eliminated! %s" % [net.players[victim], actions.EVENTS.pick_random()]
	elif banished != 0:
		result = "The lights are back on. No further eliminations."
	_haunt_result.rpc(victim, result)
	if not _check_victory():
		net.resume_round(night * net.CAPACITY)


@rpc("authority", "call_local", "reliable")
func _haunt_result(victim: int, result: String) -> void:
	net.board.locations.erase(victim)
	net.board.result = result
	net.board.cooldown = victim != 0 and net.card.role == "Yokai"
	history.append(result)


func _check_victory() -> bool:
	if phase == "over":
		return true
	var living = net.board.locations
	var humans_win: bool = not living.has(net.setup.roles.find_key("Yokai"))
	var reason := ""
	if humans_win:
		reason = "The yokai has been banished! The convenience store is safe... for now."
	elif not living.has(net.employee_id):
		reason = "The employee was eliminated."
	elif living.size() <= 2:
		reason = "Only one human remains."
	else:
		return false
	deadline = 0
	net.setup.blackout.choices.clear()
	phase = "over"
	_finish.rpc(humans_win, reason, net.setup.roles, net.setup.special)
	return true


@rpc("authority", "call_local", "reliable")
func _finish(humans: bool, reason: String, roles: Dictionary, food: String) -> void:
	phase = "over"
	seconds = 0
	net.board.questions.target = 0
	net.board.questions.prompt = ""
	finale = {"humans": humans, "reason": reason, "roles": roles, "food": food}
	net.game_changed.emit()


func return_lobby() -> void:
	if multiplayer.is_server() and phase == "over":
		net._return_to_lobby()
		net._publish()
		net.status_changed.emit("Everyone is here! Ready for another shift.")
