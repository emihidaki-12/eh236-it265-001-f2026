extends VBoxContainer

# Two short, independent messages so the next round never hides an elimination.
var mascot = preload("res://assets/pixels.gd").new("", 64)
var labels := []
var until := [0, 0]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -550
	offset_right = 180
	offset_top = 1
	add_child(mascot)
	mascot.hide()
	for tint in [Color("ffbad6"), Color("a0f6d2")]:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 15)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", tint)
		var style := StyleBoxFlat.new()
		style.border_width_left = 5
		style.border_color = tint
		style.bg_color = Color("291839f5")
		style.set_corner_radius_all(10)
		style.set_content_margin_all(3)
		label.add_theme_stylebox_override("normal", style)
		add_child(label)
		labels.append(label)
		label.hide()


func post(text: String, announcement: bool) -> void:
	var index := 0 if announcement else 1
	labels[index].text = text
	labels[index].show()
	labels[index].modulate.a = 0.25
	create_tween().tween_property(labels[index], "modulate:a", 1.0, 0.18)
	if not announcement:
		mascot.hide()
		for event in ["Cursed Onigiri", "Ramen Possession", "Haunted Receipt"]:
			if event in text:
				mascot.subject = event
				mascot.show()
				mascot.queue_redraw()
	until[index] = Time.get_ticks_msec() + 4000


func clear() -> void:
	mascot.hide()
	for label in labels:
		label.hide()
		label.text = ""


func _process(_delta: float) -> void:
	for i in labels.size():
		if labels[i].visible and Time.get_ticks_msec() >= until[i]:
			labels[i].hide()
			if i == 1:
				mascot.hide()
