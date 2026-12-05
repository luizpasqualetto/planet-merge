extends Sprite2D
## Deep-space backdrop behind everything: nebula haze and stars from
## res://art/shaders/backdrop.gdshader, in the current art style.
##
## The haze is the expensive part and never moves, so it is rendered once into
## a texture at the screen's real resolution (again after a resize or a style
## change). Only the twinkling stars are drawn live on top. In performance mode
## the stars are still as well, so the whole backdrop is baked.

const SHADER := preload("res://art/shaders/backdrop.gdshader")
const SIZE := Vector2(720, 1280)
## Largest bake, in pixels, so a huge monitor doesn't allocate a giant texture.
const MAX_BAKE := Vector2(1440, 2560)

var _bake_vp: SubViewport
var _bake_rect: ColorRect
var _white: Texture2D


func _ready() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_white = ImageTexture.create_from_image(img)
	centered = false
	material = _new_material()
	_bake_vp = SubViewport.new()
	_bake_vp.disable_3d = true
	_bake_vp.transparent_bg = false
	_bake_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_bake_rect = ColorRect.new()
	_bake_rect.material = _new_material()
	_bake_vp.add_child(_bake_rect)
	add_child(_bake_vp)
	Art.changed.connect(_bake)
	get_viewport().size_changed.connect(_bake)
	_bake()


func _new_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("size", SIZE)
	m.set_shader_parameter("pixel_size", Art.PIXEL_SIZE)
	return m


## Size of the backdrop on screen, in real pixels.
func bake_size() -> Vector2i:
	if get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT:
		return Vector2i(SIZE)
	var win := Vector2(get_window().size)
	var k := minf(win.x / SIZE.x, win.y / SIZE.y)
	var s := (SIZE * maxf(k, 0.25)).min(MAX_BAKE)
	return Vector2i(s.round())


func _bake() -> void:
	var size := bake_size()
	var bm := _bake_rect.material as ShaderMaterial
	bm.set_shader_parameter("style", Art.style_index())
	bm.set_shader_parameter("detail", Art.detail())
	# Performance mode: bake everything (stars included) and draw a plain texture.
	var all := Settings.performance_mode
	bm.set_shader_parameter("layer", 0 if all else 1)
	_bake_vp.size = size
	_bake_rect.size = Vector2(size)
	_bake_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var tex := _bake_vp.get_texture()
	texture = tex
	scale = SIZE / Vector2(size)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if Art.is_pixel() else CanvasItem.TEXTURE_FILTER_LINEAR
	if all:
		material = null
	else:
		if material == null:
			material = _new_material()
		var m := material as ShaderMaterial
		m.set_shader_parameter("style", Art.style_index())
		m.set_shader_parameter("detail", Art.detail())
		m.set_shader_parameter("layer", 2)
		m.set_shader_parameter("baked", tex)
