extends CanvasLayer
## Pauses the whole tree. Opens on Esc / P, the pause button, or when the tab
## loses focus.

signal restart_requested

const SETTINGS := preload("res://menus/settings/settings.tscn")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	%Resume.pressed.connect(close)
	%Restart.pressed.connect(func(): restart_requested.emit())
	%Settings.pressed.connect(_open_settings)
	%MainMenu.pressed.connect(func(): Router.go("res://menus/main_menu/main_menu.tscn"))


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	%Resume.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func _open_settings() -> void:
	var s := SETTINGS.instantiate()
	s.embedded = true
	add_child(s)
	s.closed.connect(func(): %Settings.grab_focus())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause") and get_child_count() <= 2:
		close()
		get_viewport().set_input_as_handled()
