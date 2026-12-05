extends Node2D
## The ring between the pile and the orbit. If a settled body sticks out past
## it for COUNTDOWN seconds, the run ends. Bodies still in flight never count.

signal danger_started
signal danger_cleared
signal triggered

const GRACE := 1.0
const RED := Color(0.8, 0.11, 0.11)

var active := true
## Bodies past the line right now; they glow red.
var _over: Array[Planet] = []
var _t := 0.0

@onready var _timer: Timer = $Timer


func _ready() -> void:
	_timer.timeout.connect(func():
		active = false
		triggered.emit())
	danger_started.connect(Audio.set_alarm.bind(true))
	danger_cleared.connect(Audio.set_alarm.bind(false))


func _exit_tree() -> void:
	Audio.set_alarm(false)


func is_over_line(p: Planet) -> bool:
	return p.settled and not p.merging and p.age > GRACE \
			and p.global_position.distance_to(Arena.CENTER) + p.data.radius > Arena.DANGER_RADIUS


func _physics_process(delta: float) -> void:
	if not active:
		return
	_t += delta
	_over.clear()
	for p in get_tree().get_nodes_in_group("planets"):
		if is_over_line(p):
			_over.append(p)
	var over := not _over.is_empty()
	if over and _timer.is_stopped():
		_timer.start()
		danger_started.emit()
	elif not over and not _timer.is_stopped():
		_timer.stop()
		danger_cleared.emit()
	queue_redraw()


## 0 when the warning starts, 1 when the run ends.
func progress() -> float:
	return 0.0 if _timer.is_stopped() else 1.0 - _timer.time_left / _timer.wait_time


func _draw() -> void:
	if _timer.is_stopped():
		return
	# The pulse speeds up as time runs out.
	var k := progress()
	var pulse := 0.5 + 0.5 * sin(_t * lerpf(8.0, 22.0, k))
	if Art.is_pixel():
		var q := Art.PIXEL_SIZE
		var col := RED if pulse > 0.5 else Color("#ff4a4a")
		for i in 96:
			var p := Art.snap(Arena.CENTER + Vector2.from_angle(i * TAU / 96.0) * Arena.DANGER_RADIUS)
			draw_rect(Rect2(p - Vector2(q, q), Vector2(q, q) * 2.0), col)
	else:
		draw_arc(Arena.CENTER, Arena.DANGER_RADIUS, 0.0, TAU, 128, Color(RED, 0.5 + 0.5 * pulse), 4.0, true)
	# Each body past the line glows red, so it's clear which one is the problem.
	for p in _over:
		if not is_instance_valid(p):
			continue
		var c := to_local(p.global_position)
		var r := p.data.radius
		if Art.is_pixel():
			var q := Art.PIXEL_SIZE
			var n := int(r * 0.6) + 16
			for i in n:
				if (i + int(_t * 12.0)) % 3 == 0:
					continue
				var at := Art.snap(c + Vector2.from_angle(i * TAU / n) * (r + 6.0))
				draw_rect(Rect2(at - Vector2(q, q) * 0.5, Vector2(q, q)), RED if pulse > 0.5 else Color("#ff4a4a"))
		else:
			# Soft rings outside the body (the ring draws above the pile).
			for j in 4:
				draw_arc(c, r + 5.0 + j * 3.5, 0.0, TAU, 48, Color(1.0, 0.2, 0.15, (0.3 - j * 0.07) * (0.5 + pulse)), 3.5, true)
			draw_arc(c, r + 2.5, 0.0, TAU, 48, Color(1.0, 0.35, 0.3, 0.55 + 0.45 * pulse), 2.5, true)
