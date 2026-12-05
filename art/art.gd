extends Node
## The game's look: "nebula" (soft, the default) or "pixel" (chunky, dithered).
## Chosen in Settings and saved there. Everything that draws listens to
## `changed`, which also fires when performance mode is toggled.

signal changed

const NEBULA := "nebula"
const PIXEL := "pixel"
const STYLES := [NEBULA, PIXEL]
## Canvas pixels per art pixel in the pixel look.
const PIXEL_SIZE := 3.0
const THEMES := {
	NEBULA: preload("res://data/ui_theme.tres"),
	PIXEL: preload("res://data/ui_theme_pixel.tres"),
}


func _ready() -> void:
	Settings.changed.connect(_apply)
	# Controls under a CanvasLayer (HUD, pause, game over) don't inherit the
	# window's theme, so each top-level Control gets it directly.
	get_tree().node_added.connect(_theme_node)
	_apply()


func style() -> String:
	return Settings.art_style if Settings.art_style in STYLES else NEBULA


func is_pixel() -> bool:
	return style() == PIXEL


## Shader `style` uniform: 0 Nebula, 1 Pixel.
func style_index() -> int:
	return 1 if is_pixel() else 0


## Shader `detail` uniform: performance mode drops clouds, haze and motion.
func detail() -> float:
	return 0.0 if Settings.performance_mode else 1.0


func set_style(s: String) -> void:
	if s in STYLES and s != Settings.art_style:
		Settings.set_art_style(s)


## Rounds a point onto the art-pixel grid in the pixel look.
func snap(p: Vector2) -> Vector2:
	return (p / PIXEL_SIZE).round() * PIXEL_SIZE if is_pixel() else p


func _apply() -> void:
	# Performance mode draws at the game's own 720x1280 and scales the result up,
	# instead of at the screen's full resolution (up to 3x the pixels on phones).
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if Settings.performance_mode \
			else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_tree().root.theme = THEMES[style()]
	_theme_tree(get_tree().root)
	changed.emit()


func _theme_node(n: Node) -> void:
	if n is Control and not n.get_parent() is Control and not n.has_meta("own_theme"):
		(n as Control).theme = THEMES[style()]


func _theme_tree(n: Node) -> void:
	_theme_node(n)
	for c in n.get_children():
		_theme_tree(c)
