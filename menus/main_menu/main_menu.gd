extends Control
## The hub: the Normal / Hard switch, Play, Settings, Highscores and Exit
## (Back to site on the web), plus the language switch and the best score of
## the chosen mode.

const GAME := "res://game/game.tscn"
const SETTINGS := "res://menus/settings/settings.tscn"
const HIGHSCORES := "res://menus/highscores/highscores.tscn"
const HOLO_BG := preload("res://assets/ui/menu_bg.png")
const HOLO_TITLE := preload("res://assets/ui/title.png")
const PIXEL_BG := preload("res://assets/ui/menu_bg_pixel.png")
const PIXEL_TITLE := preload("res://assets/ui/title_pixel.png")


func _ready() -> void:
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


## Both looks show a pre-rendered title screen (black hole, reticle and title
## art) with the buttons laid out under it. Pixel uses the same art redrawn in
## pixels, shown at exactly 3 screen pixels per art pixel.
func _apply_style() -> void:
	var pix := Art.is_pixel()
	var filter := CanvasItem.TEXTURE_FILTER_NEAREST if pix else CanvasItem.TEXTURE_FILTER_LINEAR
	%Backdrop.texture = PIXEL_BG if pix else HOLO_BG
	%Backdrop.texture_filter = filter
	%TitleArt.texture = PIXEL_TITLE if pix else HOLO_TITLE
	%TitleArt.texture_filter = filter
	%TitleArt.custom_minimum_size.y = PIXEL_TITLE.get_height() * 3 if pix else 230
	$Center.add_theme_constant_override("separation", 10 if pix else 14)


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
