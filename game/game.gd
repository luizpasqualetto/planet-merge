extends Node2D
## The play screen. Owns the score, the merge rules and the end of a run.

const BLACK_HOLE_POINTS := 500
const COMBO_WINDOW := 1.0
const COMBO_STEP := 0.1
const TOUCH_GAP := 1.5
## Screen shake: how far (px) and how fast it settles. Off in performance mode,
## which is also on for visitors who ask for reduced motion.
const SHAKE_MAX := 14.0
const SHAKE_DECAY := 1.6

const PLANET := preload("res://game/planet/planet.tscn")
const BURST := preload("res://game/fx/merge_burst.tscn")
const POPUP := preload("res://game/fx/score_popup.tscn")
const BLACK_HOLE := preload("res://game/fx/black_hole.tscn")
const DEBUG_PANEL := preload("res://game/debug/debug_panel.gd")

@export var ladder: PlanetLadder = preload("res://data/planet_ladder.tres")

var score := 0
var biggest := 0
var over := false
var _combo := 0
var _last_merge := -10.0
## Game time in seconds; stops while paused.
var _clock := 0.0
## 0..1; the shake offset grows with its square, so small bumps stay subtle.
var trauma := 0.0

@onready var _planets: Node2D = $Planets
@onready var _fx: Node2D = $FX
@onready var _thrower := $Thrower
@onready var _hud := $HUD
@onready var _danger := $DangerRing
@onready var _pause := $PauseMenu
@onready var _game_over := $GameOver
@onready var _camera: Camera2D = $Camera


func _ready() -> void:
	_hud.ladder = ladder
	_hud.set_score(0)
	_hud.set_best(Highscores.best())
	_hud.pause_pressed.connect(_pause.open)
	_thrower.thrown.connect(_on_thrown)
	_thrower.next_changed.connect(_hud.set_next)
	_danger.triggered.connect(_end_run)
	_pause.restart_requested.connect(Router.reload)
	_game_over.play_again.connect(Router.reload)
	_thrower.start(ladder)
	Tuning.changed.connect(_on_tuning_changed)
	var debug := DEBUG_PANEL.new()
	debug.name = "DebugPanel"
	add_child(debug)
	debug.setup(self)
	_hud.debug_pressed.connect(debug.toggle)


func _on_tuning_changed() -> void:
	for p in _planets.get_children():
		(p as Planet).apply_tuning()


func shake(amount: float) -> void:
	if Settings.performance_mode:
		return
	trauma = minf(trauma + amount, 1.0)


func _process(delta: float) -> void:
	if trauma <= 0.0:
		return
	trauma = maxf(trauma - SHAKE_DECAY * delta, 0.0)
	var s := trauma * trauma * SHAKE_MAX
	_camera.offset = Vector2(randf_range(-s, s), randf_range(-s, s))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not over:
		_pause.open()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Pause when the browser tab or window loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not over and is_node_ready():
		_pause.open()


func _physics_process(delta: float) -> void:
	_clock += delta
	# The physics engine only reports bodies that press into each other. Two twins
	# resting exactly side by side look touching but never report a contact, so
	# also merge any pair whose edges are within TOUCH_GAP pixels.
	if over:
		return
	var ps := _planets.get_children()
	for i in ps.size():
		var a: Planet = ps[i]
		if a.merging:
			continue
		for j in range(i + 1, ps.size()):
			var b: Planet = ps[j]
			if b.tier == a.tier and not b.merging and \
					a.global_position.distance_to(b.global_position) <= a.data.radius + b.data.radius + TOUCH_GAP:
				_on_touched_twin(a, b)
				break


func _on_thrown(t: int, pos: Vector2, vel: Vector2) -> void:
	_spawn_planet(t, pos, vel)
	Audio.play("throw")


func _on_touched_twin(a: Planet, b: Planet) -> void:
	if over or not is_instance_valid(a) or not is_instance_valid(b) or a.merging or b.merging:
		return
	a.merging = true
	b.merging = true
	var pos := (a.global_position + b.global_position) / 2.0
	var vel := (a.linear_velocity + b.linear_velocity) / 2.0
	var next := a.tier + 1
	a.queue_free()
	b.queue_free()
	if next >= ladder.size():
		# Two Suns collapse into a black hole.
		add_score(BLACK_HOLE_POINTS, pos, Color("#ffcf8a"))
		_spawn_black_hole.call_deferred(pos)
		Audio.play("hole")
		shake(1.0)
		return
	var d := ladder.get_tier(next)
	biggest = maxi(biggest, next)
	add_score(d.points, pos, d.color)
	if not Settings.performance_mode:
		var burst := BURST.instantiate()
		_fx.add_child(burst)
		burst.burst(pos, d.color, d.radius)
	# Physics callbacks can't add bodies directly, so wait for the next idle frame.
	_spawn_planet.call_deferred(next, pos, vel, true)
	Audio.play_merge(next)
	if d.is_star:
		Audio.play("star")
	# Big merges thump the screen; small ones don't.
	if next >= 4:
		shake(0.25 + 0.06 * (next - 4))


## Merges within COMBO_WINDOW seconds of each other add 10% per step.
func add_score(points: int, pos: Vector2, tint: Color) -> void:
	var now := _clock
	_combo = _combo + 1 if now - _last_merge <= COMBO_WINDOW else 1
	_last_merge = now
	var gained := roundi(points * (1.0 + COMBO_STEP * (_combo - 1)))
	score += gained
	_hud.set_score(score)
	if _combo >= 2:
		_hud.show_combo(_combo)
		Audio.play("combo")
	var popup := POPUP.instantiate()
	_fx.add_child(popup)
	popup.pop(pos, gained, tint)


func _spawn_planet(t: int, pos: Vector2, vel := Vector2.ZERO, settled := false) -> Planet:
	var p: Planet = PLANET.instantiate()
	p.setup(t, ladder.get_tier(t))
	if settled:
		p.settled = true
		p.linear_damp = Tuning.settled_damp
	p.position = pos
	p.linear_velocity = vel
	p.touched_twin.connect(_on_touched_twin)
	p.landed.connect(func(): Audio.play_tier("land", p.tier))
	p.add_to_group("planets")
	_planets.add_child(p)
	biggest = maxi(biggest, t)
	return p


func _spawn_black_hole(pos: Vector2) -> void:
	var bh := BLACK_HOLE.instantiate()
	bh.position = pos
	_fx.add_child(bh)


func _end_run() -> void:
	if over:
		return
	over = true
	_thrower.enabled = false
	_thrower.queue_redraw()
	for p in _planets.get_children():
		(p as Planet).set_deferred("freeze", true)
	Audio.set_alarm(false)
	Audio.play("over")
	shake(0.5)
	_game_over.open(score, biggest, ladder.get_tier(biggest).name_key)
