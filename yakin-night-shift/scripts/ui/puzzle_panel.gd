extends PanelContainer

const Tasks = preload("res://scripts/managers/task_manager.gd")
var sessions
var title := Label.new()
var timer := Label.new()
var prompt := Label.new()
var detail := Label.new()
var progress := ProgressBar.new()
var grid := GridContainer.new()
var feedback := Label.new()
var skip := Button.new()


func bind(source) -> void:
	sessions = source
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("331f48")
	panel.set_corner_radius_all(20)
	panel.set_content_margin_all(22)
	panel.set_border_width_all(3)
	panel.border_color = Color("ffbad6")
	add_theme_stylebox_override("panel", panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	box.custom_minimum_size.x = 420
	add_child(box)
	for node in [title, timer, prompt, detail, grid, progress, feedback, skip]:
		box.add_child(node)
		if node is Label:
			node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.modulate = Color("ffbad6")
	detail.add_theme_font_size_override("font_size", 20)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	progress.modulate = Color("a0ffdc")
	skip.text = "Skip Task"
	skip.pressed.connect(func(): sessions.act(0, true))
	sessions.changed.connect(refresh)
	hide()


func _process(_delta: float) -> void:
	if visible:
		var seconds := maxi(0, ceili((sessions.local_end - Time.get_ticks_msec()) / 1000.0))
		timer.text = "%s   /   %ds" % [sessions.view.room, seconds]
		timer.modulate = Color("ff92b5") if seconds <= 5 else Color("a0f6d2")


func refresh() -> void:
	for node in grid.get_children():
		grid.remove_child(node)
		node.queue_free()
	var v: Dictionary = sessions.view
	visible = not v.is_empty()
	if not visible:
		title.text = ""
		prompt.text = ""
		detail.text = ""
		feedback.text = ""
		return
	title.text = ("Ghost shift   /   " if v.ghost else "") + Tasks.JOBS[v.room][0]
	prompt.text = v.prompt
	detail.text = v.detail
	detail.visible = not v.detail.is_empty()
	progress.max_value = v.total
	progress.value = v.done
	feedback.text = "%d / %d    %s" % [v.done, v.total, v.feedback]
	grid.columns = 2 if v.buttons.size() == 4 else 3
	if v.room == "Storage Room":
		grid.columns = 4
		for count in range(1, 13):
			_button(str(count), count, false)
	else:
		for i in v.buttons.size():
			_button(v.buttons[i], i, v.locked)


func _button(caption: String, action: int, locked: bool) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(94, 43)
	button.disabled = locked or caption.is_empty()
	button.modulate = Color("ffe0ef") if not button.disabled else Color("9779a9")
	button.pressed.connect(sessions.act.bind(action))
	grid.add_child(button)
