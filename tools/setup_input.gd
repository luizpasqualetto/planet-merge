extends SceneTree
## Writes the input map into project.godot.
## Run with: godot --headless -s res://tools/setup_input.gd


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _init() -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	var actions := {
		"drop": [click, _key(KEY_SPACE), _key(KEY_ENTER)],
		"move_left": [_key(KEY_A), _key(KEY_LEFT)],
		"move_right": [_key(KEY_D), _key(KEY_RIGHT)],
		"power_up": [_key(KEY_W), _key(KEY_UP)],
		"power_down": [_key(KEY_S), _key(KEY_DOWN)],
		"pause": [_key(KEY_ESCAPE), _key(KEY_P)],
	}
	for name in actions:
		for e in actions[name]:
			e.device = -1
		ProjectSettings.set_setting("input/" + name, {"deadzone": 0.2, "events": actions[name]})
	print("input map saved: ", error_string(ProjectSettings.save()))
	quit()
