class_name IconButton
extends Button
## A square HUD button that shows an icon from res://assets/icons/, drawn for
## the current art style (smooth for Nebula, blocky for Pixel). With
## `icon_off` set it's a toggle that shows the "off" icon while pressed.

const PATH := "res://assets/icons/%s_%s.svg"
## Room around the icon inside the button's frame.
const PAD := 16

@export var icon_name := "pause"
@export var icon_off := ""


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	toggle_mode = icon_off != ""
	toggled.connect(func(_on): _sync())
	Art.changed.connect(_sync)
	_sync()


func _sync() -> void:
	var style := Art.style()
	var which := icon_off if button_pressed and icon_off != "" else icon_name
	icon = load(PATH % [style, which])
	# The theme's buttons are wide pills with long side margins; keep this
	# one square with the icon filling it.
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		remove_theme_stylebox_override(state)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var from: String = state
		# A muted toggle stays calm instead of glowing red like a pressed menu button.
		if toggle_mode and state == "pressed":
			from = "normal"
		elif toggle_mode and state == "hover_pressed" or not has_theme_stylebox(from):
			from = "hover"
		var sb := get_theme_stylebox(from).duplicate() as StyleBox
		sb.set_content_margin_all(PAD)
		add_theme_stylebox_override(state, sb)
