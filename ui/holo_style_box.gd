@tool
class_name HoloStyleBox
extends StyleBox
## The Holo Command frame used by the Nebula look: a box with its top-right
## and bottom-left corners cut off, a faint gradient fill with scanlines, an
## accent bar on the left, and corner brackets just outside the frame.
## Drawn as vectors so it stays sharp at any screen size.

## Line and bracket colour.
@export var line_color := Color(0.5, 0.91, 1.0, 0.75)
## Fill at the left edge and at the right edge.
@export var fill_left := Color(0.5, 0.91, 1.0, 0.16)
@export var fill_right := Color(0.5, 0.91, 1.0, 0.04)
@export var line_width := 1.5
## Size of the two cut corners.
@export var cut := 16.0
## Soft halo around the frame, in pixels. 0 for none.
@export var glow := 0.0
@export var accent_bar := true
@export var scanlines := true
## Brackets at the top-left and bottom-right; all four corners for panels.
@export var brackets := true
@export var brackets_all := false
@export var bracket_length := 10.0
@export var bracket_gap := 5.0


func _shape(r: Rect2, grow := 0.0) -> PackedVector2Array:
	var g := Rect2(r.position - Vector2(grow, grow), r.size + Vector2(grow, grow) * 2.0)
	var c := minf(cut, minf(g.size.x, g.size.y) * 0.4)
	return PackedVector2Array([
		g.position,
		Vector2(g.end.x - c, g.position.y),
		Vector2(g.end.x, g.position.y + c),
		g.end,
		Vector2(g.position.x + c, g.end.y),
		Vector2(g.position.x, g.end.y - c),
	])


func _draw(ci: RID, r: Rect2) -> void:
	var rs := RenderingServer
	if glow > 0.0:
		for i in 4:
			var t := float(i + 1) / 4.0
			var ring := _shape(r, glow * t)
			ring.append(ring[0])
			var col := Color(line_color, line_color.a * 0.22 * (1.0 - t))
			rs.canvas_item_add_polyline(ci, ring, PackedColorArray([col]), glow / 3.0, true)
	var pts := _shape(r)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(fill_left.lerp(fill_right, clampf((p.x - r.position.x) / maxf(r.size.x, 1.0), 0.0, 1.0)))
	rs.canvas_item_add_polygon(ci, pts, cols)
	if scanlines:
		var c := minf(cut, minf(r.size.x, r.size.y) * 0.4)
		var y := r.position.y + 1.5
		var dark := Color(0, 0, 0, 0.22)
		while y < r.end.y - 1.0:
			# Follow the cut corners so the lines stay inside the frame.
			var x0 := r.position.x + maxf(0.0, c - (r.end.y - y))
			var x1 := r.end.x - maxf(0.0, c - (y - r.position.y))
			rs.canvas_item_add_line(ci, Vector2(x0, y), Vector2(x1, y), dark, 1.0)
			y += 3.0
	var outline := pts.duplicate()
	outline.append(pts[0])
	rs.canvas_item_add_polyline(ci, outline, PackedColorArray([line_color]), line_width, true)
	var solid := Color(line_color, 1.0)
	if accent_bar:
		rs.canvas_item_add_rect(ci, Rect2(r.position.x + 6.0, r.position.y + 8.0, 4.0, maxf(r.size.y - 16.0, 2.0)), solid)
	if brackets:
		var m := bracket_gap
		var l := bracket_length
		var corners := [[r.position + Vector2(-m, -m), Vector2(1, 1)], [r.end + Vector2(m, m), Vector2(-1, -1)]]
		if brackets_all:
			corners.append([Vector2(r.end.x + m, r.position.y - m), Vector2(-1, 1)])
			corners.append([Vector2(r.position.x - m, r.end.y + m), Vector2(1, -1)])
		for cn in corners:
			var p: Vector2 = cn[0]
			var d: Vector2 = cn[1]
			rs.canvas_item_add_polyline(ci, PackedVector2Array([p + Vector2(0, d.y * l), p, p + Vector2(d.x * l, 0)]),
					PackedColorArray([solid]), 2.0, true)


## A copy in another colour, for hover, pressed and the red primary button.
func tinted(line: Color, fill_a: float, fill_b: float, glow_px := 0.0) -> HoloStyleBox:
	var b: HoloStyleBox = duplicate()
	b.line_color = line
	b.fill_left = Color(line, fill_a)
	b.fill_right = Color(line, fill_b)
	b.glow = glow_px
	return b
