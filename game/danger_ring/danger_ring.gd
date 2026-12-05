extends Node2D
## The ring between the pile and the orbit. If a settled body sticks out past
## it for COUNTDOWN seconds, the run ends. Bodies still in flight never count.

signal danger_started
signal danger_cleared
signal triggered

const GRACE := 1.0
const RED := Color(0.8, 0.11, 0.11)

var active := true

@onready var _timer: Timer = $Timer


func _ready() -> void:
	_timer.timeout.connect(func():
		active = false
		triggered.emit())
	danger_started.connect(Audio.set_alarm.bind(true))
	danger_cleared.connect(Audio.set_alarm.bind(false))


func _exit_tree() -> void:
	Audio.set_alarm(false)


func is_over_line(p: Planet, now: float) -> bool:
	return p.settled and not p.merging and now - p.dropped_at > GRACE \
			and p.global_position.distance_to(Arena.CENTER) + p.data.radius > Arena.DANGER_RADIUS


func _physics_process(_delta: float) -> void:
	if not active:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var over := false
	for p in get_tree().get_nodes_in_group("planets"):
		if is_over_line(p, now):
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
	if _timer.is_stopped():
		return
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 10.0)
	if Art.is_pixel():
		var q := Art.PIXEL_SIZE
		var col := RED if pulse > 0.5 else Color("#ff4a4a")
		for i in 96:
			var p := Art.snap(Arena.CENTER + Vector2.from_angle(i * TAU / 96.0) * Arena.DANGER_RADIUS)
			draw_rect(Rect2(p - Vector2(q, q), Vector2(q, q) * 2.0), col)
		return
	draw_arc(Arena.CENTER, Arena.DANGER_RADIUS, 0.0, TAU, 128, Color(RED, 0.5 + 0.5 * pulse), 4.0, true)
