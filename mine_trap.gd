extends Area2D

## Armed knockback mine. It ignores its owner, triggers when an enemy walks in,
## and expires after a short lifetime.

@export var arm_time := 0.55
@export var blast_radius := 72.0
@export var damage := 1.0
@export var knockback := 470.0
@export var lifetime := 8.0

var owner_player: Node2D = null
var trap_color: Color = Color("#ff595e")

var _age := 0.0
var _pulse := 0.0
var _armed := false
var _exploded := false


func setup(source: Node2D, tint: Color) -> void:
	owner_player = source
	trap_color = tint


func _ready() -> void:
	add_to_group("mine_traps")
	collision_layer = 0
	collision_mask = GameConfig.LAYER_PLAYERS
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	scale = Vector2(0.25, 0.25)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.16)


func _physics_process(delta: float) -> void:
	_age += delta
	_pulse += delta * 7.0
	if not _armed and _age >= arm_time:
		_armed = true
	if _age >= lifetime:
		_explode()
		return
	queue_redraw()


func _draw() -> void:
	var blink := 0.65 + 0.35 * sin(_pulse)
	var body_col := trap_color if _armed else trap_color.darkened(0.35)
	draw_circle(Vector2.ZERO, 14.0, Color(0.05, 0.06, 0.1, 0.9))
	draw_circle(Vector2.ZERO, 10.5, body_col)
	draw_circle(Vector2.ZERO, 4.5, Color(1.0, 0.96, 0.78, blink))
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var p := Vector2(cos(a), sin(a)) * 15.5
		draw_line(p, p * 1.28, Color(trap_color, 0.7 if _armed else 0.3), 1.6)
	var arm_ratio := clampf(_age / maxf(arm_time, 0.01), 0.0, 1.0)
	draw_arc(Vector2.ZERO, 19.0, -PI * 0.5, -PI * 0.5 + TAU * arm_ratio, 22, Color(1, 1, 1, 0.55), 1.4)


func _on_body_entered(body: Node2D) -> void:
	if _exploded or body == null or not body.is_in_group("players"):
		return
	if body == owner_player:
		return
	if _armed:
		_explode()


func _explode() -> void:
	if _exploded:
		return
	_exploded = true
	for node in get_tree().get_nodes_in_group("players"):
		if node == owner_player or not (node is Node2D):
			continue
		if node.get("is_dead") == true or node.get("is_alive") == false:
			continue
		var offset: Vector2 = node.global_position - global_position
		if offset.length() <= blast_radius:
			var dir := offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
			if node.has_method("receive_bash"):
				node.call("receive_bash", dir, damage, knockback)
	ArenaVFX.spawn_burst(get_parent(), global_position, trap_color, 26, 280.0, 0.42, 4.0)
	GameConfig.play_sfx(&"mine")
	var main := get_node_or_null("/root/Main")
	if main and main.has_method("shake_camera"):
		main.call("shake_camera", 5.5, 0.16)
	queue_free()
