extends Area2D

## Decorative-but-functional slow zone used by generated maps. It continuously
## applies a short slow to players standing inside it.

@export var hazard_color: Color = Color("#70d6ff")
@export var radius := 52.0
@export var slow_mult := 0.58

var _pulse := 0.0


func _ready() -> void:
	add_to_group("arena_hazards")
	collision_layer = 0
	collision_mask = GameConfig.LAYER_PLAYERS
	monitoring = true
	monitorable = false
	z_index = -1


func _physics_process(delta: float) -> void:
	_pulse += delta * 2.2
	for body in get_overlapping_bodies():
		if body == null or not body.is_in_group("players"):
			continue
		if body.get("is_dead") == true or body.get("is_alive") == false:
			continue
		if body.has_method("apply_slow"):
			body.call("apply_slow", 0.18, slow_mult)
	queue_redraw()


func _draw() -> void:
	var pulse := 1.0 + sin(_pulse) * 0.06
	draw_circle(Vector2.ZERO, radius * pulse, Color(hazard_color.r, hazard_color.g, hazard_color.b, 0.13))
	draw_arc(Vector2.ZERO, radius * pulse, 0.0, TAU, 40, Color(hazard_color.r, hazard_color.g, hazard_color.b, 0.55), 2.2)
	draw_arc(Vector2.ZERO, radius * 0.62, _pulse, _pulse + PI * 1.25, 24, Color(hazard_color.r, hazard_color.g, hazard_color.b, 0.38), 1.4)
