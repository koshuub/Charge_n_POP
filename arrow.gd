extends CharacterBody2D

@export_group("Ballistics")
@export var min_speed := 460.0
@export var max_speed := 920.0
@export var max_bounces := 2
@export var shooter_immunity_time := 0.12
@export var lifetime := 4.5

@export_group("Visuals")
@export var normal_trail_points := 11
@export var power_trail_points := 18

@export var arrow_color := Color.WHITE

@onready var sprite: Sprite2D = GameConfig.get_node_safe(self, "Sprite2D", "Arrow")
@onready var collision_shape: CollisionShape2D = GameConfig.get_node_safe(self, "CollisionShape2D", "Arrow")
@onready var trail: Line2D = GameConfig.get_node_safe(self, "Trail", "Arrow")

var owner_player: Node2D = null
var bounce_count := 0
var bounce_limit := 2
var damage := 1.0
var knockback_force := 210.0
var is_power_shot := false
var pierce_left := 0
var parried := false

var _immunity_timer := 0.0
var _age := 0.0
var _max_trail_points := 11


func setup(
	start: Vector2,
	direction: Vector2,
	shooter: Node2D,
	color: Color,
	charge_ratio: float = 0.0,
	extra_bounces: int = 0,
	speed_mult: float = 1.0,
	pierce_count: int = 0
) -> void:
	position = start
	var dir := direction.normalized() if not direction.is_zero_approx() else Vector2.RIGHT
	var ratio := clampf(charge_ratio, 0.0, 1.0)
	is_power_shot = ratio >= 0.99
	bounce_limit = max_bounces + extra_bounces
	pierce_left = maxi(0, pierce_count)
	parried = false

	var speed := lerpf(min_speed, max_speed, ratio) * speed_mult
	velocity = dir * speed
	rotation = dir.angle()
	owner_player = shooter
	arrow_color = color
	damage = 1.0 if ratio >= 0.60 else 0.5
	knockback_force = 440.0 if is_power_shot else 210.0
	_immunity_timer = shooter_immunity_time
	_max_trail_points = power_trail_points if is_power_shot else normal_trail_points

	if is_instance_valid(owner_player):
		add_collision_exception_with(owner_player)
	if trail:
		trail.top_level = true
		trail.clear_points()
		trail.add_point(start)
		trail.visible = true
	_apply_visuals()


func _ready() -> void:
	add_to_group("arrows")
	collision_layer = GameConfig.LAYER_ARROWS
	collision_mask = GameConfig.MASK_ARROW
	rotation = velocity.angle()

	if trail:
		trail.top_level = true
		if trail.get_point_count() == 0:
			trail.add_point(global_position)
		trail.visible = true
	_apply_visuals()


func _apply_visuals() -> void:
	if sprite:
		if parried:
			sprite.modulate = Color(
				minf(arrow_color.r * 1.6 + 0.2, 2.4),
				minf(arrow_color.g * 1.6 + 0.2, 2.4),
				minf(arrow_color.b * 1.6 + 0.2, 2.4),
				1.0
			)
			sprite.scale = Vector2(1.12, 1.12)
		elif pierce_left > 0:
			sprite.modulate = Color(1.6, 1.15, 0.55, 1.0)
			sprite.scale = Vector2(1.18, 1.18)
		elif is_power_shot:
			sprite.modulate = Color(
				minf(arrow_color.r * 1.5, 2.2),
				minf(arrow_color.g * 1.5, 2.2),
				minf(arrow_color.b * 1.5, 2.2),
				1.0
			)
			sprite.scale = Vector2(1.25, 1.25)
		else:
			sprite.modulate = arrow_color
			sprite.scale = Vector2.ONE

	if trail:
		if parried:
			trail.default_color = Color(arrow_color.r, arrow_color.g, arrow_color.b, 0.95)
			trail.width = 5.0
		elif pierce_left > 0:
			trail.default_color = Color(1.0, 0.68, 0.25, 0.92)
			trail.width = 4.6
		else:
			trail.default_color = Color(arrow_color.r, arrow_color.g, arrow_color.b, 0.85 if is_power_shot else 0.55)
			trail.width = 5.5 if is_power_shot else 3.0


func _physics_process(delta: float) -> void:
	if _immunity_timer > 0.0:
		_immunity_timer = maxf(_immunity_timer - delta, 0.0)
		if _immunity_timer <= 0.0 and is_instance_valid(owner_player):
			remove_collision_exception_with(owner_player)

	_age += delta
	if _age >= lifetime:
		_shatter_and_free()
		return

	if is_power_shot and randf() < 0.45:
		ArenaVFX.spawn_burst(get_parent(), global_position, Color(arrow_color, 0.75), 2, 45.0, 0.16, 2.2)

	var collision := move_and_collide(velocity * delta)
	_update_trail()

	if collision == null:
		return

	var collider := collision.get_collider()
	if collider and collider.is_in_group("decoys"):
		if collider.has_method("receive_arrow"):
			collider.call("receive_arrow", self, velocity.normalized(), damage, knockback_force)
		ArenaVFX.spawn_burst(get_parent(), collision.get_position(), arrow_color, 9, 150.0, 0.22, 2.8)
		_notify_arrow_destroyed(collision.get_position())
		queue_free()
		return

	if collider and collider.is_in_group("players"):
		if collider == owner_player and _immunity_timer > 0.0:
			global_position += velocity.normalized() * 4.0
			return
		if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
			return
		var consumed := true
		if collider.has_method("receive_arrow"):
			consumed = bool(collider.call("receive_arrow", self, velocity.normalized(), damage, knockback_force))
		if consumed and pierce_left > 0:
			pierce_left -= 1
			_apply_visuals()
			add_collision_exception_with(collider)
			global_position += velocity.normalized() * 7.0
			ArenaVFX.spawn_burst(get_parent(), collision.get_position(), Color(1.0, 0.72, 0.28, 1.0), 8, 120.0, 0.18, 2.4)
			GameConfig.play_sfx(&"pierce", 1.1, -3.0)
			return
		if consumed:
			ArenaVFX.spawn_burst(get_parent(), collision.get_position(), arrow_color, 10, 160.0, 0.24, 3.0)
			_notify_arrow_destroyed(collision.get_position())
			queue_free()
		return

	# Wall collision (Layer 1)
	if bounce_count < bounce_limit:
		var normal := collision.get_normal()
		velocity = velocity.bounce(normal)
		rotation = velocity.angle()
		bounce_count += 1
		global_position += normal * 2.5
		ArenaVFX.spawn_burst(get_parent(), collision.get_position(), Color(1.0, 0.9, 0.55, 1.0), 7, 130.0, 0.2, 2.5)
		GameConfig.play_sfx(&"bounce", 0.92 + float(bounce_count) * 0.2, -2.0)
		_notify_camera_shake(1.8, 0.08)
	else:
		if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
			queue_free()
			return
		_shatter_and_free(collision.get_position())


func reflect(parrier: Node2D, speed_mult: float = 1.08) -> void:
	var boost := maxf(speed_mult, 1.0)
	apply_reflection(parrier, global_position + (-velocity).normalized() * 14.0, -velocity * boost)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var main := get_node_or_null("/root/Main")
		if main and main.has_method("notify_arrow_reflected") and parrier != null:
			main.call("notify_arrow_reflected", str(name), int(parrier.get("player_slot")), global_position, velocity, arrow_color)


func apply_reflection(parrier: Node2D, new_pos: Vector2, new_vel: Vector2) -> void:
	if is_instance_valid(owner_player):
		remove_collision_exception_with(owner_player)
	owner_player = parrier
	_immunity_timer = shooter_immunity_time
	if is_instance_valid(owner_player):
		add_collision_exception_with(owner_player)
	if parrier != null and parrier.get("player_color") != null:
		arrow_color = parrier.get("player_color")
	parried = true
	_apply_visuals()
	velocity = new_vel
	rotation = velocity.angle()
	bounce_count = 0
	global_position = new_pos
	ArenaVFX.spawn_burst(get_parent(), global_position, Color.WHITE, 10, 170.0, 0.22, 3.0)


func _update_trail() -> void:
	if trail == null:
		return
	trail.add_point(global_position)
	while trail.get_point_count() > _max_trail_points:
		trail.remove_point(0)


func _shatter_and_free(impact_pos: Vector2 = Vector2.INF) -> void:
	var pos := global_position if impact_pos == Vector2.INF else impact_pos
	ArenaVFX.spawn_burst(get_parent(), pos, arrow_color, 12, 165.0, 0.28, 2.8)
	GameConfig.play_sfx(&"shatter", 1.0, -2.0)
	_notify_arrow_destroyed(pos)
	queue_free()


func _notify_arrow_destroyed(impact_pos: Vector2) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		var main := get_node_or_null("/root/Main")
		if main and main.has_method("notify_arrow_destroyed"):
			main.call("notify_arrow_destroyed", str(name), impact_pos, arrow_color)


func _notify_camera_shake(intensity: float, duration: float) -> void:
	var game := get_node_or_null("/root/Main")
	if game and game.has_method("shake_camera"):
		game.call("shake_camera", intensity, duration)
