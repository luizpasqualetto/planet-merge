extends Node2D
## Holds the next body above the field. It follows the pointer or the arrow keys
## and drops on release (mouse or touch) or on Space / Enter.

signal dropped(tier: int, pos: Vector2)
signal next_changed(tier: int)

const KEY_SPEED := 700.0
const AIM := Color(0.561, 0.827, 1.0, 0.35)

var ladder: PlanetLadder
var current := 0
var next := 0
var enabled := true
var _ready_to_drop := true
var _rng := RandomNumberGenerator.new()

@onready var _timer: Timer = $DropTimer


func _ready() -> void:
	_rng.randomize()
	_timer.timeout.connect(func():
		_ready_to_drop = true
		queue_redraw())


func start(l: PlanetLadder) -> void:
	ladder = l
	current = ladder.roll(_rng)
	next = ladder.roll(_rng)
	next_changed.emit(next)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseMotion:
		_aim(get_global_mouse_position().x)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_aim(get_global_mouse_position().x)
		if not event.pressed:
			drop()
	elif event is InputEventKey and event.is_action_pressed("drop", false):
		drop()


func _process(delta: float) -> void:
	if not enabled:
		return
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		_aim(position.x + dir * KEY_SPEED * delta)


func _aim(x: float) -> void:
	var r := ladder.get_tier(current).radius if ladder else 0.0
	position.x = clampf(x, Field.LEFT + r, Field.RIGHT - r)
	queue_redraw()


func drop() -> void:
	if not enabled or not _ready_to_drop or ladder == null:
		return
	dropped.emit(current, position)
	current = next
	next = ladder.roll(_rng)
	next_changed.emit(next)
	_ready_to_drop = false
	_timer.start()
	_aim(position.x)


func _draw() -> void:
	if ladder == null or not enabled:
		return
	var d := ladder.get_tier(current)
	draw_line(Vector2(0, d.radius), Vector2(0, Field.FLOOR - position.y), AIM, 2.0)
	var c := d.color
	if not _ready_to_drop:
		c.a = 0.35
	draw_circle(Vector2.ZERO, d.radius, c)
