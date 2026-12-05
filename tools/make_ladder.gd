extends SceneTree
## Regenerates res://data/planet_ladder.tres from the table below.
## Run once with: godot --headless -s res://tools/make_ladder.gd
## After that, tune the .tres in the Inspector instead.

const ROWS := [
	# key, radius, points, drop weight, colour, star
	["TIER_ASTEROID", 12, 1, 30, "#8a7f76", false],
	["TIER_MOON", 16, 3, 25, "#b9b9c2", false],
	["TIER_ROCKY", 22, 6, 20, "#a0614a", false],
	["TIER_DESERT", 28, 10, 15, "#d8b07a", false],
	["TIER_LAVA", 36, 15, 10, "#ff7a1a", false],
	["TIER_ICE", 44, 21, 0, "#dff3ff", false],
	["TIER_OCEAN", 52, 28, 0, "#1f5fa8", false],
	["TIER_TOXIC", 62, 36, 0, "#b8c95a", false],
	["TIER_GAS", 74, 45, 0, "#d9b38c", false],
	["TIER_RED_DWARF", 88, 55, 0, "#ff7355", true],
	["TIER_SUN", 102, 66, 0, "#ffd68c", true],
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
