extends RefCounted

const PER_PLAYER := 3
var required := 0  # Fixed at the deal, including work later completed by ghosts.
const JOBS := {
	"Checkout": ["Scan Products", "Scan the items at the register."],
	"Snack Aisles": ["Restock Shelves", "Sort the snacks onto their shelves."],
	"Drinks Section": ["Organize Beverages", "Group matching drinks in the fridge."],
	"Storage Room": ["Count Inventory", "Check the delivery box totals."],
	"Restroom": ["Clean the Restroom", "Wipe down the sink and mirrors."],
	"Entrance": ["Organize Shopping Baskets", "Return the baskets to their stack."],
	"Staff Room": ["Security Check", "Review the overnight security report."]
}

# Only the host keeps this ledger. Elimination preserves ownership and progress.
var jobs := {}
var completed := 0


func _init(roles: Dictionary) -> void:
	for player in roles:
		if roles[player] != "Yokai":
			required += PER_PLAYER
		var rooms := JOBS.keys()
		if roles[player] != "Employee":
			rooms.erase("Staff Room")
		rooms.shuffle()
		for room in rooms.slice(0, PER_PLAYER):
			var id := jobs.size() + 1
			jobs[id] = {"owner": player, "room": room, "done": false, "fake": roles[player] == "Yokai"}


func personal(player: int) -> Dictionary:
	var result := {}
	for id in jobs:
		var job: Dictionary = jobs[id]
		if job.owner == player:
			result[id] = {"room": job.room, "done": job.done}
	return result


func pending(player: int, room: String) -> bool:
	for job in jobs.values():
		if job.owner == player and job.room == room and not job.done:
			return true
	return false


func complete(player: int, room: String, id: int) -> bool:
	if not jobs.has(id):
		return false
	var job: Dictionary = jobs[id]
	if job.owner != player or job.room != room or job.done:
		return false
	job.done = true
	if not job.fake:
		completed += 1
	return true
