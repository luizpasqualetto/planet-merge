extends Control
## The hub: the Normal / Hard switch, Play, Settings, Highscores and Exit
## (Back to site on the web), plus the language switch and the best score of
## the chosen mode.

const GAME := "res://game/game.tscn"
const SETTINGS := "res://menus/settings/settings.tscn"
const HIGHSCORES := "res://menus/highscores/highscores.tscn"
const ORBIT := preload("res://menus/main_menu/menu_orbit.gd")

var _orbit := Node2D.new()


func _ready() -> void:
	_orbit.set_script(ORBIT)
	add_child(_orbit)
	move_child(_orbit, 1)
	%Play.pressed.connect(func(): Router.go(GAME))
	%Settings.pressed.connect(func(): Router.go(SETTINGS))
	%Highscores.pressed.connect(func(): Router.go(HIGHSCORES))
	%Exit.pressed.connect(SiteBridge.exit_game)
	%Exit.text = "MENU_BACK_TO_SITE" if SiteBridge.is_web() else "MENU_EXIT"
	%ModeNormal.pressed.connect(func(): _set_mode("normal"))
	%ModeHard.pressed.connect(func(): _set_mode("hard"))
	%LangEN.pressed.connect(func(): _set_language("en_US"))
	%LangPT.pressed.connect(func(): _set_language("pt_BR"))
	Art.changed.connect(_apply_style)
	_apply_style()
	_refresh()
	%Play.grab_focus()
	# Let the loading screen fade out once this screen has actually drawn.
	await get_tree().process_frame
	await get_tree().process_frame
	SiteBridge.game_ready()


## Nebula shows the pre-rendered Holo Command title screen (black hole,
## reticle and title art) with the buttons laid out under it; Pixel keeps the
## pixel-font title and the little animated orbit.
func _apply_style() -> void:
	var holo := not Art.is_pixel()
	%Backdrop.visible = holo
	$Starfield.visible = not holo
	%HoleSpace.visible = holo
	%TitleArt.visible = holo
	%Title.visible = not holo
	%Gap.visible = not holo
	_orbit.visible = not holo
	# The art has the black hole at a fixed spot, so the buttons start from
	# the top instead of being centred.
	$Center.alignment = BoxContainer.ALIGNMENT_BEGIN if holo else BoxContainer.ALIGNMENT_CENTER


## The orbit decoration sits in the gap between the title and the buttons.
func _process(_delta: float) -> void:
	var gap: Control = %Gap
	_orbit.position = gap.global_position + gap.size / 2.0


func _set_language(locale: String) -> void:
	Settings.set_language(locale)
	_refresh()


func _set_mode(m: String) -> void:
	Settings.set_game_mode(m)
	_refresh()


func _refresh() -> void:
	var hard := Settings.game_mode == "hard"
	%ModeNormal.button_pressed = not hard
	%ModeHard.button_pressed = hard
	%ModeDesc.text = "MODE_HARD_DESC" if hard else "MODE_NORMAL_DESC"
	var best := Highscores.best()
	%Best.visible = best > 0
	%Best.text = "%s %d" % [tr("HUD_BEST_HARD" if hard else "HUD_BEST"), best]
	%LangEN.button_pressed = Settings.language == "en_US"
	%LangPT.button_pressed = Settings.language == "pt_BR"
