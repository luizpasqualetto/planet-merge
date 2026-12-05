class_name BodyView
extends Sprite2D
## Draws one celestial body with res://art/shaders/body.gdshader. The sprite
## never turns: the shader rolls the surface by the parent's rotation instead,
## so light always comes from the same side and pixels stay on the grid.

const SHADER := preload("res://art/shaders/body.gdshader")
const TEX_SIZE := 8.0

static var _white: Texture2D

var data: PlanetTier
var radius := 16.0
## Global point the warm rim light comes from (the black hole). INF for none.
var hole_center := Vector2.INF
## Extra spin of the surface, in radians per second.
var spin := 0.3
## Where to draw, in the parent's local space. The view sits there unturned.
var at := Vector2.ZERO


func _init() -> void:
	if _white == null:
		var img := Image.create(int(TEX_SIZE), int(TEX_SIZE), false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	texture = _white
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SHADER


func _ready() -> void:
	Art.changed.connect(_apply_style)


## Shows tier `d` at radius `r` (the tier's own radius when r <= 0).
func setup(d: PlanetTier, r := -1.0) -> void:
	data = d
	radius = r if r > 0.0 else d.radius
	var pad := 2.2 if d.has_ring or d.is_star else 1.5
	var quad := ceilf(radius * 2.0 * pad)
	scale = Vector2.ONE * quad / TEX_SIZE
	var m := material as ShaderMaterial
	m.set_shader_parameter("look", d.look)
	m.set_shader_parameter("seed", d.look * 7.31 + 2.1)
	m.set_shader_parameter("pad", pad)
	m.set_shader_parameter("quad_px", quad)
	m.set_shader_parameter("pixel_size", Art.PIXEL_SIZE)
	m.set_shader_parameter("base_color", d.base_color)
	m.set_shader_parameter("dark_color", d.dark_color)
	m.set_shader_parameter("light_color", d.light_color)
	m.set_shader_parameter("atmosphere", d.atmosphere)
	m.set_shader_parameter("has_ring", d.has_ring)
	m.set_shader_parameter("is_star", d.is_star)
	m.set_shader_parameter("spin", spin - d.look * 0.02)
	m.set_shader_parameter("time_offset", randf() * 60.0)
	_apply_style()
	_update()


func _apply_style() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("style", Art.style_index())
	m.set_shader_parameter("detail", Art.detail())


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var parent := get_parent() as CanvasItem
	if parent == null:
		return
	var m := material as ShaderMaterial
	var xf := parent.get_global_transform()
	m.set_shader_parameter("roll", xf.get_rotation())
	global_rotation = 0.0
	global_position = Art.snap(xf * at)
	if hole_center != Vector2.INF:
		var to := hole_center - global_position
		m.set_shader_parameter("hole_dir", to.normalized() if to.length() > 1.0 else Vector2.ZERO)
