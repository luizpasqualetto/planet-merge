extends CanvasLayer
## In-game tuning tool. Open it with F3, or with the DBG button that appears
## when Settings → Debug tools is on. It can spawn any tier, set the tier you
## are holding, change the physics values live (they are saved), and clear
## the pile. The words here are for development only and aren't translated.

var game: Node

var _panel := PanelContainer.new()
var _tier := OptionButton.new()
var _keep := CheckBox.new()
var _info := Label.new()
var _sliders := {}
var _values := {}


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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		toggle()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible and game and Engine.get_process_frames() % 30 == 0:
		_info.text = "%d fps · %d bodies · biggest %s" % [Engine.get_frames_per_second(),
				game.get_node("Planets").get_child_count(), tr(game.ladder.get_tier(game.biggest).name_key)]


func _build() -> void:
	_panel.position = Vector2(16, 820)
	_panel.size = Vector2(688, 0)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	head.add_child(_label("Debug", 24, Color("#ffcf8a"), true))
	var close := _button("Close (F3)", toggle)
	head.add_child(close)

	var row := HBoxContainer.new()
	box.add_child(row)
	_tier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tier.custom_minimum_size.x = 200
	_tier.clip_text = true
	_tier.add_theme_font_size_override("font_size", 18)
	row.add_child(_tier)
	row.add_child(_button("Hold", _hold))
	row.add_child(_button("Spawn", _spawn))
	_keep.text = "Keep"
	_keep.add_theme_font_size_override("font_size", 18)
	_keep.toggled.connect(func(_on): _hold())
	row.add_child(_keep)

	for key in Tuning.DEFAULTS:
		var r: Array = Tuning.RANGES[key]
		var line := HBoxContainer.new()
		box.add_child(line)
		var name := _label(key.replace("_", " "), 17, Color("#9aa3c7"))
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
		var val := _label("", 17, Color("#e9edff"))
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
	_info.add_theme_font_size_override("font_size", 16)
	_info.add_theme_color_override("font_color", Color("#9aa3c7"))
	box.add_child(_info)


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
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	return b
