extends Node2D

## Modular arena map base script providing color theme, SpawnPoints, and floor sampling.

const FLOOR_ATLAS_COORDS := Vector2i(0, 0)

@export var tile_tint: Color = Color.WHITE
@export var backdrop_color: Color = Color("#161b29")

@onready var tile_map_layer: TileMapLayer = GameConfig.get_node_safe(self, "TileMapLayer", "ArenaMap")
@onready var spawn_points_root: Node2D = GameConfig.get_node_safe(self, "SpawnPoints", "ArenaMap")

var _floor_cells: Array[Vector2i] = []


func _ready() -> void:
	if tile_map_layer:
		tile_map_layer.modulate = tile_tint
	RenderingServer.set_default_clear_color(backdrop_color)
	_cache_floor_cells()


func _cache_floor_cells() -> void:
	_floor_cells.clear()
	if tile_map_layer == null:
		return
	for cell in tile_map_layer.get_used_cells():
		if tile_map_layer.get_cell_atlas_coords(cell) == FLOOR_ATLAS_COORDS:
			_floor_cells.append(cell)


func get_spawn_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	if spawn_points_root:
		for child in spawn_points_root.get_children():
			if child is Node2D:
				positions.append(child.global_position)
	if positions.is_empty():
		positions = [
			Vector2(112.0, 90.0),
			Vector2(848.0, 90.0),
			Vector2(112.0, 450.0),
			Vector2(848.0, 450.0),
		]
	return positions


func get_random_floor_position(min_edge_margin_tiles: int = 1) -> Vector2:
	if _floor_cells.is_empty():
		_cache_floor_cells()
	if _floor_cells.is_empty() or tile_map_layer == null:
		return Vector2(480.0, 270.0)

	var candidates: Array[Vector2i] = []
	for cell in _floor_cells:
		if cell.x >= 1 + min_edge_margin_tiles and cell.x <= 28 - min_edge_margin_tiles \
				and cell.y >= 1 + min_edge_margin_tiles and cell.y <= 12 - min_edge_margin_tiles:
			candidates.append(cell)

	var pool := candidates if not candidates.is_empty() else _floor_cells
	var chosen := pool[randi() % pool.size()]
	return tile_map_layer.to_global(tile_map_layer.map_to_local(chosen))


func get_arena_rect() -> Rect2:
	return Rect2(Vector2(32.0, 30.0), Vector2(896.0, 480.0))
