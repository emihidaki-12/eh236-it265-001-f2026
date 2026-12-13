extends SceneTree

# Exercise the real panel and audio controls without starting a network session.
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var menu = preload("res://scenes/menus/main_menu.tscn").instantiate()
	root.add_child(menu)
	var sound = menu.audio
	assert(sound.sounds.is_empty())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	sound._input(click)
	assert(sound.sounds.size() == 10)
	for key in sound.sounds:
		assert(sound.sounds[key].get_length() > 0)
		sound.play(key)
		await create_timer(0.1).timeout
	sound.volume.value = 80
	sound.mute.button_pressed = true
	assert(sound.voices[0].volume_db <= -90)
	var panel = menu.puzzle_view
	for room in panel.Tasks.JOBS:
		var job = preload("res://scripts/managers/puzzle.gd").new(room, 1, 1, false, Time.get_ticks_msec() + 20000)
		menu.network.puzzles._receive(job.display(), "")
		await create_timer(0.08).timeout
		print(room, " ", panel.size)
		if panel.size.x > 550 or panel.size.y > 540:
			push_error("Puzzle bounds: " + room)
			quit(1)
			return
	print("PASS illustrated panels, audio gate, ten cues, volume and mute")
	quit()
