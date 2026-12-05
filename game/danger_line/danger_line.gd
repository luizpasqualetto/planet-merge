extends Area2D
## A line near the top of the field. If a settled body stays over it for
## COUNTDOWN seconds, the run ends. Fresh drops get GRACE seconds to fall past.

signal danger_started
signal danger_cleared
signal triggered

const GRACE := 1.5
const ICE := Color(0.561, 0.827, 1.0, 0.3)
const RED := Color(0.8, 0.11, 0.11)

var active := true

@onready var _timer: Timer = $Timer


func _ready() -> void:
	_timer.timeout.connect(func():
		active = false
		triggered.emit())


func _physics_process(_delta: float) -> void:
	if not active:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var over := false
	for b in get_overlapping_bodies():
		if b is Planet and not b.merging and now - b.dropped_at > GRACE:
			over = true
			break
	if over and _timer.is_stopped():
		_timer.start()
		danger_started.emit()
	elif not over and not _timer.is_stopped():
		_timer.stop()
		danger_cleared.emit()
	queue_redraw()


func _draw() -> void:
	var c := ICE
	if not _timer.is_stopped():
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 10.0)
		c = RED
		c.a = 0.5 + 0.5 * pulse
	draw_line(Vector2(Field.LEFT, 0), Vector2(Field.RIGHT, 0), c, 3.0 if c == ICE else 4.0, true)
