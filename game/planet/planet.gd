class_name Planet
extends RigidBody2D
## One celestial body. Reports when it touches a twin of the same tier;
## game.gd does the merging.

signal touched_twin(a: Planet, b: Planet)
## The first time this body touches the pile or the hole after a throw.
signal landed


var tier := 0
var data: PlanetTier
var merging := false
## Seconds of game time since this body was thrown or made. Game time stops
## while paused, unlike the wall clock.
var age := 0.0
## False while flying from the orbit; true from the first time it touches
## anything. Settled bodies get some damping so the pile calms down.
var settled := false

@onready var _view: BodyView = $View


func setup(t: int, d: PlanetTier) -> void:
	tier = t
	data = d
	var shape := CircleShape2D.new()
	shape.radius = d.radius
	$CollisionShape2D.shape = shape
	mass = 1.0 + tier * 0.6
	var view: BodyView = $View
	view.hole_center = Arena.CENTER
	view.setup(d)


func _ready() -> void:
	if not settled:
		linear_damp = Tuning.flight_damp
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	age += delta


## Re-applies the drag after the debug panel changes it.
func apply_tuning() -> void:
	linear_damp = Tuning.settled_damp if settled else Tuning.flight_damp


func _on_body_entered(other: Node) -> void:
	if not settled:
		settled = true
		linear_damp = Tuning.settled_damp
		landed.emit()
	_check_twin(other)


func _check_twin(other: Node) -> void:
	if other is Planet and other.tier == tier and not merging and not other.merging:
		# Both bodies see the contact; only the lower id reports it, so it merges once.
		if get_instance_id() < other.get_instance_id():
			touched_twin.emit(self, other)
