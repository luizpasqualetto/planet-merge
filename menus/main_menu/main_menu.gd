extends Control
## The hub: Play, Settings, Highscores and Exit (Back to site on the web),
## plus the language switch and the best score.

const GAME := "res://game/game.tscn"
const SETTINGS := "res://menus/settings/settings.tscn"
const HIGHSCORES := "res://menus/highscores/highscores.tscn"


func _ready() -> void:
	%Play.pressed.connect(func(): Router.go(GAME))
	%Settings.pressed.connect(func(): Router.go(SETTINGS))
	%Highscores.pressed.connect(func(): Router.go(HIGHSCORES))
	%Exit.pressed.connect(SiteBridge.exit_game)
	%Exit.text = "MENU_BACK_TO_SITE" if SiteBridge.is_web() else "MENU_EXIT"
	%LangEN.pressed.connect(func(): _set_language("en_US"))
	%LangPT.pressed.connect(func(): _set_language("pt_BR"))
	_refresh()
	%Play.grab_focus()


func _set_language(locale: String) -> void:
	Settings.set_language(locale)
	_refresh()


func _refresh() -> void:
	var best := Highscores.best()
	%Best.visible = best > 0
	%Best.text = "%s %d" % [tr("HUD_BEST"), best]
	%LangEN.button_pressed = Settings.language == "en_US"
	%LangPT.button_pressed = Settings.language == "pt_BR"
