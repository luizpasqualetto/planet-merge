@tool
class_name PixelFrameBox
extends StyleBox
## The Pixel look's frame: a solid box with a hard 1-pixel outline, its
## top-right and bottom-left corners cut in pixel steps, an accent bar on the
## left and small brackets outside two corners. One "pixel" is `unit` screen
## pixels (3 = the art's pixel size). The fill stays flat so text on it reads
## cleanly; no dithering behind labels.

@export var line_color := Color("#7fe9ff")
@export var fill := Color("#070a18")
## Inner rim one pixel inside the outline, for a little depth. Clear for none.
@export var rim := Color("#18224a")
@export var unit := 3.0
## Steps in each cut corner, in pixels of `unit` size.
@export var cut := 4
@export var accent_bar := true
@export var brackets := true


func _draw(ci: RID, r: Rect2) -> void:
	var rs := RenderingServer
	var u := unit
	# Snap to the pixel grid so outlines stay one even pixel wide.
	var x0 := floorf(r.position.x / u) * u
	var y0 := floorf(r.position.y / u) * u
	var w := maxf(roundf(r.size.x / u), float(cut) * 2.0 + 2.0)
	var h := maxf(roundf(r.size.y / u), float(cut) * 2.0 + 2.0)
	var c := mini(cut, int(h / 2.0) - 1)
	for row in int(h):
		var l := maxf(0.0, c - (h - 1.0 - row))
		var rr := w - maxf(0.0, c - row)
		var y := y0 + row * u
		var edge_row := row == 0 or row == int(h) - 1
		if edge_row:
			rs.canvas_item_add_rect(ci, Rect2(x0 + l * u, y, (rr - l) * u, u), line_color)
			continue
		# Outline pixels at both ends; a step in a cut corner gets a run as wide as the step.
		var prev_l := maxf(0.0, c - (h - row))
		var next_r := w - maxf(0.0, c - (row - 1.0))
		var left_w := maxf(1.0, prev_l - l)
		var right_w := maxf(1.0, next_r - rr)
		rs.canvas_item_add_rect(ci, Rect2(x0 + l * u, y, left_w * u, u), line_color)
		rs.canvas_item_add_rect(ci, Rect2(x0 + (rr - right_w) * u, y, right_w * u, u), line_color)
		var fx := l + left_w
		var fw := rr - right_w - fx
		if fw > 0.0:
			var col := rim if (row == 1 or row == int(h) - 2) and rim.a > 0.0 else fill
			rs.canvas_item_add_rect(ci, Rect2(x0 + fx * u, y, fw * u, u), col)
	if accent_bar and h > 8.0:
		rs.canvas_item_add_rect(ci, Rect2(x0 + 3.0 * u, y0 + 3.0 * u, u, (h - 6.0) * u), line_color)
	if brackets:
		var L := 3.0
		var m := 2.0
		var tl := Vector2(x0 - m * u, y0 - m * u)
		rs.canvas_item_add_rect(ci, Rect2(tl, Vector2((L + 1.0) * u, u)), line_color)
		rs.canvas_item_add_rect(ci, Rect2(tl, Vector2(u, (L + 1.0) * u)), line_color)
		var br := Vector2(x0 + (w + m - 1.0) * u, y0 + (h + m - 1.0) * u)
		rs.canvas_item_add_rect(ci, Rect2(br - Vector2(L * u, 0), Vector2((L + 1.0) * u, u)), line_color)
		rs.canvas_item_add_rect(ci, Rect2(br - Vector2(0, L * u), Vector2(u, (L + 1.0) * u)), line_color)


## A copy in other colours, for hover, pressed and the red primary button.
func tinted(line: Color, fill_col: Color, rim_col := Color(0, 0, 0, 0)) -> PixelFrameBox:
	var b: PixelFrameBox = duplicate()
	b.line_color = line
	b.fill = fill_col
	b.rim = rim_col
	return b
