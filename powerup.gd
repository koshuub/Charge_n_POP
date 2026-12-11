extends Area2D

@export var powerup_type: int = GameConfig.PowerupType.SHIELD
@export var bob_speed := 3.4
@export var bob_amplitude := 2.8

@onready var sprite: Sprite2D = GameConfig.get_node_safe(self, "Sprite2D", "Powerup")
@onready var collision_shape: CollisionShape2D = GameConfig.get_node_safe(self, "CollisionShape2D", "Powerup")

var _bob_time := 0.0
var _base_sprite_y := 0.0
var _aura_color := Color("#5ec4d4")
var _shape_kind := "circle"
var _collected := false


func setup(ptype: int) -> void:
	powerup_type = ptype
	if is_inside_tree():
		_apply_visuals()


func _ready() -> void:
	collision_layer = GameConfig.LAYER_POWERUPS
	collision_mask = GameConfig.MASK_POWERUP
	monitoring = true
	monitorable = true
	if sprite:
		_base_sprite_y = sprite.position.y
	_apply_visuals()
	body_entered.connect(_on_body_entered)

	scale = Vector2(0.15, 0.15)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.22)


func _apply_visuals() -> void:
	var info := GameConfig.get_powerup_info(powerup_type)
	_aura_color = info.color
	_shape_kind = info.shape
	if sprite:
		sprite.region_enabled = true
		sprite.region_rect = info.region
		sprite.modulate = Color.WHITE
	queue_redraw()


func _draw() -> void:
	var pulse := 0.88 + 0.12 * sin(_bob_time * 1.4)
	var r := 13.5 * pulse
	var fill := Color(_aura_color.r, _aura_color.g, _aura_color.b, 0.16)
	var stroke := Color(_aura_color.r, _aura_color.g, _aura_color.b, 0.72)

	match _shape_kind:
		"diamond":
			var pts := PackedVector2Array([Vector2(0, -r), Vector2(r, 0), Vector2(0, r), Vector2(-r, 0), Vector2(0, -r)])
			draw_colored_polygon(pts.slice(0, 4), fill)
			draw_polyline(pts, stroke, 1.6)
		"triangle":
			var pts := PackedVector2Array([Vector2(0, -r), Vector2(r * 0.92, r * 0.78), Vector2(-r * 0.92, r * 0.78), Vector2(0, -r)])
			draw_colored_polygon(pts.slice(0, 3), fill)
			draw_polyline(pts, stroke, 1.6)
		"hex":
			var pts := PackedVector2Array()
			for i in range(7):
				var a := float(i) * TAU / 6.0
				pts.append(Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts.slice(0, 6), fill)
			draw_polyline(pts, stroke, 1.6)
		"ring":
			draw_circle(Vector2.ZERO, r, fill)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, stroke, 1.8)
			draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 20, stroke, 1.2)
		_:
			draw_circle(Vector2.ZERO, r, fill)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, stroke, 1.6)


func _process(delta: float) -> void:
	_bob_time += delta * bob_speed
	if sprite:
		sprite.position.y = _base_sprite_y + sin(_bob_time) * bob_amplitude
		sprite.rotation = sin(_bob_time * 0.65) * 0.10
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("players"):
		return
	if body.get("is_dead") == true or body.get("is_alive") == false:
		return
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return
	_collected = true
	if body.has_method("collect_powerup"):
		body.call("collect_powerup", powerup_type)
	var info := GameConfig.get_powerup_info(powerup_type)
	ArenaVFX.spawn_burst(get_parent(), global_position, _aura_color, 10, 130.0, 0.24, 2.8)
	ArenaVFX.spawn_floating_text(get_parent(), global_position, info.name, _aura_color, 0.85)
	GameConfig.play_sfx(&"shield", 1.1)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var main := get_node_or_null("/root/Main")
		if main and main.has_method("notify_powerup_collected"):
			main.call("notify_powerup_collected", str(name), global_position, _aura_color, info.name)
	queue_free()
