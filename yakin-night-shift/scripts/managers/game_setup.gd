extends RefCounted

# Only the trusted host creates this object. Never pass it to an RPC.
const FOODS := [
	"Onigiri", "Melon pan", "Pudding", "Instant ramen",
	"Dango", "Egg sandwich", "Fried chicken", "Strawberry mochi"
]

var blackout = preload("res://scripts/managers/blackout.gd").new()
var tasks
var roles := {}
var special: String
var employee: int
var order: Array
var ready_players := {}


func _init(ids: Array) -> void:
	var deck := ["Employee", "Yokai"]
	while deck.size() < ids.size():
		deck.append("Human Customer")
	deck.shuffle()
	for i in ids.size():
		roles[ids[i]] = deck[i]
		if deck[i] == "Employee":
			employee = ids[i]

	tasks = preload("res://scripts/managers/task_manager.gd").new(roles)
	special = FOODS.pick_random()
	# Shuffle independently so seat position gives no clue about the role.
	order = ids.duplicate()
	order.shuffle()


func card_for(id: int) -> Dictionary:
	var card := {"role": roles[id]}
	if roles[id] != "Yokai":
		card["special"] = special
	return card
