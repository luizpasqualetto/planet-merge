class_name VersionNotes
extends Control
## The "What's new" popup: the notes for this version and the ones before it.
## The main menu shows it once for each new version (new and returning players
## alike) and again whenever the version button is tapped.

signal closed

## Newest first. Each entry: version, translation keys of its notes.
const NOTES := [
	["1.1", ["NOTES_1_1_A", "NOTES_1_1_B", "NOTES_1_1_C", "NOTES_1_1_D"]],
	["1.0", ["NOTES_1_0_A", "NOTES_1_0_B", "NOTES_1_0_C", "NOTES_1_0_D"]],
]
const BULLET := Color(0.561, 0.827, 1.0)
const BULLET_NEW := Color(0.8, 0.11, 0.11)

var _ok := Button.new()


## The game's version, from project.godot (application/config/version).
static func current() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "1.0"))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0156863, 0.0196078, 0.0470588, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -310.0
	panel.offset_right = 310.0
	panel.offset_top = -500.0
	panel.offset_bottom = 500.0
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)

	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.text = "NOTES_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	for i in NOTES.size():
		var entry: Array = NOTES[i]
		var head := Label.new()
		head.theme_type_variation = &"BestLabel"
		head.text = tr("NOTES_VERSION") % entry[0]
		if i > 0:
			head.custom_minimum_size.y = 52
			head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		list.add_child(head)
		for key in entry[1]:
			list.add_child(_bullet(key, i == 0))

	_ok.text = "NOTES_OK"
	_ok.theme_type_variation = &"PrimaryButton"
	_ok.custom_minimum_size.y = 100
	_ok.pressed.connect(close)
	box.add_child(_ok)
	_ok.grab_focus.call_deferred()


## One note: a small square in place of a bullet glyph (the pixel fonts have
## none), then the wrapped text.
func _bullet(key: String, newest: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var dot_box := CenterContainer.new()
	dot_box.custom_minimum_size = Vector2(12, 34)
	dot_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var dot := ColorRect.new()
	dot.custom_minimum_size = Vector2(9, 9)
	dot.color = BULLET_NEW if newest else BULLET
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot_box.add_child(dot)
	row.add_child(dot_box)
	var text := Label.new()
	text.text = key
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Older notes a little dimmer, but at full size so they stay readable on phones.
	if not newest:
		text.modulate = Color(1, 1, 1, 0.72)
	row.add_child(text)
	return row


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
