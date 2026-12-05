extends Node
## Headless checks for the merge rules. Run with:
##   godot --headless --path . res://tests/test_game.tscn
## Prints PASS/FAIL per check and exits with code 1 on any failure.

var failures := 0


func _ready() -> void:
	await _test_pair_merges_once()
	await _test_crowded_pile()
	await _test_two_suns()
	await _test_game_over()
	print("RESULT: ", "FAIL (%d)" % failures if failures else "ALL PASSED")
	get_tree().quit(1 if failures else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _new_game() -> Node:
	var g: Node = load("res://game/game.tscn").instantiate()
	add_child(g)
	g.get_node("Dropper").enabled = false
	await get_tree().process_frame
	return g


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _planets(g: Node) -> Array:
	return g.get_node("Planets").get_children().filter(func(p): return not p.is_queued_for_deletion())


func _test_pair_merges_once() -> void:
	var g := await _new_game()
	g._spawn_planet(0, Vector2(330, 1150))
	g._spawn_planet(0, Vector2(362, 1150))
	await _frames(90)
	var ps := _planets(g)
	_check(ps.size() == 1 and ps[0].tier == 1, "two asteroids become exactly one moon (got %s)" % [ps.map(func(p): return p.tier)])
	_check(g.score == 3, "score is a moon's 3 points (got %d)" % g.score)
	g.queue_free()
	await get_tree().process_frame


## Sum of 2^tier never changes when two tier-n bodies become one tier n+1.
func _weight(ps: Array) -> int:
	var w := 0
	for p in ps:
		w += 1 << p.tier
	return w


func _test_crowded_pile() -> void:
	var g := await _new_game()
	g.get_node("DangerLine").active = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var expected := 0
	for i in 60:
		var t := rng.randi_range(0, 2)
		expected += 1 << t
		g._spawn_planet(t, Vector2(rng.randf_range(120, 600), rng.randf_range(400, 1100)))
		if i % 6 == 0:
			await _frames(2)
	await _frames(900)
	var ps := _planets(g)
	_check(_weight(ps) == expected, "no body is lost or duplicated in a crowded pile (weight %d, expected %d)" % [_weight(ps), expected])
	var touching_twins := 0
	for a in ps:
		for b in ps:
			if a.get_instance_id() < b.get_instance_id() and a.tier == b.tier \
					and a.global_position.distance_to(b.global_position) < a.data.radius + b.data.radius - 2.0:
				touching_twins += 1
	_check(touching_twins == 0 and _planets(g).size() < 60, "no twins left overlapping after the pile settles (found %d)" % touching_twins)
	g.queue_free()
	await get_tree().process_frame


func _test_two_suns() -> void:
	var g := await _new_game()
	g._spawn_planet(10, Vector2(226, 1080))
	g._spawn_planet(10, Vector2(494, 1080))
	await _frames(240)
	_check(_planets(g).size() == 0, "two Suns leave no body behind")
	_check(g.score >= 500, "black hole scores 500 (got %d)" % g.score)
	g.queue_free()
	await get_tree().process_frame


func _test_game_over() -> void:
	var g := await _new_game()
	# A fresh drop passing the line must not end the run.
	var p: Planet = g._spawn_planet(7, Vector2(360, 330))
	await _frames(30)
	_check(not g.over, "a fresh drop falling through the line doesn't end the run")
	# A settled body held over the line for 2 s does.
	var held: Planet = g._spawn_planet(3, Vector2(360, 330))
	held.gravity_scale = 0.0
	held.dropped_at -= 10.0
	await get_tree().create_timer(1.5, true, true).timeout
	_check(not g.over, "no game over before the 2 s countdown ends")
	await get_tree().create_timer(1.0, true, true).timeout
	_check(g.over, "a body held over the danger line ends the run")
	_check(g.get_node("GameOver").visible, "game over screen opens")
	g.queue_free()
	await get_tree().process_frame
