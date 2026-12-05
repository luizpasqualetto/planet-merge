extends SceneTree
## Regenerates res://data/ui_theme.tres from the portfolio's colours.
## Run with: godot --headless -s res://tools/make_theme.gd
## After that, edit the theme in Godot's theme editor instead.

const BG := Color("#04050c")
const INK := Color("#e9edff")
const DIM := Color("#9aa3c7")
const ICE := Color("#8fd3ff")
const GOLD := Color("#ffcf8a")
const RED := Color(0.8, 0.11, 0.11)
const GLASS := Color(0.031, 0.047, 0.118, 0.66)


func _box(fill: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(pad)
	b.anti_aliasing = true
	return b


func _init() -> void:
	var th := Theme.new()
	th.default_font_size = 26
	var line := ICE
	line.a = 0.22
	th.set_stylebox("panel", "PanelContainer", _box(GLASS, line, 14, 28))

	var normal := _box(GLASS, line, 999, 14)
	normal.content_margin_left = 28
	normal.content_margin_right = 28
	var hover := normal.duplicate()
	hover.border_color = ICE
	var focus := normal.duplicate()
	focus.bg_color = Color(RED, 0.1)
	focus.border_color = Color(RED, 0.8)
	focus.shadow_color = Color(RED, 0.35)
	focus.shadow_size = 10
	var pressed := focus.duplicate()
	pressed.bg_color = Color(RED, 0.2)
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("focus", "Button", focus)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("disabled", "Button", normal)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		th.set_color(c, "Button", INK)
	th.set_color("font_disabled_color", "Button", DIM)

	th.set_stylebox("normal", "LineEdit", _box(Color(BG, 0.6), line, 10, 12))
	th.set_stylebox("focus", "LineEdit", _box(Color(BG, 0.6), ICE, 10, 12))
	th.set_color("font_color", "LineEdit", INK)
	th.set_color("font_placeholder_color", "LineEdit", DIM)
	th.set_color("caret_color", "LineEdit", ICE)

	th.set_color("font_color", "Label", INK)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "CheckButton", INK)
	th.set_stylebox("focus", "CheckButton", _box(Color(RED, 0.08), Color(RED, 0.7), 10, 6))
	th.set_stylebox("slider", "HSlider", _box(Color(ICE, 0.15), Color(ICE, 0.3), 6, 3))
	th.set_stylebox("grabber_area", "HSlider", _box(Color(ICE, 0.6), Color(ICE, 0.8), 6, 3))
	th.set_stylebox("grabber_area_highlight", "HSlider", _box(ICE, ICE, 6, 3))
	th.set_stylebox("focus", "HSlider", _box(Color(0, 0, 0, 0), Color(RED, 0.7), 8, 4))
	_variation(th, "ScoreLabel", GOLD, 40)
	_variation(th, "BestLabel", GOLD, 28)
	_variation(th, "DimLabel", DIM, 22)
	_variation(th, "TitleLabel", INK, 44)
	_variation(th, "PopupLabel", INK, 30)
	_variation(th, "HeroLabel", INK, 72)
	th.set_constant("outline_size", "HeroLabel", 0)
	th.set_color("font_shadow_color", "HeroLabel", Color(RED, 0.6))
	th.set_constant("shadow_outline_size", "HeroLabel", 12)
	th.set_constant("outline_size", "PopupLabel", 6)
	th.set_color("font_outline_color", "PopupLabel", BG)

	print("ui_theme.tres saved: ", error_string(ResourceSaver.save(th, "res://data/ui_theme.tres")))
	quit()


func _variation(th: Theme, name: String, color: Color, size: int) -> void:
	th.set_type_variation(name, "Label")
	th.set_color("font_color", name, color)
	th.set_font_size("font_size", name, size)
