class_name Arena
extends Node2D
## The play space: a black hole at the centre that everything falls into, the
## outer orbit the player throws from, and the danger ring between them.

const CENTER := Vector2(360, 690)
const HOLE_RADIUS := 36.0
## 1.1: the throw lane between the orbit and the danger ring is narrower
## (42 px, was 62) and the pile has more room inside the ring (288, was 263).
## The held body never reaches past the ring: 330 - 288 = 42 > Ice (41),
## the biggest body you can be given to throw.
const ORBIT_RADIUS := 330.0
const DANGER_RADIUS := 288.0

const ICE := Color(0.561, 0.827, 1.0)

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
	var view := HoleView.new()
	view.name = "HoleView"
	view.position = CENTER
	view.radius = HOLE_RADIUS * 0.94
	add_child(view)
	Art.changed.connect(queue_redraw)


## Gravity and hole spin come from Tuning, so the debug panel can change them.
func _apply_tuning() -> void:
	_gravity.gravity = Tuning.gravity
	# The turning hole drags whatever rests on it, so the pile rotates.
	_hole.constant_angular_velocity = Tuning.hole_spin


func _draw() -> void:
	var c := CENTER
	if Art.is_pixel():
		# Orbit as alternating art pixels, danger ring as faint dashes.
		var q := Art.PIXEL_SIZE
		for i in 120:
			var p := Art.snap(c + Vector2.from_angle(i * TAU / 120.0) * ORBIT_RADIUS)
			draw_rect(Rect2(p, Vector2(q, q)), ICE if i % 2 == 0 else Color(ICE, 0.25))
		for i in 64:
			if i % 2 == 0:
				var p := Art.snap(c + Vector2.from_angle(i * TAU / 64.0) * DANGER_RADIUS)
				draw_rect(Rect2(p, Vector2(q * 2.0, q)), Color(0.8, 0.11, 0.11, 0.8))
		return
	# Outer orbit: dotted ring with ticks every 15 degrees.
	var dot := Color(ICE, 0.35)
	for i in 120:
		draw_circle(c + Vector2.from_angle(i * TAU / 120.0) * ORBIT_RADIUS, 1.4, dot)
	for i in 24:
		var d := Vector2.from_angle(i * TAU / 24.0)
		draw_line(c + d * (ORBIT_RADIUS - 6), c + d * (ORBIT_RADIUS + 6), Color(ICE, 0.25), 1.5)
	# Danger ring: faint red dashes.
	for i in 48:
		var a := i * TAU / 48.0
		draw_arc(c, DANGER_RADIUS, a, a + TAU / 48.0 * 0.55, 6, Color(0.8, 0.11, 0.11, 0.3), 2.0, true)
