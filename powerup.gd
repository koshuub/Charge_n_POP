extends Area2D

@export var bob_speed := 3.5
@export var bob_amplitude := 3.0

@onready var sprite: Sprite2D = GameConfig.get_node_safe(self, "Sprite2D", "Powerup")
@onready var collision_shape: CollisionShape2D = GameConfig.get_node_safe(self, "CollisionShape2D", "Powerup")

var _bob_time := 0.0
var _base_sprite_y := 0.0


func _ready() -> void:
	collision_layer = GameConfig.LAYER_POWERUPS
	collision_mask = GameConfig.MASK_POWERUP
	monitoring = true
	monitorable = true
	if sprite:
		_base_sprite_y = sprite.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if sprite == null:
		return
	_bob_time += delta * bob_speed
	sprite.position.y = _base_sprite_y + sin(_bob_time) * bob_amplitude


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("players"):
		return
	if body.has_method("grant_shield"):
		body.call("grant_shield")
	ArenaVFX.spawn_burst(get_parent(), global_position, Color(0.4, 0.92, 1.0, 1.0), 12, 140.0, 0.28, 3.0)
	ArenaVFX.spawn_floating_text(get_parent(), global_position, "+SHIELD", Color(0.45, 0.95, 1.0, 1.0), 0.95)
	GameConfig.play_sfx(&"shield")
	queue_free()
