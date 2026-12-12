extends HBoxContainer


const Blackout = preload("res://scripts/managers/blackout.gd")
var last_result_turn := 0
var displayed := 0


func bind(net) -> void:
	$Panel/Night/Pass.pressed.connect(net.submit_blackout)
	$Panel/Night/Haunt.pressed.connect(func():
		net.submit_blackout($Panel/Night/Targets.get_selected_id())
	)
	$Panel/Ask.pressed.connect(_ask.bind(net))
	$Panel/Submit.pressed.connect(_submit.bind(net))
	$Panel/Answer.text_changed.connect(func(value: String):
		$Panel/Submit.disabled = value.strip_edges().is_empty()
	)
	$Map/Store.destination_selected.connect(net.request_move)
	$Panel/End.pressed.connect(net.end_turn)
	$Panel/Leave.pressed.connect(net.leave)


func refresh(net) -> void:
	var me := multiplayer.get_unique_id()
	var active: int = net.active_id()
	var mine := active == me
	var state = net.board
	$Panel/Heading.text = "YAKIN   /   Round %d" % state.round_number(net.CAPACITY)
	$Panel/Active.text = "Active: " + net.players.get(active, "")
	var rows := PackedStringArray(["TURN ORDER"])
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
	$Panel/Location.text = "Location: " + state.locations[me] if state.locations.has(me) else "Eliminated  /  Spectating"
	$Panel/End.disabled = not mine or state.must_leave(me)
	if not mine:
		$Panel/Hint.text = "Waiting for " + net.players.get(active, "") + " to finish."
	elif state.must_leave(me):
		$Panel/Hint.text = "Your turn! Leave the Staff Room before ending your turn."
	elif state.moved:
		$Panel/Hint.text = "Your turn! Move used. End your turn when ready."
	else:
		$Panel/Hint.text = "Your turn! Click a mint room to move or end your turn to stay."
	_update_questions(net, me, mine)
	$Map/Store.refresh(net, me)
	_refresh_night(net, me)


func clear_board() -> void:
	last_result_turn = 0
	$Panel/Night/Targets.clear()
	$Panel/Night/Note.text = ""
	displayed = 0
	$Map/History.clear()
	$Map/History.add_text("INTERACTION HISTORY   /   Public answers\n")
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
	var can_ask: bool = mine and q.asked_turn != state.turn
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
	$Panel/Answer.visible = answering
	$Panel/Submit.visible = answering
	if not answering:
		$Panel/Submit.disabled = true
		$Panel/Answer.clear()
	if pending:
		$Panel/End.disabled = true
		$Panel/Hint.text = "Waiting for answer from " + net.players[q.target]
		if answering:
			$Panel/Hint.text = "Your answer will be public. Avoid naming the special."
			$Panel/Answer.grab_focus()
	elif mine and not can_ask:
		$Panel/Hint.text = "Answer received. End your turn when ready."
	elif can_ask and not state.must_leave(me):
		$Panel/Hint.text = "Your turn. Ask or end your turn." if state.moved else "Your turn. Move, ask here or end your turn."

	# Plain text prevents player input from changing history formatting.
	while displayed < q.history.size():
		var entry: Dictionary = q.history[displayed]
		$Map/History.add_text("Round %d   /   %s → %s     %s\n%s\n\n" % [
			entry.round, entry.asker, entry.respondent, entry.question, entry.answer])
		displayed += 1


func _refresh_night(net, me: int) -> void:
	var state = net.board
	$Map/Store/Dark.visible = state.blackout
	$Panel/Night.visible = state.blackout
	$Panel/End.visible = not state.blackout
	$Panel/End.disabled = state.blackout or $Panel/End.disabled
	$Panel/Night/Targets.clear()
	if state.result != "" and last_result_turn != state.round_number(net.CAPACITY):
		last_result_turn = state.round_number(net.CAPACITY)
		$Map/History.add_text(net.meeting.tally.replace("\n", "  /  ") + "\n")
		$Map/History.add_text("Midnight   /   %s\n\n" % state.result)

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
