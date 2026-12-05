class_name Arena
extends Node2D
## The play space: a black hole at the centre that everything falls into, the
## outer orbit the player throws from, and the danger ring between them.

const CENTER := Vector2(360, 690)
const HOLE_RADIUS := 36.0
const ORBIT_RADIUS := 325.0
const DANGER_RADIUS := 263.0

const ICE := Color(0.561, 0.827, 1.0)

var _t := 0.0

@onready var _hole: StaticBody2D = $Hole
@onready var _gravity: Area2D = $Gravity


func _ready() -> void:
	position = Vector2.ZERO
	_hole.position = CENTER
	(_hole.get_node("Shape").shape as CircleShape2D).radius = HOLE_RADIUS
	_apply_tuning()
	Tuning.changed.connect(_apply_tuning)
	_gravity.position = CENTER
	_gravity.gravity_space_override = Area2D.SPACE_OVERRIDE_REPLACE
	_gravity.gravity_point = true
	_gravity.gravity_point_center = Vector2.ZERO
	_gravity.gravity_point_unit_distance = 0.0


## Gravity and hole spin come from Tuning, so the debug panel can change them.
func _apply_tuning() -> void:
	_gravity.gravity = Tuning.gravity
	# The turning hole drags whatever rests on it, so the pile rotates.
	_hole.constant_angular_velocity = Tuning.hole_spin


func _process(delta: float) -> void:
	if not Settings.performance_mode:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var c := CENTER
	# Outer orbit: dotted ring with ticks every 15 degrees.
	var dot := Color(ICE, 0.35)
	for i in 120:
		var a := i * TAU / 120.0
		draw_circle(c + Vector2.from_angle(a) * ORBIT_RADIUS, 1.4, dot)
	for i in 24:
		var a := i * TAU / 24.0
		var d := Vector2.from_angle(a)
		draw_line(c + d * (ORBIT_RADIUS - 6), c + d * (ORBIT_RADIUS + 6), Color(ICE, 0.25), 1.5)
	draw_arc(c, DANGER_RADIUS, 0.0, TAU, 128, Color(ICE, 0.18), 2.0, true)
	# Accretion glow and swirl.
	for i in 6:
		var rr := HOLE_RADIUS * (3.2 - i * 0.35)
		draw_circle(c, rr, Color(1.0, 0.45, 0.1, 0.035 + i * 0.012))
	for i in 3:
		var rr := HOLE_RADIUS * (1.25 + i * 0.28)
		var a0 := _t * (1.6 - i * 0.4) + i * 2.1
		draw_arc(c, rr, a0, a0 + PI * 1.2, 40, Color(1.0, 0.62 - i * 0.12, 0.2, 0.45 - i * 0.1), 4.0 - i, true)
	draw_arc(c, HOLE_RADIUS * 1.04, 0.0, TAU, 64, Color(1.0, 0.89, 0.67, 0.85), 2.2, true)
	draw_circle(c, HOLE_RADIUS, Color.BLACK)
