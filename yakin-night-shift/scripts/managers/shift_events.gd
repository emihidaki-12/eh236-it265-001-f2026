extends Node

signal notice(text: String, announcement: bool)

const SPEED := "Speed Checkout"
const BINARY := "Yes or No Only"
const CAMERA := "Security Camera"
const FREEZE := "Yokai Brain Freeze"
const DELIVERY := "Unexpected Delivery"
const DESCRIPTIONS := {
	"Quiet Night": "The aisles are peaceful. Normal shift rules apply.",
	SPEED: "Express lane! Answer each question in 5 seconds.",
	BINARY: "Short answers only. Choose Yes or No.",
	CAMERA: "The employee gets one private camera report.",
	FREEZE: "Cold snap! Everyone has 8 seconds to move.",
	DELIVERY: "Extra stock! Living players have 30 seconds per task."
}
const YES_NO := [
	"Would you eat it for breakfast?", "Is it something you would microwave?",
	"Is it usually sweet?", "Would you serve it cold?", "Can you eat it with your hands?"
]
const JOKES := [
	"Onigiri Brain — Your brain just turned into a rice ball.",
	"Ramen Brain — Your thoughts are as tangled as instant noodles.",
	"Minimum Wage Moment — There goes Employee of the Month.",
	"Expired Bento — Your performance is past its expiration date.",
	"404 Employee Not Found — Please reboot your brain.",
	"Unpaid Overtime — Congratulations! You accomplished absolutely nothing."
]

var current := ""
var clue := ""
# The deck and camera usage stay on the host.
var deck := []
var previous := ""
var camera_used := false


func reset() -> void:
	current = ""
	clue = ""
	deck.clear()
	previous = ""
	camera_used = false


func draw() -> String:
	if deck.is_empty():
		deck = DESCRIPTIONS.keys()
		if camera_used:
			deck.erase(CAMERA)
		deck.shuffle()
		if deck.back() == previous:
			deck.push_front(deck.pop_back())
	previous = deck.pop_back()
	if previous == CAMERA:
		camera_used = true
	return previous


func begin_round(number: int) -> void:
	if not multiplayer.is_server():
		return
	if number == 1:
		_announce.rpc(number, "")
		return
	var net = get_parent()
	var event := draw()
	_announce.rpc(number, event)
	if event == CAMERA:
		var candidates: Array = net.board.locations.keys()
		candidates.erase(net.employee_id)
		var subject: int = candidates.pick_random()
		var answer: bool = net.setup.roles[subject] == "Yokai"
		if net.employee_id == 1:
			_report(subject, answer)
		else:
			_report.rpc_id(net.employee_id, subject, answer)


@rpc("authority", "call_local", "reliable")
func _announce(number: int, event: String) -> void:
	current = event
	clue = ""
	var title := "Opening Shift" if event.is_empty() else event
	notice.emit("ROUND %d   /   %s\n%s" % [number, title, DESCRIPTIONS.get(event, "Normal shift rules apply.")], true)


@rpc("authority", "call_remote", "reliable")
func _report(subject: int, answer: bool) -> void:
	clue = "Camera • Is %s the yokai? %s" % [get_parent().players[subject], "Yes" if answer else "No"]


# Scale only this clock start. Accelerated tests and the ghost clock keep their own base.
func factor(stage: String) -> float:
	if current == SPEED and stage == "response":
		return 5.0 / 15.0
	if current == FREEZE and stage == "movement":
		return 8.0 / 15.0
	if current == DELIVERY and stage == "task":
		return 30.0 / 20.0
	return 1.0


func penalty(player: int, stage: String) -> void:
	if not multiplayer.is_server():
		return
	var text := "%s • %s\n%s" % [get_parent().players[player], stage, JOKES.pick_random()]
	if stage == "Task timeout":
		if player == 1:
			_show(text)
		else:
			_show.rpc_id(player, text)
	else:
		_show(text)
		_show.rpc(text)


@rpc("authority", "call_remote", "reliable")
func _show(text: String) -> void:
	notice.emit(text, false)
