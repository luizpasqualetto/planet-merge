extends Node
## Player settings, saved to user://settings.cfg.
## On the web, user:// lives in the browser's IndexedDB.

signal changed

const PATH := "user://settings.cfg"
const LOCALES := ["en_US", "pt_BR"]
## Game locale -> the portfolio's localStorage "lang" value.
const SITE_CODES := {"en_US": "en", "pt_BR": "pt"}

var music_volume := 0.6
var sfx_volume := 0.8
var ui_volume := 0.5
## Quick mutes from the in-game buttons. They keep the volumes, so unmuting
## brings back the level set in Settings. Sound effects also silence UI clicks.
var music_muted := false
var sfx_muted := false
var language := ""
## The portfolio's language ("en"/"pt") the last time the game looked, so a
## change made on the site wins over the language saved here.
var site_language_seen := ""
var performance_mode := false
var last_name := ""
var fullscreen := false
## The hidden debug tools: the DBG button in game and F3. Unlocked (and locked
## again) by tapping the title art on the main menu 5 times in a row.
var debug_tools := false
## The last version whose notes the player has seen. A different version
## shows the notes once when the main menu opens.
var seen_version := ""
## "nebula" or "pixel"; see the Art autoload.
var art_style := "nebula"
## "normal" (throw from anywhere on the orbit) or "hard" (throw only from the
## bottom). Picked on the main menu; each has its own highscores.
var game_mode := "normal"


func _ready() -> void:
	var cfg := ConfigFile.new()
	var loaded := cfg.load(PATH) == OK
	if loaded:
		music_volume = cfg.get_value("audio", "music", music_volume)
		sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)
		ui_volume = cfg.get_value("audio", "ui", ui_volume)
		music_muted = cfg.get_value("audio", "music_muted", false)
		sfx_muted = cfg.get_value("audio", "sfx_muted", false)
		language = cfg.get_value("general", "language", "")
		site_language_seen = cfg.get_value("general", "site_language_seen", "")
		performance_mode = cfg.get_value("general", "performance_mode", false)
		last_name = cfg.get_value("general", "last_name", "")
		fullscreen = cfg.get_value("general", "fullscreen", false)
		debug_tools = cfg.get_value("general", "debug_tools", false)
		art_style = cfg.get_value("general", "art_style", "nebula")
		game_mode = cfg.get_value("general", "game_mode", "normal")
		seen_version = cfg.get_value("general", "seen_version", "")
	else:
		performance_mode = SiteBridge.prefers_reduced_motion()
	var site := SiteBridge.site_language()
	if site in SITE_CODES.values() and site != site_language_seen:
		# The visitor picked a language on the portfolio since the last run.
		language = SITE_CODES.find_key(site)
		site_language_seen = site
		if loaded:
			save()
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
	# Keep the portfolio in step, so going back to the site shows the same language.
	site_language_seen = SITE_CODES[locale]
	SiteBridge.set_site_language(site_language_seen)
	save()


func set_art_style(s: String) -> void:
	art_style = s
	save()


func set_game_mode(m: String) -> void:
	if m not in ["normal", "hard"]:
		return
	game_mode = m
	save()


func set_debug_tools(on: bool) -> void:
	debug_tools = on
	save()


func set_seen_version(v: String) -> void:
	seen_version = v
	save()


func set_performance_mode(on: bool) -> void:
	performance_mode = on
	save()


## Volumes go to the Music, SFX and UI buses (see default_bus_layout.tres).
func apply_audio() -> void:
	for row in [["Music", music_volume, music_muted], ["SFX", sfx_volume, sfx_muted], ["UI", ui_volume, sfx_muted]]:
		var bus := AudioServer.get_bus_index(row[0])
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(row[1], 0.0001)))
			AudioServer.set_bus_mute(bus, row[1] <= 0.0 or row[2])


func set_music_muted(on: bool) -> void:
	music_muted = on
	apply_audio()
	save()


func set_sfx_muted(on: bool) -> void:
	sfx_muted = on
	apply_audio()
	save()


func set_volume(which: String, v: float) -> void:
	match which:
		"music": music_volume = v
		"sfx": sfx_volume = v
		"ui": ui_volume = v
	# Turning a sound up in Settings also lifts its quick mute.
	if v > 0.0:
		if which == "music":
			music_muted = false
		else:
			sfx_muted = false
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
	cfg.set_value("audio", "music_muted", music_muted)
	cfg.set_value("audio", "sfx_muted", sfx_muted)
	cfg.set_value("general", "language", language)
	cfg.set_value("general", "site_language_seen", site_language_seen)
	cfg.set_value("general", "performance_mode", performance_mode)
	cfg.set_value("general", "last_name", last_name)
	cfg.set_value("general", "fullscreen", fullscreen)
	cfg.set_value("general", "debug_tools", debug_tools)
	cfg.set_value("general", "art_style", art_style)
	cfg.set_value("general", "game_mode", game_mode)
	cfg.set_value("general", "seen_version", seen_version)
	cfg.save(PATH)
	changed.emit()
