extends SceneTree
## Regenerates res://data/planet_ladder.tres from the table below.
## Run once with: godot --headless -s res://tools/make_ladder.gd
## After that, tune the .tres in the Inspector instead.

const ROWS := [
	# key, radius, points, drop weight, tint, star, look, base, dark, light, atmosphere, ring
	["TIER_ASTEROID", 12, 1, 30, "#8a7f76", false, 0, "#8a7f76", "#5b524b", "#b3a89e", "#000000", false],
	["TIER_MOON", 16, 3, 25, "#b9b9c2", false, 1, "#b9b9c2", "#7d7d88", "#e2e2ea", "#000000", false],
	["TIER_ROCKY", 22, 6, 20, "#a0614a", false, 2, "#a0614a", "#6e3a2b", "#d99a7e", "#ff9a76", false],
	["TIER_DESERT", 28, 10, 15, "#d8b07a", false, 3, "#d8b07a", "#a87b48", "#f0d6a8", "#ffcf8a", false],
	["TIER_LAVA", 36, 15, 10, "#ff7a1a", false, 4, "#3a1a12", "#ff6a1a", "#ffd27a", "#ff6a1a", false],
	["TIER_ICE", 44, 21, 0, "#dff3ff", false, 5, "#e6f6ff", "#8fbfe0", "#ffffff", "#bfe9ff", false],
	["TIER_OCEAN", 52, 28, 0, "#1f5fa8", false, 6, "#1f5fa8", "#3d8a4a", "#ffffff", "#7fc4ff", false],
	["TIER_TOXIC", 62, 36, 0, "#b8c95a", false, 7, "#b8c95a", "#6f7f26", "#e8f2a8", "#d4f07a", false],
	["TIER_GAS", 74, 45, 0, "#d9b38c", false, 8, "#d9b38c", "#9a6440", "#f5e2c8", "#f0d0a8", true],
	["TIER_RED_DWARF", 88, 55, 0, "#ff7355", true, 9, "#ff7355", "#b8301a", "#ffd0a0", "#000000", false],
	["TIER_SUN", 102, 66, 0, "#ffd68c", true, 10, "#ffd68c", "#ff8a2a", "#fffbe8", "#000000", false],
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
		t.look = row[6]
		t.base_color = Color(row[7])
		t.dark_color = Color(row[8])
		t.light_color = Color(row[9])
		t.atmosphere = Color(row[10])
		t.has_ring = row[11]
		list.append(t)
	ladder.tiers = list
	var err := ResourceSaver.save(ladder, "res://data/planet_ladder.tres")
	print("planet_ladder.tres saved: ", error_string(err))
	quit()
