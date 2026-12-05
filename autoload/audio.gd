extends Node
## Sound effects and music. Each art style has its own sound set in
## res://assets/audio/<style>/, rendered from the recipes Luiz picked on the
## sound board (tools/sound_board.html). The set follows Settings.art_style.

const STYLES := ["nebula", "pixel"]
const PATH := "res://assets/audio/%s/%s.ogg"
## One file per sound.
const SOUNDS := ["throw", "combo", "star", "hole", "danger", "over", "ui"]
## One file per tier (land_00 .. land_10): bigger bodies land lower, and merge
## notes climb a pentatonic scale so a chain of merges plays a little tune.
const TIERED := ["land", "merge"]
const TIERS := 11
const POOL_SIZE := 12
## The same sound can't restart sooner than this, so a busy pile doesn't buzz.
const MIN_GAP := 0.06
## The danger warning repeats this often while a body sits past the ring.
const ALARM_EVERY := 0.9

## Style -> sound name (e.g. "merge_03") -> AudioStream.
var sets := {}
## The last sound started, for tests.
var last_played := ""

var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _alarm: Timer
var _last_at := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for style in STYLES:
		sets[style] = _load_set(style)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_alarm = Timer.new()
	_alarm.wait_time = ALARM_EVERY
	# Quiet while the game is paused.
	_alarm.process_mode = Node.PROCESS_MODE_PAUSABLE
	_alarm.timeout.connect(func(): play("danger"))
	add_child(_alarm)
	Settings.changed.connect(_sync_music)
	# Every button in every menu clicks.
	get_tree().node_added.connect(_hook_button)
	_sync_music()


func _load_set(style: String) -> Dictionary:
	var names: Array[String] = []
	names.append_array(SOUNDS)
	for n in TIERED:
		for t in TIERS:
			names.append("%s_%02d" % [n, t])
	names.append("music")
	var out := {}
	for n in names:
		var s: AudioStream = load(PATH % [style, n])
		if s:
			out[n] = s
	if out.get("music") is AudioStreamOggVorbis:
		out["music"].loop = true
	return out


func style() -> String:
	return Settings.art_style if Settings.art_style in STYLES else STYLES[0]


func stream(sound: String) -> AudioStream:
	return sets.get(style(), {}).get(sound)


func play(sound: String, bus := "SFX") -> void:
	var s := stream(sound)
	if s == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_at.get(sound, -1.0) < MIN_GAP:
		return
	_last_at[sound] = now
	last_played = sound
	for p in _pool:
		if not p.playing:
			p.stream = s
			p.bus = bus
			p.play()
			return


## A per-tier sound such as "land" or "merge".
func play_tier(sound: String, tier: int) -> void:
	play("%s_%02d" % [sound, clampi(tier, 0, TIERS - 1)])


func play_merge(tier: int) -> void:
	play_tier("merge", tier)


func play_ui(sound := "ui") -> void:
	play(sound, "UI")


func set_alarm(on: bool) -> void:
	if on and _alarm.is_stopped():
		play("danger")
		_alarm.start()
	elif not on:
		_alarm.stop()


func is_alarm_on() -> bool:
	return not _alarm.is_stopped()


## Starts the music, or swaps it when the art style changes.
func _sync_music() -> void:
	var s := stream("music")
	if s == null or (_music.stream == s and _music.playing):
		return
	_music.stream = s
	_music.play()


func music_stream() -> AudioStream:
	return _music.stream


func _hook_button(n: Node) -> void:
	if n is BaseButton and not n.pressed.is_connected(play_ui):
		n.pressed.connect(play_ui)


func _exit_tree() -> void:
	# Release the streams before the engine quits, so nothing is reported leaked.
	_music.stop()
	_music.stream = null
	for p in _pool:
		p.stop()
		p.stream = null
	sets.clear()
