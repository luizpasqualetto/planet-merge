extends Node
## Player settings, saved to user://settings.cfg.
## On the web, user:// lives in the browser's IndexedDB.

signal changed

const PATH := "user://settings.cfg"
const LOCALES := ["en_US", "pt_BR"]

var music_volume := 0.6
var sfx_volume := 0.8
var ui_volume := 0.5
var language := ""
var performance_mode := false
var last_name := ""
var fullscreen := false
## Shows the DBG button in game. F3 opens the debug panel either way.
var debug_tools := false
## "nebula" or "pixel"; see the Art autoload.
var art_style := "nebula"


func _ready() -> void:
	var cfg := ConfigFile.new()
	var loaded := cfg.load(PATH) == OK
	if loaded:
		music_volume = cfg.get_value("audio", "music", music_volume)
		sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
		ui_volume = cfg.get_value("audio", "ui", ui_volume)
		language = cfg.get_value("general", "language", "")
		performance_mode = cfg.get_value("general", "performance_mode", false)
		last_name = cfg.get_value("general", "last_name", "")
		fullscreen = cfg.get_value("general", "fullscreen", false)
		debug_tools = cfg.get_value("general", "debug_tools", false)
		art_style = cfg.get_value("general", "art_style", "nebula")
	else:
		performance_mode = SiteBridge.prefers_reduced_motion()
	if language == "":
		language = _detect_language()
	TranslationServer.set_locale(language)
	apply_audio()
	_apply_fullscreen()


## Saved setting first, then the language picked on the portfolio, then the OS.
func _detect_language() -> String:
	var site := SiteBridge.site_language()
	if site == "pt":
		return "pt_BR"
	if site == "en":
		return "en_US"
	return "pt_BR" if OS.get_locale_language() == "pt" else "en_US"


func set_language(locale: String) -> void:
	if locale not in LOCALES:
		return
	language = locale
	TranslationServer.set_locale(locale)
	save()


func set_art_style(s: String) -> void:
	art_style = s
	save()


func set_performance_mode(on: bool) -> void:
	performance_mode = on
	save()


## Volumes go to the Music, SFX and UI buses (see default_bus_layout.tres).
func apply_audio() -> void:
	for pair in [["Music", music_volume], ["SFX", sfx_volume], ["UI", ui_volume]]:
		var bus := AudioServer.get_bus_index(pair[0])
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pair[1], 0.0001)))
			AudioServer.set_bus_mute(bus, pair[1] <= 0.0)


func set_volume(which: String, v: float) -> void:
	match which:
		"music": music_volume = v
		"sfx": sfx_volume = v
		"ui": ui_volume = v
	apply_audio()
	save()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_fullscreen()
	save()


func _apply_fullscreen() -> void:
	if SiteBridge.is_web() or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "ui", ui_volume)
	cfg.set_value("general", "language", language)
	cfg.set_value("general", "performance_mode", performance_mode)
	cfg.set_value("general", "last_name", last_name)
	cfg.set_value("general", "fullscreen", fullscreen)
	cfg.set_value("general", "debug_tools", debug_tools)
	cfg.set_value("general", "art_style", art_style)
	cfg.save(PATH)
	changed.emit()
