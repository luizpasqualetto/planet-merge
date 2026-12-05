extends Node
## The only place that reads or writes scores, so an online leaderboard can
## replace it later without changes anywhere else.

const PATH := "user://highscores.cfg"
const MAX := 10
const NAME_MAX := 12

var entries: Array = []
## Rank of the entry added most recently, so the Highscores screen can
## highlight it once. -1 when there is none.
var last_rank := -1


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		entries = cfg.get_value("scores", "list", [])


func qualifies(score: int) -> bool:
	return score > 0 and (entries.size() < MAX or score > entries[-1].score)


## Letters, digits, spaces, - and _ only, trimmed, at most 12 characters.
static func clean_name(raw: String) -> String:
	var out := ""
	for c in raw.strip_edges():
		var is_letter := c.to_upper() != c.to_lower()
		if is_letter or c.is_valid_int() or c in [" ", "-", "_"]:
			out += c
	return out.substr(0, NAME_MAX).strip_edges()


## Adds a run and returns its rank (0-based), or -1 if it didn't make the list.
func add(player: String, score: int, tier: int) -> int:
	var e := {name = clean_name(player), score = score, tier = tier,
			date = Time.get_date_string_from_system()}
	if e.name == "":
		e.name = "???"
	entries.append(e)
	# Stable sort: ties keep the older entry first.
	var indexed := []
	for i in entries.size():
		indexed.append([entries[i], i])
	indexed.sort_custom(func(a, b): return a[0].score > b[0].score or (a[0].score == b[0].score and a[1] < b[1]))
	entries = indexed.map(func(p): return p[0]).slice(0, MAX)
	_save()
	last_rank = entries.find(e)
	return last_rank


func best() -> int:
	return entries[0].score if entries.size() > 0 else 0


func clear() -> void:
	entries.clear()
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("scores", "list", entries)
	cfg.save(PATH)
