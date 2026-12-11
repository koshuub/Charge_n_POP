extends Node2D

const PlayerScene := preload("res://player.tscn")
const ArrowScene := preload("res://arrow.tscn")
const PowerupScene := preload("res://powerup.tscn")

@export var max_powerups := 3
@export var powerup_spawn_interval := 6.5

@onready var map_container: Node2D = GameConfig.get_node_safe(self, "MapContainer", "Main")
@onready var players_root: Node2D = GameConfig.get_node_safe(self, "Players", "Main")
@onready var arrows_root: Node2D = GameConfig.get_node_safe(self, "Arrows", "Main")
@onready var powerups_root: Node2D = GameConfig.get_node_safe(self, "Powerups", "Main")
@onready var powerup_timer: Timer = GameConfig.get_node_safe(self, "PowerupTimer", "Main")
@onready var camera: Camera2D = GameConfig.get_node_safe(self, "ArenaCamera", "Main")

@onready var lobby_root: Control = GameConfig.get_node_safe(self, "UI/Lobby", "Main")
@onready var hud_root: Control = GameConfig.get_node_safe(self, "UI/HUD", "Main")
@onready var round_banner: Control = GameConfig.get_node_safe(self, "UI/RoundBanner", "Main")

@onready var map_name_label: Label = GameConfig.get_node_safe(self, "UI/Lobby/Panel/VBox/MapRow/MapInfo/MapName", "Main")
@onready var map_desc_label: Label = GameConfig.get_node_safe(self, "UI/Lobby/Panel/VBox/MapRow/MapInfo/MapDesc", "Main")
@onready var prev_map_btn: Button = GameConfig.get_node_safe(self, "UI/Lobby/Panel/VBox/MapRow/PrevMap", "Main")
@onready var next_map_btn: Button = GameConfig.get_node_safe(self, "UI/Lobby/Panel/VBox/MapRow/NextMap", "Main")
@onready var auto_rotate_check: CheckBox = GameConfig.get_node_safe(self, "UI/Lobby/Panel/VBox/AutoRotate", "Main")
@onready var slots_row: HBoxContainer = GameConfig.get_node_safe(self, "UI/Lobby/Panel/VBox/SlotsRow", "Main")
@onready var start_match_btn: Button = GameConfig.get_node_safe(self, "UI/Lobby/Panel/VBox/StartMatch", "Main")
@onready var lobby_hint_label: Label = GameConfig.get_node_safe(self, "UI/Lobby/Panel/VBox/LobbyHint", "Main")

@onready var hud_cards_row: HBoxContainer = GameConfig.get_node_safe(self, "UI/HUD/TopBar/CardsRow", "Main")
@onready var hud_map_badge: Label = GameConfig.get_node_safe(self, "UI/HUD/TopBar/MapBadge", "Main")

@onready var banner_title_label: Label = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/WinnerTitle", "Main")
@onready var banner_sub_label: Label = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/WinnerSub", "Main")
@onready var rematch_btn: Button = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/Buttons/Rematch", "Main")
@onready var change_map_btn: Button = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/Buttons/ChangeMap", "Main")

var _slot_devices: Array[int] = [
	GameConfig.DEVICE_KEYBOARD,
	GameConfig.DEVICE_BOT,
	GameConfig.DEVICE_EMPTY,
	GameConfig.DEVICE_EMPTY,
]
var _slot_wins: Array[int] = [0, 0, 0, 0]
var _active_players_by_slot: Dictionary = {}
var _hud_cards: Array[Dictionary] = []
var _lobby_slot_widgets: Array[Dictionary] = []

var _selected_map_index := 0
var _current_map: Node2D = null
var _round_number := 1
var _match_active := false
var _round_over := false


func _ready() -> void:
	randomize()
	GameConfig.reset_time_scale()

	if powerup_timer:
		powerup_timer.wait_time = powerup_spawn_interval
		powerup_timer.timeout.connect(_spawn_random_powerup)

	_setup_lobby_defaults()
	_build_lobby_slot_cards()
	_build_hud_cards()
	_wire_buttons()
	_load_map(_selected_map_index)
	_show_lobby()


func _setup_lobby_defaults() -> void:
	_slot_devices = [
		GameConfig.DEVICE_KEYBOARD,
		GameConfig.DEVICE_EMPTY,
		GameConfig.DEVICE_EMPTY,
		GameConfig.DEVICE_EMPTY,
	]
	var pads := Input.get_connected_joypads()
	var next_slot := 1
	for pad_id in pads:
		if next_slot >= GameConfig.MAX_PLAYERS:
			break
		_slot_devices[next_slot] = pad_id
		next_slot += 1

	# Ensure at least 2 participants ready by default when no controllers are connected
	if next_slot == 1:
		_slot_devices[1] = GameConfig.DEVICE_BOT


func _wire_buttons() -> void:
	if prev_map_btn:
		prev_map_btn.pressed.connect(func() -> void: _cycle_map(-1))
		_attach_button_juice(prev_map_btn)
	if next_map_btn:
		next_map_btn.pressed.connect(func() -> void: _cycle_map(1))
		_attach_button_juice(next_map_btn)
	if start_match_btn:
		start_match_btn.pressed.connect(_start_new_match)
		_attach_button_juice(start_match_btn)
	if rematch_btn:
		rematch_btn.pressed.connect(_on_rematch_pressed)
		_attach_button_juice(rematch_btn)
	if change_map_btn:
		change_map_btn.pressed.connect(_show_lobby)
		_attach_button_juice(change_map_btn)


func _attach_button_juice(btn: Button) -> void:
	if btn == null:
		return
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.pivot_offset = btn.size * 0.5
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			_tween_control_scale(btn, Vector2(1.05, 1.05), 0.1)
	)
	btn.mouse_exited.connect(func() -> void:
		_tween_control_scale(btn, Vector2.ONE, 0.1)
	)
	btn.button_down.connect(func() -> void:
		if not btn.disabled:
			_tween_control_scale(btn, Vector2(0.95, 0.95), 0.06)
	)
	btn.button_up.connect(func() -> void:
		_tween_control_scale(btn, Vector2(1.05, 1.05) if btn.is_hovered() else Vector2.ONE, 0.08)
	)


func _tween_control_scale(ctrl: Control, target: Vector2, duration: float) -> void:
	var tw := ctrl.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", target, duration)


func _build_lobby_slot_cards() -> void:
	_lobby_slot_widgets.clear()
	if slots_row == null:
		return
	for child in slots_row.get_children():
		child.queue_free()

	for slot in range(GameConfig.MAX_PLAYERS):
		var color := GameConfig.PLAYER_COLORS[slot]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.11, 0.14, 0.21, 0.96)
		style.border_color = color
		style.set_border_width_all(2)
		style.set_corner_radius_all(5)
		style.set_content_margin_all(8)
		card.add_theme_stylebox_override("panel", style)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 5)
		card.add_child(vbox)

		var title := Label.new()
		title.text = "P%d %s" % [slot + 1, GameConfig.PLAYER_NAMES[slot].to_upper()]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color", color)
		vbox.add_child(title)

		var dev_label := Label.new()
		dev_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dev_label.add_theme_font_size_override("font_size", 13)
		vbox.add_child(dev_label)

		var toggle_btn := Button.new()
		toggle_btn.text = "Toggle"
		toggle_btn.add_theme_font_size_override("font_size", 12)
		var captured_slot := slot
		toggle_btn.pressed.connect(func() -> void: _cycle_slot_device(captured_slot))
		_attach_button_juice(toggle_btn)
		vbox.add_child(toggle_btn)

		slots_row.add_child(card)
		_lobby_slot_widgets.append({
			"card": card,
			"device_label": dev_label,
			"toggle_btn": toggle_btn,
			"style": style,
			"color": color,
		})


func _build_hud_cards() -> void:
	_hud_cards.clear()
	if hud_cards_row == null:
		return
	for child in hud_cards_row.get_children():
		child.queue_free()

	for slot in range(GameConfig.MAX_PLAYERS):
		var color := GameConfig.PLAYER_COLORS[slot]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.07, 0.09, 0.15, 0.86)
		style.border_color = color
		style.set_border_width_all(2)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(6)
		card.add_theme_stylebox_override("panel", style)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		card.add_child(vbox)

		var top_row := HBoxContainer.new()
		vbox.add_child(top_row)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_color_override("font_color", color)
		name_lbl.add_theme_font_size_override("font_size", 12)
		top_row.add_child(name_lbl)

		var wins_lbl := Label.new()
		wins_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35, 1.0))
		wins_lbl.add_theme_font_size_override("font_size", 12)
		top_row.add_child(wins_lbl)

		var bottom_row := HBoxContainer.new()
		vbox.add_child(bottom_row)

		var hp_lbl := Label.new()
		hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp_lbl.add_theme_font_size_override("font_size", 13)
		bottom_row.add_child(hp_lbl)

		var shield_lbl := Label.new()
		shield_lbl.text = "SHIELD"
		shield_lbl.visible = false
		shield_lbl.add_theme_color_override("font_color", Color(0.4, 0.95, 1.0, 1.0))
		shield_lbl.add_theme_font_size_override("font_size", 11)
		bottom_row.add_child(shield_lbl)

		hud_cards_row.add_child(card)
		_hud_cards.append({
			"card": card,
			"name_lbl": name_lbl,
			"wins_lbl": wins_lbl,
			"hp_lbl": hp_lbl,
			"shield_lbl": shield_lbl,
		})


func _input(event: InputEvent) -> void:
	if lobby_root and lobby_root.visible:
		_handle_lobby_hotjoin(event)


func _handle_lobby_hotjoin(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		var dev := event.device
		if event.button_index == JOY_BUTTON_A or event.button_index == JOY_BUTTON_START:
			if not _is_device_assigned(dev):
				_assign_device_to_next_slot(dev)
			elif event.button_index == JOY_BUTTON_START and _active_participant_count() >= GameConfig.MIN_PLAYERS:
				_start_new_match()
		elif event.button_index == JOY_BUTTON_B:
			_remove_device_from_slots(dev)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			if _is_device_assigned(GameConfig.DEVICE_KEYBOARD):
				_remove_device_from_slots(GameConfig.DEVICE_KEYBOARD)
			else:
				_assign_device_to_next_slot(GameConfig.DEVICE_KEYBOARD)


func _is_device_assigned(device_id: int) -> bool:
	return _slot_devices.has(device_id)


func _assign_device_to_next_slot(device_id: int) -> void:
	# Prefer empty slot first, otherwise replace an AI Bot slot
	for i in range(GameConfig.MAX_PLAYERS):
		if _slot_devices[i] == GameConfig.DEVICE_EMPTY:
			_slot_devices[i] = device_id
			_refresh_lobby_ui()
			GameConfig.play_sfx(&"shield", 1.15)
			return
	for i in range(GameConfig.MAX_PLAYERS):
		if _slot_devices[i] == GameConfig.DEVICE_BOT:
			_slot_devices[i] = device_id
			_refresh_lobby_ui()
			GameConfig.play_sfx(&"shield", 1.15)
			return


func _remove_device_from_slots(device_id: int) -> void:
	for i in range(GameConfig.MAX_PLAYERS):
		if _slot_devices[i] == device_id:
			_slot_devices[i] = GameConfig.DEVICE_EMPTY
			_refresh_lobby_ui()
			GameConfig.play_sfx(&"dash", 0.9)
			return


func _cycle_slot_device(slot: int) -> void:
	var current := _slot_devices[slot]
	if current == GameConfig.DEVICE_EMPTY:
		if not _is_device_assigned(GameConfig.DEVICE_KEYBOARD):
			_slot_devices[slot] = GameConfig.DEVICE_KEYBOARD
		else:
			_slot_devices[slot] = GameConfig.DEVICE_BOT
	elif current == GameConfig.DEVICE_KEYBOARD:
		_slot_devices[slot] = GameConfig.DEVICE_BOT
	elif current == GameConfig.DEVICE_BOT:
		_slot_devices[slot] = GameConfig.DEVICE_EMPTY
	else:
		# Connected controller -> switch to Bot or Empty
		_slot_devices[slot] = GameConfig.DEVICE_BOT
	_refresh_lobby_ui()


func _refresh_lobby_ui() -> void:
	for i in range(mini(_lobby_slot_widgets.size(), GameConfig.MAX_PLAYERS)):
		var dev := _slot_devices[i]
		var w: Dictionary = _lobby_slot_widgets[i]
		var dev_lbl: Label = w.device_label
		var btn: Button = w.toggle_btn
		var style: StyleBoxFlat = w.style
		var base_color: Color = w.color

		dev_lbl.text = GameConfig.device_label(dev)
		if dev == GameConfig.DEVICE_EMPTY:
			style.border_color = Color(base_color.r, base_color.g, base_color.b, 0.3)
			dev_lbl.modulate = Color(0.6, 0.65, 0.75, 0.8)
			btn.text = "+ Join / Bot"
		else:
			style.border_color = base_color
			dev_lbl.modulate = Color.WHITE
			btn.text = "Cycle / Leave"

	var count := _active_participant_count()
	if start_match_btn:
		start_match_btn.disabled = count < GameConfig.MIN_PLAYERS
		start_match_btn.text = "Start Arena Match (%d Players)" % count if count >= GameConfig.MIN_PLAYERS else "Need at least 2 Players"
	if lobby_hint_label:
		lobby_hint_label.text = "Press [A] on a controller or [Space] for Keyboard to join/leave  •  %d connected pad(s)" % Input.get_connected_joypads().size()


func _active_participant_count() -> int:
	var count := 0
	for dev in _slot_devices:
		if dev != GameConfig.DEVICE_EMPTY:
			count += 1
	return count


func _cycle_map(step: int) -> void:
	_selected_map_index = posmod(_selected_map_index + step, GameConfig.MAPS.size())
	_load_map(_selected_map_index)
	_refresh_map_ui()
	GameConfig.play_sfx(&"bounce", 1.1)


func _refresh_map_ui() -> void:
	var info: Dictionary = GameConfig.MAPS[_selected_map_index]
	if map_name_label:
		map_name_label.text = info.name
	if map_desc_label:
		map_desc_label.text = info.subtitle


func _load_map(index: int) -> void:
	if _current_map and is_instance_valid(_current_map):
		_current_map.queue_free()
		_current_map = null

	var info: Dictionary = GameConfig.MAPS[index % GameConfig.MAPS.size()]
	var packed := load(info.path) as PackedScene
	if packed == null:
		push_warning("Failed to load map scene at '%s'" % info.path)
		return
	_current_map = packed.instantiate() as Node2D
	if map_container and _current_map:
		map_container.add_child(_current_map)
	_refresh_map_ui()


func _show_lobby() -> void:
	GameConfig.reset_time_scale()
	_match_active = false
	_round_over = false
	if powerup_timer:
		powerup_timer.stop()
	_clear_arena_entities()
	if lobby_root:
		lobby_root.visible = true
	if hud_root:
		hud_root.visible = false
	if round_banner:
		round_banner.visible = false
	_refresh_map_ui()
	_refresh_lobby_ui()


func _start_new_match() -> void:
	if _active_participant_count() < GameConfig.MIN_PLAYERS:
		return
	_slot_wins = [0, 0, 0, 0]
	_round_number = 1
	_start_round()


func _start_round() -> void:
	GameConfig.reset_time_scale()
	_clear_arena_entities()
	_load_map(_selected_map_index)

	_match_active = true
	_round_over = false

	if lobby_root:
		lobby_root.visible = false
	if round_banner:
		round_banner.visible = false
	if hud_root:
		hud_root.visible = true

	var spawn_positions: Array[Vector2] = [
		Vector2(112.0, 90.0),
		Vector2(848.0, 90.0),
		Vector2(112.0, 450.0),
		Vector2(848.0, 450.0),
	]
	if _current_map and _current_map.has_method("get_spawn_positions"):
		spawn_positions = _current_map.call("get_spawn_positions")

	_active_players_by_slot.clear()
	for slot in range(GameConfig.MAX_PLAYERS):
		var dev := _slot_devices[slot]
		if dev == GameConfig.DEVICE_EMPTY:
			continue
		var player := PlayerScene.instantiate()
		player.name = "Player_%d" % slot
		var pos := spawn_positions[slot % spawn_positions.size()]
		var color := GameConfig.PLAYER_COLORS[slot]
		var label := GameConfig.PLAYER_NAMES[slot]
		if players_root:
			players_root.add_child(player)
		player.setup(slot, dev, color, label, pos)
		player.health_changed.connect(_on_player_health_changed)
		player.shield_changed.connect(_on_player_shield_changed)
		player.eliminated.connect(_on_player_eliminated)
		_active_players_by_slot[slot] = player

	_refresh_hud_all()
	_spawn_random_powerup()
	if powerup_timer:
		powerup_timer.start()


func _refresh_hud_all() -> void:
	var info: Dictionary = GameConfig.MAPS[_selected_map_index]
	if hud_map_badge:
		hud_map_badge.text = "%s  •  Round %d  (First to %d)" % [info.name, _round_number, GameConfig.ROUNDS_TO_WIN]

	for slot in range(mini(_hud_cards.size(), GameConfig.MAX_PLAYERS)):
		var card_dict: Dictionary = _hud_cards[slot]
		var card: Control = card_dict.card
		if not _active_players_by_slot.has(slot):
			card.visible = false
			continue
		card.visible = true
		var p: Node2D = _active_players_by_slot[slot]
		var name_lbl: Label = card_dict.name_lbl
		var wins_lbl: Label = card_dict.wins_lbl
		var hp_lbl: Label = card_dict.hp_lbl
		var shield_lbl: Label = card_dict.shield_lbl

		name_lbl.text = "P%d %s (%s)" % [slot + 1, GameConfig.PLAYER_NAMES[slot], GameConfig.device_label(_slot_devices[slot])]
		wins_lbl.text = _format_stars(_slot_wins[slot], GameConfig.ROUNDS_TO_WIN)
		hp_lbl.text = _format_hearts(int(p.get("health")), int(p.get("max_health")))
		shield_lbl.visible = bool(p.get("has_shield"))


func _format_hearts(hp: int, max_hp: int) -> String:
	var s := ""
	for i in range(max_hp):
		s += "♥ " if i < hp else "♡ "
	return s.strip_edges()


func _format_stars(wins: int, goal: int) -> String:
	var s := ""
	for i in range(goal):
		s += "★" if i < wins else "☆"
	return s


func _on_player_health_changed(_player: Node2D, _hp: int, _max_hp: int) -> void:
	_refresh_hud_all()


func _on_player_shield_changed(_player: Node2D, _active: bool) -> void:
	_refresh_hud_all()


func _on_player_eliminated(_player: Node2D) -> void:
	_refresh_hud_all()
	if _round_over or not _match_active:
		return

	var living: Array[Node2D] = []
	for p in _active_players_by_slot.values():
		if is_instance_valid(p) and p.get("is_alive") == true:
			living.append(p)

	if living.size() <= 1:
		_finish_round(living[0] if living.size() == 1 else null)


func _finish_round(winner: Node2D) -> void:
	_round_over = true
	if powerup_timer:
		powerup_timer.stop()

	var is_champion := false
	var winner_color := Color.WHITE
	var winner_name := "Draw"

	if winner != null:
		var slot := int(winner.get("player_slot"))
		_slot_wins[slot] += 1
		winner_color = GameConfig.PLAYER_COLORS[slot]
		winner_name = "P%d %s" % [slot + 1, GameConfig.PLAYER_NAMES[slot]]
		is_champion = _slot_wins[slot] >= GameConfig.ROUNDS_TO_WIN
		_refresh_hud_all()

	GameConfig.play_sfx(&"win")

	await get_tree().create_timer(0.65, true, false, true).timeout
	if not _match_active:
		return

	if banner_title_label:
		if winner == null:
			banner_title_label.text = "ROUND DRAW!"
		elif is_champion:
			banner_title_label.text = "%s IS ARENA CHAMPION!" % winner_name.to_upper()
		else:
			banner_title_label.text = "%s WINS ROUND %d!" % [winner_name.to_upper(), _round_number]
		banner_title_label.add_theme_color_override("font_color", winner_color)

	if banner_sub_label:
		banner_sub_label.text = "Match complete! Rematch or switch arena." if is_champion else "Ready for the next round?"
	if rematch_btn:
		rematch_btn.text = "Play Again (Rematch)" if is_champion else "Next Round"

	if round_banner:
		round_banner.visible = true
		round_banner.modulate.a = 0.0
		var tw := round_banner.create_tween()
		tw.tween_property(round_banner, "modulate:a", 1.0, 0.22)


func _on_rematch_pressed() -> void:
	var champion_reached := false
	for w in _slot_wins:
		if w >= GameConfig.ROUNDS_TO_WIN:
			champion_reached = true
			break

	if champion_reached:
		_slot_wins = [0, 0, 0, 0]
		_round_number = 1
	else:
		_round_number += 1

	if auto_rotate_check and auto_rotate_check.button_pressed:
		_selected_map_index = (_selected_map_index + 1) % GameConfig.MAPS.size()

	_start_round()


func request_shot(shooter: Node2D, start: Vector2, direction: Vector2, color: Color, charge_ratio: float = 0.0) -> void:
	if direction.is_zero_approx() or shooter == null or arrows_root == null:
		return
	var arrow := ArrowScene.instantiate()
	arrow.name = "Arrow_%d" % arrows_root.get_child_count()
	arrows_root.add_child(arrow)
	arrow.setup(start, direction, shooter, color, charge_ratio)


func _spawn_random_powerup() -> void:
	if not _match_active or _round_over or powerups_root == null:
		return
	if powerups_root.get_child_count() >= max_powerups:
		return
	var pos := Vector2(480.0, 270.0)
	if _current_map and _current_map.has_method("get_random_floor_position"):
		pos = _current_map.call("get_random_floor_position", 1)
	var powerup := PowerupScene.instantiate()
	powerup.name = "Powerup_%d" % powerups_root.get_child_count()
	powerup.position = pos
	powerups_root.add_child(powerup)


func shake_camera(intensity: float, duration: float = 0.12) -> void:
	if camera and camera.has_method("shake"):
		camera.call("shake", intensity, duration)


func _clear_arena_entities() -> void:
	for container in [players_root, arrows_root, powerups_root]:
		if container == null:
			continue
		for node in container.get_children():
			node.queue_free()
