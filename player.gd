extends CharacterBody2D

const DecoyScript := preload("res://decoy.gd")
const MineTrapScript := preload("res://mine_trap.gd")

signal health_changed(player: Node2D, current_hp: float, max_hp: float)
signal ammo_changed(player: Node2D, current_ammo: int, max_ammo: int)
signal shield_changed(player: Node2D, active: bool)
signal powerup_changed(player: Node2D, ptype: int)
signal eliminated(player: Node2D)
signal parry_state_changed(player: Node2D, state: String, cooldown: float)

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
@export var dash_charges := 2
@export var dash_recharge_time := 1.35
@export var dash_recovery := 0.14
@export var dash_buffer_time := 0.18
@export var round_start_dash_lock := 0.30

@export_group("Bow & Tank Ammo")
@export var charge_time := 1.0
@export var aim_smooth_speed := 28.0
@export var shoot_cooldown := 0.14
@export var bow_offset := 26.0
@export var max_ammo := GameConfig.PLAYER_MAX_AMMO
@export var ammo_regen_time := GameConfig.AMMO_REGEN_TIME

@export_group("Parry")
@export var parry_duration := 0.26
@export var parry_cooldown := 2.0

@export_group("Powerups")
@export var speed_boost_duration := 4.0
@export var bounce_boost_duration := 6.0
@export var bounce_boost_extra := 3
@export var bounce_boost_speed_mult := 1.30
@export var pulse_radius := 145.0
@export var pulse_knockback := 560.0
@export var triple_spread_deg := 13.0
@export var blink_distance := 170.0
@export var gravity_radius := 170.0
@export var chain_radius := 165.0
@export var phase_duration := 0.55
@export var aegis_duration := 4.0
@export var haste_duration := 5.0
@export var smoke_radius := 150.0

@export_group("Bot AI")
@export var bot_fire_cooldown := 0.55
@export var bot_wall_clearance := 44.0
@export var bot_stuck_check_interval := 0.35

@export_group("Health & Hit Impact")
@export var max_health: float = GameConfig.PLAYER_MAX_HEALTH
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
@onready var parry_tag: Label = GameConfig.get_node_safe(self, "ParryTag", "Player")
@onready var powerup_icon: Sprite2D = GameConfig.get_node_safe(self, "PowerupIcon", "Player")

var player_slot := 0
var device_id := GameConfig.DEVICE_KEYBOARD
var owner_peer_id := 1
var player_color: Color = Color("#e05a50")
var player_label := "Alex"
var health: float = GameConfig.PLAYER_MAX_HEALTH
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
var _dash_charges_left := 2
var _dash_recharge_timer := 0.0
var _dash_recovery_timer := 0.0
var _dash_buffer_timer := 0.0
var _afterimage_timer := 0.0
var _dust_timer := 0.0
var _parry_time := 0.0
var _parry_cooldown := 0.0
var _parry_was_down := false
var _parry_cue := 0.0
var _parry_succeeded := false
var _parry_ready_spark_time := 0.0
var _stun_time := 0.0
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

# Extended ability state
var _aegis_time := 0.0
var _aegis_shield := false
var _plain_shield := false
var _phase_time := 0.0
var _haste_time := 0.0
var _pierce_shots := 0
var _slow_time := 0.0
var _slow_mult := 1.0
var _chain_time := 0.0
var _chain_targets: Array[Vector2] = []
var _name_tag_visible := true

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
		_update_parry_tag()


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
	_dash_charges_left = maxi(1, dash_charges)
	_dash_recharge_timer = 0.0
	_dash_recovery_timer = 0.0
	_dash_buffer_timer = 0.0
	_parry_time = 0.0
	_parry_cooldown = 0.0
	_parry_was_down = false
	_parry_cue = 0.0
	_parry_succeeded = false
	_parry_ready_spark_time = 0.0
	_stun_time = 0.0
	_powerup_was_down = false
	parrying = false
	_boost_time = 0.0
	_bounce_boost_time = 0.0
	_pulse_ring_time = 0.0
	_death_ring_time = 0.0
	_hit_grace_timer = 0.0
	_knockback_velocity = Vector2.ZERO
	_aegis_time = 0.0
	_aegis_shield = false
	_plain_shield = false
	_phase_time = 0.0
	_haste_time = 0.0
	_pierce_shots = 0
	_slow_time = 0.0
	_slow_mult = 1.0
	_chain_time = 0.0
	_chain_targets.clear()
	velocity = Vector2.ZERO
	if bow_sprite:
		bow_sprite.position.x = bow_offset
		bow_sprite.modulate = Color.WHITE
	_update_parry_tag()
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
	_update_parry_tag()
	if animated_sprite:
		animated_sprite.play("default")


func _apply_visual_identity() -> void:
	if animated_sprite:
		animated_sprite.modulate = player_color
	if fill_bar:
		fill_bar.color = player_color
	if name_tag:
		name_tag.text = player_label
		name_tag.visible = _name_tag_visible and not is_dead
	queue_redraw()


func set_name_tag_visible(show_name: bool) -> void:
	_name_tag_visible = show_name
	if name_tag:
		name_tag.visible = show_name and not is_dead and is_alive


func _update_parry_tag() -> void:
	if parry_tag:
		parry_tag.visible = false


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

	var had_draw_fx := _is_charging or _parry_time > 0.0 or _parry_ready_spark_time > 0.0 or _pulse_ring_time > 0.0 or _bounce_boost_time > 0.0 or _aegis_time > 0.0 or _phase_time > 0.0 or _chain_time > 0.0 or _slow_time > 0.0 or _stun_time > 0.0
	_hit_grace_timer = maxf(_hit_grace_timer - delta, 0.0)
	_dash_lock_timer = maxf(_dash_lock_timer - delta, 0.0)
	_dash_recovery_timer = maxf(_dash_recovery_timer - delta, 0.0)
	_dash_buffer_timer = maxf(_dash_buffer_timer - delta, 0.0)
	_boost_time = maxf(_boost_time - delta, 0.0)
	_bounce_boost_time = maxf(_bounce_boost_time - delta, 0.0)
	_pulse_ring_time = maxf(_pulse_ring_time - delta, 0.0)
	_parry_cue = maxf(_parry_cue - delta, 0.0)
	_parry_ready_spark_time = maxf(_parry_ready_spark_time - delta, 0.0)
	_stun_time = maxf(_stun_time - delta, 0.0)
	var had_aegis := _aegis_time > 0.0
	_aegis_time = maxf(_aegis_time - delta, 0.0)
	if had_aegis and _aegis_time <= 0.0 and _aegis_shield:
		_aegis_shield = false
		if not _plain_shield:
			has_shield = false
			shield_changed.emit(self, false)
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_broadcast_ability_state()
			_broadcast_vitals()
		queue_redraw()
	_phase_time = maxf(_phase_time - delta, 0.0)
	var had_haste := _haste_time > 0.0
	_haste_time = maxf(_haste_time - delta, 0.0)
	if had_haste and _haste_time <= 0.0 and multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_broadcast_ability_state()
	_slow_time = maxf(_slow_time - delta, 0.0)
	_chain_time = maxf(_chain_time - delta, 0.0)
	if _slow_time <= 0.0:
		_slow_mult = 1.0

	if _dash_charges_left < maxi(1, dash_charges):
		_dash_recharge_timer -= delta
		if _dash_recharge_timer <= 0.0:
			_dash_charges_left = mini(maxi(1, dash_charges), _dash_charges_left + 1)
			_dash_recharge_timer = dash_recharge_time if _dash_charges_left < maxi(1, dash_charges) else 0.0

	var is_local_auth := not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()
	if not is_local_auth:
		_update_procedural_animation(delta)
		_update_parry_tag()
		return

	_shoot_cooldown = maxf(_shoot_cooldown - delta, 0.0)
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	var was_parry_cd := _parry_cooldown
	_parry_cooldown = maxf(_parry_cooldown - delta, 0.0)
	if was_parry_cd > 0.0 and _parry_cooldown <= 0.0:
		_parry_ready_spark_time = 0.25
		ArenaVFX.spawn_burst(get_parent(), global_position + Vector2(0, -16), Color("#8cf5c2"), 6, 70.0, 0.16, 2.0)
		parry_state_changed.emit(self, "ready", 0.0)
	_empty_cue_cooldown = maxf(_empty_cue_cooldown - delta, 0.0)
	_update_parry_tag()

	_regen_ammo(delta)

	var inputs := _gather_inputs(delta)
	var move_dir: Vector2 = inputs.move
	var aim_dir: Vector2 = inputs.aim
	var shoot_down: bool = inputs.shoot
	var dash_just: bool = inputs.dash_just
	var parry_just: bool = inputs.parry_just
	var powerup_just: bool = inputs.powerup_just

	if _stun_time > 0.0:
		move_dir = Vector2.ZERO
		shoot_down = false
		dash_just = false
		parry_just = false
		powerup_just = false

	_update_aim(delta, aim_dir, move_dir)
	_handle_powerup_use(powerup_just)
	_handle_charge_and_shoot(delta, shoot_down)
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

	if had_draw_fx or _is_charging or _parry_time > 0.0 or _parry_ready_spark_time > 0.0 or _pulse_ring_time > 0.0 or _bounce_boost_time > 0.0 or _aegis_time > 0.0 or _phase_time > 0.0 or _chain_time > 0.0 or _slow_time > 0.0 or _stun_time > 0.0 or ammo < max_ammo:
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
	var was_parrying := parrying
	parrying = parry_on
	if parry_on and not was_parrying:
		_parry_time = parry_duration
	elif not parry_on:
		_parry_time = 0.0
	if bow_pivot:
		bow_pivot.rotation = aim_angle
	if bow_sprite:
		bow_sprite.flip_h = true
		bow_sprite.flip_v = cos(aim_angle) < 0.0
	if animated_sprite and absf(_aim.x) > 0.05:
		animated_sprite.flip_h = _aim.x < 0.0
	_update_parry_tag()
	queue_redraw()


@rpc("any_peer", "reliable")
func _rpc_sync_vitals(hp: float, cur_ammo: int, shield_on: bool, held: int, dead: bool, bounce_t: float, boost_t: float) -> void:
	if multiplayer.is_server() or multiplayer.get_remote_sender_id() != 1:
		return
	var prev_hp := health
	var prev_held := held_powerup
	health = hp
	ammo = cur_ammo
	has_shield = shield_on
	held_powerup = held
	_bounce_boost_time = bounce_t
	_boost_time = boost_t
	_update_health_bar(false if hp < prev_hp else true)
	_update_powerup_icon()
	if held != GameConfig.PowerupType.NONE and held != prev_held:
		var info := GameConfig.get_powerup_info(held)
		ArenaVFX.spawn_floating_text_follow(self, info.name, info.color, 0.9)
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


func _broadcast_ability_state() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_sync_ability_state.rpc(_haste_time, _pierce_shots, _aegis_time)


@rpc("any_peer", "reliable")
func _rpc_sync_ability_state(haste_t: float, pierce_shots: int, aegis_t: float) -> void:
	if multiplayer.is_server() or multiplayer.get_remote_sender_id() != 1:
		return
	_haste_time = maxf(haste_t, 0.0)
	_pierce_shots = maxi(pierce_shots, 0)
	_aegis_time = maxf(aegis_t, 0.0)
	if _aegis_time <= 0.0:
		_aegis_shield = false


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

	# Dash charges sit just below the ammo pips so the dash economy is readable.
	var charge_gap := 4.0
	var charge_w := 7.0
	var total_charge_w := float(maxi(1, dash_charges)) * charge_w + float(maxi(0, maxi(1, dash_charges) - 1)) * charge_gap
	var charge_x := -total_charge_w * 0.5
	for i in range(maxi(1, dash_charges)):
		var cx := charge_x + float(i) * (charge_w + charge_gap)
		var charge_full := i < _dash_charges_left
		draw_rect(Rect2(Vector2(cx - 1, 43.0), Vector2(charge_w + 2, 4.0)), Color(0.12, 0.10, 0.09, 0.85))
		if charge_full:
			draw_rect(Rect2(Vector2(cx, 44.0), Vector2(charge_w, 2.0)), Color(0.46, 0.82, 1.0, 0.95))
		elif i == _dash_charges_left and _dash_recharge_timer > 0.0:
			var rr := clampf(1.0 - _dash_recharge_timer / maxf(dash_recharge_time, 0.01), 0.0, 1.0)
			draw_rect(Rect2(Vector2(cx, 44.0), Vector2(charge_w * rr, 2.0)), Color(0.38, 0.62, 0.75, 0.7))

	# Subtle parry-ready spark cue beside dash pips
	var parry_pip_pos := Vector2(charge_x + total_charge_w + 6.0, 45.0)
	var parry_pip_col := Color(0.45, 0.95, 0.72, 0.9)
	if parrying:
		parry_pip_col = Color(0.36, 0.98, 0.95, 1.0)
	elif _parry_cooldown > 0.0:
		parry_pip_col = Color(0.65, 0.42, 0.36, 0.55)
	draw_circle(parry_pip_pos, 2.5, Color(0.10, 0.09, 0.08, 0.85))
	draw_circle(parry_pip_pos, 1.8, parry_pip_col)
	if _parry_cooldown <= 0.0 and not parrying:
		# Small 4-point spark cue when parry is available
		var sp := parry_pip_pos
		var spark_len := 4.0 + (2.5 * (_parry_ready_spark_time / 0.25) if _parry_ready_spark_time > 0.0 else 0.0)
		draw_line(sp + Vector2(-spark_len, 0), sp + Vector2(spark_len, 0), Color(0.65, 1.0, 0.85, 0.9), 1.2)
		draw_line(sp + Vector2(0, -spark_len), sp + Vector2(0, spark_len), Color(0.65, 1.0, 0.85, 0.9), 1.2)
		draw_circle(sp, 1.2, Color(1.0, 1.0, 1.0, 0.95))

	if _bounce_boost_time > 0.0:
		draw_arc(Vector2.ZERO, 21.5, 0.0, TAU, 24, Color("#b07ce8", 0.65), 1.8)

	if has_shield:
		draw_circle(Vector2.ZERO, 24.0, Color(0.37, 0.77, 0.83, 0.14))
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(0.37, 0.77, 0.83, 0.88), 2.4)

	if _aegis_time > 0.0:
		var aegis_pulse := 0.78 + 0.22 * sin(Time.get_ticks_msec() * 0.011)
		draw_circle(Vector2.ZERO, 28.0, Color(0.35, 0.85, 0.95, 0.13))
		draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 36, Color(0.42, 0.92, 1.0, aegis_pulse), 3.0)
		draw_arc(Vector2.ZERO, 31.5, 0.4, TAU - 1.6, 24, Color(0.70, 1.0, 1.0, 0.45), 1.4)

	if _phase_time > 0.0:
		var phase_alpha := clampf(_phase_time / maxf(phase_duration, 0.01), 0.0, 1.0)
		draw_circle(Vector2.ZERO, 18.0, Color(0.66, 0.35, 1.0, 0.18 * phase_alpha))
		draw_arc(Vector2.ZERO, 24.0 + (1.0 - phase_alpha) * 12.0, 0.0, TAU, 28, Color(0.86, 0.62, 1.0, 0.85 * phase_alpha), 2.6)

	if _slow_time > 0.0:
		draw_circle(Vector2.ZERO, 17.5, Color(0.35, 0.55, 1.0, 0.18))
		draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 24, Color(0.48, 0.70, 1.0, 0.62), 1.5)

	if _parry_time > 0.0:
		var t := 1.0 - (_parry_time / maxf(parry_duration, 0.01))
		var r := lerpf(20.0, 36.0, t)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.98, 0.94, 0.78, 1.0 - t * 0.42), 4.2)
		draw_arc(Vector2.ZERO, r * 0.78, -PI * 0.5, PI * 1.5, 28, Color(0.40, 1.0, 0.92, 1.0 - t * 0.35), 2.0)

	if _chain_time > 0.0:
		var chain_alpha := clampf(_chain_time / 0.28, 0.0, 1.0)
		for point in _chain_targets:
			var local_point := to_local(point)
			var mid := local_point * 0.5 + Vector2(-local_point.y, local_point.x).normalized() * 12.0
			draw_polyline(PackedVector2Array([Vector2.ZERO, mid, local_point]), Color(1.0, 0.92, 0.35, chain_alpha), 2.4)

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

	if _stun_time > 0.0:
		var stun_pulse := 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.04)
		draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 12, Color(1.0, 0.88, 0.25, stun_pulse), 2.2)


func _gather_inputs(delta: float) -> Dictionary:
	if device_id == GameConfig.DEVICE_BOT:
		return _compute_bot_inputs(delta)

	if device_id == GameConfig.DEVICE_KEYBOARD:
		return {
			"move": Input.get_vector("move_left", "move_right", "move_up", "move_down"),
			"aim": get_global_mouse_position() - global_position,
			"shoot": Input.is_action_pressed("shoot"),
			"dash_just": Input.is_action_just_pressed("dash"),
			"parry_just": Input.is_action_just_pressed("parry"),
			"powerup_just": Input.is_action_just_pressed("use_powerup"),
		}

	# Controller strictly isolated by device_id
	# RT = Shoot/Charge, LT = Parry, X = Use Powerup, A = Dash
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
	var dash_now := Input.is_joy_button_pressed(device_id, JOY_BUTTON_A) or Input.is_joy_button_pressed(device_id, JOY_BUTTON_RIGHT_SHOULDER)
	var parry_now := Input.get_joy_axis(device_id, JOY_AXIS_TRIGGER_LEFT) > 0.35
	var powerup_now := Input.is_joy_button_pressed(device_id, JOY_BUTTON_X) or Input.is_joy_button_pressed(device_id, JOY_BUTTON_LEFT_SHOULDER)

	var dash_just := dash_now and not _dash_was_down
	var parry_just := parry_now and not _parry_was_down
	var powerup_just := powerup_now and not _powerup_was_down

	_dash_was_down = dash_now
	_parry_was_down = parry_now
	_powerup_was_down = powerup_now

	return {
		"move": move,
		"aim": aim,
		"shoot": shoot_now,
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
	var info := GameConfig.get_powerup_info(ptype)
	ArenaVFX.spawn_floating_text_follow(self, info.name, info.color, 0.9)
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
			GameConfig.play_sfx(&"dash", 1.35)
		GameConfig.PowerupType.SHIELD:
			has_shield = true
			_plain_shield = true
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
			GameConfig.play_sfx(&"parry", 1.1)
			queue_redraw()
		GameConfig.PowerupType.SHOCKWAVE:
			_trigger_shockwave()
		GameConfig.PowerupType.GRAPPLE:
			_ability_blink_zip()
		GameConfig.PowerupType.SMOKE:
			_ability_smoke_bomb()
		GameConfig.PowerupType.PIERCE_SHOT:
			_pierce_shots = 3
			_play_flash(Color(2.4, 1.5, 0.5, 1.0), 0.22)
			GameConfig.play_sfx(&"pierce")
		GameConfig.PowerupType.AEGIS_BARRIER:
			has_shield = true
			_aegis_shield = true
			_aegis_time = aegis_duration
			shield_changed.emit(self, true)
			_play_flash(Color(0.6, 2.4, 2.8, 1.0), 0.24)
			ArenaVFX.spawn_burst(get_parent(), global_position, Color("#5ec4d4"), 18, 190.0, 0.34, 3.4)
			GameConfig.play_sfx(&"aegis")
			queue_redraw()
		GameConfig.PowerupType.GRAVITY_PULL:
			_ability_gravity_pull()
		GameConfig.PowerupType.MINE_TRAP:
			_ability_mine_trap()
		GameConfig.PowerupType.TIME_SLOW:
			_ability_time_slow()
		GameConfig.PowerupType.HASTE_SURGE:
			_ability_haste_surge()
		GameConfig.PowerupType.DECOY:
			_ability_decoy()
		GameConfig.PowerupType.PHASE_STEP:
			_ability_phase_step()
		GameConfig.PowerupType.CHAIN_PULSE:
			_ability_chain_pulse()

	_broadcast_ability_state()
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
			game.call("request_shot", self, spawn_pos, base_dir.rotated(angle_offset), Color("#e8645a"), 0.75, extra_b, spd_m, 0)
	_play_squash_stretch(Vector2(0.84, 1.18), 0.14)
	GameConfig.play_sfx(&"power_shoot", 1.15)
	_notify_camera_shake(3.2, 0.1)


func _trigger_shockwave() -> void:
	_pulse_ring_time = 0.28
	_play_squash_stretch(Vector2(1.3, 0.75), 0.16)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#5cd69a"), 18, 220.0, 0.3, 3.2)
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
			# Shockwave is displacement-only: it never deals damage.
			var kb = node.get("_knockback_velocity")
			if kb is Vector2:
				node.set("_knockback_velocity", kb + dir * pulse_knockback)
			if node.has_method("apply_slow"):
				node.call("apply_slow", 0.35, 0.82)

	for arrow_node in get_tree().get_nodes_in_group("arrows"):
		if not (arrow_node is Node2D):
			continue
		if arrow_node.global_position.distance_to(global_position) <= pulse_radius:
			if arrow_node.has_method("reflect"):
				# Stronger than a normal parry: reflected arrows come back fast.
				arrow_node.call("reflect", self, 1.75)
				ArenaVFX.spawn_burst(get_parent(), arrow_node.global_position, Color("#5cd69a"), 8, 140.0, 0.2, 2.8)


func _ability_blink_zip() -> void:
	var from := global_position
	var desired := from + _aim * blink_distance
	var space := get_world_2d().direct_space_state
	if space:
		var query := PhysicsRayQueryParameters2D.create(from, desired, GameConfig.LAYER_WALLS)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			desired = hit.position - _aim * 20.0
	var motion := desired - from
	var final_pos := from
	for i in range(10, 0, -1):
		var candidate := from + motion * (float(i) / 10.0)
		if not test_move(global_transform, candidate - from):
			final_pos = candidate
			break
	global_position = final_pos
	_phase_time = maxf(_phase_time, 0.12)
	_play_flash(Color(0.65, 2.2, 1.3, 1.0), 0.2)
	ArenaVFX.spawn_afterimage(get_parent(), animated_sprite, from, player_color)
	ArenaVFX.spawn_burst(get_parent(), from, Color("#7bd88f"), 12, 170.0, 0.26, 2.8)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#c7ffd8"), 14, 190.0, 0.26, 3.0)
	GameConfig.play_sfx(&"blink")


func _ability_smoke_bomb() -> void:
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
			continue
		var offset: Vector2 = node.global_position - global_position
		if offset.length() <= smoke_radius:
			if node.has_method("apply_slow"):
				node.call("apply_slow", 2.4, 0.52)
			ArenaVFX.spawn_burst(get_parent(), node.global_position, Color("#9b8cff"), 10, 90.0, 0.32, 3.0)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#9b8cff"), 30, 250.0, 0.55, 4.4)
	GameConfig.play_sfx(&"smoke")


func _ability_gravity_pull() -> void:
	var pull_point := global_position + _aim * 72.0
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
			continue
		var offset: Vector2 = pull_point - node.global_position
		if offset.length() <= gravity_radius:
			var dir := offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
			var kb = node.get("_knockback_velocity")
			if kb is Vector2:
				node.set("_knockback_velocity", kb + dir * 620.0)
			if node.has_method("apply_slow"):
				node.call("apply_slow", 0.8, 0.72)
	ArenaVFX.spawn_burst(get_parent(), pull_point, Color("#b07ce8"), 28, 260.0, 0.45, 4.2)
	GameConfig.play_sfx(&"gravity")
	_notify_camera_shake(4.0, 0.16)


func _ability_mine_trap() -> void:
	var mine := Area2D.new()
	mine.name = "MineTrap"
	mine.set_script(MineTrapScript)
	mine.call("setup", self, Color("#ff595e"))
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	mine.add_child(shape)
	var parent := get_parent()
	if parent == null:
		return
	parent.add_child(mine)
	mine.global_position = global_position
	GameConfig.play_sfx(&"mine", 1.1)


func _ability_time_slow() -> void:
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
			continue
		if node.global_position.distance_to(global_position) <= 230.0:
			if node.has_method("apply_slow"):
				node.call("apply_slow", 2.8, 0.45)
			ArenaVFX.spawn_burst(get_parent(), node.global_position, Color("#70d6ff"), 12, 110.0, 0.35, 3.0)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#70d6ff"), 32, 300.0, 0.6, 4.4)
	GameConfig.play_sfx(&"slow")


func _ability_haste_surge() -> void:
	_boost_time = maxf(_boost_time, haste_duration)
	_haste_time = haste_duration
	_play_flash(Color(2.6, 2.1, 0.55, 1.0), 0.24)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#ffd23f"), 20, 210.0, 0.34, 3.5)
	GameConfig.play_sfx(&"haste")


func _ability_decoy() -> void:
	var decoy := CharacterBody2D.new()
	decoy.name = "Decoy"
	decoy.set_script(DecoyScript)
	decoy.call("setup", self, player_color, 5.0)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.5
	shape.shape = circle
	decoy.add_child(shape)
	var parent := get_parent()
	if parent == null:
		return
	parent.add_child(decoy)
	decoy.global_position = global_position + _aim * 30.0
	GameConfig.play_sfx(&"decoy")


func _ability_phase_step() -> void:
	_phase_time = phase_duration
	_hit_grace_timer = maxf(_hit_grace_timer, phase_duration)
	var from := global_position
	var motion := _aim * 74.0
	for i in range(6, 0, -1):
		var candidate := from + motion * (float(i) / 6.0)
		if not test_move(global_transform, candidate - from):
			global_position = candidate
			break
	_play_flash(Color(0.8, 0.5, 2.4, 1.0), 0.24)
	ArenaVFX.spawn_afterimage(get_parent(), animated_sprite, from, Color("#c77dff"))
	ArenaVFX.spawn_afterimage(get_parent(), animated_sprite, global_position, Color("#e2b8ff"))
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#c77dff"), 18, 170.0, 0.34, 3.4)
	GameConfig.play_sfx(&"phase")


func _ability_chain_pulse() -> void:
	_chain_time = 0.28
	_chain_targets.clear()
	for node in get_tree().get_nodes_in_group("players"):
		if node == self or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
			continue
		var offset: Vector2 = node.global_position - global_position
		if offset.length() <= chain_radius:
			var dir := offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
			_chain_targets.append(node.global_position)
			if node.has_method("receive_bash"):
				node.call("receive_bash", dir, 0.0, 360.0)
			if node.has_method("apply_stun"):
				node.call("apply_stun", 0.5)
	_play_squash_stretch(Vector2(1.28, 0.78), 0.15)
	_play_flash(Color(2.6, 2.0, 0.4, 1.0), 0.2)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#ffd23f"), 24, 240.0, 0.36, 3.8)
	GameConfig.play_sfx(&"chain")
	_notify_camera_shake(4.6, 0.16)
	queue_redraw()


func apply_slow(duration: float, multiplier: float) -> void:
	if duration <= 0.0:
		return
	_slow_time = maxf(_slow_time, duration)
	_slow_mult = minf(_slow_mult if _slow_time > 0.0 else 1.0, clampf(multiplier, 0.15, 1.0))
	queue_redraw()


func apply_stun(duration: float) -> void:
	if duration <= 0.0:
		return
	_stun_time = maxf(_stun_time, duration)
	_is_charging = false
	_charge = 0.0
	_was_full_charge = false
	queue_redraw()


func _notify_combat(text: String, tint: Color) -> void:
	var game := get_node_or_null("/root/Main")
	if game and game.has_method("notify_combat_feedback"):
		game.call("notify_combat_feedback", text, tint)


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
			bow_sprite.flip_h = true
			bow_sprite.flip_v = cos(bow_pivot.rotation) < 0.0
			var ratio := clampf(_charge / maxf(charge_time, 0.01), 0.0, 1.0)
			bow_sprite.position.x = lerpf(bow_offset, bow_offset - 5.0, ratio if _is_charging else 0.0)
			bow_sprite.modulate = Color(1.5, 1.45, 0.9, 1.0) if (_is_charging and ratio >= 0.99) else Color.WHITE

	if animated_sprite and absf(_aim.x) > 0.05:
		animated_sprite.flip_h = _aim.x < 0.0


func _handle_charge_and_shoot(delta: float, shoot_down: bool) -> void:
	if _dash_time > 0.0 or parrying:
		if _is_charging:
			_is_charging = false
			_charge = 0.0
			_was_full_charge = false
			queue_redraw()
		_shoot_was_down = shoot_down
		return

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
	_shoot_cooldown = shoot_cooldown * (0.55 if _haste_time > 0.0 else 1.0)

	var spawn_pos := muzzle.global_position if muzzle else global_position + _aim * (bow_offset + 4.0)
	var shot_dir := Vector2.RIGHT.rotated(bow_pivot.rotation) if bow_pivot else _aim
	var is_power := charge_ratio >= 0.99
	var extra_b := bounce_boost_extra if _bounce_boost_time > 0.0 else 0
	var spd_m := bounce_boost_speed_mult if _bounce_boost_time > 0.0 else (1.12 if _haste_time > 0.0 else 1.0)
	var shot_color := Color("#b07ce8") if _bounce_boost_time > 0.0 else player_color
	var pierce_count := 0
	if _pierce_shots > 0:
		_pierce_shots -= 1
		pierce_count = 1
		shot_color = Color("#ff9f43")

	_play_squash_stretch(Vector2(0.84, 1.18), 0.12)
	GameConfig.play_sfx(&"power_shoot" if is_power else &"shoot")
	if is_power:
		_notify_camera_shake(3.0, 0.10)

	var game := get_node_or_null("/root/Main")
	if game and game.has_method("request_shot"):
		game.call("request_shot", self, spawn_pos, shot_dir, shot_color, charge_ratio, extra_b, spd_m, pierce_count)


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

	var available := _dash_available()
	if dash_just:
		if available:
			_start_dash(move_dir)
		else:
			_dash_buffer_timer = dash_buffer_time
	elif _dash_buffer_timer > 0.0 and available:
		_start_dash(move_dir)


func _dash_available() -> bool:
	return (
		_dash_time <= 0.0
		and _dash_lock_timer <= 0.0
		and _dash_cooldown <= 0.0
		and _dash_recovery_timer <= 0.0
		and _dash_charges_left > 0
		and not _is_charging
		and not parrying
		and _stun_time <= 0.0
	)


func _start_dash(move_dir: Vector2) -> void:
	if not _dash_available():
		return
	_dash_buffer_timer = 0.0
	_dash_charges_left = maxi(0, _dash_charges_left - 1)
	if _dash_recharge_timer <= 0.0 and _dash_charges_left < maxi(1, dash_charges):
		_dash_recharge_timer = dash_recharge_time
	_dash_direction = move_dir.normalized() if move_dir != Vector2.ZERO else _aim
	_dash_time = dash_duration
	_dash_cooldown = dash_cooldown
	_dash_recovery_timer = dash_duration + dash_recovery
	_afterimage_timer = 0.0
	_is_charging = false
	_charge = 0.0
	_was_full_charge = false
	_play_squash_stretch(Vector2(1.38, 0.72), dash_duration)
	ArenaVFX.spawn_dust(get_parent(), global_position + Vector2(0, 14), _dash_direction)
	GameConfig.play_sfx(&"dash")
	queue_redraw()


func _handle_parry(delta: float, parry_just: bool) -> void:
	if _parry_time > 0.0:
		_parry_time = maxf(_parry_time - delta, 0.0)
		if _parry_time <= 0.0:
			_set_parrying_state(false)
			if _parry_succeeded:
				_parry_cooldown = 0.0
				parry_state_changed.emit(self, "ready", 0.0)
			else:
				_parry_cooldown = parry_cooldown
				parry_state_changed.emit(self, "cooldown", _parry_cooldown)
			_update_parry_tag()
			queue_redraw()

	if parry_just and _parry_cooldown <= 0.0 and not parrying and _dash_time <= 0.0 and _stun_time <= 0.0:
		_parry_time = parry_duration
		_parry_succeeded = false
		_is_charging = false
		_charge = 0.0
		_was_full_charge = false
		_set_parrying_state(true)
		_parry_cue = 0.2
		_play_flash(Color(10, 10, 10, 1), parry_duration)
		_play_squash_stretch(Vector2(1.18, 0.85), 0.14)
		ArenaVFX.spawn_burst(get_parent(), global_position, Color("#8cf5c2"), 16, 190.0, 0.28, 3.4)
		GameConfig.play_sfx(&"parry", 0.9, -3.0)
		parry_state_changed.emit(self, "active", _parry_cooldown)
		_update_parry_tag()
		queue_redraw()
	elif parry_just and _parry_cooldown > 0.0 and _parry_cue <= 0.0:
		_parry_cue = 0.35
		GameConfig.play_sfx(&"empty", 1.1)


func _set_parrying_state(active: bool) -> void:
	if parrying == active:
		return
	parrying = active
	_update_parry_tag()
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
	if _slow_time > 0.0:
		speed_mult *= _slow_mult
	if parrying:
		speed_mult *= 0.72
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


func receive_arrow(arrow: Node2D, hit_dir: Vector2, damage: float, knockback: float) -> bool:
	if is_dead or not is_alive:
		return true

	if _phase_time > 0.0:
		_play_flash(Color(1.8, 1.2, 3.2, 1.0), 0.16)
		return false

	if _aegis_time > 0.0:
		if arrow.has_method("reflect"):
			arrow.call("reflect", self, 1.42)
		_play_flash(Color(0.6, 2.4, 2.8, 1.0), 0.18)
		ArenaVFX.spawn_burst(get_parent(), global_position, Color("#5ec4d4"), 18, 210.0, 0.3, 3.2)
		GameConfig.play_sfx(&"aegis", 1.2)
		_notify_camera_shake(3.4, 0.11)
		return false

	if parrying:
		if arrow.has_method("reflect"):
			arrow.call("reflect", self, 1.18)
		_parry_succeeded = true
		_parry_cooldown = 0.0
		_parry_time = 0.0
		_parry_ready_spark_time = 0.22
		_set_parrying_state(false)
		_play_flash(Color(10, 10, 10, 1), 0.18)
		_play_squash_stretch(Vector2(1.25, 0.78), 0.12)
		ArenaVFX.spawn_burst(get_parent(), global_position, Color("#8cf5c2"), 20, 240.0, 0.3, 3.4)
		GameConfig.play_sfx(&"parry", 1.2)
		_notify_camera_shake(3.4, 0.11)
		parry_state_changed.emit(self, "ready", 0.0)
		queue_redraw()
		return false

	_apply_hit(hit_dir, damage, knockback)
	return true


func receive_bash(hit_dir: Vector2, damage: float, knockback: float) -> void:
	if is_dead or not is_alive:
		return
	if _phase_time > 0.0:
		return
	if _aegis_time > 0.0:
		_knockback_velocity += -hit_dir.normalized() * knockback * 0.4
		ArenaVFX.spawn_burst(get_parent(), global_position, Color("#5ec4d4"), 16, 200.0, 0.26, 3.2)
		GameConfig.play_sfx(&"aegis", 1.1)
		return
	if parrying:
		_knockback_velocity += -hit_dir.normalized() * knockback * 0.4
		_parry_succeeded = true
		_parry_cooldown = 0.0
		_parry_time = 0.0
		_parry_ready_spark_time = 0.22
		_set_parrying_state(false)
		ArenaVFX.spawn_burst(get_parent(), global_position, Color("#8cf5c2"), 16, 200.0, 0.26, 3.2)
		GameConfig.play_sfx(&"parry", 1.15)
		parry_state_changed.emit(self, "ready", 0.0)
		queue_redraw()
		return
	_apply_hit(hit_dir, damage, knockback)


func _apply_hit(hit_dir: Vector2, damage: float, knockback: float) -> void:
	if is_dead or not is_alive or _hit_grace_timer > 0.0:
		return

	var dir := hit_dir.normalized() if not hit_dir.is_zero_approx() else Vector2.RIGHT
	if damage <= 0.0:
		_knockback_velocity += dir * knockback
		return

	_hit_grace_timer = hit_grace_time

	if has_shield:
		has_shield = false
		_aegis_shield = false
		_plain_shield = false
		_aegis_time = 0.0
		shield_changed.emit(self, false)
		queue_redraw()
		_knockback_velocity += dir * (knockback * 0.65)
		_play_flash(Color(0.6, 2.4, 2.8, 1.0), 0.22)
		_play_squash_stretch(Vector2(1.25, 0.78), 0.14)
		ArenaVFX.spawn_burst(get_parent(), global_position, Color("#5ec4d4"), 14, 180.0, 0.28, 3.0)
		GameConfig.play_sfx(&"parry", 0.75)
		_notify_camera_shake(3.5, 0.12)
		_broadcast_ability_state()
		_broadcast_vitals()
		return

	var applied_dmg := maxf(0.5, damage)
	health = maxf(0.0, health - applied_dmg)
	_knockback_velocity += dir * knockback
	_update_health_bar(false)
	health_changed.emit(self, health, max_health)

	_play_flash(Color(10, 10, 10, 1), 0.18)
	_play_squash_stretch(Vector2(1.32, 0.72), 0.16)
	var dmg_txt := "-%d" % int(roundf(applied_dmg)) if is_equal_approx(applied_dmg, roundf(applied_dmg)) else "-%.1f" % applied_dmg
	ArenaVFX.spawn_floating_text(get_parent(), global_position, dmg_txt, Color("#e8645a"), 1.15)
	ArenaVFX.spawn_burst(get_parent(), global_position, Color("#e8645a"), 12, 180.0, 0.26, 3.2)
	GameConfig.play_sfx(&"hit", randf_range(0.92, 1.08))
	GameConfig.trigger_hitstop(hitstop_duration, hitstop_scale)
	_notify_camera_shake(5.2 if applied_dmg >= 1.0 else 3.6, 0.14)
	_broadcast_vitals()

	if health <= 0.0:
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


@rpc("any_peer", "reliable")
func _rpc_eliminate_pop() -> void:
	if multiplayer.is_server() or multiplayer.get_remote_sender_id() != 1 or is_dead:
		return
	is_dead = true
	is_alive = false
	_pop_and_eliminate_visuals()


func _pop_and_eliminate_visuals() -> void:
	is_dead = true
	is_alive = false
	_is_charging = false
	parrying = false
	_parry_time = 0.0
	_parry_ready_spark_time = 0.0
	_stun_time = 0.0
	queue_redraw()
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if bow_pivot:
		bow_pivot.visible = false
	if health_bar_root:
		health_bar_root.visible = false
	if name_tag:
		name_tag.visible = false
	if parry_tag:
		parry_tag.visible = false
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
