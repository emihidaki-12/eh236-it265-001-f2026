extends RefCounted

# One host-owned attempt. The owner receives only the current display and controls.
var room: String
var job: int
var token: int
var ghost: bool
var deadline: int
var revision := 0
var unlock := 0
var preview := false
var buttons := []
var items := []
var answers := []
var done := 0
var total := 0
var instruction := ""
var feedback := ""
var carrying := false


func _init(place: String, key: int, serial: int, spirit: bool, end: int) -> void:
	room = place
	job = key
	token = serial
	ghost = spirit
	deadline = end
	match room:
		"Checkout":
			instruction = "Scan all five products. Click each once."
			buttons = ["Soap", "Tape", "Rice", "Pens", "Tea"]
			buttons.shuffle()
			total = 5
		"Restroom", "Entrance":
			var cleaning := room == "Restroom"
			instruction = "Remove all five dirt spots." if cleaning else "Pick up one basket, then click Stack. Repeat."
			total = 5 if cleaning else 3
			for i in 12:
				buttons.append(("• Dirt •" if cleaning else "Basket") if i < total else "")
			buttons.shuffle()
			if not cleaning:
				buttons[buttons.find("")] = "Stack"
		"Snack Aisles", "Drinks Section":
			var snacks := room == "Snack Aisles"
			var pairs := {"Corn chips":"Chips", "Gummy bears":"Candy", "Saltines":"Crackers", "Oat cookies":"Cookies"}
			if not snacks:
				pairs = {"Apple juice":"Juice", "Cola":"Soda", "Green tea":"Tea", "Whole milk":"Dairy"}
			items = pairs.keys()
			items.shuffle()
			buttons = pairs.values()
			buttons.shuffle()
			for item in items:
				answers.append(buttons.find(pairs[item]))
			total = items.size()
		"Storage Room":
			var stock := ["Soap", "Pens", "Tape"]
			var requested: String = stock.pick_random()
			items = stock.duplicate()
			for i in 9:
				items.append(stock.pick_random())
			items.shuffle()
			instruction = "Count %s. Submit the quantity below." % requested
			answers = [items.count(requested)]
			total = 1
		"Staff Room":
			buttons = ["1", "2", "3", "4"]
			for i in 4:
				answers.append(randi_range(0, 3))
			total = 4
			_preview()


func _preview() -> void:
	preview = true
	unlock = Time.get_ticks_msec() + 2600


func tick() -> bool:
	if not preview or Time.get_ticks_msec() < unlock:
		return false
	preview = false
	revision += 1
	return true


func display() -> Dictionary:
	var prompt := instruction
	var detail := ""
	match room:
		"Staff Room":
			prompt = "Repeat the sequence."
			if preview:
				prompt = "Memorize this sequence."
				for index in answers:
					detail += "   " + buttons[index]
		"Storage Room":
			for i in items.size():
				detail += items[i] + ("\n" if i % 4 == 3 else "    ")
		"Snack Aisles", "Drinks Section":
			prompt = "Choose the shelf for " if room == "Snack Aisles" else "Choose the category for "
			prompt += items[done] + "."
	return {"token":token, "rev":revision, "room":room, "ghost":ghost,
		"left":maxi(0, deadline - Time.get_ticks_msec()), "prompt":prompt,
		"detail":detail, "buttons":buttons.duplicate(), "locked":preview,
		"done":done, "total":total, "feedback":feedback}


# A submitted count is a quantity. Other actions are button indices.
func play(value: int) -> bool:
	if preview or done >= total or value < 0:
		return false
	if room != "Storage Room" and (value >= buttons.size() or buttons[value] == ""):
		return false
	revision += 1
	feedback = "Good! Keep going."
	match room:
		"Entrance":
			if buttons[value] == "Stack":
				if not carrying:
					feedback = "Pick up a basket first."
					return false
				carrying = false
			else:
				if carrying:
					feedback = "Return the basket to the stack first."
					return false
				buttons[value] = ""
				carrying = true
				feedback = "Basket collected. Click Stack."
				return false
		"Restroom", "Checkout":
			buttons[value] = ""
		_:
			if value != answers[done]:
				feedback = "Try again."
				if room == "Staff Room":
					done = 0
					_preview()
				return false
			if room in ["Snack Aisles", "Drinks Section"]:
				buttons[value] = ""
	done += 1
	return done == total
