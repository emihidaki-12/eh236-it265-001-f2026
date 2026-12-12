extends VBoxContainer

const OBJECTIVES := {
	"Employee": "Stay alive and help identify the yokai. Your role is public.",
	"Human Customer": "Protect the employee and identify the yokai without giving away the special.",
	"Yokai": "Blend in with the customers and eliminate the employee."
}


func reveal(card: Dictionary, employee_name: String) -> void:
	$Heading.text = "PRIVATE ROLE   /   Employee: " + employee_name
	$Role.text = card.role
	$Objective.text = OBJECTIVES[card.role]
	$Special.visible = card.has("special")
	if $Special.visible:
		$Special.text = "Today's Special: " + card.special
	$Ready.disabled = false
	$Ready.show()
	$Order.hide()
	show()
	$Ready.grab_focus()


func show_round(players: Dictionary, order: Array, employee: int, local_id: int) -> void:
	$Ready.hide()
	$Heading.text = "Round 1   /   Active: " + str(players[order[0]])
	var rows := PackedStringArray(["TURN ORDER"])
	for i in order.size():
		var id: int = order[i]
		var row := "%d.  %s" % [i + 1, players[id]]
		if id == employee:
			row += "  (Employee)"
		if id == local_id:
			row += "  (You)"
		rows.append(row)
	$Order.text = "\n".join(rows)
	$Order.show()


func clear_game() -> void:
	hide()
	for label in [$Heading, $Order, $Role, $Objective, $Special]:
		label.text = ""
