extends CanvasLayer
## Ends a run: final score, biggest body, and a name box when the score makes
## the local top 10 or could make the online leaderboard (see Leaderboard).

signal play_again

var _score := 0
var _biggest := 0
var _mode := "normal"
var _seconds := 0.0
var _local := false
var _online := false
## Phones type the name into an HTML input laid over %Name (see SiteBridge).
var _html: HtmlTextInput


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	%Save.pressed.connect(_save)
	%Name.text_submitted.connect(func(_t): _save())
	%PlayAgain.pressed.connect(func(): play_again.emit())
	%MainMenu.pressed.connect(func(): Router.go("res://menus/main_menu/main_menu.tscn"))


## seconds: game time of the run, which the leaderboard uses to spot scores
## made faster than the game allows.
func open(score: int, biggest: int, biggest_name: String, mode := "normal", seconds := 0.0) -> void:
	_score = score
	_biggest = biggest
	_mode = mode
	_seconds = seconds
	%Score.text = "%s: %d" % [tr("GAMEOVER_SCORE"), score]
	%Biggest.text = "%s: %s" % [tr("GAMEOVER_BIGGEST"), tr(biggest_name)]
	_local = Highscores.qualifies(score, mode)
	_online = Leaderboard.qualifies(score, mode)
	var qualifies := _local or _online
	%NewHighscore.visible = _local
	%NameRow.visible = qualifies
	%Public.visible = _online
	%Name.text = Settings.last_name
	visible = true
	if qualifies and SiteBridge.wants_html_input():
		_html = HtmlTextInput.new()
		_html.name = "HtmlName"
		add_child(_html)
		_html.submitted.connect(_save)
		_html.attach(%Name)
		%Save.grab_focus()
	elif qualifies:
		%Name.grab_focus()
	else:
		%PlayAgain.grab_focus()


func _save() -> void:
	if not %NameRow.visible or %Save.disabled:
		return
	if _html != null and _html.is_active():
		%Name.text = _html.text()
		_html.detach()
	var player := Highscores.clean_name(%Name.text)
	var rank := Highscores.add(player, _score, _biggest, _mode) if _local else -1
	if _online and player != "":
		# Runs on in the background; the Highscores screen shows the outcome.
		Leaderboard.submit(player, _score, _biggest, _seconds, _mode)
	Settings.last_name = player
	Settings.save()
	%Save.disabled = true
	%Name.editable = false
	%Save.text = tr("GAMEOVER_SAVED")
	# A score that makes a table goes straight to it.
	if rank >= 0 or Leaderboard.submitting:
		Router.go("res://menus/highscores/highscores.tscn")
	else:
		%PlayAgain.grab_focus()
