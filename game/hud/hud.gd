extends CanvasLayer
## Score, best, combo and the next-body preview.

signal pause_pressed
signal debug_pressed

var ladder: PlanetLadder
var _next := -1
var _next_view := BodyView.new()
var _best_key := "HUD_BEST"
var _best_value := 0
var _hints_left := 3
## Room for the best score between the score and the next-body preview.
const BEST_WIDTH := 200.0

@onready var _score: Label = %Score
@onready var _best: Label = %Best
@onready var _combo: Label = %Combo
@onready var _preview: Control = %NextPreview


func _ready() -> void:
	%PauseButton.pressed.connect(pause_pressed.emit)
	%DebugButton.pressed.connect(debug_pressed.emit)
	%DebugButton.visible = Settings.debug_tools
	# Quick mutes; set_pressed_no_signal so loading doesn't save or click.
	%MusicButton.set_pressed_no_signal(Settings.music_muted)
	%SfxButton.set_pressed_no_signal(Settings.sfx_muted)
	%MusicButton.toggled.connect(Settings.set_music_muted)
	%SfxButton.toggled.connect(Settings.set_sfx_muted)
	_preview.draw.connect(_draw_preview)
	_next_view.visible = false
	_preview.add_child(_next_view)
	Art.changed.connect(_preview.queue_redraw)
	_combo.modulate.a = 0.0
	%Hint.modulate.a = 0.0


func set_score(v: int) -> void:
	_score.text = "%s\n%d" % [tr("HUD_SCORE"), v]


func set_best(v: int) -> void:
	_best_value = v
	_best.text = "%s\n%d" % [tr(_best_key), v]
	# Longer labels ("Recorde difícil" in Pixel) shrink to stay in their box.
	_best.remove_theme_font_size_override("font_size")
	var font := _best.get_theme_font("font")
	var size := _best.get_theme_font_size("font_size")
	var wide := font.get_string_size(tr(_best_key), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if wide > BEST_WIDTH:
		_best.add_theme_font_size_override("font_size", floori(size * BEST_WIDTH / wide))
	# A Label grows to fit its text and never shrinks back on its own.
	_best.size.x = BEST_WIDTH


## Hard runs say so above the best score, which is Hard's own.
func set_mode(mode: String) -> void:
	_best_key = "HUD_BEST_HARD" if mode == "hard" else "HUD_BEST"
	set_best(_best_value)


func set_next(tier_index: int) -> void:
	_next = tier_index
	_preview.queue_redraw()



func show_combo(step: int) -> void:
	_combo.text = tr("COMBO") % step
	_combo.modulate.a = 1.0
	# Pop in, a little bigger for longer chains.
	_combo.pivot_offset = _combo.size / 2.0
	var t := create_tween()
	if not Settings.performance_mode:
		_combo.scale = Vector2.ONE * (1.25 + 0.08 * mini(step, 6))
		t.tween_property(_combo, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.6)
	t.tween_property(_combo, "modulate:a", 0.0, 0.4)


func _draw_preview() -> void:
	var c := _preview.size / 2.0
	var r := minf(c.x, c.y)
	if Art.is_pixel():
		var q := Art.PIXEL_SIZE
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		_preview.draw_rect(box, Color("#8fd3ff"))
		_preview.draw_rect(box.grow(-q), Color("#0c1530"))
	else:
		_preview.draw_circle(c, r, Color(0.031, 0.047, 0.118, 0.66))
		_preview.draw_arc(c, r - 1.0, 0.0, TAU, 48, Color(0.561, 0.827, 1.0, 0.35), 2.0, true)
	_next_view.visible = ladder != null and _next >= 0
	if _next_view.visible:
		var d := ladder.get_tier(_next)
		# Scale so the largest droppable body fits the preview.
		var biggest := 0.0
		for t in ladder.tiers:
			if t.drop_weight > 0.0:
				biggest = maxf(biggest, t.radius)
		_next_view.setup(d, d.radius * (r - 10.0) / biggest)
		_next_view.at = c


## Shown when a tap or short drag didn't throw, so new players learn to drag.
## Only the first few times a run, so moving the body on purpose isn't nagged.
func show_hint() -> void:
	_hints_left -= 1
	if _hints_left < 0:
		return
	var hint: Label = %Hint
	var t := hint.create_tween()
	t.tween_property(hint, "modulate:a", 1.0, 0.15)
	t.tween_interval(1.6)
	t.tween_property(hint, "modulate:a", 0.0, 0.5)
