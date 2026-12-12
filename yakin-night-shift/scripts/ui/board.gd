extends HBoxContainer


func bind(net) -> void:
	$Store.destination_selected.connect(net.request_move)
	$Panel/End.pressed.connect(net.end_turn)
	$Panel/Leave.pressed.connect(net.leave)


func refresh(net) -> void:
	var me := multiplayer.get_unique_id()
	var active: int = net.active_id()
	var mine := active == me
	var state = net.board
	$Panel/Heading.text = "YAKIN   /   Round %d" % state.round_number(net.CAPACITY)
	$Panel/Active.text = "Active: " + net.players[active]
	var rows := PackedStringArray(["TURN ORDER"])
	for i in net.turn_order.size():
		var id: int = net.turn_order[i]
		var marker := ">" if id == active else " "
		var badge := "EMP " if id == net.employee_id else ""
		if id == me:
			badge += "YOU "
		rows.append("%s %d   %s%s" % [marker, i + 1, badge, net.players[id]])
	$Panel/Order.text = "\n".join(rows)
	$Panel/Order.tooltip_text = $Panel/Order.text
	$Panel/Private.text = "Your role: " + net.card.role
	if net.card.has("special"):
		$Panel/Private.text += "\nToday's Special: " + net.card.special
	$Panel/Location.text = "Location: " + state.locations[me]
	$Panel/End.disabled = not mine or state.must_leave(me)
	if not mine:
		$Panel/Hint.text = "Waiting for " + net.players[active] + " to finish."
	elif state.must_leave(me):
		$Panel/Hint.text = "Your turn! Leave the Staff Room before ending your turn."
	elif state.moved:
		$Panel/Hint.text = "Your turn! Move used. End your turn when ready."
	else:
		$Panel/Hint.text = "Your turn! Click a mint room to move or end your turn to stay."
	$Store.refresh(net, me)


func clear_board() -> void:
	$Panel/Private.text = ""
	$Store.positions = {}
	$Store.valid = []
	hide()
