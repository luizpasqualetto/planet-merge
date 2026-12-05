extends Sprite2D
## Deep-space backdrop behind everything: nebula haze and stars from
## res://art/shaders/backdrop.gdshader, in the current art style.

const SHADER := preload("res://art/shaders/backdrop.gdshader")
const SIZE := Vector2(720, 1280)


func _ready() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	texture = ImageTexture.create_from_image(img)
	centered = false
	scale = SIZE / 8.0
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SHADER
	(material as ShaderMaterial).set_shader_parameter("size", SIZE)
	(material as ShaderMaterial).set_shader_parameter("pixel_size", Art.PIXEL_SIZE)
	Art.changed.connect(_apply_style)
	_apply_style()


func _apply_style() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("style", Art.style_index())
	m.set_shader_parameter("detail", Art.detail())
