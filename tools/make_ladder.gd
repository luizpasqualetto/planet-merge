extends SceneTree
## Regenerates res://data/planet_ladder.tres from the table below.
## Run once with: godot --headless -s res://tools/make_ladder.gd
## After that, tune the .tres in the Inspector instead.

const ROWS := [
	# key, radius, points, drop weight, colour, star
	["TIER_ASTEROID", 16, 1, 30, "#8a7f76", false],
	["TIER_MOON", 22, 3, 25, "#b9b9c2", false],
	["TIER_ROCKY", 30, 6, 20, "#a0614a", false],
	["TIER_DESERT", 38, 10, 15, "#d8b07a", false],
	["TIER_LAVA", 48, 15, 10, "#ff7a1a", false],
	["TIER_ICE", 58, 21, 0, "#dff3ff", false],
	["TIER_OCEAN", 70, 28, 0, "#1f5fa8", false],
	["TIER_TOXIC", 84, 36, 0, "#b8c95a", false],
	["TIER_GAS", 100, 45, 0, "#d9b38c", false],
	["TIER_RED_DWARF", 118, 55, 0, "#ff7355", true],
	["TIER_SUN", 136, 66, 0, "#ffd68c", true],
]


func _init() -> void:
	var ladder := PlanetLadder.new()
	var list: Array[PlanetTier] = []
	for i in ROWS.size():
		var row: Array = ROWS[i]
		var t := PlanetTier.new()
		t.tier = i + 1
		t.name_key = row[0]
		t.radius = row[1]
		t.points = row[2]
		t.drop_weight = row[3]
		t.color = Color(row[4])
		t.is_star = row[5]
		list.append(t)
	ladder.tiers = list
	var err := ResourceSaver.save(ladder, "res://data/planet_ladder.tres")
	print("planet_ladder.tres saved: ", error_string(err))
	quit()
