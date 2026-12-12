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

	show()
	$Ready.grab_focus()


func clear_game() -> void:
	hide()
	for label in [$Heading, $Role, $Objective, $Special]:
		label.text = ""
