extends CharacterBody2D

## Believable distraction decoy: matches player appearance, moves like a player
## for 5 seconds (hidden timer), and never shoots.

const BlobSheet := preload("res://assets/pink-blob.png")
const BowTex := preload("res://assets/bow.png")

@export var lifetime := 5.0
@export var max_speed := 265.0
@export var accel := 1450.0
@export var friction := 1650.0

var owner_player: Node2D = null
var decoy_color: Color = Color("#52d681")

var _age := 0.0
var _popped := false
var _move_dir := Vector2.RIGHT
var _aim_dir := Vector2.RIGHT
var _turn_timer := 0.0
var _run_bob_time := 0.0

var _sprite: AnimatedSprite2D = null
var _bow_pivot: Node2D = null
var _bow_sprite: Sprite2D = null


func setup(source: Node2D, tint: Color, life: float = 5.0) -> void:
	owner_player = source
	decoy_color = tint
	lifetime = maxf(life, 0.5)


func _ready() -> void:
	add_to_group("decoys")
	collision_layer = GameConfig.LAYER_PLAYERS
	collision_mask = GameConfig.MASK_PLAYER
	z_index = 1

	_build_player_appearance()

	var angle := randf() * TAU
	_move_dir = Vector2.RIGHT.rotated(angle)
	_aim_dir = _move_dir
	_turn_timer = randf_range(0.45, 1.05)

	scale = Vector2(0.2, 0.2)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.18)


func _build_player_appearance() -> void:
	var frames := SpriteFrames.new()
	for i in range(5):
		var atlas := AtlasTexture.new()
		atlas.atlas = BlobSheet
		atlas.region = Rect2(i * 64, 0, 64, 64)
		frames.add_frame("default", atlas)
	frames.set_animation_loop("default", true)
	frames.set_animation_speed("default", 8.0)

	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.modulate = decoy_color
	_sprite.play("default")
	add_child(_sprite)

	_bow_pivot = Node2D.new()
	add_child(_bow_pivot)

	_bow_sprite = Sprite2D.new()
	_bow_sprite.texture = BowTex
	_bow_sprite.position = Vector2(26.0, 0.0)
	_bow_sprite.flip_h = true
	_bow_pivot.add_child(_bow_sprite)

	var hb := Control.new()
	hb.position = Vector2(-20.0, -35.0)
	hb.size = Vector2(40.0, 6.0)
	add_child(hb)

	var back := ColorRect.new()
	back.size = Vector2(40.0, 6.0)
	back.color = Color(0.14, 0.12, 0.11, 0.9)
	hb.add_child(back)

	var fill := ColorRect.new()
	fill.position = Vector2(1.0, 1.0)
	fill.size = Vector2(38.0, 4.0)
	fill.color = decoy_color
	hb.add_child(fill)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		_pop()
		return

	_turn_timer -= delta
	if _turn_timer <= 0.0 or test_move(global_transform, _move_dir * 24.0):
		_turn_timer = randf_range(0.55, 1.25)
		var strafe := _move_dir.rotated(randf_range(-1.8, 1.8)).normalized()
		if test_move(global_transform, strafe * 28.0):
			strafe = (-_move_dir).rotated(randf_range(-0.7, 0.7)).normalized()
		_move_dir = strafe

	var target := _find_nearest_enemy()
	var desired_aim := (target.global_position - global_position).normalized() if target else _move_dir
	_aim_dir = _aim_dir.lerp(desired_aim, minf(1.0, 10.0 * delta)).normalized()

	var target_vel := _move_dir * max_speed
	velocity = velocity.move_toward(target_vel, accel * delta)
	move_and_slide()

	if _bow_pivot:
		_bow_pivot.rotation = _aim_dir.angle()
		if _bow_sprite:
			_bow_sprite.flip_v = cos(_bow_pivot.rotation) < 0.0
	if _sprite:
		if absf(_aim_dir.x) > 0.05:
			_sprite.flip_h = _aim_dir.x < 0.0
		var speed_ratio := clampf(velocity.length() / maxf(max_speed, 1.0), 0.0, 1.2)
		_sprite.rotation = lerpf(_sprite.rotation, clampf(velocity.x * 0.00055, -0.18, 0.18), minf(1.0, 16.0 * delta))
		if speed_ratio > 0.08:
			_run_bob_time += delta * (9.0 + speed_ratio * 9.0)
			var hop_y := -absf(sin(_run_bob_time)) * (1.8 + speed_ratio * 2.4)
			_sprite.position.y = lerpf(_sprite.position.y, hop_y, minf(1.0, 18.0 * delta))
			var run_squash := Vector2(1.0 + speed_ratio * 0.09, 1.0 - speed_ratio * 0.07)
			_sprite.scale = _sprite.scale.lerp(run_squash, minf(1.0, 14.0 * delta))


func _find_nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("players"):
		if node == owner_player or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
			continue
		var d := global_position.distance_squared_to(node.global_position)
		if d < best_d:
			best_d = d
			best = node
	return best


func receive_arrow(_arrow: Node2D, _hit_dir: Vector2, _damage: float, _knockback: float) -> bool:
	_pop()
	return true


func _pop() -> void:
	if _popped:
		return
	_popped = true
	ArenaVFX.spawn_burst(get_parent(), global_position, decoy_color, 18, 210.0, 0.3, 3.4)
	GameConfig.play_sfx(&"pop", 1.25)
	queue_free()
