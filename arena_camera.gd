extends Camera2D

## Dynamic camera that frames living players smoothly and handles micro screen shake.

const ARENA_CENTER := Vector2(480.0, 270.0)
const ARENA_SIZE := Vector2(960.0, 540.0)

@export var follow_smoothing := 6.5
@export var zoom_smoothing := 4.0
@export var min_zoom := 1.0
@export var max_zoom := 1.12

var _shake_intensity := 0.0
var _shake_timer := 0.0
var _shake_duration := 0.1


func _ready() -> void:
	position = ARENA_CENTER
	zoom = Vector2.ONE


func shake(intensity: float, duration: float = 0.12) -> void:
	if not GameConfig.screen_shake_enabled:
		return
	var scaled := intensity * GameConfig.screen_shake_scale
	if scaled >= _shake_intensity or _shake_timer <= 0.0:
		_shake_intensity = scaled
		_shake_duration = maxf(duration, 0.01)
		_shake_timer = _shake_duration


func _process(delta: float) -> void:
	_update_framing(delta)
	_update_shake(delta)


func _update_framing(delta: float) -> void:
	var living: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("players"):
		if node is Node2D and node.get("is_alive") != false and node.visible:
			living.append(node)

	var target_pos := ARENA_CENTER
	var target_zoom := 1.0

	if not living.is_empty():
		var min_p := living[0].global_position
		var max_p := living[0].global_position
		var sum_p := Vector2.ZERO
		for p in living:
			var pos := p.global_position
			sum_p += pos
			min_p.x = minf(min_p.x, pos.x)
			min_p.y = minf(min_p.y, pos.y)
			max_p.x = maxf(max_p.x, pos.x)
			max_p.y = maxf(max_p.y, pos.y)

		var centroid := sum_p / float(living.size())
		target_pos = ARENA_CENTER.lerp(centroid, 0.35)

		var span := max_p - min_p + Vector2(260.0, 200.0)
		var zoom_x := ARENA_SIZE.x / maxf(span.x, 1.0)
		var zoom_y := ARENA_SIZE.y / maxf(span.y, 1.0)
		target_zoom = clampf(minf(zoom_x, zoom_y), min_zoom, max_zoom)

	var z := lerpf(zoom.x, target_zoom, minf(1.0, zoom_smoothing * delta))
	zoom = Vector2(z, z)

	var half_view := (ARENA_SIZE * 0.5) / z
	var clamped_x := clampf(target_pos.x, half_view.x, ARENA_SIZE.x - half_view.x)
	var clamped_y := clampf(target_pos.y, half_view.y, ARENA_SIZE.y - half_view.y)
	position = position.lerp(Vector2(clamped_x, clamped_y), minf(1.0, follow_smoothing * delta))


func _update_shake(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer = maxf(_shake_timer - delta, 0.0)
		var decay := _shake_timer / _shake_duration
		var mag := _shake_intensity * decay
		offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		offset = Vector2.ZERO
		_shake_intensity = 0.0
