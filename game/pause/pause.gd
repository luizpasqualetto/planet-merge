extends CanvasLayer
## Pauses the whole tree. Opens on Esc / P, the pause button, or when the tab
## loses focus.

signal restart_requested


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	%Resume.pressed.connect(close)
	%Restart.pressed.connect(func(): restart_requested.emit())


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	%Resume.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
