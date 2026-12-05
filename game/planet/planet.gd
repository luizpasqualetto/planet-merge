class_name Planet
extends RigidBody2D
## One celestial body. Reports when it touches a twin of the same tier;
## game.gd does the merging.

signal touched_twin(a: Planet, b: Planet)

## Drag while flying: a curved throw slowly spirals in instead of orbiting
## forever. The trajectory preview uses the same value.
const FLIGHT_DAMP := 0.4
## Drag once it has touched something, so the pile calms down.
const SETTLED_DAMP := 1.5

var tier := 0
var data: PlanetTier
var merging := false
var dropped_at := 0.0
## False while flying from the orbit; true from the first time it touches
## anything. Settled bodies get some damping so the pile calms down.
var settled := false

@onready var _surface: Sprite2D = $Surface
@onready var _shade: Sprite2D = $Shade


func setup(t: int, d: PlanetTier) -> void:
	tier = t
	data = d
	var shape := CircleShape2D.new()
	shape.radius = d.radius
	$CollisionShape2D.shape = shape
	mass = 1.0 + tier * 0.6
	if d.surface:
		var s := d.radius * 2.0 / d.surface.get_width()
		$Surface.texture = d.surface
		$Surface.scale = Vector2(s, s)
		$Shade.scale = Vector2(s, s)
	$Shade.visible = d.surface != null and not d.is_star
	queue_redraw()


func _ready() -> void:
	if not settled:
		linear_damp = FLIGHT_DAMP
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(_on_body_entered)
	dropped_at = Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	# The shade never turns, so light always comes from the same side.
	_shade.global_rotation = 0.0
	if Settings.performance_mode:
		_surface.global_rotation = 0.0


func _on_body_entered(other: Node) -> void:
	if not settled:
		settled = true
		linear_damp = SETTLED_DAMP
	_check_twin(other)


func _check_twin(other: Node) -> void:
	if other is Planet and other.tier == tier and not merging and not other.merging:
		# Both bodies see the contact; only the lower id reports it, so it merges once.
		if get_instance_id() < other.get_instance_id():
			touched_twin.emit(self, other)


func _draw() -> void:
	# Grey-box look until the art pass: a flat disc with a darker spot so rolling shows.
	if data == null or data.surface != null:
		return
	var r := data.radius
	draw_circle(Vector2.ZERO, r, data.color)
	draw_circle(Vector2(r * 0.4, -r * 0.25), r * 0.2, data.color.darkened(0.25))
	draw_arc(Vector2.ZERO, r - 1.0, 0.0, TAU, 48, data.color.lightened(0.35), 2.0, true)
