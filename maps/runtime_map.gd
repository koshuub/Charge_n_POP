extends "res://maps/arena_map.gd"

## Reusable generated arena. One scene powers many distinct maps by combining a
## wall layout, a colour theme, mirrored variants, bumpers and optional slow zones.
## The same floor/spawn API as the handcrafted maps is preserved.

const GRID_W := 30
const GRID_H := 14
const ARENA_TILESET := preload("res://maps/arena_tileset.tres")
const BUMPER_SCRIPT := preload("res://maps/arena_bumper.gd")
const HAZARD_SCRIPT := preload("res://maps/arena_hazard.gd")

const THEMES: Dictionary = {
	"slate": {
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"backdrop": Color("#161b29"),
		"accent": Color("#63a4ff"),
		"bumper_a": Color("#63a4ff"),
		"bumper_b": Color("#70d6ff"),
	},
	"moss": {
		"tint": Color(0.80, 1.06, 0.88, 1.0),
		"backdrop": Color("#13221d"),
		"accent": Color("#52d681"),
		"bumper_a": Color("#52d681"),
		"bumper_b": Color("#a8e063"),
	},
	"amber": {
		"tint": Color(1.18, 0.92, 0.74, 1.0),
		"backdrop": Color("#24180f"),
		"accent": Color("#ffb703"),
		"bumper_a": Color("#ffb703"),
		"bumper_b": Color("#ff7b54"),
	},
	"frost": {
		"tint": Color(0.78, 1.08, 1.24, 1.0),
		"backdrop": Color("#0f1c26"),
		"accent": Color("#70d6ff"),
		"bumper_a": Color("#70d6ff"),
		"bumper_b": Color("#b5f0ff"),
	},
	"sunset": {
		"tint": Color(1.16, 0.86, 0.92, 1.0),
		"backdrop": Color("#241322"),
		"accent": Color("#ff9f43"),
		"bumper_a": Color("#ff9f43"),
		"bumper_b": Color("#ff5d8f"),
	},
	"desert": {
		"tint": Color(1.18, 1.05, 0.80, 1.0),
		"backdrop": Color("#261f10"),
		"accent": Color("#ffd23f"),
		"bumper_a": Color("#ffd23f"),
		"bumper_b": Color("#e8a33d"),
	},
	"obsidian": {
		"tint": Color(1.05, 0.78, 0.72, 1.0),
		"backdrop": Color("#150f14"),
		"accent": Color("#ff7b54"),
		"bumper_a": Color("#ff7b54"),
		"bumper_b": Color("#ff3d5a"),
	},
	"cyber": {
		"tint": Color(0.88, 0.86, 1.22, 1.0),
		"backdrop": Color("#141026"),
		"accent": Color("#2ec4b6"),
		"bumper_a": Color("#2ec4b6"),
		"bumper_b": Color("#c77dff"),
	},
	"arctic": {
		"tint": Color(0.78, 1.02, 1.18, 1.0),
		"backdrop": Color("#0b1720"),
		"accent": Color("#a9e8ff"),
		"bumper_a": Color("#a9e8ff"),
		"bumper_b": Color("#70d6ff"),
	},
	"violet": {
		"tint": Color(0.94, 0.82, 1.22, 1.0),
		"backdrop": Color("#1a1026"),
		"accent": Color("#c77dff"),
		"bumper_a": Color("#c77dff"),
		"bumper_b": Color("#e0aaff"),
	},
	"crimson": {
		"tint": Color(1.24, 0.76, 0.74, 1.0),
		"backdrop": Color("#220f14"),
		"accent": Color("#ff6b6b"),
		"bumper_a": Color("#ff6b6b"),
		"bumper_b": Color("#ff2e63"),
	},
	"emerald": {
		"tint": Color(0.76, 1.10, 0.86, 1.0),
		"backdrop": Color("#0d2118"),
		"accent": Color("#52d681"),
		"bumper_a": Color("#52d681"),
		"bumper_b": Color("#2ec4b6"),
	},
}

@export var layout_id := "classic"
@export var theme_id := "slate"
@export var variant := 0
@export var bumper_count := 3
@export var hazard_count := 0

var _built := false
var _occupied_prop_positions: Array[Vector2] = []


func configure(info: Dictionary) -> void:
	layout_id = str(info.get("layout", layout_id))
	theme_id = str(info.get("theme", theme_id))
	variant = int(info.get("variant", variant))
	bumper_count = int(info.get("bumpers", 2 + (variant % 3)))
	var theme_name := theme_id
	if info.has("hazards"):
		hazard_count = int(info.get("hazards", 0))
	else:
		hazard_count = 1 if (theme_name == "obsidian" or theme_name == "crimson" or theme_name == "cyber") and variant % 2 == 0 else 0
	# Force the next build to regenerate tiles and generated entities, even if
	# this instance is configured again before being added back to the tree.
	_built = false
	if is_inside_tree():
		_build_map()
		_cache_floor_cells()


func _ready() -> void:
	_build_map()
	super._ready()


func _build_map() -> void:
	if _built:
		return
	_built = true
	if tile_map_layer == null:
		tile_map_layer = get_node_or_null("TileMapLayer") as TileMapLayer
	_refresh_visual_theme()
	if tile_map_layer == null:
		push_warning("RuntimeMap: missing TileMapLayer")
		return

	tile_map_layer.tile_set = ARENA_TILESET
	tile_map_layer.clear()
	_occupied_prop_positions.clear()
	var walls := _build_walls()
	for y in range(GRID_H):
		for x in range(GRID_W):
			var cell := Vector2i(x, y)
			var atlas := Vector2i.ZERO
			if walls.has(cell):
				atlas = Vector2i(int(walls[cell]), 0)
			tile_map_layer.set_cell(cell, 0, atlas)

	_spawn_bumpers()
	_spawn_hazards()


func _refresh_visual_theme() -> void:
	var theme: Dictionary = THEMES.get(theme_id, THEMES["slate"])
	tile_tint = theme.tint
	backdrop_color = theme.backdrop
	if tile_map_layer:
		tile_map_layer.modulate = tile_tint
	RenderingServer.set_default_clear_color(backdrop_color)


func _set_wall(walls: Dictionary, x: int, y: int) -> void:
	if x < 0 or x >= GRID_W or y < 0 or y >= GRID_H:
		return
	walls[Vector2i(x, y)] = 1 + ((x + y) % 2)


func _fill_rect(walls: Dictionary, x1: int, y1: int, x2: int, y2: int) -> void:
	for y in range(mini(y1, y2), maxi(y1, y2) + 1):
		for x in range(mini(x1, x2), maxi(x1, x2) + 1):
			_set_wall(walls, x, y)


func _clear_rect(walls: Dictionary, x1: int, y1: int, x2: int, y2: int) -> void:
	for y in range(mini(y1, y2), maxi(y1, y2) + 1):
		for x in range(mini(x1, x2), maxi(x1, x2) + 1):
			walls.erase(Vector2i(x, y))


func _build_walls() -> Dictionary:
	var walls: Dictionary = {}
	# Solid perimeter so generated arenas stay contained and readable.
	for x in range(GRID_W):
		_set_wall(walls, x, 0)
		_set_wall(walls, x, GRID_H - 1)
	for y in range(GRID_H):
		_set_wall(walls, 0, y)
		_set_wall(walls, GRID_W - 1, y)

	match layout_id:
		"pillars":
			for x in [6, 10, 14, 18, 22]:
				_fill_rect(walls, x, 4, x, 5)
				_fill_rect(walls, x, 9, x, 10)
			_set_wall(walls, 14, 7)
		"lanes":
			for y in range(2, 12):
				if y != 6 and y != 7:
					_set_wall(walls, 9, y)
					_set_wall(walls, 20, y)
			_fill_rect(walls, 14, 6, 15, 7)
			_set_wall(walls, 3, 6)
			_set_wall(walls, 26, 7)
		"crossfire":
			_fill_rect(walls, 12, 4, 17, 4)
			_fill_rect(walls, 12, 9, 17, 9)
			_fill_rect(walls, 12, 4, 12, 9)
			_fill_rect(walls, 17, 4, 17, 9)
			_clear_rect(walls, 14, 4, 15, 4)
			_clear_rect(walls, 14, 9, 15, 9)
			_clear_rect(walls, 12, 6, 12, 7)
			_clear_rect(walls, 17, 6, 17, 7)
			_set_wall(walls, 7, 3)
			_set_wall(walls, 22, 3)
			_set_wall(walls, 7, 10)
			_set_wall(walls, 22, 10)
		"bridges":
			_fill_rect(walls, 5, 4, 24, 4)
			_clear_rect(walls, 14, 4, 15, 4)
			_fill_rect(walls, 5, 9, 24, 9)
			_clear_rect(walls, 14, 9, 15, 9)
			_set_wall(walls, 8, 6)
			_set_wall(walls, 21, 7)
		"ring":
			_fill_rect(walls, 7, 3, 22, 3)
			_fill_rect(walls, 7, 10, 22, 10)
			_fill_rect(walls, 7, 3, 7, 10)
			_fill_rect(walls, 22, 3, 22, 10)
			_clear_rect(walls, 13, 3, 16, 3)
			_clear_rect(walls, 13, 10, 16, 10)
			_clear_rect(walls, 7, 6, 7, 7)
			_clear_rect(walls, 22, 6, 22, 7)
		"checker":
			for bx in [6, 11, 18, 23]:
				_fill_rect(walls, bx, 3, bx + 1, 4)
				_fill_rect(walls, bx, 9, bx + 1, 10)
			_fill_rect(walls, 14, 6, 15, 7)
		"spiral":
			_fill_rect(walls, 6, 3, 21, 3)
			_fill_rect(walls, 21, 3, 21, 9)
			_fill_rect(walls, 8, 10, 21, 10)
			_fill_rect(walls, 8, 5, 8, 10)
			_fill_rect(walls, 13, 6, 16, 7)
			_clear_rect(walls, 13, 3, 15, 3)
			_clear_rect(walls, 21, 6, 21, 7)
			_clear_rect(walls, 13, 10, 15, 10)
		"gates":
			for y in range(2, 12):
				if y != 6 and y != 7:
					_set_wall(walls, 10, y)
					_set_wall(walls, 19, y)
			_fill_rect(walls, 4, 4, 7, 4)
			_fill_rect(walls, 22, 9, 25, 9)
			_fill_rect(walls, 14, 5, 15, 5)
			_fill_rect(walls, 14, 8, 15, 8)
		"diamond":
			for i in range(4):
				_set_wall(walls, 11 - i, 2 + i)
				_set_wall(walls, 18 + i, 2 + i)
				_set_wall(walls, 11 - i, 11 - i)
				_set_wall(walls, 18 + i, 11 - i)
			_fill_rect(walls, 14, 6, 15, 7)
		"sanctuary":
			_fill_rect(walls, 7, 3, 9, 4)
			_fill_rect(walls, 20, 3, 22, 4)
			_fill_rect(walls, 7, 9, 9, 10)
			_fill_rect(walls, 20, 9, 22, 10)
			_fill_rect(walls, 13, 5, 16, 5)
			_fill_rect(walls, 13, 8, 16, 8)
			_set_wall(walls, 11, 6)
			_set_wall(walls, 18, 7)
		"bunker":
			_fill_rect(walls, 6, 4, 6, 9)
			_fill_rect(walls, 23, 4, 23, 9)
			_clear_rect(walls, 6, 6, 6, 7)
			_clear_rect(walls, 23, 6, 23, 7)
			_fill_rect(walls, 12, 3, 17, 3)
			_fill_rect(walls, 12, 10, 17, 10)
			_fill_rect(walls, 14, 6, 15, 7)
		"alley":
			_fill_rect(walls, 6, 5, 11, 5)
			_fill_rect(walls, 18, 8, 23, 8)
			_fill_rect(walls, 9, 8, 12, 9)
			_fill_rect(walls, 17, 4, 20, 5)
			_set_wall(walls, 14, 3)
			_set_wall(walls, 15, 10)
		"hourglass":
			_fill_rect(walls, 4, 3, 25, 3)
			_clear_rect(walls, 13, 3, 16, 3)
			_fill_rect(walls, 4, 10, 25, 10)
			_clear_rect(walls, 13, 10, 16, 10)
			_fill_rect(walls, 9, 5, 20, 5)
			_clear_rect(walls, 14, 5, 15, 5)
			_fill_rect(walls, 9, 8, 20, 8)
			_clear_rect(walls, 14, 8, 15, 8)
			_fill_rect(walls, 14, 6, 15, 7)
			_set_wall(walls, 3, 6)
			_set_wall(walls, 3, 7)
			_set_wall(walls, 26, 6)
			_set_wall(walls, 26, 7)
		"twin_fort":
			_fill_rect(walls, 5, 4, 11, 4)
			_fill_rect(walls, 5, 9, 11, 9)
			_fill_rect(walls, 5, 4, 5, 9)
			_fill_rect(walls, 11, 4, 11, 9)
			_clear_rect(walls, 7, 4, 9, 4)
			_clear_rect(walls, 7, 9, 9, 9)
			_clear_rect(walls, 5, 6, 5, 7)
			_fill_rect(walls, 18, 4, 24, 4)
			_fill_rect(walls, 18, 9, 24, 9)
			_fill_rect(walls, 18, 4, 18, 9)
			_fill_rect(walls, 24, 4, 24, 9)
			_clear_rect(walls, 20, 4, 22, 4)
			_clear_rect(walls, 20, 9, 22, 9)
			_clear_rect(walls, 24, 6, 24, 7)
			_fill_rect(walls, 14, 6, 15, 7)
		_:
			_fill_rect(walls, 10, 4, 12, 5)
			_fill_rect(walls, 17, 4, 19, 5)
			_fill_rect(walls, 13, 6, 16, 7)
			_set_wall(walls, 6, 3)
			_set_wall(walls, 23, 3)
			_set_wall(walls, 6, 10)
			_set_wall(walls, 23, 10)
			_set_wall(walls, 9, 7)
			_set_wall(walls, 20, 6)

	if variant % 2 == 1:
		var mirrored: Dictionary = {}
		for cell in walls.keys():
			mirrored[Vector2i(GRID_W - 1 - int(cell.x), int(cell.y))] = walls[cell]
		walls = mirrored

	# Keep every spawn pocket open and readable.
	for spawn in [Vector2i(3, 2), Vector2i(26, 2), Vector2i(3, 11), Vector2i(26, 11)]:
		for dy in range(-1, 2):
			for dx in range(-2, 3):
				walls.erase(Vector2i(spawn.x + dx, spawn.y + dy))
	return walls


func _clear_generated_children(root: Node) -> void:
	if root == null:
		return
	for child in root.get_children():
		root.remove_child(child)
		if is_instance_valid(child):
			child.free()


func _spawn_bumpers() -> void:
	var root := get_node_or_null("Bumpers")
	if root == null:
		root = Node2D.new()
		root.name = "Bumpers"
		add_child(root)
	_clear_generated_children(root)

	var theme: Dictionary = THEMES.get(theme_id, THEMES["slate"])
	var candidates: Array[Vector2] = [
		Vector2(480.0, 270.0),
		Vector2(352.0, 190.0),
		Vector2(608.0, 190.0),
		Vector2(352.0, 350.0),
		Vector2(608.0, 350.0),
		Vector2(240.0, 270.0),
		Vector2(720.0, 270.0),
	]
	var placed := 0
	for pos in candidates:
		if placed >= bumper_count:
			break
		if not _is_open_point(pos, 1):
			continue
		var bumper := Area2D.new()
		bumper.set_script(BUMPER_SCRIPT)
		bumper.position = pos
		bumper.set("bumper_color", theme.bumper_a if placed % 2 == 0 else theme.bumper_b)
		bumper.set("bumper_radius", 18.0)
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 20.0
		shape.shape = circle
		bumper.add_child(shape)
		root.add_child(bumper)
		_occupied_prop_positions.append(pos)
		placed += 1


func _spawn_hazards() -> void:
	var root := get_node_or_null("Hazards")
	if root == null:
		root = Node2D.new()
		root.name = "Hazards"
		add_child(root)
	_clear_generated_children(root)
	if hazard_count <= 0:
		return

	var theme: Dictionary = THEMES.get(theme_id, THEMES["slate"])
	var candidates: Array[Vector2] = [Vector2(480.0, 270.0), Vector2(300.0, 270.0), Vector2(660.0, 270.0), Vector2(480.0, 170.0), Vector2(480.0, 370.0)]
	var placed := 0
	for pos in candidates:
		if placed >= hazard_count:
			break
		if not _is_open_point(pos, 1):
			continue
		var hazard := Area2D.new()
		hazard.set_script(HAZARD_SCRIPT)
		hazard.position = pos
		hazard.set("hazard_color", theme.accent)
		hazard.set("radius", 52.0 + float(variant % 2) * 10.0)
		hazard.set("slow_mult", 0.58)
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 52.0 + float(variant % 2) * 10.0
		shape.shape = circle
		hazard.add_child(shape)
		root.add_child(hazard)
		_occupied_prop_positions.append(pos)
		placed += 1


func _is_open_point(world_pos: Vector2, tile_clearance: int = 1) -> bool:
	if tile_map_layer == null:
		return true
	for occ in _occupied_prop_positions:
		if occ.distance_to(world_pos) < 88.0:
			return false
	var cell := tile_map_layer.local_to_map(tile_map_layer.to_local(world_pos))
	for dy in range(-tile_clearance, tile_clearance + 1):
		for dx in range(-tile_clearance, tile_clearance + 1):
			var c := Vector2i(cell.x + dx, cell.y + dy)
			if c.x < 1 or c.x >= GRID_W - 1 or c.y < 1 or c.y >= GRID_H - 1:
				return false
			if tile_map_layer.get_cell_atlas_coords(c) != Vector2i.ZERO:
				return false
	return true
