extends Control

const Art = preload("res://assets/pixels.gd")
const INK = Art.INK
const PINK = Art.PINK
const MINT = Art.MINT
const GOLD = Art.GOLD
const MILK = Art.MILK
const PLUM = Art.PLUM
const LOGO := [
	"10001 01110 10001 11111 10001",
	"10001 10001 10010 00100 11001",
	"01010 10001 10100 00100 11001",
	"00100 11111 11000 00100 10101",
	"00100 10001 10100 00100 10011",
	"00100 10001 10010 00100 10011",
	"00100 10001 10001 11111 10001"
]
var tick := 0
var elapsed := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	if elapsed > 0.24:
		elapsed = 0
		tick += 1
		queue_redraw()


func rect(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)


func _draw() -> void:
	draw_set_transform(Vector2(0, 0), 0, Vector2(4, 4))
	for i in 18:
		rect(0, i * 6, 320, 6, INK.lerp(Color("925185"), i / 18.0))
	for i in 55:
		var x := (71 * i) % 319
		var y := (31 * i) % 60
		rect(x, y, 1, 1, PINK)
		if (tick + i) % 9 == 0:
			rect(x - 1, y, 3, 1, MILK)
			rect(x, y - 1, 1, 3, MILK)
	for i in 18:
		var w := floori(sqrt(81 - (i - 9) * (i - 9)))
		rect(141 - w, 9 + i, w * 2, 1, GOLD)
		rect(145 - w, 7 + i, w * 2, 1, Color("30203f"))
	for i in 24:
		var h := 15 + (i * 37) % 49
		rect(i * 14, 103 - h, 13, h, Color("362242"))
		for j in 4:
			rect(i * 14 + 3 + j % 2 * 5, 106 - h + floori(j / 2.0) * 6, 3, 3, PLUM if i % 3 else Art.TAN)
	rect(0, 103, 320, 77, INK)
	for i in 32:
		rect(i * 11, 105, 10, 26, PLUM)
	rect(0, 131, 320, 2, Art.BLUE)
	# Shop facade, striped awning and sign.
	rect(19, 48, 144, 76, INK)
	rect(22, 58, 138, 63, Art.TAN)
	rect(24, 69, 134, 47, GOLD)
	for i in 5:
		var x := 26 + 27 * i
		rect(x, 70, 23, 2, MILK)
		rect(x, 73, 23, 40, Color("ffa476"))
		if i == 2:
			rect(x, 74, 24, 47, PLUM)
			for j in 2:
				rect(x + 1 + j * 12, 75, 10, 42, Art.BLUE)
				rect(x + 1 + j * 12, 91, 10, 3, MILK)
				rect(x + 1 + j * 12, 94, 10, 1, Art.ROSE)
		else:
			for row in 2:
				rect(x, 91 + row * 13, 23, 2, PLUM)
				for k in 4:
					Art.product(self, x + k * 6, 82 + row * 13, k + i + row, i > 2)
			rect(x, 105, 23, 8, Art.TAN)
			rect(x + 3, 73, 3, 39, Color("fff3e457"))
	rect(16, 43, 150, 23, INK)
	rect(18, 45, 146, 19, MILK)
	rect(18, 47, 146, 5, Art.ROSE)
	rect(18, 54, 146, 3, MINT)
	for i in 21:
		rect(18 + i * 7, 60, 7, 7, PINK if i % 2 else MILK)
		rect(19 + i * 7, 67, 5, 2, Art.ROSE if i % 2 else GOLD)
	rect(54, 38, 74, 23, INK)
	rect(55, 39, 72, 21, PINK)
	rect(56, 40, 70, 19, PLUM)
	for y in LOGO.size():
		for x in LOGO[y].length():
			if LOGO[y][x] == "1":
				rect(62 + x * 2, 42 + y * 2, 2, 2, GOLD if tick % 21 == 0 else MILK)
	for j in 2:
		rect(76 - j * 4, 120 + j * 3, 32 + j * 8, 3, Art.BLUE if j == 0 else PLUM)
	# Wet pavement reflections and a floating shop spirit.
	for i in 42:
		rect(19 + (i * 47) % 143, 135 + (i * 13) % 24, 3 + i % 9, 1, Color("ffb9d738") if i % 3 else Color("ffe29a55"))
	draw_set_transform(Vector2.ZERO)
	Art.avatar(self, Vector2(176, 407), 0, 6)
	Art.avatar(self, Vector2(445, 430), 1, 7)
	Art.avatar(self, Vector2(124, 78 + roundf(sin(tick * 0.6)) * 5), 6, 5)
	draw_string(ThemeDB.fallback_font, Vector2(0, 635), "Someone in this store isn't human...", HORIZONTAL_ALIGNMENT_CENTER, 724, 25, PINK)
