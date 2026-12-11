extends Area2D

## Interactive arena bumper obstacle that bounces players and deflects arrows.

@export var bumper_color: Color = Color("#ff79c6")
@export var player_impulse := 480.0
@export var bumper_radius := 18.0

var _pulse := 0.0
var _pop_tween: Tween


func _ready() -> void:
	collision_layer = 0
	collision_mask = GameConfig.LAYER_PLAYERS | GameConfig.LAYER_ARROWS
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_pulse += delta * 4.0
	queue_redraw()


func _draw() -> void:
	var r := bumper_radius + sin(_pulse) * 1.2
	draw_circle(Vector2.ZERO, r + 3.0, Color("#0e111a"))
	draw_circle(Vector2.ZERO, r, bumper_color)
	draw_circle(Vector2.ZERO, r * 0.52, Color(1.0, 0.95, 0.85, 0.9))


func _on_body_entered(body: Node2D) -> void:
	if body == null:
		return
	var away := body.global_position - global_position
	var dir := away.normalized() if not away.is_zero_approx() else Vector2.RIGHT

	if body.is_in_group("players"):
		if body.get("is_dead") == true or body.get("is_alive") == false:
			return
		var kb = body.get("_knockback_velocity")
		if kb is Vector2:
			body.set("_knockback_velocity", kb + dir * player_impulse)
		_trigger_pop()
		ArenaVFX.spawn_burst(get_parent(), global_position, bumper_color, 10, 160.0, 0.24, 3.0)
		GameConfig.play_sfx(&"bounce", 0.78)
	elif body.is_in_group("arrows"):
		var vel = body.get("velocity")
		if vel is Vector2:
			var new_vel := dir * maxf(vel.length() * 1.08, 460.0)
			body.set("velocity", new_vel)
			body.rotation = new_vel.angle()
			body.global_position = global_position + dir * (bumper_radius + 8.0)
		_trigger_pop()
		ArenaVFX.spawn_burst(get_parent(), global_position, bumper_color, 8, 140.0, 0.2, 2.5)
		GameConfig.play_sfx(&"bounce", 1.35)


func _trigger_pop() -> void:
	if _pop_tween and _pop_tween.is_valid():
		_pop_tween.kill()
	scale = Vector2(1.38, 1.38)
	_pop_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(self, "scale", Vector2.ONE, 0.18)
