extends CanvasLayer
## Ends a run: final score, biggest body, and a name box when the score makes
## the local top 10.

signal play_again

var _score := 0
var _biggest := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	%Save.pressed.connect(_save)
	%Name.text_submitted.connect(func(_t): _save())
	%PlayAgain.pressed.connect(func(): play_again.emit())
	%MainMenu.pressed.connect(func(): Router.go("res://menus/main_menu/main_menu.tscn"))


func open(score: int, biggest: int, biggest_name: String) -> void:
	_score = score
	_biggest = biggest
	%Score.text = "%s: %d" % [tr("GAMEOVER_SCORE"), score]
	%Biggest.text = "%s: %s" % [tr("GAMEOVER_BIGGEST"), tr(biggest_name)]
	var qualifies := Highscores.qualifies(score)
	%NewHighscore.visible = qualifies
	%NameRow.visible = qualifies
	%Name.text = Settings.last_name
	visible = true
	if qualifies:
		%Name.grab_focus()
	else:
		%PlayAgain.grab_focus()


func _save() -> void:
	if not %NameRow.visible or %Save.disabled:
		return
	var player := Highscores.clean_name(%Name.text)
	var rank := Highscores.add(player, _score, _biggest)
	Settings.last_name = player
	Settings.save()
	%Save.disabled = true
	%Name.editable = false
	%Save.text = tr("GAMEOVER_SAVED")
	# A score that makes the top 10 goes straight to the table.
	if rank >= 0:
		Router.go("res://menus/highscores/highscores.tscn")
	else:
		%PlayAgain.grab_focus()
