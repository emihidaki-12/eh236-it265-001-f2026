extends SceneTree

const Puzzle = preload("res://scripts/managers/puzzle.gd")
const Tasks = preload("res://scripts/managers/task_manager.gd")
var failed := false


func check(condition: bool, room: String) -> void:
	if not condition:
		push_error(room)
		failed = true


func _initialize() -> void:
	for room in Tasks.JOBS:
		for trial in 20:
			var p := Puzzle.new(room, 1, trial, false, Time.get_ticks_msec() + 20000)
			check(not p.play(-1) and not p.play(999) and p.done == 0, room)
			match room:
				"Checkout", "Restroom":
					var first := -1
					for i in p.buttons.size():
						if p.buttons[i] != "":
							if first == -1:
								first = i
							check(p.play(i) == (p.done == p.total), room)
							check(not p.play(i), room)
				"Entrance":
					var stack := p.buttons.find("Stack")
					check(not p.play(stack), room)
					for i in 3:
						check(not p.play(p.buttons.find("Basket")), room)
						check(not p.play(p.buttons.find("Basket")), room)
						check(p.play(stack) == (i == 2), room)
				"Snack Aisles", "Drinks Section":
					for i in 4:
						check(not p.play((p.answers[i] + 1) % 4) and p.done == i, room)
						check(p.play(p.answers[i]) == (i == 3), room)
				"Storage Room":
					var product: String = p.instruction.split(" ")[1].trim_suffix(".")
					var quantity := p.items.count(product)
					check(not p.play(quantity + 1) and p.play(quantity), room)
				"Staff Room":
					check(not p.play(p.answers[0]) and p.done == 0, room)
					p.unlock = 0
					p.tick()
					p.play(p.answers[0])
					p.play((p.answers[1] + 1) % 4)
					check(p.preview and p.done == 0, room)
					p.unlock = 0
					p.tick()
					for i in 4:
						check(p.play(p.answers[i]) == (i == 3), room)
			check(p.done == p.total and not p.play(0), room)
		print("Checked ", room)
	print("FAIL" if failed else "PASS seven randomized puzzles and retries")
	quit(1 if failed else 0)
