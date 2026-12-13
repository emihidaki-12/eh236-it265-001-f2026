extends Node

signal changed
const Puzzle = preload("res://scripts/managers/puzzle.gd")
@onready var net = get_parent()
var attempts := {} # Host only, keyed by player.
var serial := 0
var view := {}
var local_end := 0
var notice := ""


func reset() -> void:
	attempts.clear()
	view = {}
	notice = ""
	local_end = 0
	changed.emit()


func start_living(player: int, room: String) -> void:
	for id in net.setup.tasks.personal(player):
		var job = net.setup.tasks.jobs[id]
		if job.room == room and not job.done:
			_open(player, id, false, net.clock.deadline)
			return


func travel(id: int) -> void:
	if multiplayer.is_server():
		_visit(net.shift_id, id)
	else:
		_visit.rpc_id(1, net.shift_id, id)


@rpc("any_peer", "call_remote", "reliable")
func _visit(shift: int, id: int) -> void:
	if not multiplayer.is_server() or net.board == null or net.meeting.phase == "over":
		return
	var player := multiplayer.get_remote_sender_id()
	if player == 0:
		player = 1
	if shift != net.shift_id or net.board.locations.has(player) or attempts.has(player):
		return
	var job: Dictionary = net.setup.tasks.jobs.get(id, {})
	if job.is_empty() or job.owner != player or job.done or job.fake or job.room == "Staff Room":
		return
	# Ghosts warp directly to a private room. No public position or turn changes.
	_open(player, id, true, Time.get_ticks_msec() + net.clock.durations.task)


func _open(player: int, id: int, ghost: bool, end: int) -> void:
	serial += 1
	var room: String = net.setup.tasks.jobs[id].room
	attempts[player] = Puzzle.new(room, id, serial, ghost, end)
	_notify(player, attempts[player].display(), "")


func _notify(player: int, data: Dictionary, result: String) -> void:
	if player == 1:
		_receive(data, result)
	else:
		_receive.rpc_id(player, data, result)


@rpc("authority", "call_remote", "reliable")
func _receive(data: Dictionary, result: String) -> void:
	view = data
	notice = result
	local_end = Time.get_ticks_msec() + data.get("left", 0)
	changed.emit()


func act(value: int, skip := false) -> void:
	if view.is_empty():
		return
	if multiplayer.is_server():
		_accept(1, net.shift_id, view.token, view.rev, value, skip)
	else:
		_request.rpc_id(1, net.shift_id, view.token, view.rev, value, skip)


@rpc("any_peer", "call_remote", "reliable")
func _request(shift: int, token: int, rev: int, value: int, skip: bool) -> void:
	if multiplayer.is_server():
		_accept(multiplayer.get_remote_sender_id(), shift, token, rev, value, skip)


func _accept(player: int, shift: int, token: int, rev: int, value: int, skip: bool) -> void:
	if net.board == null or shift != net.shift_id or net.meeting.phase == "over":
		return
	var attempt: Puzzle = attempts.get(player)
	if attempt == null or token != attempt.token or rev != attempt.revision:
		return
	if Time.get_ticks_msec() >= attempt.deadline:
		return
	var job = net.setup.tasks.jobs[attempt.job]
	if job.owner != player or job.done or job.room != attempt.room:
		return
	if attempt.ghost:
		if net.board.locations.has(player) or job.fake:
			return
	elif not net.clock.accepts("task") or player != net.active_id() or net.board.locations.get(player) != attempt.room:
		return
	if not skip and not attempt.play(value):
		_notify(player, attempt.display(), "")
		return
	if not skip:
		if not net.setup.tasks.complete(player, attempt.room, attempt.job):
			return
		net._send_list(player)
	attempts.erase(player)
	_notify(player, {}, "Skipped • still pending" if skip else "Task complete!")
	if not skip and net.meeting.check_victory():
		return
	if not attempt.ghost:
		net._after_task(player)


func expire(player: int) -> void:
	if attempts.erase(player):
		net.events.penalty(player, "Task timeout")
		_notify(player, {}, "Time up • still pending")


func _process(_delta: float) -> void:
	for player in attempts.keys():
		var attempt: Puzzle = attempts[player]
		if attempt.ghost and Time.get_ticks_msec() >= attempt.deadline:
			expire(player)
		elif attempt.tick():
			_notify(player, attempt.display(), "")
