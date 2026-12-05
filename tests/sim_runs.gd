extends Node
## Plays whole runs with simple bots to see how long runs last, how far players
## get and how often the black hole happens. Used to tune the ladder and physics.
##   godot --headless --fixed-fps 60 --path . res://tests/sim_runs.tscn -- runs=12 [bots=aim] [radii=12,16,...] [weights=30,25,...]
## "aim" throws at a body of the same tier when there is one (like a player who
## looks for merges); "random" throws anywhere. "hard" plays Hard mode: it tries
## every curve from the bottom and takes the one whose preview lands nearest a
## twin. Every bot uses at least Tuning.min_throw_power, like a real player. Both wait 1.2-2.4 s between
## throws, about a person's pace.

const MAX_TIME := 1500.0
const C := Arena.CENTER

var _holes := 0
var _radii := []
var _weights := []
var _seed := 0


func _ready() -> void:
	var runs := 12
	var bots := ["aim", "random"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("runs="):
			runs = int(a.substr(5))
		elif a.begins_with("bots="):
			bots = a.substr(5).split(",")
		elif a.begins_with("seed="):
			_seed = int(a.substr(5))
		elif a.begins_with("weights="):
			_weights = Array(a.substr(8).split(",")).map(func(x): return float(x))
		elif a.begins_with("radii="):
			# Try other sizes without regenerating the ladder: radii=12,16,...
			_radii = Array(a.substr(6).split(",")).map(func(x): return float(x))
	print("bot,run,throws,seconds,score,biggest,black_holes,ended")
	for bot in bots:
		for i in runs:
			await _run(bot, i)
	get_tree().quit()


func _run(bot: String, i: int) -> void:
	seed(_seed + 1000 + i * 7 + (0 if bot == "aim" else 500))
	_holes = 0
	var g: Node = load("res://game/game.tscn").instantiate()
	add_child(g)
	for k in _radii.size():
		g.ladder.get_tier(k).radius = _radii[k]
	for k in _weights.size():
		g.ladder.get_tier(k).drop_weight = _weights[k]
	var th = g.get_node("Thrower")
	th.hard = bot == "hard"
	th._rng.seed = _seed + 77 + i * 13 + (0 if bot == "aim" else 999)
	th.start(th.ladder)
	th.enabled = false
	g.get_node("FX").child_entered_tree.connect(func(n): if n.scene_file_path.ends_with("black_hole.tscn"): _holes += 1)
	var throws := 0
	var t := 0.0
	var next_at := 1.0
	while not g.over and t < MAX_TIME:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		# A person takes a second or two to line up each throw.
		if th._ready_to_throw and t >= next_at:
			next_at = t + randf_range(1.2, 2.4)
			_aim(bot, g, th)
			th.enabled = true
			th.throw()
			th.enabled = false
			throws += 1
	print("%s,%d,%d,%d,%d,%d,%d,%s" % [bot, i, throws, t, g.score, g.biggest, _holes, "over" if g.over else "timeout"])
	g.queue_free()
	await get_tree().process_frame


## A random curve at least as strong as a throw needs, up to `most`.
func _curve(most: float) -> float:
	var m := Tuning.min_throw_power
	return randf_range(m, maxf(m, most)) * (1.0 if randf() < 0.5 else -1.0)


func _aim(bot: String, g: Node, th) -> void:
	if bot == "hard":
		var twins := []
		for p in g.get_node("Planets").get_children():
			if p.tier == th.current and p.settled and not p.merging:
				twins.append(p.global_position)
		if twins.is_empty():
			th.power = _curve(1.0)
			return
		var best := INF
		var pick := 0.0
		for k in range(-20, 21):
			var pw := k / 20.0
			if absf(pw) < Tuning.min_throw_power:
				continue
			th.power = pw
			th._update_preview()
			if th._preview.is_empty():
				continue
			var end: Vector2 = th._preview[th._preview.size() - 1]
			for t in twins:
				var d := end.distance_to(t)
				if d < best:
					best = d
					pick = pw
		# A person is a little less exact than the preview.
		th.power = clampf(pick + randf_range(-0.04, 0.04), -1.0, 1.0)
		return
	if bot == "aim":
		var same := []
		for p in g.get_node("Planets").get_children():
			if p.tier == th.current and p.settled and not p.merging:
				same.append(p)
		if not same.is_empty():
			var p: Node2D = same[randi() % same.size()]
			th.angle = (p.global_position - C).angle()
			th.power = _curve(Tuning.min_throw_power + 0.1)
			return
		th.angle = randf() * TAU
		th.power = _curve(0.3)
	else:
		th.angle = randf() * TAU
		th.power = _curve(0.6)
