extends Node2D
## The two-Suns finale: a black hole opens where they met, pulls nearby bodies
## in, swallows anything that falls into its core, then closes.

const MAX_RADIUS := 150.0
const CORE := 0.45
const PULL := 2600.0
const LIFE := 3.0

var _r := 0.0
var _t := 0.0


func _ready() -> void:
	var t := create_tween()
	t.tween_property(self, "_r", MAX_RADIUS, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(LIFE - 1.2)
	t.tween_property(self, "_r", 0.0, 0.6).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	_t += delta
	for p in get_tree().get_nodes_in_group("planets"):
		var body := p as Planet
		if body == null or body.merging or body.freeze:
			continue
		var to := global_position - body.global_position
		var d := to.length()
		if d < _r * CORE:
			body.merging = true
			_swallow(body)
		elif d < _r * 2.0:
			body.apply_central_force(to.normalized() * PULL * body.mass)
	queue_redraw()


func _swallow(body: Planet) -> void:
	body.freeze = true
	body.collision_layer = 0
	var t := create_tween().set_parallel()
	t.tween_property(body, "global_position", global_position, 0.35)
	t.tween_property(body, "scale", Vector2.ZERO, 0.35)
	t.chain().tween_callback(body.queue_free)


func _draw() -> void:
	if _r <= 0.0:
		return
	var spin := _t * 2.0
	for i in 3:
		var rr := _r * (0.75 - i * 0.12)
		var c := Color(1.0, 0.55 - i * 0.12, 0.15, 0.5 - i * 0.12)
		draw_arc(Vector2.ZERO, rr, spin + i, spin + i + PI * 1.4, 48, c, _r * 0.08, true)
	draw_arc(Vector2.ZERO, _r * CORE * 1.07, 0.0, TAU, 64, Color(1.0, 0.89, 0.67, 0.8), 3.0, true)
	draw_circle(Vector2.ZERO, _r * CORE, Color.BLACK)
