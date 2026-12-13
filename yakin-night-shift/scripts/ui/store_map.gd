extends Control

signal destination_selected(room: String)

const State = preload("res://scripts/managers/board_state.gd")
const ROOMS := {
	"Staff Room": Rect2(0, 0, 252, 182),
	"Storage Room": Rect2(252, 0, 252, 182),
	"Restroom": Rect2(504, 0, 252, 182),
	"Checkout": Rect2(0, 182, 252, 182),
	"Snack Aisles": Rect2(252, 182, 252, 182),
	"Drinks Section": Rect2(504, 182, 252, 182),
	"Entrance": Rect2(0, 364, 756, 182)
}
const COLORS := [Color("ff93ab"), Color("78dfde"), Color("ffc867"), Color("baadff"), Color("acdf80")]
const INK := Color("392448")
const MINT := Color("a0f6d2")
var valid := []
var positions := {}
var names := {}
var order := []
var marked := {}
var local_id := 0
var employee := 0


func refresh(net, me: int) -> void:
	marked.clear()
	for job in net.my_tasks.values():
		if not job.done:
			marked[job.room] = true
	local_id = me
	employee = net.employee_id
	names = net.players
	order = net.turn_order
	positions = net.board.locations
	valid = net.board.destinations(me, employee) if me == net.active_id() else []
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for room in valid:
			if ROOMS[room].has_point(event.position):
				destination_selected.emit(room)
				accept_event()
				return


func _draw() -> void:
	if positions.is_empty():
		return
	for room in ROOMS:
		var rect: Rect2 = ROOMS[room]
		var floor_color := Color("f9e5db") if rect.position.y > 0 else Color("e1d8f4")
		draw_rect(rect.grow(-3), MINT if room in valid else floor_color)
		for x in range(24, int(rect.size.x), 24):
			draw_line(rect.position + Vector2(x, 4), rect.position + Vector2(x, 178), Color("130b3610"))
		draw_rect(Rect2(rect.position + Vector2(7, 7), Vector2(238, 25)), INK)
		_text(room + ("   >" if room in valid else ""), rect.position + Vector2(16, 25), 15, MINT if room in valid else Color.WHITE)
		if marked.has(room):
			var pin := rect.position + Vector2(231, 19)
			draw_circle(pin, 10, Color("ffdb50"))
			_text("!", pin + Vector2(-2, 5), 15, INK)
		_fixtures(room, rect.position + Vector2(185, 41))
		var slot := 0
		for i in order.size():
			var id: int = order[i]
			if positions.get(id) == room:
				_token(rect.position + Vector2(21, 49 + slot * 27), id, i)
				slot += 1

	# Draw doors on the shared walls described by the movement graph.
	for link in State.LINKS:
		var a: Rect2 = ROOMS[link[0]]
		var b: Rect2 = ROOMS[link[1]]
		if a.position.y == b.position.y:
			draw_rect(Rect2(a.end.x - 6, a.position.y + 91, 12, 34), Color("ffbf85"))
		else:
			draw_rect(Rect2(maxf(a.position.x, b.position.x) + 105, maxf(a.position.y, b.position.y) - 5, 42, 10), Color("ffbf85"))


func _text(value: String, point: Vector2, font_size: int, tint: Color) -> void:
	draw_string(ThemeDB.fallback_font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)


func _token(p: Vector2, id: int, index: int) -> void:
	var color: Color = COLORS[index]
	if id == local_id:
		draw_rect(Rect2(p - Vector2(14, 13), Vector2(173, 26)), Color("fffa94"))
	draw_circle(p, 12, INK)
	draw_circle(p, 10, color)
	for x in [-4, 4]:
		draw_circle(p + Vector2(x, 1), 1.6, INK)
	if id == employee:
		draw_rect(Rect2(p - Vector2(10, 9), Vector2(20, 5)), INK)
	var label: String = names[id]
	if id == employee:
		label = "EMP " + label
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_set_transform(p + Vector2(16, 5), 0, Vector2(minf(1, 141 / maxf(width, 1)), 1))
	_text(label, Vector2.ZERO, 14, INK)
	draw_set_transform(Vector2.ZERO)


func _fixtures(room: String, p: Vector2) -> void:
	match room:
		"Snack Aisles", "Drinks Section":
			for shelf in 4:
				var corner := p + Vector2(0, shelf * 31)
				draw_rect(Rect2(corner, Vector2(54, 28)), Color("81c2de") if room == "Drinks Section" else Color("b48880"))
				for item in 4:
					var box := corner + Vector2(4 + 12 * item, 6)
					draw_rect(Rect2(box, Vector2(9, 17)), COLORS[(item + shelf) % 5])
					draw_rect(Rect2(box + Vector2(1, 6), Vector2(7, 4)), Color.WHITE)
			if room == "Drinks Section":
				draw_rect(Rect2(p, Vector2(54, 122)), INK, false, 3)
				draw_rect(Rect2(p + Vector2(2, 48), Vector2(4, 25)), Color.WHITE)
		"Checkout":
			draw_rect(Rect2(p, Vector2(51, 120)), Color("d99395"))
			draw_rect(Rect2(p + Vector2(4, 9), Vector2(43, 32)), INK)
			_text("POS", p + Vector2(11, 30), 13, MINT)
			for i in 3:
				draw_circle(p + Vector2(25, 59 + i * 21), 9, Color("ffda91"))
		"Storage Room", "Staff Room":
			for i in 3:
				var box := p + Vector2(0, i * 39)
				draw_rect(Rect2(box, Vector2(48, 36)), Color("d7af87") if room == "Storage Room" else Color("afa0cd"))
				draw_rect(Rect2(box + Vector2(18, 3), Vector2(12, 6)), Color.WHITE)
		"Restroom":
			draw_rect(Rect2(p, Vector2(48, 25)), Color.WHITE)
			draw_circle(p + Vector2(24, 42), 22, Color.WHITE)
			draw_circle(p + Vector2(24, 42), 14, Color("96d9ee"))
			_text("WC", p + Vector2(9, 91), 16, INK)
		"Entrance":
			# Striped shop sign and glass sliding doors.
			var sign := p + Vector2(90, 7)
			draw_rect(Rect2(sign, Vector2(204, 56)), INK)
			for i in 3:
				draw_rect(Rect2(sign + Vector2(0, i * 5), Vector2(204, 5)), COLORS[i])
			_text("YAKIN    /    24H", sign + Vector2(28, 43), 19, Color.WHITE)
			for i in 2:
				var door := Rect2(sign + Vector2(i * 103, 63), Vector2(101, 65))
				draw_rect(door, Color("a6dae9"))
				draw_rect(door, INK, false, 3)
				draw_line(door.position + Vector2(0, 35), door.position + Vector2(100, 35), Color.WHITE, 6)
