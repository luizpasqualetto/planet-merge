class_name Field
extends StaticBody2D
## The containment field: two walls and a floor, drawn as glass with an ice-blue edge.

const LEFT := 60.0
const RIGHT := 660.0
const TOP := 280.0
const FLOOR := 1220.0
const WALL := 40.0

const ICE := Color("#8fd3ff")
const GLASS := Color(0.031, 0.047, 0.118, 0.66)


func _ready() -> void:
	_add_wall(Rect2(LEFT - WALL, TOP, WALL, FLOOR - TOP + WALL))
	_add_wall(Rect2(RIGHT, TOP, WALL, FLOOR - TOP + WALL))
	_add_wall(Rect2(LEFT, FLOOR, RIGHT - LEFT, WALL))


func _add_wall(r: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = r.size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = r.get_center()
	add_child(cs)


func _draw() -> void:
	draw_rect(Rect2(LEFT, TOP, RIGHT - LEFT, FLOOR - TOP), GLASS)
	var edge := ICE
	edge.a = 0.5
	draw_line(Vector2(LEFT, TOP), Vector2(LEFT, FLOOR), edge, 2.0, true)
	draw_line(Vector2(RIGHT, TOP), Vector2(RIGHT, FLOOR), edge, 2.0, true)
	draw_line(Vector2(LEFT, FLOOR), Vector2(RIGHT, FLOOR), edge, 2.0, true)
