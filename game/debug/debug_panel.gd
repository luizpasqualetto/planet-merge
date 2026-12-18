extends CanvasLayer
## In-game tuning tool. Hidden until the player taps the title art on the main
## menu 5 times (see Settings.debug_tools); then the DBG button and F3 open it. It can spawn any tier, set the tier you
## are holding, change the physics values live (they are saved), and clear
## the pile. The words here are for development only and aren't translated.

var game: Node

## Just below the HUD's button row (see game/hud/hud.tscn).
const TOP_IN_HARD := 260.0

var _panel := PanelContainer.new()
var _tier := OptionButton.new()
var _keep := CheckBox.new()
var _info := Label.new()
var _sliders := {}
var _values := {}
var _body := VBoxContainer.new()
var _fold: Button


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false
	Tuning.changed.connect(_refresh_sliders)


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh_sliders()
		_place.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not Settings.debug_tools:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		toggle()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible and game and Engine.get_process_frames() % 30 == 0:
		_info.text = "%d fps · %d bodies · biggest %s" % [Engine.get_frames_per_second(),
				game.get_node("Planets").get_child_count(), tr(game.ladder.get_tier(game.biggest).name_key)]


## A small theme of its own, so the panel stays compact in either art style.
func _compact_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 16
	var box := func(fill: Color, line: Color, pad_v: int, pad_h: int) -> StyleBoxFlat:
		var b := StyleBoxFlat.new()
		b.bg_color = fill
		b.border_color = line
		b.set_border_width_all(1)
		b.set_corner_radius_all(8)
		b.content_margin_top = pad_v
		b.content_margin_bottom = pad_v
		b.content_margin_left = pad_h
		b.content_margin_right = pad_h
		return b
	var ice := Color("#8fd3ff")
	th.set_stylebox("panel", "PanelContainer", box.call(Color(0.031, 0.047, 0.118, 0.9), Color(ice, 0.35), 10, 12))
	th.set_stylebox("normal", "Button", box.call(Color(0.06, 0.09, 0.2), Color(ice, 0.35), 5, 10))
	th.set_stylebox("hover", "Button", box.call(Color(0.09, 0.13, 0.28), ice, 5, 10))
	th.set_stylebox("pressed", "Button", box.call(Color(0.5, 0.08, 0.08), Color("#ff6a6a"), 5, 10))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_stylebox("normal", "OptionButton", box.call(Color(0.06, 0.09, 0.2), Color(ice, 0.35), 5, 10))
	th.set_stylebox("slider", "HSlider", box.call(Color(ice, 0.15), Color(ice, 0.3), 2, 2))
	th.set_stylebox("grabber_area", "HSlider", box.call(Color(ice, 0.6), Color(ice, 0.8), 2, 2))
	th.set_color("font_color", "Label", Color("#e9edff"))
	return th


func _build() -> void:
	_panel.set_meta("own_theme", true)
	_panel.theme = _compact_theme()
	_panel.position = Vector2(12, 0)
	_panel.custom_minimum_size = Vector2(696, 0)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := _label("Debug", 18, Color("#ffcf8a"), true)
	head.add_child(title)
	_fold = _button("Hide sliders", _toggle_fold)
	head.add_child(_fold)
	head.add_child(_button("Close (F3)", toggle))
	_body.add_theme_constant_override("separation", 4)
	box.add_child(_body)
	box = _body

	var row := HBoxContainer.new()
	box.add_child(row)
	_tier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tier.custom_minimum_size.x = 200
	_tier.clip_text = true
	_tier.add_theme_font_size_override("font_size", 16)
	row.add_child(_tier)
	row.add_child(_button("Hold", _hold))
	row.add_child(_button("Spawn", _spawn))
	_keep.text = "Keep"
	_keep.add_theme_font_size_override("font_size", 16)
	_keep.toggled.connect(func(_on): _hold())
	row.add_child(_keep)

	for key in Tuning.DEFAULTS:
		var r: Array = Tuning.RANGES[key]
		var line := HBoxContainer.new()
		box.add_child(line)
		var name := _label(key.replace("_", " "), 15, Color("#9aa3c7"))
		name.custom_minimum_size.x = 150
		line.add_child(name)
		var s := HSlider.new()
		s.min_value = r[0]
		s.max_value = r[1]
		s.step = r[2]
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.focus_mode = Control.FOCUS_NONE
		s.value_changed.connect(func(v): Tuning.set_value(key, v))
		line.add_child(s)
		var val := _label("", 15, Color("#e9edff"))
		val.custom_minimum_size.x = 60
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(val)
		_sliders[key] = s
		_values[key] = val

	var actions := HBoxContainer.new()
	box.add_child(actions)
	actions.add_child(_button("Clear pile", _clear))
	actions.add_child(_button("Reset values", func(): Tuning.reset()))
	actions.add_child(_button("Copy values", _copy))
	# Ends the run now, to try the game over screen and the name box.
	actions.add_child(_button("End run", func(): if game: game._end_run()))
	_info.add_theme_font_size_override("font_size", 14)
	_info.add_theme_color_override("font_color", Color("#9aa3c7"))
	box.add_child(_info)


## Folds the panel down to its title row, so it covers less of the arena.
func _toggle_fold() -> void:
	_body.visible = not _body.visible
	_fold.text = "Show sliders" if not _body.visible else "Hide sliders"
	_place()


## Keeps the panel inside the screen, pinned to the bottom edge.
func _place() -> void:
	_panel.reset_size()
	var screen := get_viewport().get_visible_rect().size
	var y := screen.y - _panel.size.y - 10.0
	# Hard mode throws from the bottom of the orbit, so the panel moves up to
	# sit under the HUD buttons instead of covering the throw spot.
	if game and game.mode == "hard":
		y = TOP_IN_HARD
	_panel.position = Vector2((screen.x - _panel.size.x) / 2.0, y)


func setup(g: Node) -> void:
	game = g
	_tier.clear()
	for t in game.ladder.tiers:
		_tier.add_item("%d · %s (r %d)" % [t.tier, tr(t.name_key), t.radius])


func _refresh_sliders() -> void:
	for key in _sliders:
		var v: float = Tuning.get(key)
		_sliders[key].set_value_no_signal(v)
		_values[key].text = str(snappedf(v, 0.01))


func _hold() -> void:
	if game:
		game.get_node("Thrower").force_tier(_tier.selected, _keep.button_pressed)


## Drops the chosen tier in from a random spot just inside the danger ring.
func _spawn() -> void:
	if not game:
		return
	var a := randf() * TAU
	var pos: Vector2 = Arena.CENTER + Vector2.from_angle(a) * (Arena.DANGER_RADIUS - game.ladder.get_tier(_tier.selected).radius - 4.0)
	game._spawn_planet(_tier.selected, pos)


## Copies the current values so they can be pasted into a message.
func _copy() -> void:
	var text := Tuning.describe()
	DisplayServer.clipboard_set(text)
	print("Tuning:\n", text)
	_info.text = "Copied to clipboard"


func _clear() -> void:
	if not game:
		return
	for p in game.get_node("Planets").get_children():
		p.merging = true
		p.queue_free()


func _label(text: String, size: int, color: Color, expand := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(action)
	return b
