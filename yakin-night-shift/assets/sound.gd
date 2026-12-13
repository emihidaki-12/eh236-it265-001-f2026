extends HBoxContainer

# Original two-voice chiptune cues, synthesized once after a local gesture.
const NOTES := {
	"tap":[740], "join":[660, 880, 1320], "move":[294, 392],
	"scan":[1600, 1820], "complete":[523, 659, 784, 1047],
	"tick":[880], "night":[392, 311, 233, 147], "haunt":[196, 294, 220, 165],
	"morning":[523, 659, 784, 1047, 988, 1047], "yokai":[494, 392, 370, 294, 247, 185]
}
var sounds := {}
var voices := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var mute := Button.new()
var volume := HSlider.new()
var net
var last := ""
var count := 0
var locations := {}
var seconds := 0


func bind(source) -> void:
	net = source
	set_anchors_preset(PRESET_CENTER_TOP)
	offset_left = 365
	offset_top = 4
	mute.toggle_mode = true
	mute.text = "Mute"
	mute.toggled.connect(_level)
	volume.custom_minimum_size.x = 126
	volume.value = 45
	volume.tooltip_text = "Sound volume"
	volume.value_changed.connect(func(_value): _level(mute.button_pressed))
	add_child(mute)
	add_child(volume)
	for voice in voices:
		add_child(voice)
	_level(false)
	net.roster_changed.connect(_roster)
	net.game_changed.connect(_state)
	net.puzzles.changed.connect(_task)
	net.events.notice.connect(func(message, _announcement):
		if "Cursed Onigiri" in message or "Haunted Receipt" in message or "Ramen Possession" in message:
			play("haunt")
	)


func _level(off: bool) -> void:
	mute.text = "Unmute" if off else "Mute"
	for voice in voices:
		voice.volume_db = linear_to_db(maxf(0.00001, 0.0 if off else volume.value / 100.0))


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or not (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey):
		return
	if sounds.is_empty():
		for key in NOTES:
			sounds[key] = _tone(NOTES[key], 0.055 if NOTES[key].size() <= 2 else 0.115)
	if event is InputEventMouseButton or event.is_action_pressed("ui_accept"):
		play("tap")


func _tone(notes: Array, length: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	var n := int(wav.mix_rate * length)
	samples.resize(n * notes.size() * 2)
	for i in notes.size():
		for j in n:
			var t := float(j) / n
			var angle: float = TAU * notes[i] * length * t
			var value := sin(angle) + 0.2 * sin(2 * angle)
			samples.encode_s16(2 * (i * n + j), int(12500 * value * minf(t * 25, 1) * (1 - t)))
	wav.data = samples
	return wav


func play(key: String) -> void:
	if sounds.is_empty() or mute.button_pressed or volume.value == 0:
		return
	var voice: AudioStreamPlayer = voices[0 if key in ["tap", "tick"] else 1]
	voice.stream = sounds[key]
	voice.play()


func _roster() -> void:
	if net.players.size() > count:
		play("join")
	count = net.players.size()
	last = ""
	locations.clear()


func _task() -> void:
	if net.puzzles.notice == "Task complete!":
		play("complete")
	elif net.puzzles.view.get("room") == "Checkout" and net.puzzles.view.rev > 0:
		play("scan")


func _state() -> void:
	if net.board == null:
		return
	var phase: String = net.meeting.phase
	if phase == "over" and last != phase:
		play("morning" if net.meeting.finale.humans else "yokai")
	elif net.clock.phase == "blackout" and last != "blackout":
		play("night")
	elif not locations.is_empty() and locations.size() == net.board.locations.size() and locations != net.board.locations:
		play("move")
	last = phase if phase != "" else net.clock.phase
	locations = net.board.locations.duplicate()


func _process(_delta: float) -> void:
	if sounds.is_empty():
		return
	var left := ceili(net.clock.remaining / 1000.0)
	if seconds != left and left in [1, 2, 3] and net.clock.phase != "task":
		play("tick")
	seconds = left
