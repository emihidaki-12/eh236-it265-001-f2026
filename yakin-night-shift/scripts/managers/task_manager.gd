extends RefCounted

const PER_PLAYER := 3
const REQUIRED := PER_PLAYER * 4
const JOBS := {
	"Checkout": ["Scan Products", "Scan the items at the register."],
	"Snack Aisles": ["Restock Shelves", "Sort the snacks onto their shelves."],
	"Drinks Section": ["Organize Beverages", "Group matching drinks in the fridge."],
	"Storage Room": ["Count Inventory", "Check the delivery box totals."],
	"Restroom": ["Clean the Restroom", "Wipe down the sink and mirrors."],
	"Entrance": ["Organize Shopping Baskets", "Return the baskets to their stack."],
	"Staff Room": ["Security Check", "Review the overnight security report."]
}

# Only the host keeps this ledger. Ownership changes never create new work.
var jobs := {}
var completed := 0


func _init(roles: Dictionary) -> void:
	for player in roles:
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


func redistribute(out: int, living: Dictionary, roles: Dictionary) -> Array:
	var changed := []
	var load_by_player := {}
	for player in living:
		if roles[player] != "Yokai":
			load_by_player[player] = 0
	for job in jobs.values():
		if not job.done and load_by_player.has(job.owner):
			load_by_player[job.owner] += 1

	for job in jobs.values():
		if job.owner != out or job.done or job.fake:
			continue
		# Assign to the smallest remaining workload, randomizing ties.
		var candidates := load_by_player.keys()
		candidates.shuffle()
		var recipient := 0
		for player in candidates:
			if job.room == "Staff Room" and roles[player] != "Employee":
				continue
			if recipient == 0 or load_by_player[player] < load_by_player[recipient]:
				recipient = player
		if recipient != 0:
			job.owner = recipient
			load_by_player[recipient] += 1
			if recipient not in changed:
				changed.append(recipient)
	if not changed.is_empty():
		changed.append(out)
	return changed
