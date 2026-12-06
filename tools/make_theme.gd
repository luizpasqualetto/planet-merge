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

	# Option-row buttons; Nebula draws them like any other button.
	th.set_type_variation("SmallButton", "Button")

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
	# Pixel is the Holo Command look redrawn in pixels (the "Display" option):
	# Silkscreen for buttons, headings and numbers; Pixelify Sans for anything
	# you read (labels and sentences), since mixed case reads faster.
	# Sizes are whole multiples of Silkscreen's 8 px grid so every letter stays
	# crisp, and frames are flat (no dithering behind text) for readability.
	var silk_b: FontFile = load("res://assets/fonts/silkscreen-latin-700-normal.woff2")
	var sans := FontVariation.new()
	sans.base_font = load("res://assets/fonts/PixelifySans-Regular.woff2")
	sans.spacing_glyph = 1
	sans.spacing_space = 4
	var bold := FontVariation.new()
	bold.base_font = silk_b
	var wide := FontVariation.new()
	wide.base_font = silk_b
	wide.spacing_glyph = 6
	var th := Theme.new()
	th.default_font = sans
	th.default_font_size = 32

	var panel := PixelFrameBox.new()
	panel.line_color = Color(HOLO, 0.8)
	panel.fill = Color("#070a18", 0.94)
	panel.cut = 6
	panel.accent_bar = false
	panel.set_content_margin_all(28)
	th.set_stylebox("panel", "PanelContainer", panel)

	var normal := PixelFrameBox.new()
	normal.set_content_margin_all(14)
	normal.content_margin_left = 24
	normal.content_margin_right = 20
	var hover := normal.tinted(HOLO_INK, Color("#18224a"), Color("#2b3a6a"))
	var on := normal.tinted(HOT, Color("#2b1830"), Color("#561428"))
	var on_hover := normal.tinted(Color("#ff8a8a"), Color("#561428"), Color("#a01c34"))
	var focus := PixelFrameBox.new()
	focus.line_color = HOT
	focus.fill = Color(0, 0, 0, 0)
	focus.rim = Color(0, 0, 0, 0)
	focus.accent_bar = false
	var disabled := normal.tinted(Color(DIM, 0.5), Color("#070a18"))
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", on)
	th.set_stylebox("hover_pressed", "Button", on_hover)
	th.set_stylebox("focus", "Button", focus)
	th.set_stylebox("disabled", "Button", disabled)
	th.set_font("font", "Button", bold)
	th.set_font_size("font_size", "Button", 32)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "Button", Color.WHITE)
	th.set_color("font_disabled_color", "Button", DIM)

	th.set_type_variation("PrimaryButton", "Button")
	var primary := normal.tinted(Color("#ff8a8a"), Color("#561428"), Color("#a01c34"))
	primary.content_margin_top = 18
	primary.content_margin_bottom = 18
	th.set_stylebox("normal", "PrimaryButton", primary)
	th.set_stylebox("hover", "PrimaryButton", normal.tinted(Color.WHITE, Color("#a01c34"), HOT))
	th.set_stylebox("pressed", "PrimaryButton", normal.tinted(Color("#ff8a8a"), Color("#2b1830"), Color("#561428")))
	th.set_stylebox("focus", "PrimaryButton", StyleBoxEmpty.new())
	th.set_font("font", "PrimaryButton", wide)
	th.set_font_size("font_size", "PrimaryButton", 48)

	# Compact buttons for option rows (language, art style, mode tabs) and Save,
	# where several share a line: Silkscreen's own 3-pixel grid size.
	th.set_type_variation("SmallButton", "Button")
	th.set_font_size("font_size", "SmallButton", 24)
	var small := normal.duplicate()
	small.content_margin_left = 21
	small.content_margin_right = 15
	small.content_margin_top = 15
	small.content_margin_bottom = 15
	th.set_stylebox("normal", "SmallButton", small)
	th.set_stylebox("hover", "SmallButton", _pad_like(hover, small))
	th.set_stylebox("pressed", "SmallButton", _pad_like(on, small))
	th.set_stylebox("hover_pressed", "SmallButton", _pad_like(on_hover, small))
	th.set_stylebox("focus", "SmallButton", _pad_like(focus, small))
	th.set_stylebox("disabled", "SmallButton", _pad_like(disabled, small))

	var field := normal.tinted(HOLO, Color("#020309"))
	field.accent_bar = false
	field.brackets = false
	field.cut = 2
	field.set_content_margin_all(12)
	th.set_stylebox("normal", "LineEdit", field)
	th.set_stylebox("focus", "LineEdit", field.tinted(HOT, Color("#020309")))
	th.set_font("font", "LineEdit", sans)
	th.set_font_size("font_size", "LineEdit", 28)
	th.set_color("font_color", "LineEdit", Color.WHITE)
	th.set_color("font_placeholder_color", "LineEdit", DIM)
	th.set_color("caret_color", "LineEdit", HOLO)
	th.set_constant("caret_width", "LineEdit", PIX)
	th.set_color("font_color", "Label", HOLO_INK)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		th.set_color(c, "CheckButton", HOLO_INK)
	var check_focus := focus.duplicate()
	check_focus.brackets = false
	th.set_stylebox("focus", "CheckButton", check_focus)
	th.set_stylebox("slider", "HSlider", _pbox(Color("#0d1430"), Color("#2f8fbf"), 3))
	th.set_stylebox("grabber_area", "HSlider", _pbox(HOLO, HOLO, 3))
	th.set_stylebox("grabber_area_highlight", "HSlider", _pbox(Color.WHITE, HOLO, 3))
	th.set_stylebox("focus", "HSlider", _pbox(Color(0, 0, 0, 0), HOT, 4))
	_variation(th, "ScoreLabel", HOLO_INK, 40)
	th.set_font("font", "ScoreLabel", bold)
	_variation(th, "BestLabel", GOLD, 32)
	th.set_font("font", "BestLabel", bold)
	_variation(th, "DimLabel", Color("#c8d0f0"), 28)
	th.set_font("font", "DimLabel", sans)
	_variation(th, "TitleLabel", HOLO_INK, 48)
	th.set_font("font", "TitleLabel", bold)
	th.set_color("font_shadow_color", "TitleLabel", Color("#a01c34"))
	th.set_constant("shadow_offset_x", "TitleLabel", PIX)
	th.set_constant("shadow_offset_y", "TitleLabel", PIX)
	_variation(th, "PopupLabel", GOLD, 32)
	th.set_font("font", "PopupLabel", bold)
	th.set_constant("outline_size", "PopupLabel", 9)
	th.set_color("font_outline_color", "PopupLabel", Color("#1a0a06"))
	_variation(th, "HeroLabel", HOLO_INK, 64)
	th.set_font("font", "HeroLabel", bold)
	th.set_color("font_shadow_color", "HeroLabel", Color("#a01c34"))
	th.set_constant("shadow_offset_x", "HeroLabel", 6)
	th.set_constant("shadow_offset_y", "HeroLabel", 6)
	th.set_constant("line_spacing", "HeroLabel", 18)
	print("ui_theme_pixel.tres saved: ", error_string(ResourceSaver.save(th, "res://data/ui_theme_pixel.tres")))


func _pad_like(box: StyleBox, like: StyleBox) -> StyleBox:
	var b: StyleBox = box.duplicate()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		b.set_content_margin(side, like.get_content_margin(side))
	return b


func _variation(th: Theme, name: String, color: Color, size: int) -> void:
	th.set_type_variation(name, "Label")
	th.set_color("font_color", name, color)
	th.set_font_size("font_size", name, size)
