extends VBoxContainer

const Store = preload("res://scripts/ui/store_map.gd")
const Pixels = preload("res://assets/pixels.gd")
var lineup := Pixels.new("", 68)
var net
var meeting
var readiness = preload("res://scripts/ui/readiness.gd").new()
var title := Label.new()
var subtitle := Label.new()
var timer = preload("res://scripts/ui/countdown.gd").new()
var roster := RichTextLabel.new()
var records := RichTextLabel.new()
var discussion := RichTextLabel.new()
var message := LineEdit.new()
var send := Button.new()
var picker := OptionButton.new()
var submit := Button.new()
var lobby := Button.new()
var leave := Button.new()
var previous := ""


func bind(network) -> void:
	net = network
	meeting = net.meeting
	custom_minimum_size.x = 980
	add_theme_constant_override("separation", 9)
	for label in [title, subtitle]:
		add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color("ffbad6"))
	add_child(lineup)
	lineup.hide()
	timer.bind(net.clock)
	add_child(timer)
	add_child(readiness)
	title.add_theme_font_size_override("font_size", 30)
	var columns := HBoxContainer.new()
	add_child(columns)
	for log_view in [roster, records, discussion]:
		columns.add_child(log_view)
		log_view.custom_minimum_size = Vector2(300, 240)
		log_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var box := StyleBoxFlat.new()
		box.bg_color = Color("412953")
		box.set_corner_radius_all(14)
		box.set_content_margin_all(14)
		log_view.add_theme_stylebox_override("normal", box)
	discussion.scroll_following = true
	message.max_length = 150
	message.placeholder_text = "Share suspicions publicly • 150 characters • one message per second"
	send.text = "Send"
	submit.text = "Submit Vote"
	lobby.text = "Return to Lobby"
	leave.text = "Disconnect"
	picker.fit_to_longest_item = false
	for control in [message, send, picker, submit, lobby, leave]:
		add_child(control)
	message.text_submitted.connect(_send)
	send.pressed.connect(func(): _send(message.text))
	submit.pressed.connect(func(): meeting.vote(picker.get_selected_id()))
	lobby.pressed.connect(meeting.return_lobby)
	leave.pressed.connect(net.leave)


func _send(text: String) -> void:
	if not text.strip_edges().is_empty():
		meeting.send_chat(text)
		message.clear()


func clear_screen() -> void:
	hide()
	previous = ""
	for field in [roster, records, discussion, title, subtitle, message]:
		field.text = ""
	picker.clear()


func refresh() -> void:
	show()
	var me := multiplayer.get_unique_id()
	var alive: bool = net.board.locations.has(me)
	var phase: String = meeting.phase
	var changed := previous != phase
	previous = phase
	var over := phase == "over"
	var voting := phase == "voting"
	var round_no: int = net.board.round_number(net.match_size)
	readiness.refresh(net.readiness, net.required_tasks)
	lineup.visible = over
	title.modulate = Color.WHITE
	if over:
		lineup.cast.clear()
		for id in net.turn_order:
			var style := Pixels.style_for(id, net.employee_id, net.turn_order)
			lineup.cast.append(5 if meeting.finale.roles[id] == "Yokai" else style)
		lineup.queue_redraw()
		title.add_theme_color_override("font_color", Pixels.MINT if meeting.finale.humans else Pixels.PINK)
		for panel in [roster, records, discussion]:
			panel.get_theme_stylebox("normal").bg_color = Color("23404c") if meeting.finale.humans else Color("592849")
	else:
		title.add_theme_color_override("font_color", Pixels.PINK)
		for panel in [roster, records, discussion]:
			panel.get_theme_stylebox("normal").bg_color = Pixels.PLUM
	timer.visible = not over
	message.visible = phase == "discussion" and alive
	send.visible = message.visible
	picker.visible = voting and alive
	submit.visible = picker.visible
	submit.disabled = meeting.voted
	picker.disabled = meeting.voted
	lobby.visible = over and net.is_leader()
	if changed:
		message.clear()
		roster.clear()
		roster.add_text("ROUND %d   /   %d of %d living\n\n" % [round_no, net.board.locations.size(), net.match_size])
		picker.clear()
		picker.add_item("SKIP VOTE", 0)
		for i in net.turn_order.size():
			var id: int = net.turn_order[i]
			var living: bool = net.board.locations.has(id)
			var color: Color = Store.COLORS[i]
			roster.push_color(color)
			roster.add_text(net.players[id] + ("   (You)" if id == me else "") + "\n")
			roster.pop()
			var role := "Employee" if id == net.employee_id else "Customer"
			if over:
				role = meeting.finale.roles[id]
			roster.add_text(role + ("   /   Living" if living else "   /   Eliminated") + "\n\n")
			if voting and living and id != me and id != net.employee_id:
				var swatch := Image.create(16, 16, false, Image.FORMAT_RGBA8)
				swatch.fill(color)
				picker.add_icon_item(ImageTexture.create_from_image(swatch), net.players[id], id)
		records.text = "PUBLIC HISTORY\n\n" + "\n\n".join(meeting.history)
		for entry in net.board.questions.history:
			records.add_text("\n\nR%d   %s to %s\n%s\n%s" % [entry.round, entry.asker, entry.respondent, entry.question, entry.answer])
		records.scroll_to_line(maxi(0, records.get_line_count() - 8))
	discussion.text = "DISCUSSION\n\n" + "\n".join(meeting.chat)
	match phase:
		"discussion":
			title.text = "EMERGENCY STORE MEETING"
			subtitle.text = "Someone in this store isn't human...\nDiscuss suspects. Vote privately for another living customer or skip. A strict majority is required."
		"voting":
			title.text = "WHO IS THE YOKAI?"
			subtitle.text = "Majority required: %d   /   " % meeting.required
			if not alive:
				subtitle.text += "Spectating"
			elif meeting.voted:
				subtitle.text += "Vote submitted. Waiting for the other players..."
			else:
				subtitle.text += "Choose carefully. Votes are final."
		"results":
			title.text = "VOTING RESULTS"
			subtitle.text = "The store has spoken!" if meeting.banished else "The store could not agree on a suspect..."
			discussion.text = meeting.tally
		"over":
			title.text = "HUMANS WIN!" if meeting.finale.humans else "YOKAI WINS!"
			subtitle.text = meeting.finale.reason
			if not meeting.finale.humans:
				subtitle.text += " The night shift belongs to the supernatural."
			if not net.is_leader():
				subtitle.text += "\nWaiting for the leader to return to the lobby..."
			discussion.text = "Today's Special: " + meeting.finale.food + "\n\n" + meeting.tally + "\n\n" + net.board.result
