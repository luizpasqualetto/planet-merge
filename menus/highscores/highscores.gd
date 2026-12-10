extends Control
## The top scores of each mode: rank, name, score and the biggest body
## reached, either from this device (top 10) or from the online leaderboard
## (top 50, when Leaderboard is set up). Opens on the mode and board of the run
## just saved, else the menu's mode and the online board.
## The #1 row is gold; the entry just added glows red.

const ROW_FONT := 24
## Pixel fonts need a bigger size to read as well at phone scale.
const ROW_FONT_PIXEL := 32
const GOLD := Color("#ffcf8a")
const INK := Color("#e9edff")
const DIM := Color("#9aa3c7")
const RED := Color(0.8, 0.11, 0.11)

var ladder: PlanetLadder = preload("res://data/planet_ladder.tres")
var mode := ""
var online := false
## The local entry to highlight (set from Highscores once, then cleared).
var _fresh_rank := -1
var _fresh_mode := ""
## Status text shown on the online board, e.g. why the last score wasn't sent.
var _note := ""


func _ready() -> void:
	%Back.pressed.connect(func(): Router.go("res://menus/main_menu/main_menu.tscn"))
	%ModeNormal.pressed.connect(func(): _show("normal", online))
	%ModeHard.pressed.connect(func(): _show("hard", online))
	%ScopeLocal.pressed.connect(func(): _show(mode, false))
	%ScopeOnline.pressed.connect(func(): _show(mode, true))
	%Retry.pressed.connect(func(): Leaderboard.fetch(mode, true); _fill())
	Leaderboard.loaded.connect(_on_loaded)
	Leaderboard.submit_finished.connect(_on_submitted)
	%Scopes.visible = Leaderboard.enabled()
	_fresh_rank = Highscores.last_rank
	_fresh_mode = Highscores.last_mode
	Highscores.last_rank = -1
	var m := Settings.game_mode
	var on := Leaderboard.enabled()
	if Leaderboard.enabled() and Leaderboard.just_submitted:
		# Straight from game over with a score on its way to the server.
		Leaderboard.just_submitted = false
		m = Leaderboard.last_mode
		if not Leaderboard.submitting:
			_on_submitted(Leaderboard.last_id != "")
	elif _fresh_rank >= 0:
		m = _fresh_mode
		on = false
	_show(m, on)
	%Back.grab_focus()


func _show(m: String, on: bool) -> void:
	mode = m
	online = on and Leaderboard.enabled()
	%ModeNormal.button_pressed = m != "hard"
	%ModeHard.button_pressed = m == "hard"
	%ScopeLocal.button_pressed = not online
	%ScopeOnline.button_pressed = online
	if online and not Leaderboard.submitting:
		Leaderboard.fetch(mode)
	_fill()


func _on_loaded(m: String) -> void:
	if online and m == mode:
		_fill()


func _on_submitted(ok: bool) -> void:
	if ok:
		_note = tr("LB_SENT") % Leaderboard.last_rank
	else:
		match Leaderboard.last_error:
			"name_rejected":
				_note = tr("LB_NAME_REJECTED")
			"rate_limited":
				_note = tr("LB_RATE_LIMITED")
			_:
				_note = tr("LB_NOT_SENT")
	if is_node_ready() and online:
		Leaderboard.fetch(mode, true)
		_fill()


## The rows to show and the status line above them.
func _rows() -> Array:
	if not online:
		%StatusRow.visible = false
		%Empty.text = tr("HIGHSCORES_EMPTY")
		return Highscores.entries(mode)
	var status := ""
	var rows: Array = Leaderboard.boards.get(mode, [])
	var failed: String = Leaderboard.load_errors.get(mode, "")
	if Leaderboard.submitting:
		status = tr("LB_SENDING")
	elif Leaderboard.loading.get(mode, false) and rows.is_empty():
		status = tr("LB_LOADING")
	elif failed != "":
		status = tr("LB_OFFLINE")
	elif _note != "" and mode == Leaderboard.last_mode:
		status = _note
	%Status.text = status
	%StatusRow.visible = status != ""
	%Retry.visible = failed != "" and not Leaderboard.submitting and not Leaderboard.loading.get(mode, false)
	%Empty.text = tr("HIGHSCORES_ONLINE_EMPTY")
	if Leaderboard.submitting or (failed != "" and rows.is_empty()) or (rows.is_empty() and Leaderboard.loading.get(mode, false)):
		%Empty.text = ""
	return rows


func _is_fresh(i: int, e: Dictionary) -> bool:
	if online:
		return Leaderboard.last_id != "" and e.get("id", "") == Leaderboard.last_id
	return i == _fresh_rank and mode == _fresh_mode


func _fill() -> void:
	var list: GridContainer = %List
	for c in list.get_children():
		c.queue_free()
	var pix := Art.is_pixel()
	var entries := _rows()
	var first_fresh: Control = null
	%Empty.visible = entries.is_empty() and %Empty.text != ""
	for i in entries.size():
		var e: Dictionary = entries[i]
		var color := GOLD if i == 0 else INK
		var fresh := _is_fresh(i, e)
		var tier: int = clampi(int(e.get("tier", 0)), 0, ladder.size() - 1)
		var cells := ["%d." % int(e.get("rank", i + 1)), str(e.name), str(e.score), tr(ladder.get_tier(tier).name_key)]
		for col in cells.size():
			var l := Label.new()
			l.text = cells[col]
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.add_theme_font_size_override("font_size", ROW_FONT_PIXEL if pix else ROW_FONT)
			l.add_theme_color_override("font_color", DIM if col == 3 else color)
			if fresh and pix:
				# A soft outline smears pixel letters, so the new row turns red instead.
				l.add_theme_color_override("font_color", Color("#ff8a8a"))
			elif fresh:
				l.add_theme_color_override("font_outline_color", Color(RED, 0.8))
				l.add_theme_constant_override("outline_size", 8)
			list.add_child(l)
			if fresh and first_fresh == null:
				first_fresh = l
	if first_fresh != null:
		_scroll_to(first_fresh)


## Brings the new entry into view once the list has been laid out.
func _scroll_to(c: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(c):
		%Scroll.ensure_control_visible(c)
