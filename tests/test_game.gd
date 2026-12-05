extends Node
## Headless checks for the merge rules and the orbital throw. Run with:
##   godot --headless --path . res://tests/test_game.tscn
## Prints PASS/FAIL per check and exits with code 1 on any failure.

const C := Arena.CENTER

var failures := 0


func _ready() -> void:
	await _test_pair_merges_once()
	await _test_crowded_pile()
	await _test_two_suns()
	await _test_preview_matches_flight()
	await _test_strong_throw_still_lands()
	await _test_game_over()
	await _test_tuning_applies_live()
	await _test_debug_panel()
	_test_highscores()
	await _test_menus_load()
	await _test_art_style_switch()
	await _test_sounds()
	print("RESULT: ", "FAIL (%d)" % failures if failures else "ALL PASSED")
	get_tree().quit(1 if failures else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _new_game() -> Node:
	var g: Node = load("res://game/game.tscn").instantiate()
	add_child(g)
	g.get_node("Thrower").enabled = false
	await get_tree().process_frame
	return g


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _planets(g: Node) -> Array:
	return g.get_node("Planets").get_children().filter(func(p): return not p.is_queued_for_deletion())


func _free(g: Node) -> void:
	g.queue_free()
	await get_tree().process_frame


func _test_pair_merges_once() -> void:
	var g := await _new_game()
	g._spawn_planet(0, C + Vector2(-15, -140))
	g._spawn_planet(0, C + Vector2(15, -140))
	await _frames(120)
	var ps := _planets(g)
	_check(ps.size() == 1 and ps[0].tier == 1, "two asteroids become exactly one moon (got %s)" % [ps.map(func(p): return p.tier)])
	_check(g.score == 3, "score is a moon's 3 points (got %d)" % g.score)
	await _free(g)


## Sum of 2^tier never changes when two tier-n bodies become one tier n+1.
func _weight(ps: Array) -> int:
	var w := 0
	for p in ps:
		w += 1 << p.tier
	return w


func _test_crowded_pile() -> void:
	var g := await _new_game()
	g.get_node("DangerRing").active = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var expected := 0
	for i in 50:
		var t := rng.randi_range(0, 2)
		expected += 1 << t
		g._spawn_planet(t, C + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(150, 300))
		if i % 5 == 0:
			await _frames(2)
	await _frames(900)
	var ps := _planets(g)
	_check(_weight(ps) == expected, "no body is lost or duplicated in a crowded pile (weight %d, expected %d)" % [_weight(ps), expected])
	var twins := 0
	for a in ps:
		for b in ps:
			if a.get_instance_id() < b.get_instance_id() and a.tier == b.tier \
					and a.global_position.distance_to(b.global_position) < a.data.radius + b.data.radius - 2.0:
				twins += 1
	_check(twins == 0 and ps.size() < 50, "the pile merges and no twins stay touching (found %d)" % twins)
	var far := ps.filter(func(p): return p.global_position.distance_to(C) > 600.0)
	_check(far.is_empty(), "nothing drifts away from the hole (%d far away)" % far.size())
	await _free(g)


func _test_two_suns() -> void:
	var g := await _new_game()
	g._spawn_planet(10, C + Vector2(-150, -200))
	g._spawn_planet(10, C + Vector2(150, -200))
	await _frames(300)
	_check(_planets(g).size() == 0, "two Suns leave no body behind")
	_check(g.score >= 500, "black hole scores 500 (got %d)" % g.score)
	await _free(g)


## Throws a body and checks it first touches the pile where the preview said.
func _throw_and_compare(g: Node, at_angle: float, p: float) -> float:
	var th = g.get_node("Thrower")
	th.enabled = true
	th.current = 5  # bigger than anything the small pile can merge into
	th.angle = at_angle
	th.power = p
	th._update_preview()
	var predicted: Vector2 = th._preview[th._preview.size() - 1]
	th.throw()
	await get_tree().process_frame
	var body: Planet = _planets(g).back()
	th.enabled = false
	var landed := Vector2.INF
	for i in 400:
		await get_tree().physics_frame
		if not is_instance_valid(body):
			break
		if body.settled:
			landed = body.global_position
			break
	return landed.distance_to(predicted) if landed != Vector2.INF else INF


func _test_preview_matches_flight() -> void:
	var g := await _new_game()
	# A small pile to land on, settled first.
	for i in 6:
		g._spawn_planet(i % 3, C + Vector2.from_angle(i * TAU / 6.0) * 120.0)
	await _frames(240)
	var straight: float = await _throw_and_compare(g, -PI / 2.0, 0.0)
	_check(straight < 20.0, "a tap lands where the preview ghost is (off by %.1f px)" % straight)
	await _frames(120)
	var curved: float = await _throw_and_compare(g, PI * 0.15, 0.7)
	_check(curved < 25.0, "a curved throw lands where the preview ghost is (off by %.1f px)" % curved)
	await _free(g)


func _test_strong_throw_still_lands() -> void:
	var g := await _new_game()
	g.get_node("DangerRing").active = false
	var th = g.get_node("Thrower")
	th.enabled = true
	th.current = 0
	th.angle = -PI / 2.0
	th.power = 1.0
	th.throw()
	await get_tree().process_frame
	var body: Planet = _planets(g).back()
	var start := Time.get_ticks_msec()
	for i in 600:
		await get_tree().physics_frame
		if body.settled:
			break
	var secs := (Time.get_ticks_msec() - start) / 1000.0
	_check(body.settled, "a full-power throw into an empty arena still falls in and settles")
	_check(secs < 4.5, "it lands within 4.5 s of real time (took %.1f s)" % secs)
	await _free(g)


func _test_game_over() -> void:
	var g := await _new_game()
	# A body still flying in from the orbit never ends the run.
	var flying: Planet = g._spawn_planet(4, C + Vector2(0, -Arena.ORBIT_RADIUS))
	flying.gravity_scale = 0.0
	await get_tree().create_timer(2.6, true, true).timeout
	_check(not g.over, "a body still in flight past the ring doesn't end the run")
	# A settled body sticking out past the ring does, after the countdown.
	flying.settled = true
	await get_tree().create_timer(1.5, true, true).timeout
	_check(not g.over, "no game over before the 2 s countdown ends")
	await get_tree().create_timer(1.0, true, true).timeout
	_check(g.over, "a settled body past the danger ring ends the run")
	_check(g.get_node("GameOver").visible, "game over screen opens")
	await _free(g)


func _test_tuning_applies_live() -> void:
	var g := await _new_game()
	var p: Planet = g._spawn_planet(2, C + Vector2(0, -200))
	Tuning.set_value("gravity", 2000.0)
	Tuning.set_value("flight_damp", 1.2)
	_check(is_equal_approx(g.get_node("Arena/Gravity").gravity, 2000.0), "changing gravity updates the arena at once")
	_check(is_equal_approx(p.linear_damp, 1.2), "changing flight drag updates bodies already in flight")
	Tuning.reset()
	_check(Tuning.is_default() and is_equal_approx(g.get_node("Arena/Gravity").gravity, 1400.0), "reset restores the defaults")
	await _free(g)


func _test_debug_panel() -> void:
	var g := await _new_game()
	var dbg = g.get_node_or_null("DebugPanel")
	_check(dbg != null, "the game has a debug panel")
	if dbg == null:
		await _free(g)
		return
	dbg._tier.select(6)
	dbg._spawn()
	await get_tree().process_frame
	var ps := _planets(g)
	_check(ps.size() == 1 and ps[0].tier == 6, "debug Spawn adds the chosen tier")
	dbg._keep.button_pressed = true
	var th = g.get_node("Thrower")
	th.enabled = true
	th.throw()
	_check(th.current == 6, "debug Hold + Keep keeps throwing the chosen tier")
	dbg._clear()
	await get_tree().process_frame
	_check(_planets(g).is_empty(), "debug Clear pile empties the arena")
	await _free(g)


func _test_highscores() -> void:
	var saved: Array = Highscores.entries.duplicate(true)
	Highscores.entries = []
	_check(Highscores.clean_name("  Ana<script>  ") == "Anascript", "names keep only letters, digits, spaces, - and _")
	_check(Highscores.clean_name("ABCDEFGHIJKLMNOP").length() == 12, "names are cut to 12 characters")
	for i in 12:
		Highscores.add("P%d" % i, (i + 1) * 10, 0)
	_check(Highscores.entries.size() == 10 and Highscores.best() == 120, "the table keeps the top 10, best first")
	_check(not Highscores.qualifies(20) and Highscores.qualifies(40), "only a score above #10 qualifies")
	_check(Highscores.add("Tie", 120, 0) == 1, "a tie goes after the older entry")
	Highscores.entries = saved
	Highscores._save()


func _test_menus_load() -> void:
	for path in ["res://menus/main_menu/main_menu.tscn", "res://menus/settings/settings.tscn", "res://menus/highscores/highscores.tscn"]:
		var scene: Node = load(path).instantiate()
		add_child(scene)
		await get_tree().process_frame
		_check(scene.is_inside_tree(), "%s opens" % path.get_file())
		scene.queue_free()
		await get_tree().process_frame


func _test_art_style_switch() -> void:
	var before := Settings.art_style
	var g := await _new_game()
	g._spawn_planet(4, C + Vector2(0, -140))
	await get_tree().process_frame
	var view: BodyView = _planets(g)[0].get_node("View")
	var m := view.material as ShaderMaterial
	_check(m.get_shader_parameter("look") == 4 and m.get_shader_parameter("is_star") == false, "bodies get their tier's look in the body shader")
	Art.set_style(Art.PIXEL)
	_check(m.get_shader_parameter("style") == 1, "switching to Pixel restyles bodies already in play")
	_check(get_tree().root.theme == Art.THEMES[Art.PIXEL], "Pixel switches the UI theme")
	var hole: HoleView = g.get_node("Arena/HoleView")
	_check((hole.material as ShaderMaterial).get_shader_parameter("style") == 1, "Pixel restyles the black hole")
	_planets(g)[0].rotation = 1.0
	await get_tree().process_frame
	_check(is_zero_approx(view.global_rotation) and is_equal_approx(m.get_shader_parameter("roll"), 1.0), "the surface rolls with the body while the light stays put")
	_check(is_equal_approx(fmod(view.global_position.x, Art.PIXEL_SIZE), 0.0), "Pixel bodies sit on the art-pixel grid")
	Art.set_style(Art.NEBULA)
	_check(m.get_shader_parameter("style") == 0 and get_tree().root.theme == Art.THEMES[Art.NEBULA], "switching back to Nebula restores both")
	Settings.set_art_style(before)
	await _free(g)



func _test_sounds() -> void:
	var before := Settings.art_style
	for style in Audio.STYLES:
		var missing := []
		for n in Audio.SOUNDS + ["music"]:
			if not Audio.sets[style].has(n):
				missing.append(n)
		for n in Audio.TIERED:
			for t in Audio.TIERS:
				if not Audio.sets[style].has("%s_%02d" % [n, t]):
					missing.append("%s_%02d" % [n, t])
		_check(missing.is_empty(), "%s has every sound %s" % [style, missing])
		_check(Audio.sets[style]["music"].loop, "%s music loops" % style)
	Settings.set_art_style("pixel")
	_check(Audio.music_stream() == Audio.sets["pixel"]["music"], "Pixel style plays the chip music")
	Settings.set_art_style("nebula")
	_check(Audio.music_stream() == Audio.sets["nebula"]["music"], "Nebula style plays the ambient music")
	var g := await _new_game()
	Audio.last_played = ""
	g._on_thrown(0, C + Vector2(0, -300), Vector2.ZERO)
	_check(Audio.last_played == "throw", "a throw whooshes")
	var p: Planet = _planets(g)[0]
	await _frames(240)
	_check(p.settled, "the thrown body lands")
	await get_tree().create_timer(0.1).timeout
	var a: Planet = g._spawn_planet(8, C + Vector2(-60, -200), Vector2.ZERO, true)
	var b: Planet = g._spawn_planet(8, C + Vector2(60, -200), Vector2.ZERO, true)
	g._on_touched_twin(a, b)
	_check(Audio.last_played == "star", "merging two Gas giants into a Red dwarf plays the star sound")
	g._danger.danger_started.emit()
	_check(Audio.is_alarm_on(), "the danger warning repeats while a body is past the ring")
	g._end_run()
	_check(not Audio.is_alarm_on(), "the warning stops when the run ends")
	await _free(g)
	var btn := Button.new()
	add_child(btn)
	await get_tree().create_timer(0.1).timeout
	btn.pressed.emit()
	_check(Audio.last_played == "ui", "menu buttons click")
	btn.queue_free()
	Settings.set_art_style(before)
