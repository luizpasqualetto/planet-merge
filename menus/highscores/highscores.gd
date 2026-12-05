extends Control
## The local top 10: rank, name, score and the biggest body reached.
## The #1 row is gold; the entry just added (Highscores.last_rank) glows red.

const ROW_FONT := 24
const GOLD := Color("#ffcf8a")
const INK := Color("#e9edff")
const DIM := Color("#9aa3c7")
const RED := Color(0.8, 0.11, 0.11)

var ladder: PlanetLadder = preload("res://data/planet_ladder.tres")


func _ready() -> void:
	%Back.pressed.connect(func(): Router.go("res://menus/main_menu/main_menu.tscn"))
	_fill()
	%Back.grab_focus()


func _fill() -> void:
	var list: GridContainer = %List
	for c in list.get_children():
		c.queue_free()
	%Empty.visible = Highscores.entries.is_empty()
	for i in Highscores.entries.size():
		var e: Dictionary = Highscores.entries[i]
		var color := GOLD if i == 0 else INK
		var fresh := i == Highscores.last_rank
		var tier: int = clampi(int(e.get("tier", 0)), 0, ladder.size() - 1)
		var cells := ["%d." % (i + 1), str(e.name), str(e.score), tr(ladder.get_tier(tier).name_key)]
		for col in cells.size():
			var l := Label.new()
			l.text = cells[col]
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.add_theme_font_size_override("font_size", ROW_FONT)
			l.add_theme_color_override("font_color", DIM if col == 3 else color)
			if fresh:
				l.add_theme_color_override("font_outline_color", Color(RED, 0.8))
				l.add_theme_constant_override("outline_size", 8)
			list.add_child(l)
	Highscores.last_rank = -1
