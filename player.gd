extends CharacterBody2D

signal health_changed(player: Node2D, current_hp: int, max_hp: int)
signal ammo_changed(player: Node2D, current_ammo: int, max_ammo: int)
signal shield_changed(player: Node2D, active: bool)
signal powerup_changed(player: Node2D, ptype: int)
signal eliminated(player: Node2D)

@export_group("Movement")
@export var max_speed := 285.0
@export var accel := 1450.0
@export var friction := 1650.0
@export var charge_move_multiplier := 0.55
@export var boost_move_multiplier := 1.45

@export_group("Dash")
@export var dash_speed := 620.0
@export var dash_duration := 0.14
@export var dash_cooldown := 1.05
@export var dash_ammo_cost := 0
@export var round_start_dash_lock := 0.30

@export_group("Bow & Tank Ammo")
@export var charge_time := 1.0
@export var aim_smooth_speed := 28.0
@export var shoot_cooldown := 0.14
@export var bow_offset := 26.0
@export var max_ammo := GameConfig.PLAYER_MAX_AMMO
@export var ammo_regen_time := GameConfig.AMMO_REGEN_TIME

@export_group("Parry & Bash")
@export var parry_duration := 0.26
@export var parry_cooldown := 0.55
@export var bash_cooldown := 0.85
@export var bash_range := 54.0
@export var bash_damage := 1
@export var bash_knockback := 400.0
@export var bash_lunge_speed := 340.0

@export_group("Powerups")
@export var speed_boost_duration := 4.0
@export var bounce_boost_duration := 6.0
@export var bounce_boost_extra := 3
@export var bounce_boost_speed_mult := 1.30
@export var pulse_radius := 145.0
@export var pulse_knockback := 560.0
@export var triple_spread_deg := 13.0

@export_group("Bot AI")
@export var bot_fire_cooldown := 0.55
@export var bot_wall_clearance := 44.0
@export var bot_stuck_check_interval := 0.35

@export_group("Health & Hit Impact")
@export var max_health := GameConfig.PLAYER_MAX_HEALTH
@export var knockback_friction := 1750.0
@export var hit_grace_time := 0.18
@export var hitstop_duration := 0.048
@export var hitstop_scale := 0.05

@onready var animated_sprite: AnimatedSprite2D = GameConfig.get_node_safe(self, "AnimatedSprite2D", "Player")
@onready var collision_shape: CollisionShape2D = GameConfig.get_node_safe(self, "CollisionShape2D", "Player")
@onready var bow_pivot: Node2D = GameConfig.get_node_safe(self, "BowPivot", "Player")
@onready var bow_sprite: Sprite2D = GameConfig.get_node_safe(self, "BowPivot/BowSprite", "Player")
@onready var muzzle: Marker2D = GameConfig.get_node_safe(self, "BowPivot/Muzzle", "Player")
@onready var health_bar_root: Control = GameConfig.get_node_safe(self, "HealthBar", "Player")
@onready var fill_bar: ColorRect = GameConfig.get_node_safe(self, "HealthBar/FillBar", "Player")
@onready var trail_bar: ColorRect = GameConfig.get_node_safe(self, "HealthBar/TrailBar", "Player")
@onready var name_tag: Label = GameConfig.get_node_safe(self, "NameTag", "Player")
@onready var powerup_icon: Sprite2D = GameConfig.get_node_safe(self, "PowerupIcon", "Player")

var player_slot := 0
var device_id := GameConfig.DEVICE_KEYBOARD
var owner_peer_id := 1
var player_color: Color = Color("#e05a50")
var player_label := "Alex"
var health := GameConfig.PLAYER_MAX_HEALTH
var ammo := GameConfig.PLAYER_MAX_AMMO
var is_alive := true
var is_dead := false
var parrying := false
var has_shield := false
var held_powerup: int = GameConfig.PowerupType.NONE

var _aim := Vector2.RIGHT
var _is_charging := false
var _charge := 0.0
var _was_full_charge := false
var _shoot_cooldown := 0.0
var _shoot_was_down := false
var _ammo_regen_timer := 0.0
var _empty_cue_cooldown := 0.0
var _dash_time := 0.0
var _dash_cooldown := 0.0
var _dash_lock_timer := 0.0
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
var _powerup_was_down := false
var _boost_time := 0.0
var _bounce_boost_time := 0.0
var _pulse_ring_time := 0.0
var _death_ring_time := 0.0
var _death_pop_pos := Vector2.ZERO
var _hit_grace_timer := 0.0
var _knockback_velocity := Vector2.ZERO
var _full_bar_width := 38.0
var _net_sync_timer := 0.0

var _run_bob_time := 0.0
var _idle_breath_time := 0.0
var _squash_tween: Tween
var _flash_tween: Tween
var _health_trail_tween: Tween

# Bot AI state
var _bot_strafe_sign := 1.0
var _bot_strafe_timer := 0.0
var _bot_charge_target := 0.55
var _bot_fire_delay := 0.35
var _bot_stuck_timer := 0.0
var _bot_last_pos := Vector2.ZERO
var _bot_escape_timer := 0.0
var _bot_escape_dir := Vector2.ZERO


func setup(slot: int, assigned_device: int, color: Color, label: String, spawn_pos: Vector2, peer_id: int = 1) -> void:
	player_slot = slot
	device_id = assigned_device
	owner_peer_id = peer_id
	player_color = color
	player_label = label
	global_position = spawn_pos
	_bot_last_pos = spawn_pos
	set_multiplayer_authority(peer_id)
	reset_combat_state()
	health = max_health
	ammo = max_ammo
	is_alive = true
	is_dead = false
	has_shield = false
	held_powerup = GameConfig.PowerupType.NONE
	if is_inside_tree():
		visible = true
		if animated_sprite:
			animated_sprite.visible = true
			animated_sprite.scale = Vector2.ONE
		if bow_pivot:
			bow_pivot.visible = true
		if health_bar_root:
			health_bar_root.visible = true
		if collision_shape:
			collision_shape.set_deferred("disabled", false)
		set_physics_process(true)
		_apply_visual_identity()
		_update_health_bar(true)
		_update_powerup_icon()


func reset_combat_state() -> void:
	_is_charging = false
	_charge = 0.0
	_was_full_charge = false
	_shoot_cooldown = 0.0
	_shoot_was_down = false
	_ammo_regen_timer = 0.0
	_dash_time = 0.0
	_dash_lock_timer = round_start_dash_lock
	_dash_was_down = _is_dash_input_held()
	_parry_time = 0.0
	_parry_was_down = false
	_bash_was_down = false
	_powerup_was_down = false
	parrying = false
	_boost_time = 0.0
	_bounce_boost_time = 0.0
	_bash_visual_time = 0.0
	_pulse_ring_time = 0.0
	_death_ring_time = 0.0
	_hit_grace_timer = 0.0
	_knockback_velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	if bow_sprite:
		bow_sprite.position.x = bow_offset
		bow_sprite.modulate = Color.WHITE
	queue_redraw()


func lock_dash(duration: float = 0.25) -> void:
	_dash_lock_timer = maxf(_dash_lock_timer, duration)
	_dash_was_down = _is_dash_input_held()


func _is_dash_input_held() -> bool:
	if device_id == GameConfig.DEVICE_KEYBOARD:
		return Input.is_action_pressed("dash")
	if device_id >= 0:
		return Input.is_joy_button_pressed(device_id, JOY_BUTTON_A)
	return false


func _ready() -> void:
	add_to_group("players")
	collision_layer = GameConfig.LAYER_PLAYERS
	collision_mask = GameConfig.MASK_PLAYER
	health = max_health
	ammo = max_ammo
	_bot_last_pos = global_position
	if fill_bar:
		_full_bar_width = fill_bar.size.x
	_apply_visual_identity()
	_update_health_bar(true)
	_update_powerup_icon()
	if animated_sprite:
		animated_sprite.play("default")


func _apply_visual_identity() -> void:
	if animated_sprite:
		animated_sprite.modulate = player_color
	if fill_bar:
		fill_bar.color = player_color
	if name_tag:
		name_tag.text = player_label
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _death_ring_time > 0.0:
		_death_ring_time = maxf(_death_ring_time - delta, 0.0)
		queue_redraw()

	if is_dead or not is_alive:
		return

	if not GameConfig.gameplay_input_enabled or get_tree().paused:
		velocity = Vector2.ZERO
		_knockback_velocity = Vector2.ZERO
		_is_charging = false
		_charge = 0.0
		_dash_time = 0.0
		return

	_hit_grace_timer = maxf(_hit_grace_timer - delta, 0.0)
	_dash_lock_timer = maxf(_dash_lock_timer - delta, 0.0)
	_boost_time = maxf(_boost_time - delta, 0.0)
	_bounce_boost_time = maxf(_bounce_boost_time - delta, 0.0)
	_bash_visual_time = maxf(_bash_visual_time - delta, 0.0)
	_pulse_ring_time = maxf(_pulse_ring_time - delta, 0.0)

	var is_local_auth := not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()
	if not is_local_auth:
		_update_procedural_animation(delta)
		return

	_shoot_cooldown = maxf(_shoot_cooldown - delta, 0.0)
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	_parry_cooldown = maxf(_parry_cooldown - delta, 0.0)
	_bash_cooldown = maxf(_bash_cooldown - delta, 0.0)
	_empty_cue_cooldown = maxf(_empty_cue_cooldown - delta, 0.0)

	_regen_ammo(delta)

	var inputs := _gather_inputs(delta)
	var move_dir: Vector2 = inputs.move
	var aim_dir: Vector2 = inputs.aim
	var shoot_down: bool = inputs.shoot
	var bash_just: bool = inputs.bash_just
	var dash_just: bool = inputs.dash_just
	var parry_just: bool = inputs.parry_just
	var powerup_just: bool = inputs.powerup_just

	_update_aim(delta, aim_dir, move_dir)
	_handle_powerup_use(powerup_just)
	_handle_charge_and_shoot(delta, shoot_down)
	_handle_bash(bash_just)
	_handle_dash(delta, dash_just, move_dir)
	_handle_parry(delta, parry_just)
	_handle_movement(delta, move_dir)
	move_and_slide()
	_update_procedural_animation(delta)

	if multiplayer.has_multiplayer_peer():
		_net_sync_timer -= delta
		if _net_sync_timer <= 0.0:
			_net_sync_timer = 0.033
			_rpc_sync_motion.rpc(global_position, velocity, _aim.angle(), _is_charging, _charge, parrying)

	if _is_charging or _bash_visual_time > 0.0 or _parry_time > 0.0 or _pulse_ring_time > 0.0 or _bounce_boost_time > 0.0 or ammo < max_ammo:
		queue_redraw()


@rpc("any_peer", "unreliable_ordered")
func _rpc_sync_motion(pos: Vector2, vel: Vector2, aim_angle: float, charging: bool, charge_val: float, parry_on: bool) -> void:
	if multiplayer.get_remote_sender_id() != owner_peer_id:
		return
	global_position = global_position.lerp(pos, 0.7)
	velocity = vel
	_aim = Vector2.RIGHT.rotated(aim_angle)
	_is_charging = charging
	_charge = charge_val
	parrying = parry_on
	if bow_pivot:
		bow_pivot.rotation = aim_angle
	if bow_sprite:
		bow_sprite.flip_v = cos(aim_angle) < 0.0
	if animated_sprite and absf(_aim.x) > 0.05:
		animated_sprite.flip_h = _aim.x < 0.0
	queue_redraw()


@rpc("authority", "reliable")
func _rpc_sync_vitals(hp: int, cur_ammo: int, shield_on: bool, held: int, dead: bool, bounce_t: float, boost_t: float) -> void:
	if multiplayer.is_server():
		return
	var prev_hp := health
	health = hp
	ammo = cur_ammo
	has_shield = shield_on
	held_powerup = held
	_bounce_boost_time = bounce_t
	_boost_time = boost_t
	_update_health_bar(false if hp < prev_hp else true)
	_update_powerup_icon()
	health_changed.emit(self, health, max_health)
	ammo_changed.emit(self, ammo, max_ammo)
	shield_changed.emit(self, has_shield)
	powerup_changed.emit(self, held_powerup)
	if dead and not is_dead:
		_pop_and_eliminate_visuals()
	queue_redraw()


func _broadcast_vitals() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_sync_vitals.rpc(health, ammo, has_shield, held_powerup, is_dead, _bounce_boost_time, _boost_time)


func _regen_ammo(delta: float) -> void:
	if ammo >= max_ammo:
		_ammo_regen_timer = 0.0
		return
	_ammo_regen_timer += delta
	if _ammo_regen_timer >= ammo_regen_time:
		_ammo_regen_timer -= ammo_regen_time
		ammo = mini(max_ammo, ammo + 1)
		ammo_changed.emit(self, ammo, max_ammo)
		queue_redraw()


func _draw() -> void:
	if _death_ring_time > 0.0:
		var dt := 1.0 - (_death_ring_time / 0.25)
		var dr := lerpf(14.0, 56.0, dt)
		draw_arc(to_local(_death_pop_pos), dr, 0.0, TAU, 32, Color(player_color.r, player_color.g, player_color.b, 1.0 - dt), 5.0 * (1.0 - dt))

	if is_dead or not is_alive:
		return

	# Subtle tank-style ammo pips under overhead HP bar
	var pip_w := 8.0
	var pip_gap := 2.0
	var total_w := float(max_ammo) * pip_w + float(max_ammo - 1) * pip_gap
	var start_x := -total_w * 0.5
	var pip_y := -27.0
	for i in range(max_ammo):
		var px := start_x + float(i) * (pip_w + pip_gap)
		var filled := i < ammo
		draw_rect(Rect2(Vector2(px - 1, pip_y - 1), Vector2(pip_w + 2, 4.0)), Color(0.12, 0.10, 0.09, 0.85))
		if filled:
			draw_rect(Rect2(Vector2(px, pip_y), Vector2(pip_w, 2.5)), Color(0.92, 0.78, 0.42, 0.92))
		elif i == ammo and _ammo_regen_timer > 0.0:
			var regen_ratio := clampf(_ammo_regen_timer / maxf(ammo_regen_time, 0.01), 0.0, 1.0)
			draw_rect(Rect2(Vector2(px, pip_y), Vector2(pip_w * regen_ratio, 2.5)), Color(0.65, 0.60, 0.52, 0.6))

	if _bounce_boost_time > 0.0:
		draw_arc(Vector2.ZERO, 21.5, 0.0, TAU, 24, Color("#b07ce8", 0.65), 1.8)

	if has_shield:
		draw_circle(Vector2.ZERO, 24.0, Color(0.37, 0.77, 0.83, 0.14))
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(0.37, 0.77, 0.83, 0.88), 2.4)

	if _parry_time > 0.0:
		var t := 1.0 - (_parry_time / maxf(parry_duration, 0.01))
		var r := lerpf(20.0, 34.0, t)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(0.98, 0.94, 0.78, 1.0 - t * 0.5), 3.0)

	if _pulse_ring_time > 0.0:
		var pt := 1.0 - (_pulse_ring_time / 0.28)
		var pr := lerpf(16.0, pulse_radius, pt)
		draw_arc(Vector2.ZERO, pr, 0.0, TAU, 36, Color("#5cd69a", 1.0 - pt), 5.0 * (1.0 - pt * 0.6))

	if _is_charging:
		var ratio := clampf(_charge / maxf(charge_time, 0.01), 0.0, 1.0)
		var bar_w := 34.0
		var bar_h := 4.5
		var origin := Vector2(-bar_w * 0.5, 24.0)
		draw_rect(Rect2(origin - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color(0.12, 0.10, 0.09, 0.9))
		var fill_color := Color(0.92, 0.68, 0.32, 1.0).lerp(Color(0.55, 0.92, 0.82, 1.0), ratio)
		if ratio >= 0.99:
			var pulse := 0.82 + 0.18 * sin(Time.get_ticks_msec() * 0.025)
			fill_color = Color(0.65 * pulse + 0.35, 0.96, 0.88, 1.0)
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
			Color(0.98, 0.92, 0.74, alpha * 0.88),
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
			"powerup_just": Input.is_action_just_pressed("use_powerup"),
		}

	# Controller strictly isolated by device_id
	# RT = Shoot/Charge, LT = Bash, RB/LB = Parry (no B/Y), X = Use Powerup, A = Dash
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

	var shoot_now := Input.get_joy_axis(device_id, JOY_AXIS_TRIGGER_RIGHT) > 0.35
	var bash_now := Input.get_joy_axis(device_id, JOY_AXIS_TRIGGER_LEFT) > 0.35
	var dash_now := Input.is_joy_button_pressed(device_id, JOY_BUTTON_A)
	var parry_now := (
		Input.is_joy_button_pressed(device_id, JOY_BUTTON_RIGHT_SHOULDER)
		or Input.is_joy_button_pressed(device_id, JOY_BUTTON_LEFT_SHOULDER)
	)
	var powerup_now := Input.is_joy_button_pressed(device_id, JOY_BUTTON_X)

	var bash_just := bash_now and not _bash_was_down
	var dash_just := dash_now and not _dash_was_down
	var parry_just := parry_now and not _parry_was_down
	var powerup_just := powerup_now and not _powerup_was_down

	_bash_was_down = bash_now
	_dash_was_down = dash_now
	_parry_was_down = parry_now
	_powerup_was_down = powerup_now

	return {
		"move": move,
		"aim": aim,
		"shoot": shoot_now,
		"bash_just": bash_just,
		"dash_just": dash_just,
		"parry_just": parry_just,
		"powerup_just": powerup_just,
	}


func _compute_bot_inputs(delta: float) -> Dictionary:
	_bot_strafe_timer -= delta
	if _bot_strafe_timer <= 0.0:
		_bot_strafe_timer = randf_range(0.75, 1.5)
		_bot_strafe_sign = -1.0 if randf() < 0.5 else 1.0

	var target: Node2D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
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
			"powerup_just": false,
		}

	var to_target := target.global_position - global_position
	var dist := to_target.length()
	var dir_to := to_target.normalized() if dist > 1.0 else Vector2.RIGHT
	var strafe := Vector2(-dir_to.y, dir_to.x) * _bot_strafe_sign

	var desired_move := strafe
	if dist > 260.0:
		desired_move = (dir_to + strafe * 0.6).normalized()
	elif dist < 130.0:
		desired_move = (-dir_to + strafe * 0.7).normalized()

	_bot_stuck_timer += delta
	var dash_just := false
	if _bot_escape_timer > 0.0:
		_bot_escape_timer = maxf(_bot_escape_timer - delta, 0.0)
		desired_move = _bot_escape_dir
	elif _bot_stuck_timer >= bot_stuck_check_interval:
		_bot_stuck_timer = 0.0
		if global_position.distance_to(_bot_last_pos) < 14.0:
			var perp_a := Vector2(-desired_move.y, desired_move.x).normalized()
			var perp_b := -perp_a
			if not test_move(global_transform, perp_a * 34.0):
				_bot_escape_dir = perp_a
			elif not test_move(global_transform, perp_b * 34.0):
				_bot_escape_dir = perp_b
			else:
				_bot_escape_dir = -desired_move
			_bot_escape_timer = 0.55
			desired_move = _bot_escape_dir
			if _dash_cooldown <= 0.0:
				dash_just = true
		_bot_last_pos = global_position

	var bash_just := dist < 48.0 and _bash_cooldown <= 0.0
	if not dash_just and dist < 95.0 and _dash_cooldown <= 0.0 and randf() < 0.025:
		dash_just = true
	var powerup_just := held_powerup != GameConfig.PowerupType.NONE and randf() < 0.04

	var wall_in_front := _has_wall_ahead(dir_to, bot_wall_clearance)
	var aligned := _aim.dot(dir_to) >= 0.70
	var shoot_down := false
	if ammo > 0 and not wall_in_front:
		if _is_charging:
			if _charge >= _bot_charge_target and aligned:
				shoot_down = false
				_bot_fire_delay = bot_fire_cooldown
				_bot_charge_target = randf_range(0.25, 0.85)
			else:
				shoot_down = true
		else:
			_bot_fire_delay -= delta
			if _bot_fire_delay <= 0.0 and _shoot_cooldown <= 0.0 and dist < 680.0:
				shoot_down = true
	else:
		shoot_down = false
		if _is_charging and wall_in_front:
			_is_charging = false
			_charge = 0.0
			_was_full_charge = false

	return {
		"move": desired_move,
		"aim": dir_to,
		"shoot": shoot_down,
		"bash_just": bash_just,
		"dash_just": dash_just,
		"parry_just": false,
		"powerup_just": powerup_just,
	}


func _has_wall_ahead(dir: Vector2, distance: float) -> bool:
	var space := get_world_2d().direct_space_state
	if space == null:
		return false
	var query := PhysicsRayQueryParameters2D.create(
		global_position,
		global_position + dir.normalized() * distance,
		GameConfig.LAYER_WALLS
	)
	var hit := space.intersect_ray(query)
	return not hit.is_empty()


func collect_powerup(ptype: int) -> void:
	if is_dead or not is_alive:
		return
	held_powerup = ptype
	_update_powerup_icon()
	powerup_changed.emit(self, held_powerup)
	_play_squash_stretch(Vector2(1.20, 0.84), 0.14)
	_broadcast_vitals()


func _handle_powerup_use(powerup_just: bool) -> void:
	if not powerup_just or held_powerup == GameConfig.PowerupType.NONE:
		return
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_rpc_request_use_powerup.rpc_id(1)
		return
	_activate_held_powerup()


@rpc("any_peer", "reliable")
func _rpc_request_use_powerup() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != owner_peer_id:
		return
	_activate_held_powerup()


func _activate_held_powerup() -> void:
	if is_dead or not is_alive or held_powerup == GameConfig.PowerupType.NONE:
		return
	var used := held_powerup
	held_powerup = GameConfig.PowerupType.NONE
	_update_powerup_icon()
	powerup_changed.emit(self, held_powerup)

	match used:
		GameConfig.PowerupType.SPEED_BOOST:
			_boost_time = speed_boost_duration
			_play_flash(Color(2.2, 1.9, 0.7, 1.0), 0.2)
			ArenaVFX.spawn_floating_text(get_parent(), global_position, "SPEED!", Color("#f2b84b"), 0.95)
			GameConfig.play_sfx(&"dash", 1.35)
		GameConfig.PowerupType.SHIELD:
			has_shield = true
			shield_changed.emit(self, true)
			_play_flash(Color(0.6, 2.2, 2.6, 1.0), 0.22)
			ArenaVFX.spawn_burst(get_parent(), global_position, Color("#5ec4d4"), 12, 140.0, 0.26, 3.0)
			GameConfig.play_sfx(&"shield")
			queue_redraw()
		GameConfig.PowerupType.TRIPLE_SHOT:
			_fire_triple_volley()
		GameConfig.PowerupType.BOUNCE_BOOST:
			_bounce_boost_time = bounce_boost_duration
			_play_flash(Color(1.8, 1.0, 2.4, 1.0), 0.22)
			ArenaVFX.spawn_floating_text(get_parent(), global_position, "RICOCHET!", Color("#b07ce8"), 0.95)
			GameConfig.play_sfx(&"parry", 1.1)
			queue_redraw()
		GameConfig.PowerupType.SHOCKWAVE:
			_trigger_shockwave()

	_broadcast_vitals()


func _fire_triple_volley() -> void:
	var spawn_pos := muzzle.global_position if muzzle else global_position + _aim * (bow_offset + 4.0)
	var base_dir := Vector2.RIGHT.rotated(bow_pivot.rotation) if bow_pivot else _aim
	var spread := deg_to_rad(triple_spread_deg)
	var extra_b := bounce_boost_extra if _bounce_boost_time > 0.0 else 0
	var spd_m := bounce_boost_speed_mult if _bounce_boost_time > 0.0 else 1.0
	var game := get_node_or_null("/root/Main")
	if game and game.has_method("request_shot"):
		for angle_offset in [-spread, 0.0, spread]:
			game.call("request_shot", self, spawn_pos, base_dir.rotated(angle_offset), Color("#e8645a"), 0.75, extra_b, spd_m)
	_play_squash_stretch(Vector2(0.84, 1.18), 0.14)
	ArenaVFX.spawn_floating_text(get_parent(), global_position, "TRIPLE!", Color("#e8645a"), 0.95)
	GameConfig.play_sfx(&"power_shoot", 1.15)
	_notify_camera_shake(3.2, 0.1)


func _trigger_shockwave() -> void:
	_pulse_ring_time = 0.28
	_play_squash_stretch(Vector2(1.3, 0.75), 0.16)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#5cd69a"), 18, 220.0, 0.3, 3.2)
	ArenaVFX.spawn_floating_text(get_parent(), global_position, "SHOCKWAVE!", Color("#5cd69a"), 0.95)
	GameConfig.play_sfx(&"pulse")
	_notify_camera_shake(5.0, 0.16)
	queue_redraw()

	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
			continue
		var offset: Vector2 = node.global_position - global_position
		if offset.length() <= pulse_radius:
			var dir := offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
			if node.has_method("receive_bash"):
				node.call("receive_bash", dir, 1, pulse_knockback)

	for arrow_node in get_tree().get_nodes_in_group("arrows"):
		if not (arrow_node is Node2D):
			continue
		if arrow_node.global_position.distance_to(global_position) <= pulse_radius:
			if arrow_node.has_method("reflect"):
				arrow_node.call("reflect", self)


func _update_powerup_icon() -> void:
	if powerup_icon == null:
		return
	if held_powerup == GameConfig.PowerupType.NONE:
		powerup_icon.visible = false
		return
	var info := GameConfig.get_powerup_info(held_powerup)
	powerup_icon.visible = true
	powerup_icon.region_enabled = true
	powerup_icon.region_rect = info.region
	powerup_icon.modulate = Color.WHITE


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
			bow_sprite.modulate = Color(1.5, 1.45, 0.9, 1.0) if (_is_charging and ratio >= 0.99) else Color.WHITE

	if animated_sprite and absf(_aim.x) > 0.05:
		animated_sprite.flip_h = _aim.x < 0.0


func _handle_charge_and_shoot(delta: float, shoot_down: bool) -> void:
	if shoot_down and not _shoot_was_down and ammo <= 0:
		if _empty_cue_cooldown <= 0.0:
			_empty_cue_cooldown = 0.35
			GameConfig.play_sfx(&"empty")
			ArenaVFX.spawn_floating_text(get_parent(), global_position, "EMPTY!", Color(0.88, 0.84, 0.76, 0.9), 0.85)
		_shoot_was_down = shoot_down
		return

	if shoot_down and _shoot_cooldown <= 0.0 and ammo > 0:
		if not _is_charging:
			_is_charging = true
			_charge = 0.0
			_was_full_charge = false
		_charge = minf(_charge + delta, charge_time)
		var ratio := clampf(_charge / maxf(charge_time, 0.01), 0.0, 1.0)
		if ratio >= 0.99 and not _was_full_charge:
			_was_full_charge = true
			_play_squash_stretch(Vector2(1.16, 0.86), 0.1)
			ArenaVFX.spawn_burst(get_parent(), muzzle.global_position if muzzle else global_position, Color(0.9, 0.95, 0.82, 1.0), 6, 80.0, 0.18, 2.2)
	else:
		if _is_charging:
			if ammo > 0:
				var ratio := clampf(_charge / maxf(charge_time, 0.01), 0.0, 1.0)
				_fire_arrow(ratio)
			_is_charging = false
			_charge = 0.0
			_was_full_charge = false
			queue_redraw()
	_shoot_was_down = shoot_down


func _fire_arrow(charge_ratio: float) -> void:
	if ammo <= 0:
		return
	ammo = maxi(0, ammo - 1)
	ammo_changed.emit(self, ammo, max_ammo)
	_shoot_cooldown = shoot_cooldown

	var spawn_pos := muzzle.global_position if muzzle else global_position + _aim * (bow_offset + 4.0)
	var shot_dir := Vector2.RIGHT.rotated(bow_pivot.rotation) if bow_pivot else _aim
	var is_power := charge_ratio >= 0.99
	var extra_b := bounce_boost_extra if _bounce_boost_time > 0.0 else 0
	var spd_m := bounce_boost_speed_mult if _bounce_boost_time > 0.0 else 1.0
	var shot_color := Color("#b07ce8") if _bounce_boost_time > 0.0 else player_color

	_play_squash_stretch(Vector2(0.84, 1.18), 0.12)
	GameConfig.play_sfx(&"power_shoot" if is_power else &"shoot")
	if is_power:
		_notify_camera_shake(3.0, 0.10)

	var game := get_node_or_null("/root/Main")
	if game and game.has_method("request_shot"):
		game.call("request_shot", self, spawn_pos, shot_dir, shot_color, charge_ratio, extra_b, spd_m)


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

	_is_charging = false
	_charge = 0.0
	_was_full_charge = false

	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_rpc_request_bash.rpc_id(1, _aim)
		return
	_resolve_bash_hits(_aim)


@rpc("any_peer", "reliable")
func _rpc_request_bash(aim_dir: Vector2) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != owner_peer_id:
		return
	_resolve_bash_hits(aim_dir)


func _resolve_bash_hits(aim_dir: Vector2) -> void:
	var dir := aim_dir.normalized() if not aim_dir.is_zero_approx() else _aim
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
			continue
		var offset: Vector2 = node.global_position - global_position
		if offset.length() <= bash_range and (offset.is_zero_approx() or offset.normalized().dot(dir) >= 0.1):
			if node.has_method("receive_bash"):
				node.call("receive_bash", dir, bash_damage, bash_knockback)

	for arrow_node in get_tree().get_nodes_in_group("arrows"):
		if not (arrow_node is Node2D):
			continue
		var offset: Vector2 = arrow_node.global_position - global_position
		if offset.length() <= bash_range + 14.0 and (offset.is_zero_approx() or offset.normalized().dot(dir) >= 0.0):
			if arrow_node.has_method("reflect"):
				arrow_node.call("reflect", self)
				GameConfig.play_sfx(&"parry")
				ArenaVFX.spawn_floating_text(get_parent(), global_position, "DEFLECT!", Color(0.98, 0.90, 0.52, 1.0), 0.9)


func _handle_dash(delta: float, dash_just: bool, move_dir: Vector2) -> void:
	var was_dashing := _dash_time > 0.0
	_dash_time = maxf(_dash_time - delta, 0.0)

	if _dash_time > 0.0 or _boost_time > 0.0:
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.032 if _dash_time > 0.0 else 0.065
			var tint := Color("#f2b84b") if _boost_time > 0.0 else player_color
			ArenaVFX.spawn_afterimage(get_parent(), animated_sprite, global_position, tint)

	if was_dashing and _dash_time <= 0.0:
		_play_squash_stretch(Vector2(1.25, 0.78), 0.14)
		ArenaVFX.spawn_dust(get_parent(), global_position + Vector2(0, 14), _dash_direction)

	if dash_just and _dash_lock_timer <= 0.0 and _dash_cooldown <= 0.0 and _dash_time <= 0.0 and ammo >= dash_ammo_cost:
		if dash_ammo_cost > 0:
			ammo = maxi(0, ammo - dash_ammo_cost)
			ammo_changed.emit(self, ammo, max_ammo)
		_dash_direction = move_dir.normalized() if move_dir != Vector2.ZERO else _aim
		_dash_time = dash_duration
		_dash_cooldown = dash_cooldown
		_afterimage_timer = 0.0
		_play_squash_stretch(Vector2(1.38, 0.72), dash_duration)
		ArenaVFX.spawn_dust(get_parent(), global_position + Vector2(0, 14), _dash_direction)
		GameConfig.play_sfx(&"dash")


func _handle_parry(delta: float, parry_just: bool) -> void:
	if _parry_time > 0.0:
		_parry_time = maxf(_parry_time - delta, 0.0)
		if _parry_time <= 0.0:
			_set_parrying_state(false)

	if parry_just and _parry_cooldown <= 0.0 and not parrying:
		_parry_time = parry_duration
		_parry_cooldown = parry_cooldown
		_set_parrying_state(true)
		_play_flash(Color(10, 10, 10, 1), parry_duration)
		_play_squash_stretch(Vector2(1.18, 0.85), 0.14)
		GameConfig.play_sfx(&"parry", 0.9, -3.0)


func _set_parrying_state(active: bool) -> void:
	if parrying == active:
		return
	parrying = active
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server() and is_multiplayer_authority():
		_rpc_set_parrying.rpc_id(1, active)


@rpc("any_peer", "reliable")
func _rpc_set_parrying(active: bool) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != owner_peer_id:
		return
	parrying = active


func _handle_movement(delta: float, move_dir: Vector2) -> void:
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, knockback_friction * delta)

	if _dash_time > 0.0:
		velocity = _dash_direction * dash_speed + _knockback_velocity * 0.25
		return

	var speed_mult := charge_move_multiplier if _is_charging else (boost_move_multiplier if _boost_time > 0.0 else 1.0)
	var target_vel := move_dir * max_speed * speed_mult
	var base_vel := velocity - _knockback_velocity
	if move_dir != Vector2.ZERO:
		base_vel = base_vel.move_toward(target_vel, accel * delta)
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.22
			ArenaVFX.spawn_dust(get_parent(), global_position + Vector2(0, 14), move_dir)
	else:
		base_vel = base_vel.move_toward(Vector2.ZERO, friction * delta)

	velocity = base_vel + _knockback_velocity


func _update_procedural_animation(delta: float) -> void:
	if animated_sprite == null:
		return

	var speed_ratio := clampf(velocity.length() / maxf(max_speed, 1.0), 0.0, 1.4)
	var target_tilt := clampf(velocity.x * 0.00055, -0.18, 0.18)
	animated_sprite.rotation = lerpf(animated_sprite.rotation, target_tilt, minf(1.0, 16.0 * delta))

	if speed_ratio > 0.08 and _dash_time <= 0.0:
		_run_bob_time += delta * (9.0 + speed_ratio * 9.0)
		var hop_y := -absf(sin(_run_bob_time)) * (1.8 + speed_ratio * 2.6)
		animated_sprite.position.y = lerpf(animated_sprite.position.y, hop_y, minf(1.0, 18.0 * delta))
		if _squash_tween == null or not _squash_tween.is_valid():
			var run_squash := Vector2(1.0 + speed_ratio * 0.09, 1.0 - speed_ratio * 0.07)
			animated_sprite.scale = animated_sprite.scale.lerp(run_squash, minf(1.0, 14.0 * delta))
	else:
		_idle_breath_time += delta * 4.2
		var breath := sin(_idle_breath_time)
		animated_sprite.position.y = lerpf(animated_sprite.position.y, breath * 1.2, minf(1.0, 12.0 * delta))
		if _squash_tween == null or not _squash_tween.is_valid():
			var idle_scale := Vector2(1.0 - breath * 0.03, 1.0 + breath * 0.03)
			animated_sprite.scale = animated_sprite.scale.lerp(idle_scale, minf(1.0, 10.0 * delta))


func receive_arrow(arrow: Node2D, hit_dir: Vector2, damage: int, knockback: float) -> bool:
	if is_dead or not is_alive:
		return true

	if parrying:
		if arrow.has_method("reflect"):
			arrow.call("reflect", self)
		_play_flash(Color(10, 10, 10, 1), 0.18)
		_play_squash_stretch(Vector2(1.25, 0.78), 0.12)
		ArenaVFX.spawn_floating_text(get_parent(), global_position, "PARRY!", Color(0.98, 0.92, 0.48, 1.0), 1.05)
		GameConfig.play_sfx(&"parry", 1.2)
		_notify_camera_shake(3.4, 0.11)
		return false

	_apply_hit(hit_dir, damage, knockback)
	return true


func receive_bash(hit_dir: Vector2, damage: int, knockback: float) -> void:
	if is_dead or not is_alive:
		return
	if parrying:
		_knockback_velocity += -hit_dir.normalized() * knockback * 0.4
		ArenaVFX.spawn_floating_text(get_parent(), global_position, "PARRIED!", Color(0.98, 0.92, 0.48, 1.0), 1.0)
		GameConfig.play_sfx(&"parry", 1.15)
		return
	_apply_hit(hit_dir, damage, knockback)


func _apply_hit(hit_dir: Vector2, damage: int, knockback: float) -> void:
	if is_dead or not is_alive or _hit_grace_timer > 0.0:
		return

	_hit_grace_timer = hit_grace_time
	var dir := hit_dir.normalized() if not hit_dir.is_zero_approx() else Vector2.RIGHT

	if has_shield:
		has_shield = false
		shield_changed.emit(self, false)
		queue_redraw()
		_knockback_velocity += dir * (knockback * 0.65)
		_play_flash(Color(0.6, 2.4, 2.8, 1.0), 0.22)
		_play_squash_stretch(Vector2(1.25, 0.78), 0.14)
		ArenaVFX.spawn_floating_text(get_parent(), global_position, "BLOCKED", Color("#5ec4d4"), 0.9)
		ArenaVFX.spawn_burst(get_parent(), global_position, Color("#5ec4d4"), 14, 180.0, 0.28, 3.0)
		GameConfig.play_sfx(&"parry", 0.75)
		_notify_camera_shake(3.5, 0.12)
		_broadcast_vitals()
		return

	var applied_dmg := maxi(1, damage)
	health = maxi(0, health - applied_dmg)
	_knockback_velocity += dir * knockback
	_update_health_bar(false)
	health_changed.emit(self, health, max_health)

	_play_flash(Color(10, 10, 10, 1), 0.18)
	_play_squash_stretch(Vector2(1.32, 0.72), 0.16)
	ArenaVFX.spawn_floating_text(get_parent(), global_position, "-%d" % applied_dmg, Color("#e8645a"), 1.15)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#e8645a"), 12, 180.0, 0.26, 3.2)
	GameConfig.play_sfx(&"hit", randf_range(0.92, 1.08))
	GameConfig.trigger_hitstop(hitstop_duration, hitstop_scale)
	_notify_camera_shake(6.0 if applied_dmg >= 2 else 4.2, 0.15)
	_broadcast_vitals()

	if health <= 0:
		_pop_and_eliminate()


func _pop_and_eliminate() -> void:
	if is_dead:
		return
	is_dead = true
	is_alive = false
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_eliminate_pop.rpc()
	await _pop_and_eliminate_visuals()
	eliminated.emit(self)


@rpc("authority", "reliable")
func _rpc_eliminate_pop() -> void:
	if multiplayer.is_server() or is_dead:
		return
	is_dead = true
	is_alive = false
	_pop_and_eliminate_visuals()


func _pop_and_eliminate_visuals() -> void:
	is_dead = true
	is_alive = false
	_is_charging = false
	parrying = false
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if bow_pivot:
		bow_pivot.visible = false
	if health_bar_root:
		health_bar_root.visible = false
	if name_tag:
		name_tag.visible = false
	if powerup_icon:
		powerup_icon.visible = false
	set_physics_process(false)

	if animated_sprite:
		if _squash_tween and _squash_tween.is_valid():
			_squash_tween.kill()
		animated_sprite.modulate = Color(4.0, 4.0, 4.0, 1.0)
		var pop_tw := create_tween()
		pop_tw.tween_property(animated_sprite, "scale", Vector2(1.58, 1.48), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await pop_tw.finished

	visible = false
	_death_pop_pos = global_position
	_death_ring_time = 0.25
	ArenaVFX.spawn_burst(get_parent(), global_position, player_color, 28, 260.0, 0.45, 4.5)
	ArenaVFX.spawn_floating_text(get_parent(), global_position, "POP!", player_color, 1.3)
	GameConfig.play_sfx(&"pop", randf_range(0.95, 1.1))
	_notify_camera_shake(7.8, 0.24)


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
