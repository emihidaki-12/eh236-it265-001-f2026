extends Node

signal expired(stage: String)

# Milliseconds. Only the host reads these when it opens a phase.
var durations := {
	"movement": 15000, "task": 20000, "selection": 10000, "response": 15000,
	"blackout": 15000, "discussion": 30000, "voting": 20000, "results": 5000
}
var phase := ""
var deadline := 0
var duration := 0
var remaining := 0


func start(stage: String, factor := 1.0) -> void:
	if not multiplayer.is_server():
		return
	var length := maxi(1, roundi(durations[stage] * factor))
	deadline = Time.get_ticks_msec() + length
	_sync.rpc(stage, length, length)


func reset() -> void:
	deadline = 0
	phase = ""
	duration = 0
	remaining = 0


func accepts(stage: String) -> bool:
	return multiplayer.is_server() and phase == stage and Time.get_ticks_msec() < deadline


func _process(_delta: float) -> void:
	if deadline == 0:
		return
	var left := deadline - Time.get_ticks_msec()
	if left <= 0:
		# Disarm before resolving. The callback can immediately start another phase.
		deadline = 0
		expired.emit(phase)
	elif remaining - left >= 200 or ceili(left / 1000.0) != ceili(remaining / 1000.0):
		_sync.rpc(phase, duration, left)


# Same ordered channel as gameplay. Clients never run expiration callbacks.
@rpc("authority", "call_local", "reliable")
func _sync(stage: String, length: int, left: int) -> void:
	phase = stage
	duration = length
	remaining = left
