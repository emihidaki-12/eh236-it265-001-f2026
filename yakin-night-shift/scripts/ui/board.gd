extends HBoxContainer


const Blackout = preload("res://scripts/managers/blackout.gd")
var last_result_turn := 0
const Tasks = preload("res://scripts/managers/task_manager.gd")
var readiness = preload("res://scripts/ui/readiness.gd").new()
var displayed := 0


func bind(net) -> void:
	var spirit = preload("res://assets/pixels.gd").new("blackout", 70)
	$Map/Store/Dark.add_child(spirit)
	spirit.set_anchors_preset(Control.PRESET_CENTER)
	spirit.position = Vector2(378, 156)
	for label in [$Map/Logs/History, $Map/Logs/Tasks]:
		var surface := StyleBoxFlat.new()
		surface.bg_color = Color("493458")
		surface.set_content_margin_all(4)
		surface.set_corner_radius_all(6)
		label.add_theme_stylebox_override("normal", surface)
		label.custom_minimum_size.y = 94
		label.add_theme_constant_override("line_separation", 0)
	$Panel/Order.add_theme_constant_override("line_spacing", 2)
	$Panel/Hint.add_theme_color_override("font_color", Color("ffe29a"))
	var timer = preload("res://scripts/ui/countdown.gd").new()
	timer.bind(net.clock)
	$Panel.add_child(timer)
	$Panel.move_child(timer, 1)
	$Panel.add_child(readiness)
	$Panel.move_child(readiness, 2)
	$Panel/Job/Travel.pressed.connect(func():
		if $Panel/Job/Picker.selected >= 0:
			net.puzzles.travel($Panel/Job/Picker.get_selected_id())
	)
	net.puzzles.changed.connect(func():
		if net.board != null and visible and net.puzzles.view.is_empty() and net.puzzles.notice != "":
			refresh(net)
	)
	$Panel/Night/Pass.pressed.connect(net.submit_blackout)
	$Panel/Night/Haunt.pressed.connect(func():
		net.submit_blackout($Panel/Night/Targets.get_selected_id())
	)
	$Panel/Ask.pressed.connect(_ask.bind(net))
	$Panel/Binary/Yes.pressed.connect(net.submit_answer.bind("Yes"))
	$Panel/Binary/No.pressed.connect(net.submit_answer.bind("No"))
	$Panel/Submit.pressed.connect(_submit.bind(net))
	$Panel/Answer.text_changed.connect(func(value: String):
		$Panel/Submit.disabled = value.strip_edges().is_empty()
	)
	$Map/Store.destination_selected.connect(net.request_move)
	$Panel/Stay.pressed.connect(net.stay)
	$Panel/Leave.pressed.connect(net.leave)


func refresh(net) -> void:
	var me := multiplayer.get_unique_id()
	var active: int = net.active_id()
	var mine := active == me
	var state = net.board
	var event: String = net.events.current
	var title := "YAKIN" if event.is_empty() else event
	$Panel/Heading.text = "R%d  /  %s" % [state.round_number(net.match_size), title]
	$Panel/Heading.add_theme_font_size_override("font_size", 20)
	$Panel/Heading.tooltip_text = net.events.DESCRIPTIONS.get(event, "")
	$Panel/Active.text = "Active: " + net.players.get(active, "")
	var rows := PackedStringArray(["TURN ORDER   •   %d/%d living" % [state.locations.size(), net.match_size]])
	for i in net.turn_order.size():
		var id: int = net.turn_order[i]
		var marker := ">" if id == active else " "
		var badge := "EMP " if id == net.employee_id else ""
		if not state.locations.has(id):
			badge += "OUT "
		if id == me:
			badge += "YOU "
		rows.append("%s %d   %s%s" % [marker, i + 1, badge, net.players[id]])
	$Panel/Order.text = "\n".join(rows)
	$Panel/Order.tooltip_text = $Panel/Order.text
	$Panel/Private.text = "Your role: " + net.card.role
	if net.card.has("special"):
		$Panel/Private.text += "\nToday's Special: " + net.card.special
	if not net.events.clue.is_empty():
		$Panel/Private.text += "\n" + net.events.clue
	$Panel/Location.text = "Location: " + state.locations[me] if state.locations.has(me) else "Eliminated  /  Spectating"
	$Panel/Stay.disabled = not mine or state.moved or state.must_leave(me)
	if not mine:
		$Panel/Hint.text = "Waiting for " + net.players.get(active, "") + " to finish."
	elif state.must_leave(me):
		$Panel/Hint.text = "Your turn! Leave the Staff Room. You cannot stay."
	else:
		$Panel/Hint.text = "Your turn! Move to a mint room or select Stay."
	_update_questions(net, me, mine)
	$Map/Store.refresh(net, me)
	_refresh_night(net, me)
	_refresh_tasks(net, me)


func clear_board() -> void:
	$Panel/Job/Picker.clear()
	$Map/Logs/Tasks.clear()
	$Map/Store.marked.clear()
	last_result_turn = 0
	$Panel/Night/Targets.clear()
	$Panel/Night/Note.text = ""
	displayed = 0
	$Map/Logs/History.clear()
	$Map/Logs/History.add_text("INTERACTION HISTORY   /   Public answers\n")
	$Panel/Answer.clear()
	$Panel/Submit.disabled = true
	$Panel/Card.text = ""
	$Panel/Private.text = ""
	$Map/Store.positions = {}
	$Map/Store.valid = []
	hide()


func _ask(net) -> void:
	if $Panel/Target.selected >= 0:
		net.ask_question($Panel/Target.get_selected_id())


func _submit(net) -> void:
	net.submit_answer($Panel/Answer.text)


func _update_questions(net, me: int, mine: bool) -> void:
	var state = net.board
	var q = state.questions
	var pending: bool = q.target != 0
	var answering: bool = q.target == me
	var can_ask: bool = mine and net.clock.phase == "selection"
	$Panel/Order.visible = not pending
	$Panel/Target.clear()
	if can_ask:
		for id in q.eligible(state, me):
			$Panel/Target.add_item(net.players[id], id)
	$Panel/Target.visible = can_ask and $Panel/Target.item_count > 0
	$Panel/Ask.visible = can_ask
	$Panel/Ask.disabled = not $Panel/Target.visible
	$Panel/Ask.text = "Ask Question" if $Panel/Target.visible else "No one nearby"
	$Panel/Card.visible = pending
	$Panel/Card.text = q.prompt
	var binary: bool = net.events.current == net.events.BINARY
	$Panel/Binary.visible = answering and binary
	$Panel/Answer.visible = answering and not binary
	$Panel/Submit.visible = answering and not binary
	if not answering:
		$Panel/Submit.disabled = true
		$Panel/Answer.clear()
	if pending:
		$Panel/Stay.disabled = true
		$Panel/Hint.text = "Waiting for answer from " + net.players[q.target]
		if answering and binary:
			$Panel/Hint.text = "Choose Yes or No. Your answer is public."
		elif answering:
			$Panel/Hint.text = "Your answer will be public. Avoid naming the special."
			$Panel/Answer.grab_focus()
	elif can_ask:
		$Panel/Hint.text = "Choose a nearby player. A question is required."
	elif net.clock.phase == "selection":
		$Panel/Hint.text = net.players[net.active_id()] + " is choosing a player."

	# Plain text prevents player input from changing history formatting.
	while displayed < q.history.size():
		var entry: Dictionary = q.history[displayed]
		$Map/Logs/History.add_text("Round %d   /   %s to %s     %s\n%s\n\n" % [
			entry.round, entry.asker, entry.respondent, entry.question, entry.answer])
		displayed += 1


func _refresh_night(net, me: int) -> void:
	var state = net.board
	var dark: ColorRect = $Map/Store/Dark
	if state.blackout and not dark.visible:
		var flicker := dark.create_tween()
		dark.modulate.a = 0.3
		for opacity in [0.85, 0.52, 1.0]:
			flicker.tween_property(dark, "modulate:a", opacity, 0.15)
	dark.visible = state.blackout
	$Panel/Night.visible = state.blackout
	$Panel/Stay.visible = net.clock.phase == "movement"
	$Panel/Stay.disabled = state.blackout or $Panel/Stay.disabled
	$Panel/Night/Targets.clear()
	if state.result != "" and last_result_turn != state.round_number(net.match_size):
		last_result_turn = state.round_number(net.match_size)
		$Map/Logs/History.add_text(net.meeting.tally.replace("\n", "  /  ") + "\n")
		$Map/Logs/History.add_text("Midnight   /   %s\n\n" % state.result)

	if not state.blackout:
		return
	$Panel/Order.hide()
	$Panel/Active.text = "Midnight Blackout"
	$Panel/Hint.text = "The lights suddenly go out... Something supernatural is happening inside the konbini."
	var alive: bool = state.locations.has(me)
	var choosing: bool = alive and not state.submitted
	$Panel/Night/Pass.visible = choosing
	$Panel/Night/Haunt.hide()
	$Panel/Night/Targets.hide()
	var note := "Private action  /  Select PASS."
	if not alive:
		note = "Spectating the blackout."
	elif state.submitted:
		note = "Action saved. Waiting for everyone..."
	elif net.card.role == "Yokai":
		if state.cooldown:
			note = "Haunt is cooling down. Pass this blackout."
		else:
			var targets := Blackout.targets(state.locations, me)
			note = "No eligible targets. Pass this blackout."
			if not targets.is_empty():
				note = "Haunt available. Choose a target or pass."
				for id in targets:
					$Panel/Night/Targets.add_item(net.players[id], id)
				$Panel/Night/Targets.show()
				$Panel/Night/Haunt.show()
	$Panel/Night/Note.text = note


func _refresh_tasks(net, me: int) -> void:
	readiness.refresh(net.readiness, net.required_tasks)
	var ghost: bool = not net.board.locations.has(me)
	$Panel/Job.visible = false
	$Panel/Job/Picker.clear()
	var rows := PackedStringArray()
	var done := 0
	for id in net.my_tasks:
		var job: Dictionary = net.my_tasks[id]
		var title: String = Tasks.JOBS[job.room][0]
		var status := "Pending"
		if job.done:
			status = "Done"
			done += 1
		elif ghost:
			$Panel/Job/Picker.add_item("%s  /  %s" % [job.room, title], id)
		rows.append("%s   %s  ·  %s  #%d" % [status, job.room, title, id])
	var fake := "   FAKE" if net.card.role == "Yokai" else ""
	$Map/Logs/Tasks.text = "YOUR SHIFT TASKS%s   %d/%d\n%s" % [
		fake, done, rows.size(), "\n".join(rows)]
	if net.puzzles.notice != "":
		$Map/Logs/Tasks.text = net.puzzles.notice + "\n" + $Map/Logs/Tasks.text
	$Panel/Job.visible = ghost and $Panel/Job/Picker.item_count > 0
	if ghost:
		$Panel/Order.hide()
		$Panel/Hint.text = "Ghost shift • Travel privately to an unfinished task." if $Panel/Job.visible else "All ghost tasks finished."
	elif net.clock.phase == "task":
		$Panel/Hint.text = "Waiting for the next phase."
