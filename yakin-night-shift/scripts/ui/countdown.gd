extends VBoxContainer

const LABELS := {
	"movement": "Movement", "task": "Store Task", "selection": "Choose target", "response": "Answer",
	"blackout": "Blackout", "discussion": "Discussion", "voting": "Voting", "results": "Results"
}
var clock
var label := Label.new()
var bar := ProgressBar.new()
var fill := StyleBoxFlat.new()


func bind(source) -> void:
	clock = source
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 29)
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("fill", fill)
	add_child(label)
	add_child(bar)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or clock.duration == 0:
		return
	var seconds := ceili(clock.remaining / 1000.0)
	var color := Color("ff92b5") if seconds <= 5 else Color("a0f6d2")
	label.text = "%s   %ds" % [LABELS.get(clock.phase, clock.phase), seconds]
	label.modulate = color
	fill.bg_color = color
	bar.value = 100.0 * clock.remaining / clock.duration
