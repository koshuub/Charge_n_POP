extends Control

## Original Twilight Arcade backdrop: deep plum-indigo base, drifting geometric
## diamond/dot accents, and soft coral & teal horizon aura shapes along the edges.

const BASE_PLUM := Color("#1D1B38")
const GRID_DIAMOND := Color("#27244B")
const GRID_DOT := Color("#353063")
const GLOW_CORAL := Color(1.0, 0.42, 0.29, 0.14)
const GLOW_TEAL := Color(0.18, 0.77, 0.71, 0.14)
const GLOW_GOLD := Color(1.0, 0.72, 0.01, 0.08)
const EDGE_BAND := Color("#16142C")

var _drift := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_drift = fmod(_drift + delta * 10.0, 84.0)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BASE_PLUM)

	# Subtle drifting geometric diamonds & dots
	var spacing := 84.0
	var cols := int(size.x / spacing) + 3
	var rows := int(size.y / spacing) + 3
	for r in range(-1, rows):
		var y := float(r) * spacing + _drift * 0.5
		var row_offset := (spacing * 0.5) if (r % 2 != 0) else 0.0
		for c in range(-1, cols):
			var x := float(c) * spacing + row_offset + _drift * 0.5
			var center := Vector2(x, y)
			var pts := PackedVector2Array([
				center + Vector2(0, -14),
				center + Vector2(14, 0),
				center + Vector2(0, 14),
				center + Vector2(-14, 0),
			])
			draw_colored_polygon(pts, GRID_DIAMOND)
			draw_circle(center, 3.0, GRID_DOT)

	# Soft twilight horizon / edge aura orbs (left/right/bottom corners)
	draw_circle(Vector2(60, 480), 210.0, GLOW_CORAL)
	draw_circle(Vector2(880, 90), 220.0, GLOW_TEAL)
	draw_circle(Vector2(480, 540), 260.0, GLOW_GOLD)

	# Crisp stepped framing silhouettes along top & bottom edges
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 12.0)), EDGE_BAND)
	draw_rect(Rect2(Vector2(0, size.y - 12.0), Vector2(size.x, 12.0)), EDGE_BAND)
