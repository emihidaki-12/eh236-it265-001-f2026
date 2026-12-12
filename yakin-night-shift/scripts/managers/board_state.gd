extends RefCounted

# List each doorway once. Both directions use the same edge.
const LINKS := [
	["Staff Room", "Checkout"], ["Storage Room", "Snack Aisles"],
	["Restroom", "Drinks Section"], ["Checkout", "Snack Aisles"],
	["Snack Aisles", "Drinks Section"], ["Entrance", "Checkout"],
	["Entrance", "Snack Aisles"], ["Entrance", "Drinks Section"]
]

var questions = preload("res://scripts/managers/questions.gd").new()
var locations := {}
var turn := 0
var moved := false
var blackout := false
var result := ""
# Local acknowledgement and private cooldown for the UI.
var submitted := false
var cooldown := false


func spawn(order: Array, employee: int) -> void:
	for id in order:
		locations[id] = "Checkout" if id == employee else "Entrance"


func destinations(id: int, employee: int) -> Array:
	var result := []
	if moved or questions.asked_turn == turn:
		return result
	for link in LINKS:
		if locations[id] in link:
			var other: String = link[1] if link[0] == locations[id] else link[0]
			if other != "Staff Room" or id == employee:
				result.append(other)
	return result


func must_leave(id: int) -> bool:
	# Starting a turn here means the previous round ended here.
	return locations[id] == "Staff Room" and not moved


func round_number(count: int) -> int:
	return 1 + floori(float(turn) / count)
