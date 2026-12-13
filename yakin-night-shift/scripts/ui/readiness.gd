extends VBoxContainer

const Tasks = preload("res://scripts/managers/task_manager.gd")
var caption := Label.new()
var bar := ProgressBar.new()


func _ready() -> void:
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.modulate = Color("ffbad6")
	bar.show_percentage = false
	bar.max_value = Tasks.REQUIRED
	bar.custom_minimum_size.y = 8
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("ffbad6")
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	add_child(caption)
	add_child(bar)


func refresh(count: int) -> void:
	bar.value = count
	caption.text = "Store Readiness   %d/%d   ·   %d%%" % [
		count, Tasks.REQUIRED, roundi(100.0 * count / Tasks.REQUIRED)]
