class_name ArenaVFX
extends RefCounted

## Reusable lightweight particle bursts, dust puffs, afterimages, and floating combat text.

const PIXEL_FONT := preload("res://ui/pixel_font.fnt")


static func spawn_burst(
	parent: Node,
	pos: Vector2,
	color: Color,
	count: int = 8,
	speed: float = 130.0,
	lifetime: float = 0.25,
	pixel_size: float = 3.0
) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var particles := CPUParticles2D.new()
	particles.global_position = pos
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = count
	particles.lifetime = lifetime
	particles.spread = 180.0
	particles.direction = Vector2.RIGHT
	particles.initial_velocity_min = speed * 0.45
	particles.initial_velocity_max = speed
	particles.damping_min = speed * 2.2
	particles.damping_max = speed * 3.0
	particles.scale_amount_min = pixel_size
	particles.scale_amount_max = pixel_size * 1.4
	particles.color = color
	parent.add_child(particles)
	particles.finished.connect(particles.queue_free)


static func spawn_dust(parent: Node, pos: Vector2, move_dir: Vector2, color: Color = Color(0.75, 0.8, 0.9, 0.45)) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var particles := CPUParticles2D.new()
	particles.global_position = pos
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 4
	particles.lifetime = 0.22
	particles.spread = 55.0
	particles.direction = -move_dir.normalized() if not move_dir.is_zero_approx() else Vector2.UP
	particles.initial_velocity_min = 18.0
	particles.initial_velocity_max = 48.0
	particles.scale_amount_min = 2.5
	particles.scale_amount_max = 4.5
	particles.color = color
	parent.add_child(particles)
	particles.finished.connect(particles.queue_free)


static func spawn_afterimage(parent: Node, source_sprite: AnimatedSprite2D, pos: Vector2, tint: Color) -> void:
	if parent == null or source_sprite == null or source_sprite.sprite_frames == null:
		return
	var tex := source_sprite.sprite_frames.get_frame_texture(source_sprite.animation, source_sprite.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.flip_h = source_sprite.flip_h
	ghost.scale = source_sprite.scale
	ghost.global_position = pos
	ghost.modulate = Color(tint.r, tint.g, tint.b, 0.45)
	ghost.z_index = source_sprite.z_index - 1
	parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.16)
	tw.tween_callback(ghost.queue_free)


static func _make_floating_label(text: String, color: Color, scale_mult: float) -> Label:
	var label := Label.new()
	label.text = text
	label.z_index = 45
	label.custom_minimum_size = Vector2(96.0, 18.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.scale = Vector2.ONE * (0.75 * scale_mult)
	label.pivot_offset = Vector2(48.0, 9.0)
	label.add_theme_font_override("font", PIXEL_FONT)
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1, 1.0))
	label.add_theme_constant_override("outline_size", 3)
	return label


static func spawn_floating_text(
	parent: Node,
	pos: Vector2,
	text: String,
	color: Color = Color.WHITE,
	scale_mult: float = 1.0
) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var label := _make_floating_label(text, color, scale_mult)
	label.position = pos + Vector2(-48.0, -24.0)
	parent.add_child(label)

	var tw := label.create_tween().set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y - 26.0, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "scale", Vector2.ONE * (1.05 * scale_mult), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.48).set_delay(0.14)
	tw.chain().tween_callback(label.queue_free)


static func spawn_floating_text_follow(
	target: Node2D,
	text: String,
	color: Color = Color.WHITE,
	scale_mult: float = 1.0
) -> void:
	if target == null or not target.is_inside_tree():
		return
	var label := _make_floating_label(text, color, scale_mult)
	label.position = Vector2(-48.0, -54.0)
	target.add_child(label)

	var tw := label.create_tween().set_parallel(true)
	tw.tween_property(label, "position:y", label.position.y - 20.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "scale", Vector2.ONE * (1.0 * scale_mult), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.55).set_delay(0.22)
	tw.chain().tween_callback(label.queue_free)
