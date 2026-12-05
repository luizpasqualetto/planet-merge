class_name HtmlTextInput
extends Node
## A real HTML <input> laid over a LineEdit on the web, so phones (iPhones
## above all) open their keyboard when it is tapped. Text typed there is
## copied into the LineEdit every frame; Enter emits `submitted`.
## Uses only DOM calls through get_interface, which the portfolio's CSP allows
## (JavaScriptBridge.eval is blocked there).

signal submitted

var _line: LineEdit
var _el = null
var _canvas = null
var _on_key = null
var _enter := false
var _last_rect := Rect2()


## Covers `line` with an HTML input. Does nothing off the web.
func attach(line: LineEdit) -> void:
	_line = line
	if not OS.has_feature("web"):
		return
	var doc = JavaScriptBridge.get_interface("document")
	if doc == null:
		return
	_canvas = doc.querySelector("canvas")
	_el = doc.createElement("input")
	_el.type = "text"
	_el.value = line.text
	_el.maxLength = line.max_length if line.max_length > 0 else 524288
	_el.placeholder = tr(line.placeholder_text)
	for pair in [["autocomplete", "off"], ["autocorrect", "off"], ["autocapitalize", "words"],
			["spellcheck", "false"], ["enterkeyhint", "done"], ["aria-label", tr(line.placeholder_text)]]:
		_el.setAttribute(pair[0], pair[1])
	var pixel := Art.is_pixel()
	var styles := {
		"position": "fixed", "z-index": "20", "box-sizing": "border-box", "margin": "0",
		"padding": "0 12px", "outline": "none", "color": "#e9edff",
		"background": "rgba(8, 12, 30, 0.96)", "border": "2px solid #8fd3ff",
		"border-radius": "0" if pixel else "10px",
		"font-family": "ui-monospace, monospace" if pixel else "system-ui, -apple-system, sans-serif",
		# 16px or more, or iOS zooms the page in when the field gets focus.
		"font-size": "16px",
	}
	for k in styles:
		_el.style.setProperty(k, styles[k])
	_on_key = JavaScriptBridge.create_callback(_key)
	_el.addEventListener("keydown", _on_key)
	doc.body.appendChild(_el)
	_place()


func is_active() -> bool:
	return _el != null


func text() -> String:
	return str(_el.value) if _el != null else _line.text


func set_editable(on: bool) -> void:
	if _el != null:
		_el.disabled = not on


func _key(args: Array) -> void:
	var ev = args[0]
	if str(ev.key) == "Enter":
		ev.preventDefault()
		_enter = true


func _process(_delta: float) -> void:
	if _el == null:
		return
	_line.text = str(_el.value)
	_place()
	if _enter:
		_enter = false
		_el.blur()
		submitted.emit()


## Keeps the input over the LineEdit, in CSS pixels, through resizes.
func _place() -> void:
	if _canvas == null or not _line.is_visible_in_tree():
		_el.style.setProperty("display", "none")
		_last_rect = Rect2()
		return
	var xf := get_viewport().get_screen_transform() * _line.get_global_transform_with_canvas()
	var tl := xf * Vector2.ZERO
	var rect := Rect2(tl, xf * _line.size - tl)
	if rect == _last_rect:
		return
	_last_rect = rect
	var box = _canvas.getBoundingClientRect()
	var k := float(box.width) / maxf(DisplayServer.window_get_size().x, 1.0)
	_el.style.setProperty("display", "block")
	_el.style.setProperty("left", "%.1fpx" % (float(box.left) + rect.position.x * k))
	_el.style.setProperty("top", "%.1fpx" % (float(box.top) + rect.position.y * k))
	_el.style.setProperty("width", "%.1fpx" % (rect.size.x * k))
	_el.style.setProperty("height", "%.1fpx" % (rect.size.y * k))
	_el.style.setProperty("font-size", "%dpx" % maxi(16, roundi(rect.size.y * k * 0.42)))


func detach() -> void:
	if _el != null:
		_el.blur()
		_el.remove()
		_el = null


func _exit_tree() -> void:
	detach()
