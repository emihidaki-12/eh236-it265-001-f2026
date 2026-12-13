extends PanelContainer

const Tasks = preload("res://scripts/managers/task_manager.gd")
const Pixels = preload("res://assets/pixels.gd")
var illustration := Pixels.new("", 79)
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
	panel.set_content_margin_all(13)
	panel.set_border_width_all(3)
	panel.border_color = Color("ffbad6")
	add_theme_stylebox_override("panel", panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.custom_minimum_size.x = 420
	add_child(box)
	for node in [title, timer, illustration, prompt, detail, grid, progress, feedback, skip]:
		box.add_child(node)
		if node is Label:
			node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.modulate = Color("ffbad6")
	detail.add_theme_font_size_override("font_size", 17)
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
	illustration.subject = v.room
	illustration.cast = [6] if v.ghost else []
	illustration.queue_redraw()
	title.text = ("Ghost shift   /   " if v.ghost else "") + Tasks.JOBS[v.room][0]
	prompt.text = v.prompt
	detail.text = v.detail.trim_suffix("\n")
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
	button.custom_minimum_size = Vector2(108, 41)
	var room: String = sessions.view.room
	var paint: Color = Pixels.PAINT[action % 5]
	var skin := StyleBoxFlat.new()
	skin.bg_color = Pixels.PLUM
	skin.set_corner_radius_all(6)
	skin.border_color = paint
	skin.border_width_bottom = 4
	button.add_theme_stylebox_override("normal", skin)
	if caption != "" and room in ["Checkout", "Drinks Section", "Snack Aisles", "Restroom", "Entrance"]:
		button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		skin.content_margin_right = 7
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_constant_override("h_separation", 5)
		button.draw.connect(_item.bind(button, room, action, caption))
	button.disabled = locked or caption.is_empty()
	button.modulate = Color.WHITE if not button.disabled or locked else Color("9779a9")
	button.pressed.connect(sessions.act.bind(action))
	grid.add_child(button)
	if room == "Restroom" and caption == "" and sessions.view.done > 0:
		# A short shine on clean tiles, with no change to the click targets.
		button.modulate = Pixels.MINT
		button.create_tween().tween_property(button, "modulate", Color("9779a9"), 0.3)

func _item(button: Button, room: String, action: int, caption: String) -> void:
	if room == "Restroom":
		for i in 4:
			Pixels.box(button, 9 + (i * 7) % 15, 11 + (i * 11) % 19, 9, 8, Pixels.TAN)
	elif room == "Entrance":
		for i in (3 if caption == "Stack" else 1):
			Pixels.box(button, 7, 14 + 5 * i, 22, 4, Pixels.ROSE)
			Pixels.box(button, 9, 18 + 5 * i, 18, 8, Pixels.PINK)
	else:
		button.draw_set_transform(Vector2(9, 11), 0, Vector2.ONE * 2.5)
		Pixels.product(button, 0, 0, action, room == "Drinks Section")
		button.draw_set_transform(Vector2.ZERO)
