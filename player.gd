extends CharacterBody2D

signal health_changed(player: Node2D, current_hp: int, max_hp: int)
signal shield_changed(player: Node2D, active: bool)
signal eliminated(player: Node2D)

@export_group("Movement")
@export var max_speed := 285.0
@export var accel := 1450.0
@export var friction := 1650.0
@export var charge_move_multiplier := 0.55

@export_group("Dash")
@export var dash_speed := 720.0
@export var dash_duration := 0.14
@export var dash_cooldown := 0.75

@export_group("Bow & Charge")
@export var charge_time := 1.0
@export var aim_smooth_speed := 28.0
@export var shoot_cooldown := 0.16
@export var bow_offset := 26.0

@export_group("Parry & Bash")
@export var parry_duration := 0.25
@export var parry_cooldown := 0.55
@export var bash_cooldown := 0.85
@export var bash_range := 54.0
@export var bash_damage := 1
@export var bash_knockback := 400.0
@export var bash_lunge_speed := 340.0

@export_group("Health & Feel")
@export var max_health := GameConfig.PLAYER_MAX_HEALTH
@export var knockback_friction := 1800.0
@export var invuln_duration := 0.28

@onready var animated_sprite: AnimatedSprite2D = GameConfig.get_node_safe(self, "AnimatedSprite2D", "Player")
@onready var collision_shape: CollisionShape2D = GameConfig.get_node_safe(self, "CollisionShape2D", "Player")
@onready var bow_pivot: Node2D = GameConfig.get_node_safe(self, "BowPivot", "Player")
@onready var bow_sprite: Sprite2D = GameConfig.get_node_safe(self, "BowPivot/BowSprite", "Player")
@onready var muzzle: Marker2D = GameConfig.get_node_safe(self, "BowPivot/Muzzle", "Player")
@onready var health_bar_root: Control = GameConfig.get_node_safe(self, "HealthBar", "Player")
@onready var fill_bar: ColorRect = GameConfig.get_node_safe(self, "HealthBar/FillBar", "Player")
@onready var trail_bar: ColorRect = GameConfig.get_node_safe(self, "HealthBar/TrailBar", "Player")

var player_slot := 0
var device_id := GameConfig.DEVICE_KEYBOARD
var player_color: Color = Color("#ff4545")
var player_label := "Red"
var health := GameConfig.PLAYER_MAX_HEALTH
var is_alive := true
var parrying := false
var has_shield := false

var _aim := Vector2.RIGHT
var _is_charging := false
var _charge := 0.0
var _was_full_charge := false
var _shoot_cooldown := 0.0
var _shoot_was_down := false
var _dash_time := 0.0
var _dash_cooldown := 0.0
var _dash_direction := Vector2.RIGHT
var _dash_was_down := false
var _afterimage_timer := 0.0
var _dust_timer := 0.0
var _parry_time := 0.0
var _parry_cooldown := 0.0
var _parry_was_down := false
var _bash_cooldown := 0.0
var _bash_was_down := false
var _bash_visual_time := 0.0
var _bash_dir := Vector2.RIGHT
var _invuln_time := 0.0
var _knockback_velocity := Vector2.ZERO
var _full_bar_width := 42.0

var _squash_tween: Tween
var _flash_tween: Tween
var _health_trail_tween: Tween

# AI Bot state
var _bot_strafe_sign := 1.0
var _bot_strafe_timer := 0.0
var _bot_charge_target := 0.65
var _bot_fire_delay := 0.35


func setup(slot: int, assigned_device: int, color: Color, label: String, spawn_pos: Vector2) -> void:
	player_slot = slot
	device_id = assigned_device
	player_color = color
	player_label = label
	global_position = spawn_pos
	health = max_health
	is_alive = true
	has_shield = false
	parrying = false
	_charge = 0.0
	_is_charging = false
	_knockback_velocity = Vector2.ZERO
	if is_inside_tree():
		_apply_visual_identity()
		_update_health_bar(true)


func _ready() -> void:
	add_to_group("players")
	collision_layer = GameConfig.LAYER_PLAYERS
	collision_mask = GameConfig.MASK_PLAYER
	health = max_health
	if fill_bar:
		_full_bar_width = fill_bar.size.x
	_apply_visual_identity()
	_update_health_bar(true)
	if animated_sprite:
		animated_sprite.play("default")


func _apply_visual_identity() -> void:
	if animated_sprite:
		animated_sprite.modulate = player_color
	if fill_bar:
		fill_bar.color = player_color
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	_shoot_cooldown = maxf(_shoot_cooldown - delta, 0.0)
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_parry_cooldown = maxf(_parry_cooldown - delta, 0.0)
	_bash_cooldown = maxf(_bash_cooldown - delta, 0.0)
	_invuln_time = maxf(_invuln_time - delta, 0.0)
	_bash_visual_time = maxf(_bash_visual_time - delta, 0.0)

	var inputs := _gather_inputs(delta)
	var move_dir: Vector2 = inputs.move
	var aim_dir: Vector2 = inputs.aim
	var shoot_down: bool = inputs.shoot
	var bash_just: bool = inputs.bash_just
	var dash_just: bool = inputs.dash_just
	var parry_just: bool = inputs.parry_just

	_update_aim(delta, aim_dir, move_dir)
	_handle_charge_and_shoot(delta, shoot_down)
	_handle_bash(bash_just)
	_handle_dash(delta, dash_just, move_dir)
	_handle_parry(delta, parry_just)
	_handle_movement(delta, move_dir)
	move_and_slide()

	if _is_charging or _bash_visual_time > 0.0:
		queue_redraw()


func _draw() -> void:
	if not is_alive:
		return

	if has_shield:
		draw_circle(Vector2.ZERO, 24.0, Color(0.35, 0.9, 1.0, 0.14))
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(0.35, 0.9, 1.0, 0.92), 2.5)

	if _is_charging:
		var ratio := clampf(_charge / maxf(charge_time, 0.01), 0.0, 1.0)
		var bar_w := 36.0
		var bar_h := 5.0
		var origin := Vector2(-bar_w * 0.5, 24.0)
		draw_rect(Rect2(origin - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color(0.05, 0.07, 0.11, 0.9))
		var fill_color := Color(1.0, 0.72, 0.28, 1.0).lerp(Color(0.45, 1.0, 0.95, 1.0), ratio)
		if ratio >= 0.99:
			var pulse := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.025)
			fill_color = Color(0.65 * pulse + 0.4, 1.0, 0.95, 1.0)
		draw_rect(Rect2(origin, Vector2(bar_w * ratio, bar_h)), fill_color)

	if _bash_visual_time > 0.0:
		var alpha := clampf(_bash_visual_time / 0.16, 0.0, 1.0)
		var center_angle := _bash_dir.angle()
		draw_arc(
			Vector2.ZERO,
			38.0,
			center_angle - 0.95,
			center_angle + 0.95,
			16,
			Color(1.0, 0.95, 0.75, alpha * 0.9),
			6.0
		)


func _gather_inputs(delta: float) -> Dictionary:
	if device_id == GameConfig.DEVICE_BOT:
		return _compute_bot_inputs(delta)

	if device_id == GameConfig.DEVICE_KEYBOARD:
		return {
			"move": Input.get_vector("move_left", "move_right", "move_up", "move_down"),
			"aim": get_global_mouse_position() - global_position,
			"shoot": Input.is_action_pressed("shoot"),
			"bash_just": Input.is_action_just_pressed("bash"),
			"dash_just": Input.is_action_just_pressed("dash"),
			"parry_just": Input.is_action_just_pressed("parry"),
		}

	# Controller isolated strictly by device_id
	var raw_move := Vector2(
		Input.get_joy_axis(device_id, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(device_id, JOY_AXIS_LEFT_Y)
	)
	var move := raw_move.limit_length(1.0) if raw_move.length() > 0.20 else Vector2.ZERO

	var raw_aim := Vector2(
		Input.get_joy_axis(device_id, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(device_id, JOY_AXIS_RIGHT_Y)
	)
	var aim := raw_aim.normalized() if raw_aim.length() > 0.22 else move

	var shoot_now := (
		Input.get_joy_axis(device_id, JOY_AXIS_TRIGGER_RIGHT) > 0.35
		or Input.is_joy_button_pressed(device_id, JOY_BUTTON_X)
	)
	var bash_now := Input.get_joy_axis(device_id, JOY_AXIS_TRIGGER_LEFT) > 0.35
	var dash_now := (
		Input.is_joy_button_pressed(device_id, JOY_BUTTON_A)
		or Input.is_joy_button_pressed(device_id, JOY_BUTTON_LEFT_SHOULDER)
	)
	var parry_now := (
		Input.is_joy_button_pressed(device_id, JOY_BUTTON_B)
		or Input.is_joy_button_pressed(device_id, JOY_BUTTON_RIGHT_SHOULDER)
	)

	var bash_just := bash_now and not _bash_was_down
	var dash_just := dash_now and not _dash_was_down
	var parry_just := parry_now and not _parry_was_down

	_bash_was_down = bash_now
	_dash_was_down = dash_now
	_parry_was_down = parry_now

	return {
		"move": move,
		"aim": aim,
		"shoot": shoot_now,
		"bash_just": bash_just,
		"dash_just": dash_just,
		"parry_just": parry_just,
	}


func _compute_bot_inputs(delta: float) -> Dictionary:
	_bot_strafe_timer -= delta
	if _bot_strafe_timer <= 0.0:
		_bot_strafe_timer = randf_range(0.8, 1.7)
		_bot_strafe_sign = -1.0 if randf() < 0.5 else 1.0

	var target: Node2D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_alive") == false:
			continue
		var d := global_position.distance_squared_to(node.global_position)
		if d < best_dist:
			best_dist = d
			target = node

	if target == null:
		return {
			"move": Vector2.ZERO,
			"aim": _aim,
			"shoot": false,
			"bash_just": false,
			"dash_just": false,
			"parry_just": false,
		}

	var to_target := target.global_position - global_position
	var dist := to_target.length()
	var dir_to := to_target.normalized() if dist > 1.0 else Vector2.RIGHT
	var strafe := Vector2(-dir_to.y, dir_to.x) * _bot_strafe_sign

	var move := strafe
	if dist > 270.0:
		move = (dir_to + strafe * 0.55).normalized()
	elif dist < 130.0:
		move = (-dir_to + strafe * 0.65).normalized()

	var bash_just := dist < 48.0 and _bash_cooldown <= 0.0
	var dash_just := false
	if dist < 90.0 and _dash_cooldown <= 0.0 and randf() < 0.025:
		dash_just = true

	var shoot_down := false
	if _is_charging:
		if _charge >= _bot_charge_target:
			shoot_down = false
			_bot_fire_delay = randf_range(0.25, 0.6)
			_bot_charge_target = randf_range(0.35, 1.05)
		else:
			shoot_down = true
	else:
		_bot_fire_delay -= delta
		if _bot_fire_delay <= 0.0 and _shoot_cooldown <= 0.0:
			shoot_down = true

	return {
		"move": move,
		"aim": dir_to,
		"shoot": shoot_down,
		"bash_just": bash_just,
		"dash_just": dash_just,
		"parry_just": false,
	}


func _update_aim(delta: float, aim_dir: Vector2, move_dir: Vector2) -> void:
	var desired := aim_dir if not aim_dir.is_zero_approx() else move_dir
	if not desired.is_zero_approx():
		_aim = desired.normalized()

	if bow_pivot:
		bow_pivot.rotation = lerp_angle(bow_pivot.rotation, _aim.angle(), minf(1.0, aim_smooth_speed * delta))
		if bow_sprite:
			bow_sprite.flip_v = cos(bow_pivot.rotation) < 0.0
			var ratio := clampf(_charge / maxf(charge_time, 0.01), 0.0, 1.0)
			bow_sprite.position.x = lerpf(bow_offset, bow_offset - 5.0, ratio if _is_charging else 0.0)
			if _is_charging and ratio >= 0.99:
				bow_sprite.modulate = Color(1.5, 1.45, 0.9, 1.0)
			else:
				bow_sprite.modulate = Color.WHITE

	if animated_sprite and absf(_aim.x) > 0.05:
		animated_sprite.flip_h = _aim.x < 0.0


func _handle_charge_and_shoot(delta: float, shoot_down: bool) -> void:
	if shoot_down and _shoot_cooldown <= 0.0:
		if not _is_charging:
			_is_charging = true
			_charge = 0.0
			_was_full_charge = false
		_charge = minf(_charge + delta, charge_time)
		var ratio := clampf(_charge / maxf(charge_time, 0.01), 0.0, 1.0)
		if ratio >= 0.99 and not _was_full_charge:
			_was_full_charge = true
			_play_squash_stretch(Vector2(1.16, 0.86), 0.1)
			ArenaVFX.spawn_burst(get_parent(), muzzle.global_position if muzzle else global_position, Color(0.7, 1.0, 0.95, 1.0), 6, 80.0, 0.18, 2.2)
	else:
		if _is_charging:
			var ratio := clampf(_charge / maxf(charge_time, 0.01), 0.0, 1.0)
			_fire_arrow(ratio)
			_is_charging = false
			_charge = 0.0
			_was_full_charge = false
			queue_redraw()
	_shoot_was_down = shoot_down


func _fire_arrow(charge_ratio: float) -> void:
	_shoot_cooldown = shoot_cooldown
	var spawn_pos := muzzle.global_position if muzzle else global_position + _aim * (bow_offset + 4.0)
	var shot_dir := Vector2.RIGHT.rotated(bow_pivot.rotation) if bow_pivot else _aim
	var is_power := charge_ratio >= 0.99

	_play_squash_stretch(Vector2(0.84, 1.18), 0.12)
	GameConfig.play_sfx(&"power_shoot" if is_power else &"shoot")
	if is_power:
		_notify_camera_shake(3.0, 0.10)

	var game := get_node_or_null("/root/Main")
	if game and game.has_method("request_shot"):
		game.call("request_shot", self, spawn_pos, shot_dir, player_color, charge_ratio)


func _handle_bash(bash_just: bool) -> void:
	if not bash_just or _bash_cooldown > 0.0:
		return
	_bash_cooldown = bash_cooldown
	_bash_dir = _aim
	_bash_visual_time = 0.16
	_knockback_velocity += _aim * bash_lunge_speed
	_play_squash_stretch(Vector2(1.32, 0.76), 0.14)
	GameConfig.play_sfx(&"bash")
	queue_redraw()

	# Cancel charging if bashing
	_is_charging = false
	_charge = 0.0
	_was_full_charge = false

	# Hit enemies in forward cone
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_alive") == false:
			continue
		var offset: Vector2 = node.global_position - global_position
		if offset.length() <= bash_range and (offset.is_zero_approx() or offset.normalized().dot(_aim) >= 0.1):
			if node.has_method("receive_bash"):
				node.call("receive_bash", _aim, bash_damage, bash_knockback)

	# Deflect incoming arrows in forward cone
	for arrow_node in get_tree().get_nodes_in_group("arrows"):
		if not (arrow_node is Node2D):
			continue
		var offset: Vector2 = arrow_node.global_position - global_position
		if offset.length() <= bash_range + 14.0 and (offset.is_zero_approx() or offset.normalized().dot(_aim) >= 0.0):
			if arrow_node.has_method("reflect"):
				arrow_node.call("reflect", self)
				GameConfig.play_sfx(&"parry")
				ArenaVFX.spawn_floating_text(get_parent(), global_position, "DEFLECT!", Color(1.0, 0.94, 0.55, 1.0), 0.9)


func _handle_dash(delta: float, dash_just: bool, move_dir: Vector2) -> void:
	var was_dashing := _dash_time > 0.0
	_dash_time = maxf(_dash_time - delta, 0.0)

	if _dash_time > 0.0:
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.032
			ArenaVFX.spawn_afterimage(get_parent(), animated_sprite, global_position, player_color)

	if was_dashing and _dash_time <= 0.0:
		# Vertical squash when stopping/landing from dash
		_play_squash_stretch(Vector2(1.25, 0.78), 0.14)
		ArenaVFX.spawn_dust(get_parent(), global_position + Vector2(0, 14), _dash_direction)

	if dash_just and _dash_cooldown <= 0.0 and _dash_time <= 0.0:
		_dash_direction = move_dir.normalized() if move_dir != Vector2.ZERO else _aim
		_dash_time = dash_duration
		_dash_cooldown = dash_cooldown
		_afterimage_timer = 0.0
		# Horizontal stretch on dash
		_play_squash_stretch(Vector2(1.38, 0.72), dash_duration)
		ArenaVFX.spawn_dust(get_parent(), global_position + Vector2(0, 14), _dash_direction)
		GameConfig.play_sfx(&"dash")


func _handle_parry(delta: float, parry_just: bool) -> void:
	if _parry_time > 0.0:
		_parry_time = maxf(_parry_time - delta, 0.0)
		if _parry_time <= 0.0:
			parrying = false

	if parry_just and _parry_cooldown <= 0.0 and not parrying:
		_parry_time = parry_duration
		_parry_cooldown = parry_cooldown
		parrying = true
		_play_flash(Color(10, 10, 10, 1), parry_duration)
		GameConfig.play_sfx(&"parry", 0.9, -3.0)


func _handle_movement(delta: float, move_dir: Vector2) -> void:
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_friction * delta)

	if _dash_time > 0.0:
		velocity = _dash_direction * dash_speed + _knockback_velocity * 0.25
		return

	var speed_mult := charge_move_multiplier if _is_charging else 1.0
	var target_vel := move_dir * max_speed * speed_mult
	var base_vel := velocity - _knockback_velocity
	if move_dir != Vector2.ZERO:
		base_vel = base_vel.move_toward(target_vel, accel * delta)
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.24
			ArenaVFX.spawn_dust(get_parent(), global_position + Vector2(0, 14), move_dir)
	else:
		base_vel = base_vel.move_toward(Vector2.ZERO, friction * delta)

	velocity = base_vel + _knockback_velocity


func receive_arrow(arrow: Node2D, hit_dir: Vector2, damage: int, knockback: float) -> bool:
	if not is_alive:
		return true

	if parrying:
		if arrow.has_method("reflect"):
			arrow.call("reflect", self)
		_play_flash(Color(10, 10, 10, 1), 0.18)
		_play_squash_stretch(Vector2(1.25, 0.78), 0.12)
		ArenaVFX.spawn_floating_text(get_parent(), global_position, "PARRY!", Color(1.0, 0.95, 0.45, 1.0), 1.05)
		GameConfig.play_sfx(&"parry", 1.2)
		_notify_camera_shake(3.0, 0.10)
		return false

	_apply_hit(hit_dir, damage, knockback)
	return true


func receive_bash(hit_dir: Vector2, damage: int, knockback: float) -> void:
	if not is_alive:
		return
	if parrying:
		_knockback_velocity += -hit_dir.normalized() * knockback * 0.4
		ArenaVFX.spawn_floating_text(get_parent(), global_position, "PARRIED!", Color(1.0, 0.95, 0.45, 1.0), 1.0)
		GameConfig.play_sfx(&"parry", 1.15)
		return
	_apply_hit(hit_dir, damage, knockback)


func _apply_hit(hit_dir: Vector2, damage: int, knockback: float) -> void:
	if _invuln_time > 0.0:
		return

	var dir := hit_dir.normalized() if not hit_dir.is_zero_approx() else Vector2.RIGHT
	if has_shield:
		has_shield = false
		shield_changed.emit(self, false)
		queue_redraw()
		_invuln_time = invuln_duration
		_knockback_velocity += dir * (knockback * 0.6)
		_play_flash(Color(0.6, 2.8, 3.2, 1.0), 0.22)
		_play_squash_stretch(Vector2(1.25, 0.78), 0.14)
		ArenaVFX.spawn_floating_text(get_parent(), global_position, "BLOCKED", Color(0.45, 0.95, 1.0, 1.0), 0.95)
		ArenaVFX.spawn_burst(get_parent(), global_position, Color(0.45, 0.95, 1.0, 1.0), 14, 180.0, 0.28, 3.2)
		GameConfig.play_sfx(&"parry", 0.75)
		_notify_camera_shake(3.5, 0.12)
		return

	var applied_dmg := maxi(1, damage)
	health = maxi(0, health - applied_dmg)
	_invuln_time = invuln_duration
	_knockback_velocity += dir * knockback
	_update_health_bar(false)
	health_changed.emit(self, health, max_health)

	_play_flash(Color(10, 10, 10, 1), 0.18)
	_play_squash_stretch(Vector2(1.28, 0.75), 0.16)
	ArenaVFX.spawn_floating_text(get_parent(), global_position, "-%d" % applied_dmg, Color(1.0, 0.35, 0.35, 1.0), 1.15)
	GameConfig.play_sfx(&"hit", randf_range(0.92, 1.08))
	GameConfig.trigger_hitstop(0.045, 0.05)
	_notify_camera_shake(5.5 if applied_dmg >= 2 else 3.8, 0.14)

	if health <= 0:
		_eliminate()


func _eliminate() -> void:
	is_alive = false
	_is_charging = false
	parrying = false
	visible = false
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	set_physics_process(false)
	ArenaVFX.spawn_burst(get_parent(), global_position, player_color, 24, 240.0, 0.42, 4.0)
	ArenaVFX.spawn_floating_text(get_parent(), global_position, "KO!", player_color, 1.35)
	_notify_camera_shake(7.5, 0.22)
	eliminated.emit(self)


func grant_shield() -> void:
	has_shield = true
	shield_changed.emit(self, true)
	queue_redraw()
	_play_squash_stretch(Vector2(1.22, 0.82), 0.14)
	_play_flash(Color(0.7, 2.5, 3.0, 1.0), 0.2)


func _update_health_bar(instant: bool) -> void:
	var ratio := clampf(float(health) / float(maxi(max_health, 1)), 0.0, 1.0)
	var target_w := _full_bar_width * ratio
	if fill_bar:
		fill_bar.size.x = target_w
	if trail_bar:
		if _health_trail_tween and _health_trail_tween.is_valid():
			_health_trail_tween.kill()
		if instant:
			trail_bar.size.x = target_w
		else:
			_health_trail_tween = create_tween()
			_health_trail_tween.tween_interval(0.12)
			_health_trail_tween.tween_property(trail_bar, "size:x", target_w, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_squash_stretch(target_scale: Vector2, duration: float) -> void:
	if animated_sprite == null:
		return
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	animated_sprite.scale = target_scale
	_squash_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(animated_sprite, "scale", Vector2.ONE, duration)


func _play_flash(flash_color: Color, duration: float) -> void:
	if animated_sprite == null:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	animated_sprite.modulate = flash_color
	_flash_tween = create_tween()
	_flash_tween.tween_property(animated_sprite, "modulate", player_color, duration)


func _notify_camera_shake(intensity: float, duration: float) -> void:
	var game := get_node_or_null("/root/Main")
	if game and game.has_method("shake_camera"):
		game.call("shake_camera", intensity, duration)
