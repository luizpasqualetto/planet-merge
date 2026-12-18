extends Node
## Headless checks for the merge rules and the orbital throw. Run with:
##   godot --headless --path . res://tests/test_game.tscn
## Prints PASS/FAIL per check and exits with code 1 on any failure.

const C := Arena.CENTER

var failures := 0


func _ready() -> void:
	# The menus pop up the version notes for a version not seen yet; the menu
	# tests below look at the menus themselves.
	Settings.seen_version = VersionNotes.current()
	await _test_pair_merges_once()
	await _test_crowded_pile()
	await _test_two_suns()
	await _test_preview_matches_flight()
	await _test_strong_throw_still_lands()
	await _test_game_over()
	await _test_tuning_applies_live()
	await _test_debug_panel()
	_test_highscores()
	await _test_normal_mode_input()
	await _test_hard_mode_input()
	await _test_menus_load()
	await _test_art_style_switch()
	await _test_sounds()
	await _test_portuguese()
	_test_site_language()
	_check(SiteBridge.site_url("pasqualetto.tech") == "/" and SiteBridge.site_url("luizpasqualetto.github.io") == "https://pasqualetto.tech/", "Back to site reaches the portfolio from any host")
	await _test_performance_mode()
	await _test_polish()
	await _test_mute_buttons()
	await _test_no_overlaps()
	await _test_leaderboard()
	_test_play_area()
	await _test_secret_debug()
	await _test_version_notes()
	print("RESULT: ", "FAIL (%d)" % failures if failures else "ALL PASSED")
	get_tree().quit(1 if failures else 0)


## Buttons in `root` that a tap on their centre wouldn't reach, because a
## Control drawn after them (so on top) catches the mouse there, or that stick
## out of the 720x1280 screen.
func _unreachable(root: Node) -> Array[String]:
	var out: Array[String] = []
	var screen := Rect2(0, 0, 720, 1280)
	var order: Array[Node] = root.find_children("*", "Control", true, false)
	for i in order.size():
		var b := order[i] as BaseButton
		if b == null or not b.is_visible_in_tree():
			continue
		var r: Rect2 = b.get_global_rect()
		if not screen.encloses(r):
			out.append("%s off screen %s" % [b.name, r])
		for j in range(i + 1, order.size()):
			var c := order[j] as Control
			if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE \
					and not b.is_ancestor_of(c) and c.get_global_rect().has_point(r.get_center()):
				out.append("%s covered by %s" % [b.name, c.name])
	return out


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
	# Two Red dwarfs make a Sun, which collapses into a black hole by itself.
	g = await _new_game()
	var a: Planet = g._spawn_planet(9, C + Vector2(-100, -160), Vector2.ZERO, true)
	var b: Planet = g._spawn_planet(9, C + Vector2(100, -160), Vector2.ZERO, true)
	g._on_touched_twin(a, b)
	await _frames(20)
	_check(_planets(g).any(func(p): return p.tier == 10), "two Red dwarfs make a Sun")
	await get_tree().create_timer(g.SUN_COLLAPSE + 0.3).timeout
	_check(not _planets(g).any(func(p): return p.tier == 10) and g.score >= 500, "the Sun collapses into a black hole worth 500")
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


## Feeds a press, optional drag points, and a release to the thrower.
func _gesture(th, points: Array) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = points[0]
	th._unhandled_input(press)
	for p in points.slice(1):
		var m := InputEventMouseMotion.new()
		m.position = p
		th._unhandled_input(m)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = points[-1]
	th._unhandled_input(release)
	await get_tree().process_frame


func _on_orbit(a: float) -> Vector2:
	return C + Vector2.from_angle(a) * Arena.ORBIT_RADIUS


func _test_normal_mode_input() -> void:
	var g := await _new_game()
	var th = g.get_node("Thrower")
	th.enabled = true
	_check(not th.hard, "Normal mode lets the throw spot move")
	var hints := [0]
	th.too_weak.connect(func(): hints[0] += 1)
	await _gesture(th, [_on_orbit(0.3)])
	_check(_planets(g).is_empty(), "Normal: a tap on the orbit moves the body without throwing it")
	_check(is_equal_approx(th.angle, 0.3), "Normal: the tap moved the throw spot there")
	_check(hints[0] == 1, "Normal: a tap that throws nothing shows the drag hint")
	await _gesture(th, [_on_orbit(1.0), _on_orbit(1.05)])
	_check(_planets(g).is_empty(), "Normal: a drag shorter than the minimum throws nothing")
	th.power = 0.0
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	th._unhandled_input(key)
	await get_tree().process_frame
	_check(_planets(g).is_empty(), "Normal: Space with no curve doesn't drop straight in")
	await _gesture(th, [_on_orbit(1.0), _on_orbit(1.3), _on_orbit(1.5)])
	_check(_planets(g).size() == 1, "Normal: a long enough drag along the orbit throws")
	await _free(g)


func _test_hard_mode_input() -> void:
	var saved := Settings.game_mode
	Settings.game_mode = "hard"
	var g := await _new_game()
	Settings.game_mode = saved
	var th = g.get_node("Thrower")
	th.enabled = true
	_check(th.hard and is_equal_approx(th.angle, PI / 2.0), "Hard mode holds the body at the bottom of the orbit")
	_check(is_equal_approx(th.held_position().y, C.y + Arena.ORBIT_RADIUS), "the bottom of the orbit is the bottom of the screen side")
	var hover := InputEventMouseMotion.new()
	hover.position = _on_orbit(-PI / 2.0)
	th._unhandled_input(hover)
	await _gesture(th, [_on_orbit(0.0)])
	_check(is_equal_approx(th.angle, PI / 2.0) and _planets(g).is_empty(), "Hard: hovering or tapping elsewhere neither moves nor throws")
	await _gesture(th, [_on_orbit(0.0), _on_orbit(0.4), _on_orbit(0.7)])
	var ps := _planets(g)
	_check(ps.size() == 1, "Hard: a drag along the orbit throws")
	if ps.size() == 1:
		_check(ps[0].global_position.distance_to(_on_orbit(PI / 2.0)) < 30.0, "Hard: the throw leaves from the bottom")
	_check(g._game_over != null and g.mode == "hard", "the run knows it is Hard")
	await _free(g)


func _test_highscores() -> void:
	var saved: Dictionary = Highscores.lists.duplicate(true)
	var saved_mode := Settings.game_mode
	Settings.game_mode = "normal"
	Highscores.lists = {"normal": [], "hard": []}
	_check(Highscores.clean_name("  Ana<script>  ") == "Anascript", "names keep only letters, digits, spaces, - and _")
	_check(Highscores.clean_name("ABCDEFGHIJKLMNOP").length() == 12, "names are cut to 12 characters")
	for i in 12:
		Highscores.add("P%d" % i, (i + 1) * 10, 0)
	_check(Highscores.entries().size() == 10 and Highscores.best() == 120, "the table keeps the top 10, best first")
	_check(not Highscores.qualifies(20) and Highscores.qualifies(40), "only a score above #10 qualifies")
	_check(Highscores.add("Tie", 120, 0) == 1, "a tie goes after the older entry")
	_check(Highscores.best("hard") == 0 and Highscores.qualifies(5, "hard"), "Hard has its own empty table")
	Highscores.add("H", 50, 0, "hard")
	_check(Highscores.best("hard") == 50 and Highscores.best("normal") == 120 and Highscores.last_mode == "hard", "a Hard score goes only to the Hard table")
	Settings.game_mode = "hard"
	_check(Highscores.best() == 50, "with no mode given, the menu's mode is used")
	Highscores._save()
	Highscores.lists = {"normal": [], "hard": []}
	Highscores._ready()
	_check(Highscores.best("normal") == 120 and Highscores.best("hard") == 50, "both tables survive a reload")
	Settings.game_mode = saved_mode
	Highscores.lists = saved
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


## Every word a player can see, in PT-BR: nothing left as a raw key or in English.
func _test_portuguese() -> void:
	var before := Settings.language
	Settings.set_language("pt_BR")
	var csv := FileAccess.open("res://i18n/translations.csv", FileAccess.READ)
	var empty := []
	csv.get_csv_line()
	while not csv.eof_reached():
		var row := csv.get_csv_line()
		if row.size() >= 3 and row[0] != "" and row[2].strip_edges() == "":
			empty.append(row[0])
	_check(empty.is_empty(), "every key has a PT-BR translation %s" % [empty])
	var bad := []
	for path in ["res://menus/main_menu/main_menu.tscn", "res://menus/settings/settings.tscn", "res://menus/highscores/highscores.tscn"]:
		var scene: Node = load(path).instantiate()
		add_child(scene)
		await get_tree().process_frame
		bad.append_array(_untranslated(scene))
		scene.queue_free()
	var g := await _new_game()
	g.add_score(10, C, Color.WHITE)
	g.add_score(10, C, Color.WHITE)
	g.get_node("PauseMenu").open()
	await get_tree().process_frame
	bad.append_array(_untranslated(g))
	g.get_node("PauseMenu").close()
	get_tree().paused = false
	g._end_run()
	await get_tree().process_frame
	bad.append_array(_untranslated(g))
	_check(bad.is_empty(), "no English or raw keys show in PT-BR %s" % [bad])
	Settings.set_language("en_US")
	await get_tree().process_frame
	_check(not _untranslated(g).is_empty(), "the PT-BR check does catch English text")
	await _free(g)
	Settings.set_language(before)


## Visible text that is a missing key or an English string, skipping the debug
## panel (a developer tool) and text that's the same in both languages.
func _untranslated(root: Node) -> Array:
	var out := []
	var same := ["Planet Merge", "EN", "PT", "Pixel", "II", "DBG"]
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.name == "DebugPanel":
			continue
		stack.append_array(n.get_children())
		if not (n is Control) or not (n as Control).is_visible_in_tree():
			continue
		var texts := []
		if n is Label or n is Button:
			texts.append(n.text)
		if n is LineEdit:
			texts.append(n.placeholder_text)
		for t in texts:
			var shown: String = (n as Control).atr(t) if (n as Control).auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else t
			for line in shown.split("\n"):
				var w := line.strip_edges()
				if w == "" or w in same or w.is_valid_float() or w.is_valid_int():
					continue
				if w == w.to_upper() and "_" in w:
					out.append(w)
				elif _is_english(w):
					out.append(w)
	return out


var _english := {}


## True for English text whose PT-BR translation is different.
func _is_english(w: String) -> bool:
	if _english.is_empty():
		var f := FileAccess.open("res://i18n/translations.csv", FileAccess.READ)
		f.get_csv_line()
		while not f.eof_reached():
			var row := f.get_csv_line()
			if row.size() >= 3 and row[1] != row[2]:
				_english[row[1]] = true
	return _english.has(w)


func _test_site_language() -> void:
	var before := [Settings.language, Settings.site_language_seen]
	Settings.site_language_seen = "pt"
	Settings.set_language("en_US")
	_check(Settings.site_language_seen == "en", "switching language in game records it for the portfolio too")
	Settings.language = before[0]
	Settings.site_language_seen = before[1]
	TranslationServer.set_locale(Settings.language)


func _test_performance_mode() -> void:
	var before := Settings.performance_mode
	var g := await _new_game()
	g._spawn_planet(6, C + Vector2(0, -140))
	await get_tree().process_frame
	var star: Sprite2D = g.get_node("Backdrop/Starfield")
	_check(star.material != null and star.material.get_shader_parameter("layer") == 2, "the nebula haze is baked once and only the stars are drawn live")
	Settings.set_performance_mode(true)
	await get_tree().process_frame
	var m := (_planets(g)[0].get_node("View") as BodyView).material as ShaderMaterial
	_check(m.get_shader_parameter("detail") == 0.0, "performance mode drops shader detail on bodies")
	_check(star.material == null, "performance mode bakes the whole backdrop, stars included")
	_check(get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT, "performance mode draws at 720x1280 and scales up")
	Settings.set_performance_mode(false)
	await get_tree().process_frame
	_check(get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS and m.get_shader_parameter("detail") == 1.0, "turning it off restores full detail")
	Settings.set_performance_mode(before)
	await _free(g)


func _test_polish() -> void:
	var before := Settings.performance_mode
	Settings.set_performance_mode(false)
	var g := await _new_game()
	var ring = g.get_node("DangerRing")
	var p: Planet = g._spawn_planet(3, C + Vector2(0, -Arena.DANGER_RADIUS - 10), Vector2.ZERO, true)
	p.freeze = true
	p.age = 5.0
	await _frames(3)
	_check(ring._over.has(p) and ring.progress() >= 0.0, "a body past the ring is picked out to glow")
	var a: Planet = g._spawn_planet(5, C + Vector2(-50, 160), Vector2.ZERO, true)
	var b: Planet = g._spawn_planet(5, C + Vector2(50, 160), Vector2.ZERO, true)
	g._on_touched_twin(a, b)
	_check(g.trauma > 0.0, "a big merge shakes the screen")
	g.trauma = 0.0
	Settings.set_performance_mode(true)
	g.shake(1.0)
	_check(g.trauma == 0.0, "no shake in performance mode (reduced motion)")
	Settings.set_performance_mode(before)
	await _free(g)


func _test_mute_buttons() -> void:
	var saved := [Settings.music_muted, Settings.sfx_muted]
	Settings.set_music_muted(false)
	Settings.set_sfx_muted(false)
	var g := await _new_game()
	var music: Button = g.get_node("HUD/MusicButton")
	var sfx: Button = g.get_node("HUD/SfxButton")
	var bus := func(n: String) -> bool: return AudioServer.is_bus_mute(AudioServer.get_bus_index(n))
	music.button_pressed = true
	_check(Settings.music_muted and bus.call("Music") and not bus.call("SFX"), "the music button mutes only the music")
	var cfg := ConfigFile.new()
	cfg.load(Settings.PATH)
	_check(cfg.get_value("audio", "music_muted", false) == true, "the music mute is saved")
	sfx.button_pressed = true
	_check(Settings.sfx_muted and bus.call("SFX") and bus.call("UI"), "the sound button mutes effects and clicks")
	_check(music.icon.resource_path.ends_with("music_off.svg") and sfx.icon.resource_path.ends_with("sfx_off.svg"), "muted buttons show the crossed-out icons")
	Art.set_style(Art.PIXEL)
	_check(music.icon.resource_path.ends_with("pixel_music_off.svg"), "Pixel swaps in the blocky icons")
	Art.set_style(Art.NEBULA)
	music.button_pressed = false
	sfx.button_pressed = false
	_check(not bus.call("Music") and not bus.call("SFX") and not bus.call("UI"), "pressing again brings the sound back")
	Settings.set_volume("music", Settings.music_volume)
	await _free(g)
	# A new run starts with the saved mute state.
	Settings.set_music_muted(true)
	g = await _new_game()
	_check(g.get_node("HUD/MusicButton").button_pressed, "a new run shows music as muted")
	await _free(g)
	Settings.set_music_muted(saved[0])
	Settings.set_sfx_muted(saved[1])


## Every pair of visible buttons and labels under `root` that overlap.
func _overlapping(root: Node) -> Array[String]:
	var items: Array[Control] = []
	var stack: Array[Node] = [root]
	while stack:
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is Control and n.is_visible_in_tree() and (n is BaseButton or (n is Label and n.text != "")) \
				and not (n.get_parent() is BaseButton):
			items.append(n)
	var out: Array[String] = []
	for i in items.size():
		for j in range(i + 1, items.size()):
			var a := _visible_rect(items[i]).grow(-0.5)
			var b := _visible_rect(items[j]).grow(-0.5)
			# Scrolled out of sight.
			if a.size.x <= 0.0 or a.size.y <= 0.0 or b.size.x <= 0.0 or b.size.y <= 0.0:
				continue
			# A control inside another one (a label in a panel) isn't an overlap.
			if a.intersects(b) and not items[i].is_ancestor_of(items[j]) and not items[j].is_ancestor_of(items[i]):
				out.append("%s / %s" % [items[i].name, items[j].name])
	return out


## The part of a control that can be seen: rows inside a scrolling list are
## cut off at the list's edges.
func _visible_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			r = r.intersection((p as Control).get_global_rect())
			if r.size == Vector2.ZERO:
				return Rect2()
		p = p.get_parent()
	return r


## Shortest distance from the black hole's centre to a rectangle.
func _distance_to(r: Rect2) -> float:
	return C.distance_to(C.clamp(r.position, r.end))


func _test_no_overlaps() -> void:
	var saved := [Settings.game_mode, Settings.debug_tools, Settings.art_style, TranslationServer.get_locale()]
	Settings.debug_tools = true
	var problems: Array[String] = []
	var small: Array[String] = []
	var in_band: Array[String] = []
	var debug_ok := true
	for mode in ["normal", "hard"]:
		for style in Art.STYLES:
			for locale in Settings.LOCALES:
				Settings.game_mode = mode
				Art.set_style(style)
				TranslationServer.set_locale(locale)
				var g := await _new_game()
				g._hud.show_combo(6)
				g._hud.set_best(123456)
				await get_tree().process_frame
				await get_tree().process_frame
				var tag := "%s/%s/%s: " % [mode, style, locale]
				for o in _overlapping(g.get_node("HUD")):
					problems.append(tag + o)
				for b in g.get_node("HUD").get_children():
					if b is BaseButton:
						var r: Rect2 = b.get_global_rect()
						# 100 px is 44 CSS px when the game is 568 CSS px tall (iPhone SE in Safari).
						if r.size.x < 100.0 or r.size.y < 100.0:
							small.append(tag + "%s %s" % [b.name, r.size])
						if _distance_to(r) <= Arena.ORBIT_RADIUS + g.get_node("Thrower").AIM_BAND:
							in_band.append(tag + b.name)
				var dbg = g.get_node("DebugPanel")
				dbg.toggle()
				await get_tree().process_frame
				await get_tree().process_frame
				var panel: Rect2 = dbg._panel.get_global_rect()
				var row_bottom := 0.0
				for b in g.get_node("HUD").get_children():
					if b is BaseButton and b.visible:
						row_bottom = maxf(row_bottom, b.get_global_rect().end.y)
				if panel.has_point(g.get_node("Thrower").held_position()) and mode == "hard" or panel.position.y < row_bottom:
					debug_ok = false
					problems.append(tag + "debug panel %s" % panel)
				for o in _overlapping(dbg):
					problems.append(tag + "debug panel: " + o)
				# The pause menu and game over sit on top of the HUD, so check them alone.
				g._pause.open()
				await get_tree().process_frame
				for o in _overlapping(g._pause):
					problems.append(tag + "pause: " + o)
				get_tree().paused = false
				await _free(g)
	_check(problems.is_empty(), "no buttons or labels overlap in either mode, style or language %s" % [problems])
	_check(small.is_empty(), "HUD buttons are at least 44 CSS px on a small phone %s" % [small])
	_check(in_band.is_empty(), "HUD buttons stay clear of the orbit where you aim %s" % [in_band])
	_check(debug_ok, "the debug panel stays under the HUD and off the Hard throw spot")
	for path in ["res://menus/main_menu/main_menu.tscn", "res://menus/settings/settings.tscn", "res://menus/highscores/highscores.tscn"]:
		var menu_problems: Array[String] = []
		for style in Art.STYLES:
			for locale in Settings.LOCALES:
				Art.set_style(style)
				TranslationServer.set_locale(locale)
				var scene: Node = load(path).instantiate()
				add_child(scene)
				await get_tree().process_frame
				await get_tree().process_frame
				for o in _overlapping(scene):
					menu_problems.append("%s/%s: %s" % [style, locale, o])
				for o in _unreachable(scene):
					menu_problems.append("%s/%s: %s" % [style, locale, o])
				scene.queue_free()
				await get_tree().process_frame
		_check(menu_problems.is_empty(), "nothing overlaps or blocks a button in %s %s" % [path.get_file(), menu_problems])
	Settings.game_mode = saved[0]
	Settings.debug_tools = saved[1]
	Art.set_style(saved[2])
	TranslationServer.set_locale(saved[3])


func _test_leaderboard() -> void:
	var saved_url := Leaderboard.api_url
	var saved_style := Art.style()
	var saved_locale := TranslationServer.get_locale()
	Leaderboard.set_url("")
	_check(not Leaderboard.enabled() and not Leaderboard.qualifies(5000, "normal"), "with no API URL the online board is off")
	var hs: Node = load("res://menus/highscores/highscores.tscn").instantiate()
	add_child(hs)
	await get_tree().process_frame
	_check(not hs.get_node("%Scopes").visible, "Highscores hides the Local / Online switch when the board is off")
	hs.queue_free()
	await get_tree().process_frame

	# Port 9 on this machine refuses connections, like a phone with no signal.
	Leaderboard.set_url("http://127.0.0.1:9/")
	_check(Leaderboard.api_url == "http://127.0.0.1:9", "a trailing slash in the API URL is dropped")
	_check(Leaderboard.qualifies(1, "normal"), "before a board is fetched any score may try the online board")
	Leaderboard.fetch("normal", true)
	await Leaderboard.loaded
	_check(Leaderboard.load_errors.get("normal", "") == "offline", "a failed fetch is reported as offline")
	var ok: bool = await Leaderboard.submit("Ana", 100, 2, 60.0, "normal")
	_check(not ok and Leaderboard.last_error == "offline" and not Leaderboard.submitting, "a failed submit ends cleanly with an error")

	var rows := []
	for i in 50:
		rows.append({rank = i + 1, id = "id%d" % i, name = "Player%d" % i, score = 10000 - i * 100, tier = 10 - i % 11, date = "2026-12-09"})
	rows.append("junk")
	var clean: Array = Leaderboard._clean_rows(rows)
	_check(clean.size() == 50 and clean[3].score == 9700 and clean[3].name == "Player3", "server rows are typed and junk is skipped")
	Leaderboard.boards["normal"] = clean
	Leaderboard.load_errors["normal"] = ""
	Leaderboard._fetched_at["normal"] = Time.get_ticks_msec() / 1000.0
	_check(not Leaderboard.qualifies(5100, "normal") and Leaderboard.qualifies(5101, "normal"), "a full online board needs a score above #50")

	# Game over offers the name box for a score that only makes the online board.
	var saved_lists: Dictionary = Highscores.lists.duplicate(true)
	Highscores.lists = {"normal": [], "hard": []}
	for i in 10:
		Highscores.add("L%d" % i, 90000, 0, "normal")
	var g := await _new_game()
	g._game_over.open(6000, 7, "TIER_GAS", "normal", 300.0)
	await get_tree().process_frame
	_check(g._game_over.get_node("%NameRow").visible and g._game_over.get_node("%Public").visible \
			and not g._game_over.get_node("%NewHighscore").visible, "game over offers the online board when only it can take the score")
	_check(_overlapping(g._game_over).is_empty(), "game over has no overlaps with the online note %s" % [_overlapping(g._game_over)])
	await _free(g)
	Highscores.lists = saved_lists
	Highscores.last_rank = -1

	# The online board on the Highscores screen, in each look and language.
	Leaderboard.just_submitted = false
	Leaderboard.last_id = "id2"
	Leaderboard.last_mode = "normal"
	var problems: Array[String] = []
	for style in Art.STYLES:
		for locale in Settings.LOCALES:
			Art.set_style(style)
			TranslationServer.set_locale(locale)
			for failed in [false, true]:
				Leaderboard.load_errors["normal"] = "offline" if failed else ""
				# Fresh, so the screen shows these rows without asking the (absent) server.
				Leaderboard._fetched_at["normal"] = Time.get_ticks_msec() / 1000.0 + 1e6
				hs = load("res://menus/highscores/highscores.tscn").instantiate()
				add_child(hs)
				await get_tree().process_frame
				await get_tree().process_frame
				var tag := "%s/%s/%s: " % [style, locale, "failed" if failed else "ok"]
				if not hs.online or hs.get_node("%List").get_child_count() != 200:
					problems.append(tag + "online board not shown (%d cells, online %s, loading %s, %d rows)" % [hs.get_node("%List").get_child_count(), hs.online, Leaderboard.loading, Leaderboard.boards.get("normal", []).size()])
				if hs.get_node("%Retry").visible != failed:
					problems.append(tag + "retry button")
				for o in _overlapping(hs) + _unreachable(hs):
					problems.append(tag + o)
				hs._show("normal", false)
				await get_tree().process_frame
				if hs.get_node("%StatusRow").visible or hs.get_node("%List").get_child_count() != 4 * Highscores.entries("normal").size():
					problems.append(tag + "local board")
				hs.queue_free()
				await get_tree().process_frame
	_check(problems.is_empty(), "the online board shows 50 rows, Retry when offline, and nothing overlaps %s" % [problems])
	Art.set_style(saved_style)
	TranslationServer.set_locale(saved_locale)
	Leaderboard.set_url(saved_url)
	Leaderboard.last_id = ""


## 1.1's bigger play area: more room inside the danger ring, and a body held on
## the orbit never reaches over the ring.
func _test_play_area() -> void:
	var biggest_throw := 0.0
	var ladder: PlanetLadder = load("res://data/planet_ladder.tres")
	for t in ladder.tiers:
		if t.drop_weight > 0:
			biggest_throw = maxf(biggest_throw, t.radius)
	_check(Arena.DANGER_RADIUS >= 285.0, "the pile has more room inside the danger ring than 1.0 (263)")
	_check(Arena.ORBIT_RADIUS - biggest_throw >= Arena.DANGER_RADIUS, "a held body never reaches over the danger ring")
	_check(Arena.CENTER.x - Arena.ORBIT_RADIUS >= 20.0, "the orbit stays on the 720 px wide screen")


## Taps the main menu at a point, the way a click or a touch reaches it.
func _tap(menu: Control, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	menu._gui_input(e)


func _test_secret_debug() -> void:
	var saved := Settings.debug_tools
	Settings.debug_tools = false
	var settings: Node = load("res://menus/settings/settings.tscn").instantiate()
	add_child(settings)
	await get_tree().process_frame
	_check(settings.find_child("Debug", true, false) == null, "Settings no longer has a Debug tools switch")
	settings.queue_free()
	var menu: Control = load("res://menus/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	var title: Vector2 = menu.get_node("%TitleArt").get_global_rect().get_center()
	var hole: Vector2 = menu.get_node("%HoleSpace").get_global_rect().get_center()
	var shown_before := menu.get_children().size()
	for i in 4:
		_tap(menu, title)
	_check(not Settings.debug_tools, "4 taps on the title don't unlock the debug tools")
	_tap(menu, Vector2(40, 1240))
	_tap(menu, title)
	_check(not Settings.debug_tools, "a tap elsewhere starts the count again")
	for i in 4:
		_tap(menu, hole)
	_check(Settings.debug_tools, "5 taps on the title art or black hole unlock the debug tools")
	_check(menu.get_children().size() == shown_before, "unlocking shows nothing new on the menu")
	menu.queue_free()
	await get_tree().process_frame
	var g := await _new_game()
	_check(g.get_node("HUD/DebugButton").visible, "the DBG button shows in game once unlocked")
	await _free(g)
	# 5 more taps hide them again; F3 does nothing while they're hidden.
	menu = load("res://menus/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	for i in 5:
		_tap(menu, title)
	_check(not Settings.debug_tools, "5 more taps hide the debug tools again")
	menu.queue_free()
	g = await _new_game()
	_check(not g.get_node("HUD/DebugButton").visible, "no DBG button while the debug tools are hidden")
	var f3 := InputEventKey.new()
	f3.pressed = true
	f3.physical_keycode = KEY_F3
	g.get_node("DebugPanel")._unhandled_input(f3)
	_check(not g.get_node("DebugPanel").visible, "F3 doesn't open the debug panel while it's hidden")
	await _free(g)
	Settings.set_debug_tools(saved)


func _test_version_notes() -> void:
	_check(VersionNotes.current() == "1.1", "the game is version 1.1")
	var saved := [Settings.seen_version, Settings.art_style, TranslationServer.get_locale()]
	Settings.seen_version = "1.0"
	var menu: Control = load("res://menus/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	for i in 4:
		await get_tree().process_frame
	var notes = menu.get_node_or_null("VersionNotes")
	_check(notes != null, "a returning player sees the version notes")
	_check(menu.get_node("%Version").text.begins_with("v1.1"), "the menu shows the version number")
	_check(Settings.seen_version == "1.1", "the notes count as seen")
	if notes:
		notes.close()
	await get_tree().process_frame
	menu.queue_free()
	await get_tree().process_frame
	menu = load("res://menus/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	for i in 4:
		await get_tree().process_frame
	_check(menu.get_node_or_null("VersionNotes") == null, "the notes show once per version")
	menu.get_node("%Version").pressed.emit()
	await get_tree().process_frame
	_check(menu.get_node_or_null("VersionNotes") != null, "tapping the version number opens the notes")
	menu.queue_free()
	await get_tree().process_frame
	# Readable and tappable in both looks and languages.
	var problems: Array[String] = []
	for style in Art.STYLES:
		for locale in Settings.LOCALES:
			Art.set_style(style)
			TranslationServer.set_locale(locale)
			menu = load("res://menus/main_menu/main_menu.tscn").instantiate()
			add_child(menu)
			await get_tree().process_frame
			menu.show_notes()
			for i in 3:
				await get_tree().process_frame
			var n: Control = menu.get_node("VersionNotes")
			var tag := "%s/%s: " % [style, locale]
			for o in _overlapping(n):
				problems.append(tag + o)
			for o in _unreachable(n):
				problems.append(tag + o)
			var panel: Rect2 = n.get_node("Panel").get_global_rect()
			if not Rect2(0, 0, 720, 1280).encloses(panel):
				problems.append(tag + "panel off screen %s" % panel)
			var ok: Rect2 = n._ok.get_global_rect()
			if ok.size.y < 100.0:
				problems.append(tag + "Got it is %s" % ok.size)
			menu.queue_free()
			await get_tree().process_frame
	_check(problems.is_empty(), "the version notes fit and nothing overlaps %s" % [problems])
	Settings.seen_version = saved[0]
	Art.set_style(saved[1])
	TranslationServer.set_locale(saved[2])
