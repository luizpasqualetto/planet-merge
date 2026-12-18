extends Node
## Physics values the debug panel can change while playing. Everything that
## used to be a constant for throws and the pile reads from here.
## Changes are saved to user://tuning.cfg so they survive a reload; Reset
## brings back the defaults below.

signal changed

const PATH := "user://tuning.cfg"
const DEFAULTS := {
	## Pull toward the hole, px/s², the same at every distance.
	"gravity": 1400.0,
	## Drag while a thrown body is flying, so curved throws spiral in.
	"flight_damp": 0.7,
	## Drag once a body has touched something, so the pile calms down.
	"settled_damp": 1.5,
	## How fast the hole turns and drags the pile around (radians/s).
	"hole_spin": 0.25,
	## Sideways throw speed at full drag, px/s. Keep under sqrt(gravity × orbit radius 330).
	"max_side_speed": 560.0,
	## Smallest drag (0..1 of a full sweep) that throws. Less than this only
	## moves the body, so a tap never drops one straight in.
	"min_throw_power": 0.2,
}
## Slider ranges for the debug panel: [min, max, step].
const RANGES := {
	"gravity": [400.0, 3000.0, 50.0],
	"flight_damp": [0.0, 3.0, 0.05],
	"settled_damp": [0.0, 6.0, 0.1],
	"hole_spin": [-1.5, 1.5, 0.05],
	"max_side_speed": [100.0, 900.0, 10.0],
	"min_throw_power": [0.0, 0.6, 0.02],
}

var gravity: float
var flight_damp: float
var settled_damp: float
var hole_spin: float
var max_side_speed: float
var min_throw_power: float


func _ready() -> void:
	reset(false)
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for key in DEFAULTS:
			set(key, float(cfg.get_value("tuning", key, DEFAULTS[key])))


func set_value(key: String, value: float) -> void:
	if not DEFAULTS.has(key):
		return
	set(key, value)
	_save()
	changed.emit()


func reset(notify := true) -> void:
	for key in DEFAULTS:
		set(key, DEFAULTS[key])
	if notify:
		_save()
		changed.emit()


func is_default() -> bool:
	for key in DEFAULTS:
		if not is_equal_approx(get(key), DEFAULTS[key]):
			return false
	return true


## One line per value, for copying into a message.
func describe() -> String:
	var lines := []
	for key in DEFAULTS:
		lines.append("%s = %s" % [key, snappedf(get(key), 0.01)])
	return "\n".join(lines)


func _save() -> void:
	var cfg := ConfigFile.new()
	for key in DEFAULTS:
		cfg.set_value("tuning", key, get(key))
	cfg.save(PATH)
