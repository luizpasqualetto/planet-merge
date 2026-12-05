extends Node
## The only place that reads or writes scores, so an online leaderboard can
## replace it later without changes anywhere else.
## Normal and Hard keep separate top-10 tables. Functions that take a mode use
## the mode picked in the menu (Settings.game_mode) when it is left out.

const PATH := "user://highscores.cfg"
const MAX := 10
const NAME_MAX := 12
const MODES := ["normal", "hard"]

var lists := {"normal": [], "hard": []}
## Rank and mode of the entry added most recently, so the Highscores screen
## can highlight it once. last_rank is -1 when there is none.
var last_rank := -1
var last_mode := ""


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		# Scores saved before modes existed were all Normal (key "list").
		lists.normal = cfg.get_value("scores", "list", [])
		lists.hard = cfg.get_value("scores", "hard", [])


func _mode(mode: String) -> String:
	if mode == "":
		mode = Settings.game_mode
	return mode if mode in MODES else "normal"


func entries(mode := "") -> Array:
	return lists[_mode(mode)]


func qualifies(score: int, mode := "") -> bool:
	var list := entries(mode)
	return score > 0 and (list.size() < MAX or score > list[-1].score)


## Letters, digits, spaces, - and _ only, trimmed, at most 12 characters.
static func clean_name(raw: String) -> String:
	var out := ""
	for c in raw.strip_edges():
		var is_letter := c.to_upper() != c.to_lower()
		if is_letter or c.is_valid_int() or c in [" ", "-", "_"]:
			out += c
	return out.substr(0, NAME_MAX).strip_edges()


## Adds a run and returns its rank (0-based), or -1 if it didn't make the list.
func add(player: String, score: int, tier: int, mode := "") -> int:
	mode = _mode(mode)
	var e := {name = clean_name(player), score = score, tier = tier,
			date = Time.get_date_string_from_system()}
	if e.name == "":
		e.name = "???"
	var list: Array = lists[mode]
	list.append(e)
	# Stable sort: ties keep the older entry first.
	var indexed := []
	for i in list.size():
		indexed.append([list[i], i])
	indexed.sort_custom(func(a, b): return a[0].score > b[0].score or (a[0].score == b[0].score and a[1] < b[1]))
	lists[mode] = indexed.map(func(p): return p[0]).slice(0, MAX)
	_save()
	last_rank = lists[mode].find(e)
	last_mode = mode
	return last_rank


func best(mode := "") -> int:
	var list := entries(mode)
	return list[0].score if list.size() > 0 else 0


func is_empty() -> bool:
	return lists.normal.is_empty() and lists.hard.is_empty()


func clear() -> void:
	for m in MODES:
		lists[m] = []
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("scores", "list", lists.normal)
	cfg.set_value("scores", "hard", lists.hard)
	cfg.save(PATH)
