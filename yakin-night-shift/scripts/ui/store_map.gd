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
const Art = preload("res://assets/pixels.gd")
var past := {}
var moved_at := {}
var active := 0
var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.12 and is_visible_in_tree():
		elapsed = 0
		queue_redraw()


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
	active = net.active_id()
	for id in net.board.locations:
		if positions.has(id) and past.get(id) != net.board.locations[id]:
			moved_at[id] = Time.get_ticks_msec()
	positions = net.board.locations
	past = positions.duplicate()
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
		draw_rect(rect.grow(-3), Art.MINT if room in valid else floor_color)
		for y in range(36, 160, 24):
			for tile in range(10, int(rect.size.x) - 42, 48):
				draw_rect(Rect2(rect.position + Vector2(tile + (y % 48) * 0.5, y), Vector2(22, 22)), Color("ffffff38"))
		if room in valid:
			draw_rect(rect.grow(-5), Color("35bc9b"), false, 5)
		for x in range(24, int(rect.size.x), 24):
			draw_line(rect.position + Vector2(x, 4), rect.position + Vector2(x, 178), Color("130b3610"))
		draw_rect(Rect2(rect.position + Vector2(7, 7), Vector2(238, 25)), INK)
		_text(room + ("   >" if room in valid else ""), rect.position + Vector2(16, 25), 15, MINT if room in valid else Color.WHITE)
		if marked.has(room):
			var pin := rect.position + Vector2(231, 19)
			draw_circle(pin, 10, Color("ffdb50"))
			_text("!", pin + Vector2(-2, 5), 15, INK)
		Art.fixture(self, room, rect.position + Vector2(182, 45), 2)
		if room == "Entrance":
			_doors(rect.position + Vector2(270, 22))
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
	var age: int = Time.get_ticks_msec() - moved_at.get(id, -1000)
	var step := maxf(0.0, 1.0 - age / 360.0)
	var bob := roundf(sin(Time.get_ticks_msec() * 0.004 + index))
	if active == id:
		draw_rect(Rect2(p + Vector2(14, -11), Vector2(144, 22)), Art.PINK)
	draw_rect(Rect2(p + Vector2(14, -10), Vector2(3, 20)), color)
	Art.avatar(self, p + Vector2(-12 + 16 * step, -13 + bob), Art.style_for(id, employee, order), 1.75)
	var label: String = names[id]
	if id == employee:
		label = "EMP " + label
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_set_transform(p + Vector2(20, 5), 0, Vector2(minf(1, 136 / maxf(width, 1)), 1))
	_text(label, Vector2.ZERO, 14, INK)
	draw_set_transform(Vector2.ZERO)


func _doors(p: Vector2) -> void:
	draw_set_transform(p, 0, Vector2(2, 2))
	Art.box(self, 0, 0, 130, 72, INK)
	for i in 2:
		var x := 3 + i * 64
		Art.box(self, x, 19, 60, 50, Art.BLUE)
		Art.box(self, x + 7, 19, 5, 50, Color("ffffff55"))
		Art.box(self, x, 42, 60, 5, Art.MILK)
		Art.box(self, x, 46, 60, 2, Art.ROSE)
		Art.box(self, 58 + i * 11, 36, 3, 19, INK)
	draw_set_transform(Vector2.ZERO)
	_text("Y A K I N     /     OPEN  24H", p + Vector2(28, 25), 16, Art.PINK)
	Art.fixture(self, "Drinks Section", p + Vector2(305, 4), 3)
	Art.fixture(self, "Snack Aisles", p + Vector2(393, 4), 3)
