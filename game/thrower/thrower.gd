extends Node2D
## Holds the next body on the outer orbit and throws it toward the black hole.
##
## Mouse / touch: point (or press) to choose where on the orbit to throw from,
## then drag along the orbit. The farther you drag, the more sideways speed the
## body gets and the wider it curves around the hole. Release to throw; a tap
## drops it straight in.
## Keys: A/D or Left/Right move around the orbit, W/S or Up/Down set the curve,
## Space or Enter throws.

signal thrown(tier: int, pos: Vector2, velocity: Vector2)
signal next_changed(tier: int)

## Small push toward the hole, so even a tap starts falling at once.
const INWARD_SPEED := 60.0
## Dragging this far along the orbit (radians) gives full power.
const FULL_SWEEP := 0.9
## The pointer only aims while it is within this many pixels of the orbit, so
## moving across the middle of the screen doesn't swing the throw spot around.
const AIM_BAND := 80.0
## While dragging, the pointer must stay this far from the hole to count;
## near the centre its angle jumps too much to read as a drag.
const DRAG_MIN_DISTANCE := 120.0
const KEY_TURN := 1.8
const KEY_POWER := 1.2
const PREVIEW_STEPS := 900
const PREVIEW_DT := 1.0 / 60.0

const ICE := Color(0.561, 0.827, 1.0)
const RED := Color(0.8, 0.11, 0.11)

var ladder: PlanetLadder
var current := 0
var next := 0
var enabled := true
## Where on the orbit the body sits, in radians (−PI/2 is the top).
var angle := -PI / 2.0
## −1 … 1: which way and how hard the throw curves.
var power := 0.0

## Set by the debug panel: when 0 or more, every throw uses this tier.
var forced_tier := -1

var _ready_to_throw := true
var _dragging := false
var _drag_start := 0.0
var _rng := RandomNumberGenerator.new()
var _preview: PackedVector2Array = []

@onready var _timer: Timer = $ThrowTimer


func _ready() -> void:
	_rng.randomize()
	_timer.timeout.connect(func(): _ready_to_throw = true)


func start(l: PlanetLadder) -> void:
	ladder = l
	current = ladder.roll(_rng)
	next = ladder.roll(_rng)
	next_changed.emit(next)


## Debug: hold this tier now, and keep using it while forced is true.
func force_tier(t: int, forced: bool) -> void:
	forced_tier = t if forced else -1
	current = t


func held_position() -> Vector2:
	return Arena.CENTER + Vector2.from_angle(angle) * Arena.ORBIT_RADIUS


## Launch velocity for a given orbit angle and power.
static func launch_velocity(at_angle: float, p: float) -> Vector2:
	var side := Vector2.from_angle(at_angle + PI / 2.0) * Tuning.max_side_speed * p
	var inward := -Vector2.from_angle(at_angle) * INWARD_SPEED
	return side + inward


func _pointer_angle() -> float:
	return (get_global_mouse_position() - Arena.CENTER).angle()


func _pointer_distance() -> float:
	return get_global_mouse_position().distance_to(Arena.CENTER)


func _in_aim_band() -> bool:
	return absf(_pointer_distance() - Arena.ORBIT_RADIUS) <= AIM_BAND


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			# Only a press on or near the orbit picks up the body.
			if not _in_aim_band():
				return
			_dragging = true
			angle = _pointer_angle()
			_drag_start = angle
			power = 0.0
		elif _dragging:
			_dragging = false
			throw()
	elif event is InputEventMouseMotion:
		if _dragging:
			if _pointer_distance() >= DRAG_MIN_DISTANCE:
				var sweep := wrapf(_pointer_angle() - _drag_start, -PI, PI)
				power = clampf(sweep / FULL_SWEEP, -1.0, 1.0)
		elif _in_aim_band():
			angle = _pointer_angle()
	elif event is InputEventKey and event.is_action_pressed("drop", false):
		throw()


func _process(delta: float) -> void:
	if not enabled:
		return
	if not _dragging:
		angle += Input.get_axis("move_left", "move_right") * KEY_TURN * delta
		power = clampf(power + Input.get_axis("power_down", "power_up") * KEY_POWER * delta, -1.0, 1.0)
	_update_preview()
	queue_redraw()


func throw() -> void:
	if not enabled or not _ready_to_throw or ladder == null:
		return
	thrown.emit(current, held_position(), launch_velocity(angle, power))
	current = next if forced_tier < 0 else forced_tier
	next = ladder.roll(_rng)
	next_changed.emit(next)
	power = 0.0
	_ready_to_throw = false
	_timer.start()


## Steps the same physics Godot uses (velocity first, then position) until the
## body would touch the hole or a body already in the pile.
func _update_preview() -> void:
	_preview.clear()
	if ladder == null:
		return
	var r := ladder.get_tier(current).radius
	var pos := held_position()
	var vel := launch_velocity(angle, power)
	var pile := get_tree().get_nodes_in_group("planets")
	for i in PREVIEW_STEPS:
		var to_hole := Arena.CENTER - pos
		vel += to_hole.normalized() * Tuning.gravity * PREVIEW_DT
		vel *= maxf(0.0, 1.0 - Tuning.flight_damp * PREVIEW_DT)
		pos += vel * PREVIEW_DT
		_preview.append(pos)
		if to_hole.length() <= Arena.HOLE_RADIUS + r:
			break
		var hit := false
		for p in pile:
			if (p as Planet).global_position.distance_to(pos) <= (p as Planet).data.radius + r:
				hit = true
				break
		if hit:
			break


func _draw() -> void:
	if ladder == null or not enabled:
		return
	var d := ladder.get_tier(current)
	var held := held_position()
	# Trajectory dots, fading with distance, and a ghost where it lands.
	if _ready_to_throw:
		var n := _preview.size()
		for i in range(2, n, 3):
			var k := float(i) / n
			draw_circle(_preview[i], 3.4 * (1.0 - k * 0.35), Color(ICE, 1.0 - k * 0.55))
		if n > 0:
			draw_arc(_preview[n - 1], d.radius, 0.0, TAU, 40, Color(ICE, 0.8), 2.0, true)
	# Drag sweep along the orbit and the power bar.
	if absf(power) > 0.01:
		var sweep := power * FULL_SWEEP
		var from := _drag_start if _dragging else angle
		draw_arc(Arena.CENTER, Arena.ORBIT_RADIUS, from, from + sweep, 32, Color(RED, 0.9), 4.0, true)
		var bar := Rect2(held + Vector2(-50, -d.radius - 30), Vector2(100, 10))
		draw_rect(bar, Color(0.031, 0.047, 0.118, 0.8))
		draw_rect(Rect2(bar.position, Vector2(100 * absf(power), 10)), RED)
	# Faint band showing where the pointer aims (desktop hover).
	draw_arc(Arena.CENTER, Arena.ORBIT_RADIUS, 0.0, TAU, 128, Color(ICE, 0.025), AIM_BAND * 2.0, true)
	# The held body with a red selection ring.
	var c := d.color
	if not _ready_to_throw:
		c.a = 0.35
	draw_arc(held, d.radius + 8, 0.0, TAU, 40, Color(RED, 0.85 if _ready_to_throw else 0.3), 2.5, true)
	draw_circle(held, d.radius, c)
