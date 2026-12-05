extends CanvasLayer
## Score, best, combo and the next-body preview.

signal pause_pressed
signal debug_pressed

var ladder: PlanetLadder
var _next := -1

@onready var _score: Label = %Score
@onready var _best: Label = %Best
@onready var _combo: Label = %Combo
@onready var _preview: Control = %NextPreview


func _ready() -> void:
	%PauseButton.pressed.connect(pause_pressed.emit)
	%DebugButton.pressed.connect(debug_pressed.emit)
	%DebugButton.visible = Settings.debug_tools
	_preview.draw.connect(_draw_preview)
	_combo.modulate.a = 0.0


func set_score(v: int) -> void:
	_score.text = "%s\n%d" % [tr("HUD_SCORE"), v]


func set_best(v: int) -> void:
	_best.text = "%s\n%d" % [tr("HUD_BEST"), v]


func set_next(tier_index: int) -> void:
	_next = tier_index
	_preview.queue_redraw()


func show_combo(step: int) -> void:
	_combo.text = tr("COMBO") % step
	_combo.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(0.6)
	t.tween_property(_combo, "modulate:a", 0.0, 0.4)


func _draw_preview() -> void:
	var c := _preview.size / 2.0
	var r := minf(c.x, c.y)
	_preview.draw_circle(c, r, Color(0.031, 0.047, 0.118, 0.66))
	_preview.draw_arc(c, r - 1.0, 0.0, TAU, 48, Color(0.561, 0.827, 1.0, 0.35), 2.0, true)
	if ladder and _next >= 0:
		var d := ladder.get_tier(_next)
		# Scale so the largest droppable body fits the preview.
		var biggest := 0.0
		for t in ladder.tiers:
			if t.drop_weight > 0.0:
				biggest = maxf(biggest, t.radius)
		_preview.draw_circle(c, d.radius * (r - 8.0) / biggest, d.color)
