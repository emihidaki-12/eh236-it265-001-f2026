extends RefCounted

const EVENTS := [
	"Cursed Onigiri — Congratulations! You're Today's Special!",
	"Ramen Possession — Your soul is trapped in instant noodles!",
	"Haunted Receipt — Your existence has been refunded!"
]

# Only GameSetup on the host owns an instance. Zero means PASS.
var choices := {}
var last_haunt := -1


static func targets(locations: Dictionary, actor: int) -> Array:
	var result := []
	if not locations.has(actor) or locations[actor] == "Staff Room":
		return result
	for id in locations:
		if id != actor and locations[id] == locations[actor]:
			result.append(id)
	return result


func accept(id: int, target: int, roles: Dictionary, locations: Dictionary, night: int) -> bool:
	if not locations.has(id) or choices.has(id):
		return false
	if target != 0:
		if roles[id] != "Yokai" or night == last_haunt + 1:
			return false
		if target not in targets(locations, id) or roles[target] == "Yokai":
			return false
	choices[id] = target
	return true


func resolve(night: int, living: Dictionary) -> int:
	var victim := 0
	for target in choices.values():
		if target in living:
			victim = target
			last_haunt = night
	choices.clear()
	return victim
