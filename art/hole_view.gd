class_name HoleView
extends Sprite2D
## The black hole: accretion disk, photon ring and shadow, from
## res://art/shaders/black_hole.gdshader. `radius` is the event horizon.

const SHADER := preload("res://art/shaders/black_hole.gdshader")
const PAD := 3.4

var radius := 36.0:
	set(v):
		radius = v
		_resize()


func _init() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	texture = ImageTexture.create_from_image(img)
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SHADER


func _ready() -> void:
	Art.changed.connect(_apply_style)
	_apply_style()
	_resize()


func _resize() -> void:
	var quad := maxf(8.0, ceilf(radius * 2.0 * PAD))
	scale = Vector2.ONE * quad / 8.0
	visible = radius > 0.5
	var m := material as ShaderMaterial
	m.set_shader_parameter("pad", PAD)
	m.set_shader_parameter("quad_px", quad)
	m.set_shader_parameter("pixel_size", Art.PIXEL_SIZE)


func _apply_style() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("style", Art.style_index())
	m.set_shader_parameter("detail", Art.detail())
