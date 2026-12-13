extends Control
# Original low-resolution art. Coordinates are whole pixels before scaling.
const INK := Color("21152f")
const PLUM := Color("493458")
const PINK := Color("ffb9d7")
const GOLD := Color("ffe29a")
const MINT := Color("a8efd1")
const MILK := Color("fff3e4")
const BLUE := Color("82b8db")
const ROSE := Color("e86b99")
const TAN := Color("c88367")
const PAINT := [PINK, MINT, GOLD, BLUE, ROSE]
var subject := ""
var cast := []
var clock := 0.0


func _init(kind := "", height := 52) -> void:
	subject = kind
	custom_minimum_size.y = height
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	clock += delta
	if clock > 0.22:
		clock = 0
		queue_redraw()


static func box(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), color)


# 0 = employee, 1..4 = customers, 5 = revealed yokai, 6 = private ghost.
static func avatar(c: CanvasItem, p: Vector2, style: int, zoom: float) -> void:
	c.draw_set_transform(p, 0, Vector2.ONE * zoom)
	var hair: Color = [PLUM, Color("963e66"), Color("52386b"), TAN, Color("395179"), ROSE, BLUE][style]
	var shirt: Color = [MINT, PINK, GOLD, BLUE, ROSE, PLUM, MILK][style]
	var skin: Color = [MILK, Color("ffd0a9"), Color("c78566"), MILK, Color("ffcfaf"), PINK, MINT][style]
	box(c, 2, 2, 10, 8, INK)
	box(c, 1, 4, 12, 5, INK)
	box(c, 3, 1, 8, 9, INK)
	box(c, 2, 4, 10, 5, hair)
	box(c, 3, 2, 8, 5, hair)
	box(c, 3, 5, 8, 4, skin)
	box(c, 4, 9, 6, 1, skin)
	for x in [4, 9]:
		box(c, x, 6, 1, 2, INK)
		box(c, x - 1 if x == 4 else x + 1, 8, 1, 1, ROSE)
		box(c, x - 1, 13, 3, 2, INK)
	box(c, 2, 10, 10, 3, INK)
	box(c, 3, 11, 8, 2, shirt)
	box(c, 4, 13, 6, 1, shirt)
	box(c, 6, 11, 2, 1, MILK)
	match style:
		0:
			box(c, 2, 1, 10, 3, MINT)
			box(c, 1, 4, 12, 1, PLUM)
			box(c, 6, 2, 2, 1, ROSE)
			box(c, 8, 12, 2, 1, MILK)
		1:
			for x in [0, 10]:
				box(c, x, 1, 4, 3, hair)
				box(c, x + 1, 3, 2, 1, PINK)
		2:
			box(c, 3, 0, 8, 3, GOLD)
			box(c, 1, 3, 12, 2, TAN)
			box(c, 6, 0, 2, 2, MILK)
		3:
			box(c, 3, 4, 3, 2, hair)
			for x in [2, 11]:
				box(c, x, 6, 2, 3, BLUE)
			box(c, 6, 0, 3, 2, hair)
		4:
			box(c, 2, 3, 9, 2, ROSE)
			box(c, 6, 5, 2, 2, hair)
			box(c, 3, 11, 8, 1, GOLD)
		5, 6:
			for x in [2, 10]:
				box(c, x, 0, 2, 3, GOLD if style == 5 else MILK)
				box(c, x, 6, 2, 1, ROSE)
			box(c, 5, 8, 4, 1, INK)
			box(c, 6, 8, 1, 1, MILK)
	c.draw_set_transform(Vector2.ZERO)


static func product(c: CanvasItem, x: int, y: int, i: int, drink: bool) -> void:
	var dye: Color = PAINT[i % 5]
	box(c, x, y + 2, 5, 7, dye)
	box(c, x + 1, y, 3, 2, MILK if drink else dye)
	box(c, x, y + 4, 5, 2, MILK)
	box(c, x + 1, y + 4, 2, 1, PLUM)
	box(c, x, y + 8, 5, 1, Color("21152f55"))


static func fixture(c: CanvasItem, room: String, p: Vector2, zoom: float) -> void:
	c.draw_set_transform(p, 0, Vector2.ONE * zoom)
	box(c, 1, 2, 28, 36, INK)
	box(c, 2, 3, 26, 34, PLUM)
	match room:
		"Drinks Section", "Snack Aisles":
			var fridge := room == "Drinks Section"
			box(c, 2, 3, 26, 2, MINT if fridge else PINK)
			for row in 3:
				for col in 4:
					product(c, 3 + col * 6, 5 + row * 11, row + col, fridge)
				box(c, 2, 14 + row * 11, 26, 1, MILK)
			if fridge:
				box(c, 2, 5, 26, 31, Color("82b8db44"))
				box(c, 14, 4, 1, 33, BLUE)
				box(c, 12, 16, 1, 6, MILK)
		"Checkout", "Staff Room":
			box(c, 4, 5, 22, 15, INK)
			box(c, 5, 6, 20, 12, BLUE)
			for i in 3:
				box(c, 7, 8 + i * 3, 7 + i * 3, 1, MINT)
			box(c, 12, 19, 6, 4, INK)
			box(c, 2, 23, 26, 13, TAN)
			box(c, 2, 23, 26, 2, GOLD)
			if room == "Checkout":
				box(c, 5, 26, 17, 8, MILK)
				for i in 7:
					box(c, 6 + 2 * i, 27, 1, 6 - i % 2, INK)
				box(c, 4, 29, 20, 1, ROSE)
			else:
				for i in 4:
					box(c, 4 + i * 6, 27, 4, 5, PAINT[i])
		"Storage Room":
			for i in 4:
				var x := 3 + (i % 2) * 12
				var y := 5 + floori(i / 2.0) * 16
				box(c, x, y, 11, 14, TAN)
				box(c, x, y, 11, 4, GOLD)
				box(c, x + 4, y, 3, 6, MILK)
				box(c, x + 2, y + 9, 5, 3, MILK)
		"Entrance":
			for i in 3:
				var y := 6 + 9 * i
				box(c, 8, y - 2, 14, 3, MILK)
				box(c, 4, y, 22, 3, ROSE)
				box(c, 6, y + 3, 18, 7, PINK)
				for j in 5:
					box(c, 8 + j * 3, y + 4, 1, 4, PLUM)
		"Restroom":
			box(c, 4, 4, 22, 14, MILK)
			box(c, 5, 5, 20, 12, BLUE)
			box(c, 9, 8, 2, 6, MILK)
			box(c, 7, 10, 6, 2, MILK)
			box(c, 4, 21, 22, 10, MILK)
			box(c, 6, 23, 18, 5, MINT)
			box(c, 13, 19, 4, 6, BLUE)
			box(c, 10, 31, 10, 5, MILK)
	c.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var mid := floorf(size.x / 2)
	var bob := roundf(sin(Time.get_ticks_msec() * 0.004))
	if not cast.is_empty():
		for i in cast.size():
			avatar(self, Vector2(mid - cast.size() * 38 + i * 76 + 10, 3 + bob * 2), cast[i], 4)
	elif subject == "blackout":
		avatar(self, Vector2(mid - 28, 4 + bob * 3), 5, 4)
	elif subject in ["Cursed Onigiri", "Ramen Possession", "Haunted Receipt"]:
		draw_set_transform(Vector2(mid - 30, bob + 2), 0, Vector2.ONE * 3)
		match subject:
			"Cursed Onigiri":
				for y in 8:
					box(self, 8 - y, 1 + y * 2, 4 + 2 * y, 2, MILK)
				box(self, 7, 12, 6, 5, INK)
			"Ramen Possession":
				box(self, 1, 6, 18, 6, ROSE)
				box(self, 4, 12, 12, 5, PINK)
				for i in 4:
					box(self, 4 + i * 3, 2 + i % 2, 2, 6, GOLD)
			"Haunted Receipt":
				box(self, 3, 0, 14, 18, MILK)
				for i in 3:
					box(self, 5, 2 + i * 2, 9, 1, PLUM)
				box(self, 5, 14, 10, 2, BLUE)
		for x in [6, 12]:
			box(self, x, 8, 2, 3, INK)
		box(self, 9, 11, 2, 2, ROSE)
		draw_set_transform(Vector2.ZERO)
	elif subject != "":
		fixture(self, subject, Vector2(mid - 30, 0), 2)
		for x in [mid - 58, mid + 58]:
			box(self, x - 7, 36 + bob * 3, 16, 4, GOLD)
			box(self, x - 1, 30 + bob * 3, 4, 16, GOLD)

# Only the public employee and shuffled seat order affect ordinary appearances.
static func style_for(id: int, employee: int, order: Array) -> int:
	if id == employee:
		return 0
	var customers := order.duplicate()
	customers.erase(employee)
	return customers.find(id) + 1
