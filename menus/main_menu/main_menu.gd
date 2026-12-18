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
## Taps on the title art that unlock (or lock again) the hidden debug tools.
const SECRET_TAPS := 5
## Longest pause between those taps, in seconds.
const SECRET_GAP := 1.5

var _taps := 0
var _last_tap := -100.0
var _notes: VersionNotes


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
	%Version.pressed.connect(show_notes)
	Art.changed.connect(_apply_style)
	_apply_style()
	_refresh()
	%Play.grab_focus()
	# Let the loading screen fade out once this screen has actually drawn.
	await get_tree().process_frame
	await get_tree().process_frame
	SiteBridge.game_ready()
	# New and returning players see what changed, once per version.
	if Settings.seen_version != VersionNotes.current():
		show_notes()


func show_notes() -> void:
	if is_instance_valid(_notes):
		return
	Settings.set_seen_version(VersionNotes.current())
	_notes = VersionNotes.new()
	_notes.name = "VersionNotes"
	add_child(_notes)
	_notes.closed.connect(func(): %Play.grab_focus())


## The secret: tapping the black hole or the title art 5 times in a row
## unlocks the debug tools in game (or hides them again). Nothing on screen
## changes and no sound plays, so it stays a secret.
func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var at: Vector2 = get_global_transform() * event.position
	if not (%TitleArt.get_global_rect().has_point(at) or %HoleSpace.get_global_rect().has_point(at)):
		_taps = 0
		return
	var now := Time.get_ticks_msec() / 1000.0
	_taps = _taps + 1 if now - _last_tap <= SECRET_GAP else 1
	_last_tap = now
	if _taps >= SECRET_TAPS:
		_taps = 0
		Settings.set_debug_tools(not Settings.debug_tools)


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
	%Version.add_theme_font_size_override("font_size", 24 if pix else 24)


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
	%Version.text = tr("VERSION_BUTTON") % VersionNotes.current()
