extends Node
## Sound effects and music. Placeholder until the sound pass (M5): every call
## is safe and does nothing while no stream is loaded for that sound.

const POOL_SIZE := 8

## Sound name -> AudioStream. Filled in M5 from res://assets/audio/.
var streams := {}
var _pool: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func play(sound: String, pitch := 1.0, bus := "SFX") -> void:
	var stream: AudioStream = streams.get(sound)
	if stream == null:
		return
	for p in _pool:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch
			p.bus = bus
			p.play()
			return


func play_ui(sound: String) -> void:
	play(sound, 1.0, "UI")


## Each tier sounds one semitone higher than the last.
func play_merge(tier_index: int) -> void:
	play("merge", pow(2.0, tier_index / 12.0))
