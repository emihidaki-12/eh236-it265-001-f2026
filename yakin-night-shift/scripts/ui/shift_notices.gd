extends VBoxContainer

# Two short, independent messages so the next round never hides an elimination.
var labels := []
var until := [0, 0]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -344
	offset_right = 156
	offset_top = 55
	for tint in [Color("ffbad6"), Color("a0f6d2")]:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", tint)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("291839f5")
		style.set_corner_radius_all(10)
		style.set_content_margin_all(8)
		label.add_theme_stylebox_override("normal", style)
		add_child(label)
		labels.append(label)
		label.hide()


func post(text: String, announcement: bool) -> void:
	var index := 0 if announcement else 1
	labels[index].text = text
	labels[index].show()
	until[index] = Time.get_ticks_msec() + 4000


func clear() -> void:
	for label in labels:
		label.hide()
		label.text = ""


func _process(_delta: float) -> void:
	for i in labels.size():
		if labels[i].visible and Time.get_ticks_msec() >= until[i]:
			labels[i].hide()
