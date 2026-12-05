extends Node2D
## Main menu decoration: a small black hole with a few planets circling it on
## tilted orbits, drawn in the current art style.

const LADDER := preload("res://data/planet_ladder.tres")
# tier index, orbit radius, angular speed, starting angle
const ORBITS := [[3, 150.0, 0.24, 0.0], [6, 215.0, 0.18, 2.1], [1, 112.0, 0.36, 4.0], [8, 285.0, 0.13, 1.2], [4, 250.0, 0.2, 3.6]]
const TILT := 0.36
const SCALE := 0.55

var _views: Array[BodyView] = []
var _t := 0.0


func _ready() -> void:
	var hole := HoleView.new()
	hole.radius = 34.0
	add_child(hole)
	for o in ORBITS:
		var v := BodyView.new()
		add_child(v)
		v.setup(LADDER.get_tier(o[0]), LADDER.get_tier(o[0]).radius * SCALE)
		v.hole_center = global_position
		_views.append(v)
	Art.changed.connect(queue_redraw)
	_place()


func _process(delta: float) -> void:
	_t += delta * Art.detail()
	_place()


func _place() -> void:
	for i in _views.size():
		var o: Array = ORBITS[i]
		var a: float = o[3] + _t * o[2]
		var v := _views[i]
		v.at = Vector2(cos(a) * o[1], sin(a) * o[1] * TILT)
		# Behind the hole on the far half of the orbit, in front on the near half.
		v.z_index = 1 if sin(a) > 0.0 else -1
		v.hole_center = global_position


func _draw() -> void:
	for o in ORBITS:
		var r: float = o[1]
		if Art.is_pixel():
			for k in 72:
				if k % 2 == 0:
					var p := Vector2(cos(k * TAU / 72.0) * r, sin(k * TAU / 72.0) * r * TILT)
					draw_rect(Rect2((p / Art.PIXEL_SIZE).round() * Art.PIXEL_SIZE, Vector2.ONE * Art.PIXEL_SIZE), Color(0.561, 0.827, 1.0, 0.35))
		else:
			var pts := PackedVector2Array()
			for k in 97:
				pts.append(Vector2(cos(k * TAU / 96.0) * r, sin(k * TAU / 96.0) * r * TILT))
			draw_polyline(pts, Color(0.561, 0.827, 1.0, 0.12), 1.5, true)
