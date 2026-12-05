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
	else:
		performance_mode = SiteBridge.prefers_reduced_motion()
	if language == "":
		language = _detect_language()
	TranslationServer.set_locale(language)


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


func set_performance_mode(on: bool) -> void:
	performance_mode = on
	save()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "ui", ui_volume)
	cfg.set_value("general", "language", language)
	cfg.set_value("general", "performance_mode", performance_mode)
	cfg.set_value("general", "last_name", last_name)
	cfg.save(PATH)
	changed.emit()
