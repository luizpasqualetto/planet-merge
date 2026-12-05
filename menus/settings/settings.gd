extends Control
## Volumes, language, art style (Nebula or Pixel), performance mode, fullscreen (desktop), debug tools and
## clearing the highscores. Opened from the main menu as its own screen, or on
## top of the pause menu, in which case Back just closes it.

signal closed

var embedded := false


func _ready() -> void:
	%Music.value = Settings.music_volume * 100.0
	%Sfx.value = Settings.sfx_volume * 100.0
	%Ui.value = Settings.ui_volume * 100.0
	%Music.value_changed.connect(func(v): Settings.set_volume("music", v / 100.0))
	%Sfx.value_changed.connect(func(v): Settings.set_volume("sfx", v / 100.0))
	%Ui.value_changed.connect(func(v): Settings.set_volume("ui", v / 100.0))
	%LangEN.pressed.connect(func(): _set_language("en_US"))
	%LangPT.pressed.connect(func(): _set_language("pt_BR"))
	%ArtNebula.pressed.connect(func(): _set_art(Art.NEBULA))
	%ArtPixel.pressed.connect(func(): _set_art(Art.PIXEL))
	_refresh_art()
	%Performance.button_pressed = Settings.performance_mode
	%Performance.toggled.connect(Settings.set_performance_mode)
	%Fullscreen.visible = not SiteBridge.is_web()
	%Fullscreen.button_pressed = Settings.fullscreen
	%Fullscreen.toggled.connect(Settings.set_fullscreen)
	%Debug.button_pressed = Settings.debug_tools
	%Debug.toggled.connect(func(on):
		Settings.debug_tools = on
		Settings.save())
	%Clear.pressed.connect(_ask_clear)
	%ConfirmYes.pressed.connect(_clear)
	%ConfirmNo.pressed.connect(func(): %Confirm.visible = false)
	%Clear.disabled = Highscores.entries.is_empty()
	%Confirm.visible = false
	%Back.pressed.connect(_back)
	_refresh_language()
	%Music.grab_focus()


func _set_language(locale: String) -> void:
	Settings.set_language(locale)
	_refresh_language()


func _refresh_language() -> void:
	%LangEN.button_pressed = Settings.language == "en_US"
	%LangPT.button_pressed = Settings.language == "pt_BR"


## Switches the whole game's look at once; it is saved with the settings.
func _set_art(style: String) -> void:
	Art.set_style(style)
	_refresh_art()


func _refresh_art() -> void:
	%ArtNebula.button_pressed = Art.style() == Art.NEBULA
	%ArtPixel.button_pressed = Art.style() == Art.PIXEL


func _ask_clear() -> void:
	%Confirm.visible = true
	%ConfirmNo.grab_focus()


func _clear() -> void:
	Highscores.clear()
	%Confirm.visible = false
	%Clear.disabled = true


func _back() -> void:
	if embedded:
		closed.emit()
		queue_free()
	else:
		Router.go("res://menus/main_menu/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
