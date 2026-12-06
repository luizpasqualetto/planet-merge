extends SceneTree
## Regenerates res://data/ui_theme.tres (Nebula: the Holo Command look) and
## res://data/ui_theme_pixel.tres (Pixel: square boxes and pixel fonts).
## Run with: godot --headless -s res://tools/make_theme.gd
## After that, edit the theme in Godot's theme editor instead.

const BG := Color("#04050c")
const INK := Color("#e9edff")
const DIM := Color("#9aa3c7")
const ICE := Color("#8fd3ff")
const GOLD := Color("#ffcf8a")
const RED := Color(0.8, 0.11, 0.11)
const GLASS := Color(0.031, 0.047, 0.118, 0.66)
## Holo Command (Nebula UI): cyan lines, near-white text, red for "go".
const HOLO := Color("#7fe9ff")
const HOLO_INK := Color("#eafcff")
const HOT := Color("#ff3b4e")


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
	# Nebula is the Holo Command look: cyan holographic frames with a red
	# primary button, Exo 2 for text and Orbitron for buttons and numbers.
	var th := Theme.new()
	var body: FontFile = load("res://assets/fonts/exo-2-latin-600-normal.woff2")
	var orbitron: FontFile = load("res://assets/fonts/orbitron-latin-700-normal.woff2")
	var wide := FontVariation.new()
	wide.base_font = orbitron
	wide.spacing_glyph = 3
	var wider := FontVariation.new()
	wider.base_font = orbitron
	wider.spacing_glyph = 7
	th.default_font = body
	th.default_font_size = 26

	var panel := HoloStyleBox.new()
	panel.line_color = Color(HOLO, 0.55)
	panel.fill_left = Color(0.02, 0.05, 0.11, 0.9)
	panel.fill_right = Color(0.02, 0.04, 0.09, 0.84)
	panel.cut = 24.0
	panel.accent_bar = false
	panel.brackets_all = true
	panel.bracket_length = 16.0
	panel.set_content_margin_all(30)
	th.set_stylebox("panel", "PanelContainer", panel)

	var normal := HoloStyleBox.new()
	normal.line_color = Color(HOLO, 0.75)
	normal.set_content_margin_all(14)
	normal.content_margin_left = 30
	normal.content_margin_right = 26
	var hover := normal.tinted(HOLO, 0.28, 0.08, 8.0)
	var on := normal.tinted(Color(HOT, 0.85), 0.3, 0.08)
	var on_hover := normal.tinted(HOT, 0.4, 0.1, 8.0)
	var focus := HoloStyleBox.new()
	focus.line_color = HOT
	focus.fill_left = Color(0, 0, 0, 0)
	focus.fill_right = Color(0, 0, 0, 0)
	focus.accent_bar = false
	focus.scanlines = false
	var disabled := normal.tinted(Color(DIM, 0.4), 0.06, 0.02)
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", on)
	th.set_stylebox("hover_pressed", "Button", on_hover)
	th.set_stylebox("focus", "Button", focus)
	th.set_stylebox("disabled", "Button", disabled)
	th.set_font("font", "Button", wide)
	th.set_font_size("font_size", "Button", 22)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "Button", HOLO_INK)
	th.set_color("font_disabled_color", "Button", DIM)

	# Play: the one red, glowing button on a screen.
	th.set_type_variation("PrimaryButton", "Button")
	var primary := normal.tinted(HOT, 0.42, 0.12, 14.0)
	primary.content_margin_top = 22
	primary.content_margin_bottom = 22
	th.set_stylebox("normal", "PrimaryButton", primary)
	th.set_stylebox("hover", "PrimaryButton", normal.tinted(HOT, 0.58, 0.18, 18.0))
	th.set_stylebox("pressed", "PrimaryButton", normal.tinted(HOT, 0.7, 0.25, 10.0))
	th.set_stylebox("focus", "PrimaryButton", StyleBoxEmpty.new())
	th.set_font("font", "PrimaryButton", wider)
	th.set_font_size("font_size", "PrimaryButton", 30)

	var field := HoloStyleBox.new()
	field.line_color = Color(HOLO, 0.6)
	field.fill_left = Color(BG, 0.7)
	field.fill_right = Color(BG, 0.6)
	field.accent_bar = false
	field.brackets = false
	field.cut = 10.0
	field.set_content_margin_all(12)
	th.set_stylebox("normal", "LineEdit", field)
	th.set_stylebox("focus", "LineEdit", field.tinted(HOT, 0.0, 0.0))
	th.set_color("font_color", "LineEdit", HOLO_INK)
	th.set_color("font_placeholder_color", "LineEdit", DIM)
	th.set_color("caret_color", "LineEdit", HOLO)

	th.set_color("font_color", "Label", INK)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "CheckButton", INK)
	th.set_stylebox("focus", "CheckButton", _box(Color(HOT, 0.08), Color(HOT, 0.7), 4, 6))
	th.set_stylebox("slider", "HSlider", _box(Color(HOLO, 0.15), Color(HOLO, 0.35), 2, 3))
	th.set_stylebox("grabber_area", "HSlider", _box(Color(HOLO, 0.65), Color(HOLO, 0.9), 2, 3))
	th.set_stylebox("grabber_area_highlight", "HSlider", _box(HOLO, HOLO, 2, 3))
	th.set_stylebox("focus", "HSlider", _box(Color(0, 0, 0, 0), Color(HOT, 0.7), 4, 4))
	_variation(th, "ScoreLabel", HOLO_INK, 34)
	th.set_font("font", "ScoreLabel", wide)
	_variation(th, "BestLabel", GOLD, 24)
	th.set_font("font", "BestLabel", wide)
	_variation(th, "DimLabel", DIM, 22)
	_variation(th, "TitleLabel", HOLO_INK, 40)
	th.set_font("font", "TitleLabel", wider)
	th.set_color("font_shadow_color", "TitleLabel", Color(HOLO, 0.45))
	th.set_constant("shadow_outline_size", "TitleLabel", 10)
	_variation(th, "PopupLabel", INK, 30)
	th.set_font("font", "PopupLabel", wide)
	_variation(th, "HeroLabel", HOLO_INK, 64)
	th.set_font("font", "HeroLabel", wider)
	th.set_constant("outline_size", "HeroLabel", 0)
	th.set_color("font_shadow_color", "HeroLabel", Color(HOLO, 0.6))
	th.set_constant("shadow_outline_size", "HeroLabel", 12)
	th.set_constant("outline_size", "PopupLabel", 6)
	th.set_color("font_outline_color", "PopupLabel", BG)

	print("ui_theme.tres saved: ", error_string(ResourceSaver.save(th, "res://data/ui_theme.tres")))
	_pixel_theme()
	quit()


const NAVY := Color("#0c1530")
const NAVY_HI := Color("#16244a")
const WINE := Color("#3a0a12")
const PIX := 3


func _pbox(fill: Color, border: Color, pad: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(PIX)
	b.set_corner_radius_all(0)
	b.set_content_margin_all(pad)
	b.anti_aliasing = false
	# A one-pixel notch at each corner, like a hand-drawn pixel frame.
	b.set_expand_margin_all(0)
	b.shadow_color = Color(0, 0, 0, 0.6)
	b.shadow_offset = Vector2(PIX, PIX)
	b.shadow_size = 0
	return b


func _pixel_theme() -> void:
	# Pixel fonts get a little extra letter and word spacing so they stay
	# readable when the window scales the game down on phones.
	var body := FontVariation.new()
	body.base_font = load("res://assets/fonts/PixelifySans-Regular.woff2")
	body.spacing_glyph = 2
	body.spacing_space = 6
	var hero := FontVariation.new()
	hero.base_font = load("res://assets/fonts/PressStart2P-Regular.woff2")
	hero.spacing_glyph = 2
	var th := Theme.new()
	th.default_font = body
	th.default_font_size = 34
	th.set_stylebox("panel", "PanelContainer", _pbox(Color(NAVY, 0.92), ICE, 34))
	var normal := _pbox(NAVY, ICE, 18)
	normal.content_margin_left = 32
	normal.content_margin_right = 32
	var hover := normal.duplicate()
	hover.bg_color = NAVY_HI
	var focus := normal.duplicate()
	focus.bg_color = WINE
	focus.border_color = RED
	var pressed := focus.duplicate()
	pressed.bg_color = Color("#5a121c")
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("focus", "Button", focus)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("disabled", "Button", normal)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		th.set_color(c, "Button", INK)
	th.set_color("font_focus_color", "Button", Color("#ff6a6a"))
	th.set_color("font_disabled_color", "Button", DIM)
	th.set_stylebox("normal", "LineEdit", _pbox(BG, ICE, 12))
	th.set_stylebox("focus", "LineEdit", _pbox(BG, RED, 12))
	th.set_color("font_color", "LineEdit", INK)
	th.set_color("font_placeholder_color", "LineEdit", DIM)
	th.set_color("caret_color", "LineEdit", ICE)
	th.set_constant("caret_width", "LineEdit", PIX)
	th.set_color("font_color", "Label", INK)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "CheckButton", INK)
	th.set_stylebox("focus", "CheckButton", _pbox(Color(RED, 0.12), RED, 6))
	th.set_stylebox("slider", "HSlider", _pbox(NAVY, ICE, 3))
	th.set_stylebox("grabber_area", "HSlider", _pbox(ICE, ICE, 3))
	th.set_stylebox("grabber_area_highlight", "HSlider", _pbox(Color.WHITE, ICE, 3))
	th.set_stylebox("focus", "HSlider", _pbox(Color(0, 0, 0, 0), RED, 4))
	_variation(th, "ScoreLabel", GOLD, 48)
	_variation(th, "BestLabel", GOLD, 34)
	_variation(th, "DimLabel", Color("#d6dcf5"), 28)
	_variation(th, "TitleLabel", INK, 34)
	th.set_font("font", "TitleLabel", hero)
	_variation(th, "PopupLabel", Color("#ffd27a"), 36)
	th.set_constant("outline_size", "PopupLabel", 9)
	th.set_color("font_outline_color", "PopupLabel", Color("#1a0a06"))
	_variation(th, "HeroLabel", Color("#ffd27a"), 60)
	th.set_font("font", "HeroLabel", hero)
	th.set_color("font_shadow_color", "HeroLabel", WINE)
	th.set_constant("shadow_offset_x", "HeroLabel", 6)
	th.set_constant("shadow_offset_y", "HeroLabel", 6)
	th.set_constant("line_spacing", "HeroLabel", 18)
	print("ui_theme_pixel.tres saved: ", error_string(ResourceSaver.save(th, "res://data/ui_theme_pixel.tres")))


func _variation(th: Theme, name: String, color: Color, size: int) -> void:
	th.set_type_variation(name, "Label")
	th.set_color("font_color", name, color)
	th.set_font_size("font_size", name, size)
