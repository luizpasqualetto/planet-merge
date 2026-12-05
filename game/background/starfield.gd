extends Node2D
## Twinkling stars behind everything. Replaced by a shader in the art pass.

const COUNT := 160

var _stars: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in COUNT:
		_stars.append([Vector2(rng.randf() * 720.0, rng.randf() * 1280.0),
				rng.randf_range(0.6, 2.0), rng.randf_range(0.25, 0.9), rng.randf() * TAU])


func _process(_delta: float) -> void:
	if not Settings.performance_mode:
		queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s in _stars:
		var a: float = s[2]
		if not Settings.performance_mode:
			a *= 0.7 + 0.3 * sin(t * 1.5 + s[3])
		draw_rect(Rect2(s[0], Vector2(s[1], s[1])), Color(0.875, 0.9, 1.0, a))
