extends Node2D

const PlayerScene := preload("res://player.tscn")
const ArrowScene := preload("res://arrow.tscn")
const PowerupScene := preload("res://powerup.tscn")
const PowerupsSheet := preload("res://assets/powerups.png")
const BlobSheet := preload("res://assets/pink-blob.png")
const BowTex := preload("res://assets/bow.png")

@export var max_powerups := 3
@export var powerup_spawn_interval := 6.5

@onready var map_container: Node2D = GameConfig.get_node_safe(self, "MapContainer", "Main")
@onready var players_root: Node2D = GameConfig.get_node_safe(self, "Players", "Main")
@onready var arrows_root: Node2D = GameConfig.get_node_safe(self, "Arrows", "Main")
@onready var powerups_root: Node2D = GameConfig.get_node_safe(self, "Powerups", "Main")
@onready var powerup_timer: Timer = GameConfig.get_node_safe(self, "PowerupTimer", "Main")
@onready var camera: Camera2D = GameConfig.get_node_safe(self, "ArenaCamera", "Main")

@onready var home_screen: Control = GameConfig.get_node_safe(self, "UI/HomeScreen", "Main")
@onready var play_mode_screen: Control = GameConfig.get_node_safe(self, "UI/PlayModeScreen", "Main")
@onready var host_lobby: Control = GameConfig.get_node_safe(self, "UI/HostLobby", "Main")
@onready var names_screen: Control = GameConfig.get_node_safe(self, "UI/NamesScreen", "Main")
@onready var settings_root: Control = GameConfig.get_node_safe(self, "UI/Settings", "Main")
@onready var hud_root: Control = GameConfig.get_node_safe(self, "UI/HUD", "Main")
@onready var round_banner: Control = GameConfig.get_node_safe(self, "UI/RoundBanner", "Main")
@onready var pause_menu: Control = GameConfig.get_node_safe(self, "UI/PauseMenu", "Main")

# Home Screen
@onready var quick_help_btn: Button = GameConfig.get_node_safe(self, "UI/HomeScreen/QuickHelpBtn", "Main")
@onready var play_btn: Button = GameConfig.get_node_safe(self, "UI/HomeScreen/CenterBox/PlayBtn", "Main")
@onready var home_names_btn: Button = GameConfig.get_node_safe(self, "UI/HomeScreen/CenterBox/NamesBtn", "Main")
@onready var home_settings_btn: Button = GameConfig.get_node_safe(self, "UI/HomeScreen/CenterBox/SettingsBtn", "Main")
@onready var home_controls_btn: Button = GameConfig.get_node_safe(self, "UI/HomeScreen/CenterBox/ControlsBtn", "Main")
@onready var leave_btn: Button = GameConfig.get_node_safe(self, "UI/HomeScreen/CenterBox/LeaveBtn", "Main")

# Play Mode (Host / Join)
@onready var host_btn: Button = GameConfig.get_node_safe(self, "UI/PlayModeScreen/Panel/VBox/HostBtn", "Main")
@onready var address_input: LineEdit = GameConfig.get_node_safe(self, "UI/PlayModeScreen/Panel/VBox/JoinRow/AddressInput", "Main")
@onready var port_input: SpinBox = GameConfig.get_node_safe(self, "UI/PlayModeScreen/Panel/VBox/JoinRow/PortInput", "Main")
@onready var join_btn: Button = GameConfig.get_node_safe(self, "UI/PlayModeScreen/Panel/VBox/JoinRow/JoinBtn", "Main")
@onready var net_status_label: Label = GameConfig.get_node_safe(self, "UI/PlayModeScreen/Panel/VBox/NetStatus", "Main")
@onready var play_back_btn: Button = GameConfig.get_node_safe(self, "UI/PlayModeScreen/Panel/VBox/BackBtn", "Main")

# Host Lobby (4-Slot Bopl Tabs)
@onready var lobby_title_label: Label = GameConfig.get_node_safe(self, "UI/HostLobby/Title", "Main")
@onready var slots_row: HBoxContainer = GameConfig.get_node_safe(self, "UI/HostLobby/MainCol/SlotsRow", "Main")
@onready var lobby_hint_label: Label = GameConfig.get_node_safe(self, "UI/HostLobby/MainCol/LobbyHint", "Main")
@onready var start_match_btn: Button = GameConfig.get_node_safe(self, "UI/HostLobby/MainCol/ActionRow/StartMatch", "Main")
@onready var lobby_names_btn: Button = GameConfig.get_node_safe(self, "UI/HostLobby/MainCol/ActionRow/EditNamesBtn", "Main")
@onready var lobby_back_btn: Button = GameConfig.get_node_safe(self, "UI/HostLobby/MainCol/ActionRow/BackBtn", "Main")

# Player Names Screen
@onready var names_rows_box: VBoxContainer = GameConfig.get_node_safe(self, "UI/NamesScreen/Panel/VBox/NameRows", "Main")
@onready var randomize_names_btn: Button = GameConfig.get_node_safe(self, "UI/NamesScreen/Panel/VBox/Buttons/RandomizeBtn", "Main")
@onready var names_done_btn: Button = GameConfig.get_node_safe(self, "UI/NamesScreen/Panel/VBox/Buttons/DoneBtn", "Main")

# Compact Corner Bopl HUD
@onready var hud_map_badge: Label = GameConfig.get_node_safe(self, "UI/HUD/MapBadge", "Main")
@onready var hud_corners: Array[Control] = [
	GameConfig.get_node_safe(self, "UI/HUD/Corner0", "Main") as Control,
	GameConfig.get_node_safe(self, "UI/HUD/Corner1", "Main") as Control,
	GameConfig.get_node_safe(self, "UI/HUD/Corner2", "Main") as Control,
	GameConfig.get_node_safe(self, "UI/HUD/Corner3", "Main") as Control,
]

# Round Banner
@onready var banner_title_label: Label = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/WinnerTitle", "Main")
@onready var banner_sub_label: Label = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/WinnerSub", "Main")
@onready var rematch_btn: Button = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/Buttons/Rematch", "Main")
@onready var change_map_btn: Button = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/Buttons/ChangeMap", "Main")
@onready var round_home_btn: Button = GameConfig.get_node_safe(self, "UI/RoundBanner/Panel/VBox/Buttons/HomeBtn", "Main")

# Pause Menu
@onready var resume_btn: Button = GameConfig.get_node_safe(self, "UI/PauseMenu/Panel/VBox/ResumeBtn", "Main")
@onready var restart_round_btn: Button = GameConfig.get_node_safe(self, "UI/PauseMenu/Panel/VBox/RestartBtn", "Main")
@onready var pause_settings_btn: Button = GameConfig.get_node_safe(self, "UI/PauseMenu/Panel/VBox/PauseSettingsBtn", "Main")
@onready var pause_home_btn: Button = GameConfig.get_node_safe(self, "UI/PauseMenu/Panel/VBox/HomeBtn", "Main")

# Settings
@onready var settings_tabs: TabContainer = GameConfig.get_node_safe(self, "UI/Settings/Panel/VBox/Tabs", "Main")
@onready var volume_slider: HSlider = GameConfig.get_node_safe(self, "UI/Settings/Panel/VBox/Tabs/Audio & Video/VolumeRow/VolumeSlider", "Main")
@onready var sfx_check: CheckBox = GameConfig.get_node_safe(self, "UI/Settings/Panel/VBox/Tabs/Audio & Video/SfxCheck", "Main")
@onready var shake_check: CheckBox = GameConfig.get_node_safe(self, "UI/Settings/Panel/VBox/Tabs/Audio & Video/ShakeCheck", "Main")
@onready var shake_slider: HSlider = GameConfig.get_node_safe(self, "UI/Settings/Panel/VBox/Tabs/Audio & Video/ShakeRow/ShakeSlider", "Main")
@onready var fullscreen_check: CheckBox = GameConfig.get_node_safe(self, "UI/Settings/Panel/VBox/Tabs/Audio & Video/FullscreenCheck", "Main")
@onready var settings_back_btn: Button = GameConfig.get_node_safe(self, "UI/Settings/Panel/VBox/BackBtn", "Main")

var _slot_devices: Array[int] = [
	GameConfig.DEVICE_KEYBOARD,
	GameConfig.DEVICE_BOT,
	GameConfig.DEVICE_EMPTY,
	GameConfig.DEVICE_EMPTY,
]
var _slot_peers: Array[int] = [1, 1, 1, 1]
var _slot_wins: Array[int] = [0, 0, 0, 0]
var _active_players_by_slot: Dictionary = {}
var _hud_card_labels: Array[Dictionary] = []
var _lobby_slot_widgets: Array[Dictionary] = []
var _name_inputs: Array[LineEdit] = []

var _selected_map_index := 0
var _current_map: Node2D = null
var _round_number := 1
var _match_active := false
var _round_over := false
var _can_advance_round := false
var _names_return_target := "home"
var _settings_return_target := "home"
var _next_arrow_id := 0
var _next_powerup_id := 0

# Map rotation: a shuffled bag prevents immediate repeats while still cycling
# through the full pool every match.
var _map_bag: Array[int] = []
var _name_callout_active := false
var _name_callout_token := 0
var _hud_poll_timer := 0.0
var _start_callout: Label = null
var _combat_callout: Label = null
var _combat_callout_timer := 0.0
var _combat_callout_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	GameConfig.reset_time_scale()

	if powerup_timer:
		powerup_timer.wait_time = powerup_spawn_interval
		powerup_timer.timeout.connect(_spawn_random_powerup)

	if port_input:
		port_input.value = GameConfig.DEFAULT_PORT

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

	_setup_lobby_defaults()
	_build_lobby_slot_cards()
	_build_name_editor_rows()
	_build_compact_hud_cards()
	_ensure_hud_callouts()
	_wire_buttons()
	_wire_settings()
	_shuffle_map_bag()
	_load_map(_selected_map_index)
	_show_home()


func _process(delta: float) -> void:
	if _combat_callout_timer > 0.0:
		_combat_callout_timer = maxf(_combat_callout_timer - delta, 0.0)
		if _combat_callout_timer <= 0.0 and _combat_callout:
			if _combat_callout_tween and _combat_callout_tween.is_valid():
				_combat_callout_tween.kill()
			_combat_callout_tween = _combat_callout.create_tween()
			_combat_callout_tween.tween_property(_combat_callout, "modulate:a", 0.0, 0.18)

	if hud_root and hud_root.visible and _match_active:
		_hud_poll_timer += delta
		if _hud_poll_timer >= 0.1:
			_hud_poll_timer = 0.0
			_refresh_hud_all()


func _setup_lobby_defaults() -> void:
	_slot_devices = [
		GameConfig.DEVICE_KEYBOARD,
		GameConfig.DEVICE_EMPTY,
		GameConfig.DEVICE_EMPTY,
		GameConfig.DEVICE_EMPTY,
	]
	_slot_peers = [1, 1, 1, 1]
	var pads := Input.get_connected_joypads()
	var next_slot := 1
	for pad_id in pads:
		if next_slot >= GameConfig.MAX_PLAYERS:
			break
		_slot_devices[next_slot] = pad_id
		next_slot += 1
	if next_slot == 1:
		_slot_devices[1] = GameConfig.DEVICE_BOT


func _wire_buttons() -> void:
	for btn in [
		quick_help_btn, play_btn, home_names_btn, home_settings_btn, home_controls_btn, leave_btn,
		host_btn, join_btn, play_back_btn, start_match_btn, lobby_names_btn,
		lobby_back_btn, randomize_names_btn, names_done_btn, settings_back_btn,
		rematch_btn, change_map_btn, round_home_btn, resume_btn, restart_round_btn, pause_settings_btn, pause_home_btn
	]:
		_attach_button_juice(btn)

	if quick_help_btn:
		quick_help_btn.pressed.connect(func() -> void: _open_settings("home", 1))
	if play_btn:
		play_btn.pressed.connect(_show_play_mode)
	if home_names_btn:
		home_names_btn.pressed.connect(func() -> void: _open_names_screen("home"))
	if home_settings_btn:
		home_settings_btn.pressed.connect(func() -> void: _open_settings("home", 0))
	if home_controls_btn:
		home_controls_btn.pressed.connect(func() -> void: _open_settings("home", 1))
	if leave_btn:
		leave_btn.pressed.connect(_on_leave_pressed)
	if host_btn:
		host_btn.pressed.connect(_on_host_pressed)
	if join_btn:
		join_btn.pressed.connect(_on_join_pressed)
	if play_back_btn:
		play_back_btn.pressed.connect(_show_home)
	if start_match_btn:
		start_match_btn.pressed.connect(_start_new_match)
	if lobby_names_btn:
		lobby_names_btn.pressed.connect(func() -> void: _open_names_screen("lobby"))
	if lobby_back_btn:
		lobby_back_btn.pressed.connect(_leave_lobby_to_play_mode)
	if randomize_names_btn:
		randomize_names_btn.pressed.connect(_randomize_all_names)
	if names_done_btn:
		names_done_btn.pressed.connect(_save_and_close_names)
	if settings_back_btn:
		settings_back_btn.pressed.connect(_close_settings)
	if rematch_btn:
		rematch_btn.pressed.connect(_on_rematch_pressed)
	if change_map_btn:
		change_map_btn.pressed.connect(_return_to_lobby)
	if round_home_btn:
		round_home_btn.pressed.connect(_show_home)
	if resume_btn:
		resume_btn.pressed.connect(func() -> void: _set_paused(false))
	if restart_round_btn:
		restart_round_btn.pressed.connect(_on_restart_round_pressed)
	if pause_settings_btn:
		pause_settings_btn.pressed.connect(func() -> void: _open_settings("pause"))
	if pause_home_btn:
		pause_home_btn.pressed.connect(_show_home)


func _wire_settings() -> void:
	if volume_slider:
		volume_slider.value = GameConfig.master_volume
		volume_slider.value_changed.connect(func(v: float) -> void:
			GameConfig.master_volume = v
			GameConfig.apply_settings()
		)
	if sfx_check:
		sfx_check.button_pressed = GameConfig.sfx_enabled
		sfx_check.toggled.connect(func(on: bool) -> void:
			GameConfig.sfx_enabled = on
		)
	if shake_check:
		shake_check.button_pressed = GameConfig.screen_shake_enabled
		shake_check.toggled.connect(func(on: bool) -> void:
			GameConfig.screen_shake_enabled = on
		)
	if shake_slider:
		shake_slider.value = GameConfig.screen_shake_scale
		shake_slider.value_changed.connect(func(v: float) -> void:
			GameConfig.screen_shake_scale = v
		)
	if fullscreen_check:
		fullscreen_check.button_pressed = GameConfig.fullscreen_enabled
		fullscreen_check.toggled.connect(func(on: bool) -> void:
			GameConfig.fullscreen_enabled = on
			GameConfig.apply_settings()
		)


func _attach_button_juice(btn: Button) -> void:
	if btn == null:
		return
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.pivot_offset = btn.size * 0.5
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			_tween_control_scale(btn, Vector2(1.05, 1.05), 0.08)
	)
	btn.mouse_exited.connect(func() -> void:
		_tween_control_scale(btn, Vector2.ONE, 0.08)
	)
	btn.button_down.connect(func() -> void:
		if not btn.disabled:
			_tween_control_scale(btn, Vector2(0.95, 0.95), 0.05)
	)
	btn.button_up.connect(func() -> void:
		_tween_control_scale(btn, Vector2(1.05, 1.05) if btn.is_hovered() else Vector2.ONE, 0.07)
	)


func _tween_control_scale(ctrl: Control, target: Vector2, duration: float) -> void:
	var tw := ctrl.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", target, duration)


func _pop_control(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(1.12, 0.9)
	var tw := ctrl.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.2)


func _ensure_hud_callouts() -> void:
	if hud_root == null:
		return
	if _start_callout == null:
		_start_callout = Label.new()
		_start_callout.name = "StartCallout"
		_start_callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_start_callout.anchor_left = 0.5
		_start_callout.anchor_right = 0.5
		_start_callout.offset_left = -280.0
		_start_callout.offset_right = 280.0
		_start_callout.offset_top = 50.0
		_start_callout.offset_bottom = 90.0
		_start_callout.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_start_callout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_start_callout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_start_callout.add_theme_font_size_override("font_size", 18)
		_start_callout.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45, 1.0))
		_start_callout.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12, 0.95))
		_start_callout.add_theme_constant_override("outline_size", 5)
		_start_callout.visible = false
		hud_root.add_child(_start_callout)

	if _combat_callout == null:
		_combat_callout = Label.new()
		_combat_callout.name = "CombatCallout"
		_combat_callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_combat_callout.anchor_left = 0.5
		_combat_callout.anchor_top = 0.5
		_combat_callout.anchor_right = 0.5
		_combat_callout.anchor_bottom = 0.5
		_combat_callout.offset_left = -320.0
		_combat_callout.offset_top = -105.0
		_combat_callout.offset_right = 320.0
		_combat_callout.offset_bottom = -62.0
		_combat_callout.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_combat_callout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_combat_callout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_combat_callout.add_theme_font_size_override("font_size", 22)
		_combat_callout.add_theme_color_override("font_color", Color(0.55, 1.0, 0.80, 1.0))
		_combat_callout.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 0.98))
		_combat_callout.add_theme_constant_override("outline_size", 6)
		_combat_callout.visible = false
		hud_root.add_child(_combat_callout)


func _show_start_callout() -> void:
	_ensure_hud_callouts()
	if _start_callout == null:
		return
	var parts: Array[String] = []
	for slot in range(GameConfig.MAX_PLAYERS):
		if _active_players_by_slot.has(slot):
			parts.append("P%d  %s" % [slot + 1, GameConfig.get_slot_name(slot)])
	_start_callout.text = "MATCH START!\n" + "   •   ".join(parts)
	_start_callout.modulate.a = 0.0
	_start_callout.visible = true
	var tw := _start_callout.create_tween()
	tw.tween_property(_start_callout, "modulate:a", 1.0, 0.16)
	tw.tween_interval(1.05)
	tw.tween_property(_start_callout, "modulate:a", 0.0, 0.28)
	tw.tween_callback(func() -> void:
		if _start_callout:
			_start_callout.visible = false
	)


func notify_combat_feedback(_text: String, _tint: Color = Color("#8cf5c2")) -> void:
	if _combat_callout:
		_combat_callout.visible = false


func _begin_name_callout() -> void:
	_name_callout_token += 1
	var token := _name_callout_token
	_name_callout_active = true
	_show_start_callout()
	for p in _active_players_by_slot.values():
		if is_instance_valid(p) and p.has_method("set_name_tag_visible"):
			p.call("set_name_tag_visible", true)
	_refresh_hud_all()
	_end_name_callout_later(token)


func _end_name_callout_later(token: int) -> void:
	await get_tree().create_timer(1.55, true, false, true).timeout
	if token != _name_callout_token or not _match_active:
		return
	_name_callout_active = false
	for p in _active_players_by_slot.values():
		if is_instance_valid(p) and p.has_method("set_name_tag_visible"):
			p.call("set_name_tag_visible", false)
	_refresh_hud_all()


func _finish_name_callout_immediately() -> void:
	_name_callout_token += 1
	_name_callout_active = false
	for p in _active_players_by_slot.values():
		if is_instance_valid(p) and p.has_method("set_name_tag_visible"):
			p.call("set_name_tag_visible", false)
	if _start_callout:
		_start_callout.visible = false


func _hud_display_name(slot: int) -> String:
	if _name_callout_active:
		return GameConfig.get_slot_name(slot)
	return "P%d" % (slot + 1)


func _build_lobby_slot_cards() -> void:
	_lobby_slot_widgets.clear()
	if slots_row == null:
		return
	for child in slots_row.get_children():
		child.queue_free()

	for slot in range(GameConfig.MAX_PLAYERS):
		var color := GameConfig.PLAYER_COLORS[slot]
		var slot_root := VBoxContainer.new()
		slot_root.custom_minimum_size = Vector2(150, 315)
		slot_root.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_root.add_theme_constant_override("separation", 6)

		# 1. Joined tall vertical Bopl pill card
		var joined_box := VBoxContainer.new()
		joined_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		joined_box.alignment = BoxContainer.ALIGNMENT_CENTER
		joined_box.add_theme_constant_override("separation", 6)
		slot_root.add_child(joined_box)

		# Top input device pill
		var dev_pill := PanelContainer.new()
		dev_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var dp_style := StyleBoxFlat.new()
		dp_style.bg_color = color.darkened(0.32)
		dp_style.border_color = Color("#0F0D1E")
		dp_style.set_border_width_all(3)
		dp_style.set_corner_radius_all(18)
		dp_style.set_content_margin_all(4)
		dev_pill.add_theme_stylebox_override("panel", dp_style)
		joined_box.add_child(dev_pill)

		var dev_label := Label.new()
		dev_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dev_label.add_theme_font_size_override("font_size", 11)
		dev_pill.add_child(dev_label)

		# Tall vertical pill body
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(144, 246)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.border_color = Color("#0F0D1E")
		style.set_border_width_all(4)
		style.set_corner_radius_all(42)
		style.shadow_color = Color(0.04, 0.03, 0.10, 0.65)
		style.shadow_offset = Vector2(0, 5)
		style.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", style)
		joined_box.add_child(card)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 8)
		card.add_child(vbox)

		var title := Label.new()
		title.text = GameConfig.get_slot_name(slot)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color", Color("#0F0D1E"))
		title.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.45))
		title.add_theme_font_size_override("font_size", 14)
		vbox.add_child(title)

		# Kit icons row (Bow + Shield)
		var kit_row := HBoxContainer.new()
		kit_row.alignment = BoxContainer.ALIGNMENT_CENTER
		kit_row.add_theme_constant_override("separation", 8)
		vbox.add_child(kit_row)

		var bow_preview := TextureRect.new()
		bow_preview.custom_minimum_size = Vector2(28, 28)
		bow_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bow_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bow_preview.texture = BowTex
		kit_row.add_child(bow_preview)

		var shield_preview := TextureRect.new()
		shield_preview.custom_minimum_size = Vector2(24, 24)
		shield_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shield_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var shd_atlas := AtlasTexture.new()
		shd_atlas.atlas = PowerupsSheet
		shd_atlas.region = GameConfig.get_powerup_info(GameConfig.PowerupType.SHIELD).region
		shield_preview.texture = shd_atlas
		kit_row.add_child(shield_preview)

		# Mini grassy island + blob preview
		var island := VBoxContainer.new()
		island.alignment = BoxContainer.ALIGNMENT_END
		island.size_flags_vertical = Control.SIZE_EXPAND_FILL
		island.add_theme_constant_override("separation", 0)
		vbox.add_child(island)

		var blob_preview := TextureRect.new()
		blob_preview.custom_minimum_size = Vector2(52, 52)
		blob_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		blob_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var blob_atlas := AtlasTexture.new()
		blob_atlas.atlas = BlobSheet
		blob_atlas.region = Rect2(0, 0, 64, 64)
		blob_preview.texture = blob_atlas
		blob_preview.modulate = color.lightened(0.28)
		blob_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		island.add_child(blob_preview)

		var grass := ColorRect.new()
		grass.custom_minimum_size = Vector2(96, 12)
		grass.color = Color("#2EC4B6")
		grass.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		island.add_child(grass)

		var toggle_btn := Button.new()
		toggle_btn.text = "✓ READY"
		toggle_btn.add_theme_font_size_override("font_size", 11)
		var captured_slot := slot
		toggle_btn.pressed.connect(func() -> void: _cycle_slot_device(captured_slot))
		_attach_button_juice(toggle_btn)
		vbox.add_child(toggle_btn)

		# 2. Unjoined "CLICK TO JOIN!" rounded square button
		var join_card_btn := Button.new()
		join_card_btn.custom_minimum_size = Vector2(140, 140)
		join_card_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		join_card_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		join_card_btn.text = "CLICK TO\nJOIN!\n[A] / [SPACE]"
		join_card_btn.add_theme_font_size_override("font_size", 13)
		join_card_btn.pressed.connect(func() -> void: _cycle_slot_device(captured_slot))
		_attach_button_juice(join_card_btn)
		slot_root.add_child(join_card_btn)

		slots_row.add_child(slot_root)
		_lobby_slot_widgets.append({
			"root": slot_root,
			"joined_box": joined_box,
			"join_card_btn": join_card_btn,
			"card": card,
			"title_label": title,
			"device_label": dev_label,
			"toggle_btn": toggle_btn,
			"style": style,
			"color": color,
		})


func _build_name_editor_rows() -> void:
	_name_inputs.clear()
	if names_rows_box == null:
		return
	for child in names_rows_box.get_children():
		child.queue_free()

	for slot in range(GameConfig.MAX_PLAYERS):
		var color := GameConfig.PLAYER_COLORS[slot]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var badge := Label.new()
		badge.custom_minimum_size = Vector2(78, 0)
		badge.text = "Player %d" % (slot + 1)
		badge.add_theme_color_override("font_color", color)
		row.add_child(badge)

		var edit := LineEdit.new()
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.max_length = 14
		edit.placeholder_text = "Enter name..."
		edit.text = GameConfig.get_slot_name(slot)
		row.add_child(edit)

		var rnd_btn := Button.new()
		rnd_btn.custom_minimum_size = Vector2(82, 32)
		rnd_btn.text = "Random"
		var captured_edit := edit
		rnd_btn.pressed.connect(func() -> void:
			var used: Array[String] = []
			for inp in _name_inputs:
				used.append(inp.text.strip_edges())
			captured_edit.text = GameConfig.pick_random_name(used)
		)
		_attach_button_juice(rnd_btn)
		row.add_child(rnd_btn)

		names_rows_box.add_child(row)
		_name_inputs.append(edit)


func _build_compact_hud_cards() -> void:
	_hud_card_labels.clear()
	for slot in range(GameConfig.MAX_PLAYERS):
		var corner := hud_corners[slot]
		if corner == null:
			_hud_card_labels.append({})
			continue
		for child in corner.get_children():
			child.queue_free()

		var color := GameConfig.PLAYER_COLORS[slot]
		var panel := PanelContainer.new()
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.11, 0.23, 0.92)
		style.border_color = Color("#0F0D1E")
		style.set_border_width_all(2)
		style.set_corner_radius_all(9)
		style.shadow_color = Color(0.04, 0.03, 0.10, 0.85)
		style.shadow_offset = Vector2(0, 2)
		style.set_content_margin_all(4)
		panel.add_theme_stylebox_override("panel", style)
		corner.add_child(panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		panel.add_child(row)

		var pill := ColorRect.new()
		pill.custom_minimum_size = Vector2(5, 16)
		pill.color = color
		row.add_child(pill)

		var tag_lbl := Label.new()
		tag_lbl.text = GameConfig.get_slot_name(slot)
		tag_lbl.add_theme_color_override("font_color", color)
		tag_lbl.add_theme_font_size_override("font_size", 11)
		row.add_child(tag_lbl)

		var hp_lbl := Label.new()
		hp_lbl.add_theme_color_override("font_color", Color("#f8f9fc"))
		hp_lbl.add_theme_font_size_override("font_size", 11)
		row.add_child(hp_lbl)

		var ammo_lbl := Label.new()
		ammo_lbl.add_theme_color_override("font_color", Color("#FFB703"))
		ammo_lbl.add_theme_font_size_override("font_size", 10)
		row.add_child(ammo_lbl)

		var parry_lbl := Label.new()
		parry_lbl.add_theme_color_override("font_color", Color("#8cf5c2"))
		parry_lbl.add_theme_font_size_override("font_size", 8)
		parry_lbl.text = "P:RDY"
		row.add_child(parry_lbl)

		var item_icon := TextureRect.new()
		item_icon.custom_minimum_size = Vector2(16, 16)
		item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item_icon.visible = false
		var atlas := AtlasTexture.new()
		atlas.atlas = PowerupsSheet
		atlas.region = Rect2(0, 0, 16, 16)
		item_icon.texture = atlas
		row.add_child(item_icon)

		var wins_lbl := Label.new()
		wins_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		wins_lbl.add_theme_color_override("font_color", Color("#FFB703"))
		wins_lbl.add_theme_font_size_override("font_size", 10)
		row.add_child(wins_lbl)

		_hud_card_labels.append({
			"corner": corner,
			"tag_lbl": tag_lbl,
			"hp_lbl": hp_lbl,
			"ammo_lbl": ammo_lbl,
			"parry_lbl": parry_lbl,
			"item_icon": item_icon,
			"item_atlas": atlas,
			"wins_lbl": wins_lbl,
		})


func _hide_all_menus() -> void:
	for ctrl in [home_screen, play_mode_screen, host_lobby, names_screen, settings_root, hud_root, round_banner, pause_menu]:
		if ctrl:
			ctrl.visible = false


func _grab_default_focus(ctrl: Control) -> void:
	if is_instance_valid(ctrl) and ctrl.visible and ctrl.focus_mode != Control.FOCUS_NONE:
		ctrl.call_deferred("grab_focus")


func _release_ui_focus() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused:
		focused.release_focus()


func _show_home() -> void:
	get_tree().paused = false
	GameConfig.gameplay_input_enabled = false
	GameConfig.reset_time_scale()
	_stop_network()
	_match_active = false
	_round_over = false
	_can_advance_round = false
	_finish_name_callout_immediately()
	if _combat_callout:
		_combat_callout.visible = false
	if powerup_timer:
		powerup_timer.stop()
	_clear_arena_entities()
	_hide_all_menus()
	if home_screen:
		home_screen.visible = true
	_grab_default_focus(play_btn)


func _on_leave_pressed() -> void:
	GameConfig.gameplay_input_enabled = false
	GameConfig.reset_time_scale()
	get_tree().paused = false
	_stop_network()
	_finish_name_callout_immediately()
	print("Leaving UnHappy — quitting application.")
	get_tree().quit()


func _show_play_mode() -> void:
	GameConfig.gameplay_input_enabled = false
	_hide_all_menus()
	if play_mode_screen:
		play_mode_screen.visible = true
	if net_status_label:
		net_status_label.text = "Default port %d • Host a match or enter IP + Port" % GameConfig.DEFAULT_PORT
	_grab_default_focus(host_btn)


func _open_names_screen(return_to: String) -> void:
	GameConfig.gameplay_input_enabled = false
	_names_return_target = return_to
	for i in range(mini(_name_inputs.size(), GameConfig.MAX_PLAYERS)):
		_name_inputs[i].text = GameConfig.get_slot_name(i)
	_hide_all_menus()
	if names_screen:
		names_screen.visible = true
	GameConfig.play_sfx(&"bounce", 1.1)
	_grab_default_focus(randomize_names_btn)


func _randomize_all_names() -> void:
	var used: Array[String] = []
	for i in range(_name_inputs.size()):
		var picked := GameConfig.pick_random_name(used)
		used.append(picked)
		_name_inputs[i].text = picked
	GameConfig.play_sfx(&"bounce", 1.2)


func _save_and_close_names() -> void:
	for i in range(mini(_name_inputs.size(), GameConfig.MAX_PLAYERS)):
		var cleaned := _name_inputs[i].text.strip_edges()
		if cleaned.is_empty():
			cleaned = "Player %d" % (i + 1)
		GameConfig.slot_names[i] = cleaned

	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_rpc_submit_client_name.rpc_id(1, GameConfig.slot_names[0])
	else:
		_broadcast_lobby_state()

	if _names_return_target == "lobby":
		_show_host_lobby()
	else:
		_show_home()
	GameConfig.play_sfx(&"shield", 1.15)


@rpc("any_peer", "reliable")
func _rpc_submit_client_name(chosen_name: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	var cleaned := chosen_name.strip_edges().substr(0, 14)
	if cleaned.is_empty():
		return
	for i in range(GameConfig.MAX_PLAYERS):
		if _slot_peers[i] == sender:
			GameConfig.slot_names[i] = cleaned
			break
	_broadcast_lobby_state()
	_refresh_lobby_ui()


func _open_settings(return_to: String = "home", tab_index: int = 0) -> void:
	_settings_return_target = return_to
	GameConfig.gameplay_input_enabled = false
	if fullscreen_check:
		fullscreen_check.set_pressed_no_signal(GameConfig.fullscreen_enabled)
	_hide_all_menus()
	if settings_root:
		settings_root.visible = true
	if settings_tabs:
		settings_tabs.current_tab = clampi(tab_index, 0, settings_tabs.get_tab_count() - 1)
	if settings_back_btn:
		settings_back_btn.text = "BACK TO PAUSE" if return_to == "pause" else "BACK"
	GameConfig.play_sfx(&"bounce", 1.15)
	_grab_default_focus(settings_back_btn if tab_index == 1 else volume_slider)


func _close_settings() -> void:
	GameConfig.play_sfx(&"bounce", 0.95)
	if _settings_return_target == "pause" and _match_active and not _round_over:
		_hide_all_menus()
		if hud_root:
			hud_root.visible = true
		if pause_menu:
			pause_menu.visible = true
		_grab_default_focus(resume_btn)
	else:
		_show_home()


func _get_configured_port() -> int:
	if port_input:
		return clampi(int(port_input.value), 1024, 65535)
	return GameConfig.DEFAULT_PORT


func _on_host_pressed() -> void:
	_stop_network()
	var port := _get_configured_port()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, GameConfig.MAX_LAN_PEERS)
	if err != OK:
		push_warning("ENet create_server failed on port %d: %s" % [port, error_string(err)])
		if net_status_label:
			net_status_label.text = "Host failed on port %d (%s) — playing local" % [port, error_string(err)]
	else:
		multiplayer.multiplayer_peer = peer
		print("LAN Host started on port %d (peer_id=%d)" % [port, multiplayer.get_unique_id()])
	_setup_lobby_defaults()
	_show_host_lobby()


func _on_join_pressed() -> void:
	_stop_network()
	var addr := address_input.text.strip_edges() if address_input else "127.0.0.1"
	if addr.is_empty():
		addr = "127.0.0.1"
	var port := _get_configured_port()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(addr, port)
	if err != OK:
		push_warning("ENet create_client failed (%s:%d): %s" % [addr, port, error_string(err)])
		if net_status_label:
			net_status_label.text = "Join failed: %s" % error_string(err)
		return
	multiplayer.multiplayer_peer = peer
	if net_status_label:
		net_status_label.text = "Connecting to %s:%d..." % [addr, port]


func _show_host_lobby() -> void:
	GameConfig.gameplay_input_enabled = false
	_hide_all_menus()
	if host_lobby:
		host_lobby.visible = true
	_refresh_lobby_ui()
	var is_client := multiplayer.has_multiplayer_peer() and not multiplayer.is_server()
	if is_client:
		_grab_default_focus(lobby_back_btn)
	elif start_match_btn and not start_match_btn.disabled:
		_grab_default_focus(start_match_btn)
	else:
		_grab_default_focus(lobby_names_btn)


func _leave_lobby_to_play_mode() -> void:
	_stop_network()
	_setup_lobby_defaults()
	_show_play_mode()


func _return_to_lobby() -> void:
	get_tree().paused = false
	GameConfig.gameplay_input_enabled = false
	GameConfig.reset_time_scale()
	_match_active = false
	_round_over = false
	_can_advance_round = false
	if powerup_timer:
		powerup_timer.stop()
	_clear_arena_entities()
	_show_host_lobby()


func _set_paused(paused: bool) -> void:
	if not _match_active or _round_over:
		return
	get_tree().paused = paused
	GameConfig.gameplay_input_enabled = not paused
	if pause_menu:
		pause_menu.visible = paused
	for p in _active_players_by_slot.values():
		if is_instance_valid(p):
			if paused and p.has_method("reset_combat_state"):
				p.call("reset_combat_state")
			elif not paused and p.has_method("lock_dash"):
				p.call("lock_dash", 0.25)
	if paused:
		GameConfig.play_sfx(&"bounce", 0.9)
		_grab_default_focus(resume_btn)
	else:
		_release_ui_focus()
		GameConfig.play_sfx(&"bounce", 1.1)


func _on_restart_round_pressed() -> void:
	get_tree().paused = false
	if pause_menu:
		pause_menu.visible = false
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_start_round.rpc(_selected_map_index, _round_number, _slot_devices, _slot_peers, GameConfig.slot_names, _slot_wins)
	call_deferred("_start_round")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		if fullscreen_check:
			fullscreen_check.set_pressed_no_signal(GameConfig.fullscreen_enabled)

	var b_pressed: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	var esc_pressed: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE

	if host_lobby and host_lobby.visible:
		_handle_lobby_hotjoin(event)
		return

	if settings_root and settings_root.visible:
		_handle_wasd_ui_navigation(event)
		if b_pressed or esc_pressed:
			get_viewport().set_input_as_handled()
			_close_settings()
		return

	if names_screen and names_screen.visible:
		_handle_wasd_ui_navigation(event)
		if b_pressed or esc_pressed:
			get_viewport().set_input_as_handled()
			_save_and_close_names()
		return

	if play_mode_screen and play_mode_screen.visible:
		_handle_wasd_ui_navigation(event)
		if b_pressed or esc_pressed:
			get_viewport().set_input_as_handled()
			_show_home()
		return

	if round_banner and round_banner.visible:
		_handle_wasd_ui_navigation(event)
		if b_pressed or esc_pressed:
			get_viewport().set_input_as_handled()
			if get_viewport().gui_get_focus_owner() == round_home_btn:
				_show_home()
			else:
				_grab_default_focus(round_home_btn)
			return
		if _can_advance_round:
			var is_client := multiplayer.has_multiplayer_peer() and not multiplayer.is_server()
			if not is_client:
				var focused := get_viewport().gui_get_focus_owner()
				var pressed_a: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A
				var pressed_space: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_SPACE
				if pressed_space or (pressed_a and (focused == null or focused == rematch_btn)):
					get_viewport().set_input_as_handled()
					_on_rematch_pressed()
		return

	if _is_any_menu_visible():
		_handle_wasd_ui_navigation(event)

	if _match_active and not _round_over:
		var start_pressed: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
		if get_tree().paused and b_pressed:
			get_viewport().set_input_as_handled()
			_set_paused(false)
			return
		if esc_pressed or start_pressed:
			get_viewport().set_input_as_handled()
			_set_paused(not get_tree().paused)


func _is_any_menu_visible() -> bool:
	for ctrl in [home_screen, play_mode_screen, host_lobby, names_screen, settings_root, pause_menu, round_banner]:
		if ctrl and ctrl.visible:
			return true
	return false


func _handle_wasd_ui_navigation(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return

	var action_name := &""
	match event.physical_keycode:
		KEY_W:
			action_name = &"ui_up"
		KEY_S:
			action_name = &"ui_down"
		KEY_A:
			action_name = &"ui_left"
		KEY_D:
			action_name = &"ui_right"
		_:
			return

	get_viewport().set_input_as_handled()
	var nav := InputEventAction.new()
	nav.action = action_name
	nav.pressed = true
	Input.parse_input_event(nav)


func _handle_lobby_hotjoin(event: InputEvent) -> void:
	_handle_wasd_ui_navigation(event)
	var is_client := multiplayer.has_multiplayer_peer() and not multiplayer.is_server()
	if event is InputEventJoypadButton and event.pressed:
		var dev := event.device
		if event.button_index == JOY_BUTTON_A or event.button_index == JOY_BUTTON_START:
			if is_client:
				_rpc_request_slot_claim.rpc_id(1, dev, true)
				get_viewport().set_input_as_handled()
			elif not _is_device_assigned(dev, 1):
				_assign_device_to_next_slot(dev, 1)
				get_viewport().set_input_as_handled()
			elif event.button_index == JOY_BUTTON_START and _active_participant_count() >= GameConfig.MIN_PLAYERS:
				get_viewport().set_input_as_handled()
				_start_new_match()
		elif event.button_index == JOY_BUTTON_B:
			get_viewport().set_input_as_handled()
			if is_client:
				_leave_lobby_to_play_mode()
			elif _is_device_assigned(dev, 1):
				_remove_device_from_slots(dev, 1)
			else:
				_leave_lobby_to_play_mode()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_leave_lobby_to_play_mode()
			return
		if event.is_action("join_game"):
			get_viewport().set_input_as_handled()
			if is_client:
				_rpc_request_slot_claim.rpc_id(1, GameConfig.DEVICE_KEYBOARD, true)
			elif _is_device_assigned(GameConfig.DEVICE_KEYBOARD, 1):
				_remove_device_from_slots(GameConfig.DEVICE_KEYBOARD, 1)
			else:
				_assign_device_to_next_slot(GameConfig.DEVICE_KEYBOARD, 1)


@rpc("any_peer", "reliable")
func _rpc_request_slot_claim(device_id: int, join: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if join:
		if not _is_device_assigned(device_id, sender):
			_assign_device_to_next_slot(device_id, sender)
	else:
		_remove_device_from_slots(device_id, sender)


func _is_device_assigned(device_id: int, peer_id: int) -> bool:
	for i in range(GameConfig.MAX_PLAYERS):
		if _slot_peers[i] == peer_id and _slot_devices[i] == device_id:
			return true
	return false


func _assign_device_to_next_slot(device_id: int, peer_id: int) -> int:
	for i in range(GameConfig.MAX_PLAYERS):
		if _slot_devices[i] == GameConfig.DEVICE_EMPTY:
			_slot_devices[i] = device_id
			_slot_peers[i] = peer_id
			_broadcast_lobby_state()
			_refresh_lobby_ui(i)
			GameConfig.play_sfx(&"shield", 1.15)
			return i
	for i in range(GameConfig.MAX_PLAYERS):
		if _slot_devices[i] == GameConfig.DEVICE_BOT:
			_slot_devices[i] = device_id
			_slot_peers[i] = peer_id
			_broadcast_lobby_state()
			_refresh_lobby_ui(i)
			GameConfig.play_sfx(&"shield", 1.15)
			return i
	return -1


func _remove_device_from_slots(device_id: int, peer_id: int) -> void:
	for i in range(GameConfig.MAX_PLAYERS):
		if _slot_peers[i] == peer_id and _slot_devices[i] == device_id:
			_slot_devices[i] = GameConfig.DEVICE_EMPTY
			_slot_peers[i] = 1
			_broadcast_lobby_state()
			_refresh_lobby_ui(i)
			GameConfig.play_sfx(&"dash", 0.9)
			return


func _cycle_slot_device(slot: int) -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return
	var current := _slot_devices[slot]
	if current == GameConfig.DEVICE_EMPTY:
		if not _is_device_assigned(GameConfig.DEVICE_KEYBOARD, 1):
			_slot_devices[slot] = GameConfig.DEVICE_KEYBOARD
		else:
			_slot_devices[slot] = GameConfig.DEVICE_BOT
		_slot_peers[slot] = 1
	elif current == GameConfig.DEVICE_KEYBOARD:
		_slot_devices[slot] = GameConfig.DEVICE_BOT
		_slot_peers[slot] = 1
	elif current == GameConfig.DEVICE_BOT:
		_slot_devices[slot] = GameConfig.DEVICE_EMPTY
		_slot_peers[slot] = 1
	else:
		_slot_devices[slot] = GameConfig.DEVICE_BOT
		_slot_peers[slot] = 1
	_broadcast_lobby_state()
	_refresh_lobby_ui(slot)


func _broadcast_lobby_state() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_sync_lobby_slots.rpc(_slot_devices, _slot_peers, GameConfig.slot_names, _selected_map_index)


@rpc("authority", "reliable")
func _rpc_sync_lobby_slots(devices: Array, peers: Array, names: Array, map_idx: int) -> void:
	for i in range(mini(devices.size(), GameConfig.MAX_PLAYERS)):
		_slot_devices[i] = int(devices[i])
		_slot_peers[i] = int(peers[i])
		if i < names.size():
			GameConfig.slot_names[i] = str(names[i])
	if _selected_map_index != map_idx:
		_selected_map_index = map_idx
		_load_map(_selected_map_index)
	_refresh_lobby_ui()


func _refresh_lobby_ui(pop_slot: int = -1) -> void:
	var is_client := multiplayer.has_multiplayer_peer() and not multiplayer.is_server()
	if lobby_title_label:
		if is_client:
			lobby_title_label.text = "CONNECTED TO LAN HOST"
		elif multiplayer.has_multiplayer_peer():
			lobby_title_label.text = "HOSTING LAN (PORT %d)" % _get_configured_port()
		else:
			lobby_title_label.text = "LOCAL ARENA LOBBY"

	for i in range(mini(_lobby_slot_widgets.size(), GameConfig.MAX_PLAYERS)):
		var dev := _slot_devices[i]
		var owner_peer := _slot_peers[i]
		var w: Dictionary = _lobby_slot_widgets[i]
		var joined_box: Control = w.joined_box
		var join_card_btn: Button = w.join_card_btn
		var card: Control = w.card
		var title_lbl: Label = w.title_label
		var dev_lbl: Label = w.device_label
		var btn: Button = w.toggle_btn

		title_lbl.text = GameConfig.get_slot_name(i)
		btn.visible = not is_client
		join_card_btn.disabled = is_client

		if dev == GameConfig.DEVICE_EMPTY:
			joined_box.visible = false
			join_card_btn.visible = true
		else:
			joined_box.visible = true
			join_card_btn.visible = false
			var label_txt := GameConfig.device_label(dev)
			if owner_peer != 1:
				label_txt = "LAN (%s)" % GameConfig.device_label(dev)
			dev_lbl.text = label_txt
			btn.text = "✓ CYCLE / LEAVE"

		if pop_slot == i:
			_pop_control(card if joined_box.visible else join_card_btn)

	var count := _active_participant_count()
	if start_match_btn:
		if is_client:
			start_match_btn.disabled = true
			start_match_btn.text = "Waiting for Host..."
		else:
			start_match_btn.disabled = count < GameConfig.MIN_PLAYERS
			start_match_btn.text = "Start Match (%d Players)" % count if count >= GameConfig.MIN_PLAYERS else "Need 2+ Players"
	if lobby_hint_label:
		lobby_hint_label.text = "Press [A] (Controller) or [Space] (Keyboard) to Join/Leave  •  %d pad(s) ready" % Input.get_connected_joypads().size()


func _active_participant_count() -> int:
	var count := 0
	for dev in _slot_devices:
		if dev != GameConfig.DEVICE_EMPTY:
			count += 1
	return count


func _shuffle_map_bag() -> void:
	_map_bag.clear()
	for i in range(GameConfig.MAPS.size()):
		if i != _selected_map_index:
			_map_bag.append(i)
	for i in range(_map_bag.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var tmp := _map_bag[i]
		_map_bag[i] = _map_bag[j]
		_map_bag[j] = tmp


func _pick_next_map_index() -> int:
	if GameConfig.MAPS.is_empty():
		return 0
	if _map_bag.is_empty():
		_shuffle_map_bag()
	if _map_bag.is_empty():
		return _selected_map_index
	var chosen: int = _map_bag.pop_back()
	if chosen == _selected_map_index and GameConfig.MAPS.size() > 1:
		if _map_bag.is_empty():
			_shuffle_map_bag()
		if not _map_bag.is_empty():
			var replacement: int = _map_bag.pop_back()
			_map_bag.push_back(chosen)
			chosen = replacement
	return chosen


func _load_map(index: int) -> void:
	if _current_map and is_instance_valid(_current_map):
		if map_container and _current_map.get_parent() == map_container:
			map_container.remove_child(_current_map)
		_current_map.free()
		_current_map = null

	var map_size := GameConfig.MAPS.size()
	if map_size <= 0:
		return
	var info: Dictionary = GameConfig.MAPS[posmod(index, map_size)]
	var packed := load(info.path) as PackedScene
	if packed == null:
		push_warning("Failed to load map scene at '%s'" % info.path)
		return
	_current_map = packed.instantiate() as Node2D
	if _current_map == null:
		return
	if _current_map.has_method("configure") and info.has("layout"):
		_current_map.call("configure", info)
	if map_container:
		map_container.add_child(_current_map)
	else:
		add_child(_current_map)


func _start_new_match() -> void:
	if _active_participant_count() < GameConfig.MIN_PLAYERS:
		return
	_slot_wins = [0, 0, 0, 0]
	_round_number = 1
	_selected_map_index = _pick_next_map_index()
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_start_round.rpc(_selected_map_index, _round_number, _slot_devices, _slot_peers, GameConfig.slot_names, _slot_wins)
	call_deferred("_start_round")


@rpc("authority", "reliable")
func _rpc_start_round(map_idx: int, round_num: int, devices: Array, peers: Array, names: Array, wins: Array) -> void:
	_selected_map_index = map_idx
	_round_number = round_num
	for i in range(GameConfig.MAX_PLAYERS):
		_slot_devices[i] = int(devices[i])
		_slot_peers[i] = int(peers[i])
		_slot_wins[i] = int(wins[i])
		if i < names.size():
			GameConfig.slot_names[i] = str(names[i])
	call_deferred("_start_round")


func _start_round() -> void:
	get_tree().paused = false
	GameConfig.reset_time_scale()
	_clear_arena_entities()
	_load_map(_selected_map_index)

	_match_active = true
	_round_over = false
	_can_advance_round = false
	_next_arrow_id = 0
	_next_powerup_id = 0

	_hide_all_menus()
	_release_ui_focus()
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
		var peer_id := _slot_peers[slot]
		var player := PlayerScene.instantiate()
		player.name = "Player_%d" % slot
		var pos := spawn_positions[slot % spawn_positions.size()]
		var color := GameConfig.PLAYER_COLORS[slot]
		var label := GameConfig.get_slot_name(slot)
		if players_root:
			players_root.add_child(player)
		player.setup(slot, dev, color, label, pos, peer_id)
		player.health_changed.connect(_on_player_health_changed)
		player.ammo_changed.connect(_on_player_ammo_changed)
		player.shield_changed.connect(_on_player_shield_changed)
		player.powerup_changed.connect(_on_player_powerup_changed)
		player.parry_state_changed.connect(_on_player_parry_state_changed)
		player.eliminated.connect(_on_player_eliminated)
		player.lock_dash(0.32)
		_active_players_by_slot[slot] = player

	GameConfig.gameplay_input_enabled = true
	_refresh_hud_all()
	_begin_name_callout()
	if not multiplayer.has_multiplayer_peer() or multiplayer.is_server():
		_spawn_random_powerup()
		if powerup_timer:
			powerup_timer.start()


func _refresh_hud_all(pop_slot: int = -1) -> void:
	var info: Dictionary = GameConfig.MAPS[_selected_map_index]
	if hud_map_badge:
		hud_map_badge.text = "%s • Round %d" % [info.name, _round_number]

	for slot in range(mini(_hud_card_labels.size(), GameConfig.MAX_PLAYERS)):
		var d: Dictionary = _hud_card_labels[slot]
		if d.is_empty():
			continue
		var corner: Control = d.corner
		if not _active_players_by_slot.has(slot):
			corner.visible = false
			continue
		corner.visible = true
		var p: Node2D = _active_players_by_slot[slot]
		var tag_lbl: Label = d.tag_lbl
		var hp_lbl: Label = d.hp_lbl
		var ammo_lbl: Label = d.ammo_lbl
		var parry_lbl: Label = d.parry_lbl
		var item_icon: TextureRect = d.item_icon
		var item_atlas: AtlasTexture = d.item_atlas
		var wins_lbl: Label = d.wins_lbl

		tag_lbl.text = _hud_display_name(slot)
		hp_lbl.text = _format_hearts(int(p.get("health")), int(p.get("max_health")))
		ammo_lbl.text = _format_ammo(int(p.get("ammo")), int(p.get("max_ammo")))
		wins_lbl.text = _format_stars(_slot_wins[slot], GameConfig.ROUNDS_TO_WIN)
		var parry_cd := float(p.get("_parry_cooldown"))
		if bool(p.get("parrying")):
			parry_lbl.text = "P:ACT"
			parry_lbl.add_theme_color_override("font_color", Color("#5ce1e6"))
		elif parry_cd > 0.01:
			parry_lbl.text = "P:%.1f" % parry_cd
			parry_lbl.add_theme_color_override("font_color", Color("#ff8a7a"))
		else:
			parry_lbl.text = "P:RDY"
			parry_lbl.add_theme_color_override("font_color", Color("#8cf5c2"))

		var ptype := int(p.get("held_powerup"))
		if bool(p.get("has_shield")):
			item_icon.visible = true
			item_atlas.region = GameConfig.get_powerup_info(GameConfig.PowerupType.SHIELD).region
		elif ptype != GameConfig.PowerupType.NONE:
			item_icon.visible = true
			item_atlas.region = GameConfig.get_powerup_info(ptype).region
		else:
			item_icon.visible = false

		if pop_slot == slot:
			_pop_control(corner)


func _format_hearts(hp: int, max_hp: int) -> String:
	var s := ""
	for i in range(max_hp):
		s += "♥" if i < hp else "♡"
	return s


func _format_ammo(cur: int, max_a: int) -> String:
	var s := ""
	for i in range(max_a):
		s += "●" if i < cur else "○"
	return s


func _format_stars(wins: int, goal: int) -> String:
	var s := ""
	for i in range(goal):
		s += "★" if i < wins else "☆"
	return s


func _on_player_health_changed(player: Node2D, _hp: int, _max_hp: int) -> void:
	_refresh_hud_all(int(player.get("player_slot")))


func _on_player_ammo_changed(_player: Node2D, _cur: int, _max_a: int) -> void:
	_refresh_hud_all()


func _on_player_shield_changed(player: Node2D, _active: bool) -> void:
	_refresh_hud_all(int(player.get("player_slot")))


func _on_player_powerup_changed(player: Node2D, _ptype: int) -> void:
	_refresh_hud_all(int(player.get("player_slot")))


func _on_player_parry_state_changed(player: Node2D, _state: String, _cooldown: float) -> void:
	_refresh_hud_all(int(player.get("player_slot")))


func _on_player_eliminated(_player: Node2D) -> void:
	_refresh_hud_all()
	if _round_over or not _match_active:
		return
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return

	var living: Array[Node2D] = []
	for p in _active_players_by_slot.values():
		if is_instance_valid(p) and not bool(p.get("is_dead")) and bool(p.get("is_alive")):
			living.append(p)

	if living.size() <= 1:
		var winner_slot := int(living[0].get("player_slot")) if living.size() == 1 else -1
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_rpc_finish_round.rpc(winner_slot)
		call_deferred("_finish_round", winner_slot)


@rpc("authority", "reliable")
func _rpc_finish_round(winner_slot: int) -> void:
	call_deferred("_finish_round", winner_slot)


func _finish_round(winner_slot: int) -> void:
	if _round_over:
		return
	_round_over = true
	_can_advance_round = false
	_finish_name_callout_immediately()
	GameConfig.gameplay_input_enabled = false
	get_tree().paused = false
	if pause_menu:
		pause_menu.visible = false
	if powerup_timer:
		powerup_timer.stop()

	_clear_projectiles_and_buffers()

	var is_champion := false
	var winner_color := Color("#f8f9fc")
	var winner_name := "Draw"

	if winner_slot >= 0 and winner_slot < GameConfig.MAX_PLAYERS:
		_slot_wins[winner_slot] += 1
		winner_color = GameConfig.PLAYER_COLORS[winner_slot]
		winner_name = GameConfig.get_slot_name(winner_slot)
		is_champion = _slot_wins[winner_slot] >= GameConfig.ROUNDS_TO_WIN
		_refresh_hud_all(winner_slot)

	GameConfig.play_sfx(&"win")

	await get_tree().create_timer(0.55, true, false, true).timeout
	if not _match_active:
		return

	if banner_title_label:
		if winner_slot < 0:
			banner_title_label.text = "ROUND DRAW!"
		elif is_champion:
			banner_title_label.text = "%s IS CHAMPION!" % winner_name.to_upper()
		else:
			banner_title_label.text = "%s WINS ROUND %d!" % [winner_name.to_upper(), _round_number]
		banner_title_label.add_theme_color_override("font_color", winner_color)

	if banner_sub_label:
		var is_client := multiplayer.has_multiplayer_peer() and not multiplayer.is_server()
		if is_client:
			banner_sub_label.text = "Waiting for Host to start next round..."
		elif is_champion:
			banner_sub_label.text = "Press [A] or [Space] to Play Again!"
		else:
			banner_sub_label.text = "Press [A] or [Space] for Next Round"
	if rematch_btn:
		var is_client := multiplayer.has_multiplayer_peer() and not multiplayer.is_server()
		rematch_btn.visible = not is_client
		rematch_btn.text = "Play Again (Rematch)" if is_champion else "Next Round"

	if round_banner:
		round_banner.visible = true
		round_banner.modulate.a = 0.0
		var tw := round_banner.create_tween()
		tw.tween_property(round_banner, "modulate:a", 1.0, 0.20)
	_can_advance_round = true
	if rematch_btn and rematch_btn.visible:
		_grab_default_focus(rematch_btn)
	else:
		_grab_default_focus(change_map_btn)


func _on_rematch_pressed() -> void:
	if not _round_over:
		return
	_can_advance_round = false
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

	_selected_map_index = _pick_next_map_index()

	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_start_round.rpc(_selected_map_index, _round_number, _slot_devices, _slot_peers, GameConfig.slot_names, _slot_wins)
	call_deferred("_start_round")


func request_shot(
	shooter: Node2D,
	start: Vector2,
	direction: Vector2,
	color: Color,
	charge_ratio: float = 0.0,
	extra_bounces: int = 0,
	speed_mult: float = 1.0,
	pierce_count: int = 0
) -> void:
	if _round_over or not _match_active or direction.is_zero_approx() or shooter == null:
		return
	var slot := int(shooter.get("player_slot"))
	if not multiplayer.has_multiplayer_peer() or multiplayer.is_server():
		var arrow_name := _next_arrow_name()
		_spawn_arrow_local(arrow_name, slot, start, direction, color, charge_ratio, extra_bounces, speed_mult, pierce_count)
		if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
			_rpc_spawn_arrow.rpc(arrow_name, slot, start, direction, color, charge_ratio, extra_bounces, speed_mult, pierce_count)
	else:
		_rpc_request_shot.rpc_id(1, slot, start, direction, color, charge_ratio, extra_bounces, speed_mult, pierce_count)


func _next_arrow_name() -> String:
	_next_arrow_id += 1
	return "Arrow_%d" % _next_arrow_id


@rpc("any_peer", "reliable")
func _rpc_request_shot(
	slot: int,
	start: Vector2,
	direction: Vector2,
	color: Color,
	charge_ratio: float,
	extra_bounces: int,
	speed_mult: float,
	pierce_count: int
) -> void:
	if not multiplayer.is_server() or _round_over or not _match_active:
		return
	var sender := multiplayer.get_remote_sender_id()
	if slot < 0 or slot >= GameConfig.MAX_PLAYERS or _slot_peers[slot] != sender:
		return
	var shot_pierce := pierce_count
	var shot_speed := speed_mult
	var shooter: Node2D = _active_players_by_slot.get(slot, null)
	if is_instance_valid(shooter):
		var cur_ammo := int(shooter.get("ammo"))
		if cur_ammo <= 0:
			return
		shooter.set("ammo", maxi(0, cur_ammo - 1))
		# Ability state is owned by the server. Ignore client-supplied pierce,
		# then apply the server's authoritative pierce/haste values to the arrow.
		shot_pierce = 0
		var server_pierce := int(shooter.get("_pierce_shots"))
		if server_pierce > 0:
			shot_pierce = 1
			shooter.set("_pierce_shots", server_pierce - 1)
		if float(shooter.get("_haste_time")) > 0.0:
			shot_speed = maxf(shot_speed, 1.12)
		shooter.call("_broadcast_ability_state")
		shooter.call("_broadcast_vitals")

	var arrow_name := _next_arrow_name()
	_spawn_arrow_local(arrow_name, slot, start, direction, color, charge_ratio, extra_bounces, shot_speed, shot_pierce)
	_rpc_spawn_arrow.rpc(arrow_name, slot, start, direction, color, charge_ratio, extra_bounces, shot_speed, shot_pierce)


@rpc("authority", "reliable")
func _rpc_spawn_arrow(
	arrow_name: String,
	slot: int,
	start: Vector2,
	direction: Vector2,
	color: Color,
	charge_ratio: float,
	extra_bounces: int,
	speed_mult: float,
	pierce_count: int
) -> void:
	if multiplayer.is_server():
		return
	_spawn_arrow_local(arrow_name, slot, start, direction, color, charge_ratio, extra_bounces, speed_mult, pierce_count)


func _spawn_arrow_local(
	arrow_name: String,
	slot: int,
	start: Vector2,
	direction: Vector2,
	color: Color,
	charge_ratio: float,
	extra_bounces: int,
	speed_mult: float,
	pierce_count: int
) -> void:
	if arrows_root == null:
		return
	var shooter: Node2D = _active_players_by_slot.get(slot, null)
	var arrow := ArrowScene.instantiate()
	arrow.name = arrow_name
	arrow.position = start
	arrows_root.add_child(arrow)
	arrow.setup(start, direction, shooter, color, charge_ratio, extra_bounces, speed_mult, pierce_count)


func notify_arrow_destroyed(arrow_name: String, impact_pos: Vector2, color: Color) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_destroy_arrow.rpc(arrow_name, impact_pos, color)


@rpc("authority", "reliable")
func _rpc_destroy_arrow(arrow_name: String, impact_pos: Vector2, color: Color) -> void:
	if multiplayer.is_server() or arrows_root == null:
		return
	var arrow := arrows_root.get_node_or_null(arrow_name)
	if arrow:
		ArenaVFX.spawn_burst(arrows_root, impact_pos, color, 10, 150.0, 0.24, 2.8)
		arrow.queue_free()


func notify_arrow_reflected(arrow_name: String, parrier_slot: int, new_pos: Vector2, new_vel: Vector2, _color: Color) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_reflect_arrow.rpc(arrow_name, parrier_slot, new_pos, new_vel)


@rpc("authority", "reliable")
func _rpc_reflect_arrow(arrow_name: String, parrier_slot: int, new_pos: Vector2, new_vel: Vector2) -> void:
	if multiplayer.is_server() or arrows_root == null:
		return
	var arrow := arrows_root.get_node_or_null(arrow_name)
	var parrier: Node2D = _active_players_by_slot.get(parrier_slot, null)
	if arrow and arrow.has_method("apply_reflection"):
		arrow.call("apply_reflection", parrier, new_pos, new_vel)


func _spawn_random_powerup() -> void:
	if not _match_active or _round_over or powerups_root == null:
		return
	if powerups_root.get_child_count() >= max_powerups:
		return
	var pos := Vector2(480.0, 270.0)
	if _current_map and _current_map.has_method("get_random_floor_position"):
		pos = _current_map.call("get_random_floor_position", 1)
	var ptypes := [
		GameConfig.PowerupType.SPEED_BOOST,
		GameConfig.PowerupType.SHIELD,
		GameConfig.PowerupType.TRIPLE_SHOT,
		GameConfig.PowerupType.BOUNCE_BOOST,
		GameConfig.PowerupType.SHOCKWAVE,
		GameConfig.PowerupType.GRAPPLE,
		GameConfig.PowerupType.SMOKE,
		GameConfig.PowerupType.PIERCE_SHOT,
		GameConfig.PowerupType.AEGIS_BARRIER,
		GameConfig.PowerupType.GRAVITY_PULL,
		GameConfig.PowerupType.MINE_TRAP,
		GameConfig.PowerupType.TIME_SLOW,
		GameConfig.PowerupType.HASTE_SURGE,
		GameConfig.PowerupType.DECOY,
		GameConfig.PowerupType.PHASE_STEP,
		GameConfig.PowerupType.CHAIN_PULSE,
	]
	var chosen_type: int = ptypes[randi() % ptypes.size()]
	_next_powerup_id += 1
	var p_name := "Powerup_%d" % _next_powerup_id
	_spawn_powerup_local(p_name, pos, chosen_type)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_spawn_powerup.rpc(p_name, pos, chosen_type)


@rpc("authority", "reliable")
func _rpc_spawn_powerup(p_name: String, pos: Vector2, ptype: int) -> void:
	if multiplayer.is_server():
		return
	_spawn_powerup_local(p_name, pos, ptype)


func _spawn_powerup_local(p_name: String, pos: Vector2, ptype: int) -> void:
	if powerups_root == null:
		return
	var powerup := PowerupScene.instantiate()
	powerup.name = p_name
	powerup.position = pos
	powerups_root.add_child(powerup)
	powerup.setup(ptype)


func notify_powerup_collected(p_name: String, pos: Vector2, color: Color, label_text: String) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_remove_powerup.rpc(p_name, pos, color, label_text)


@rpc("authority", "reliable")
func _rpc_remove_powerup(p_name: String, pos: Vector2, color: Color, label_text: String) -> void:
	if multiplayer.is_server() or powerups_root == null:
		return
	var node := powerups_root.get_node_or_null(p_name)
	if node:
		ArenaVFX.spawn_burst(powerups_root, pos, color, 10, 130.0, 0.24, 2.8)
		ArenaVFX.spawn_floating_text(powerups_root, pos, label_text, color, 0.85)
		node.queue_free()


func shake_camera(intensity: float, duration: float = 0.12) -> void:
	if camera and camera.has_method("shake"):
		camera.call("shake", intensity, duration)


func _clear_projectiles_and_buffers() -> void:
	get_tree().call_group("arrows", "queue_free")
	get_tree().call_group("mine_traps", "queue_free")
	get_tree().call_group("decoys", "queue_free")
	for container in [arrows_root, powerups_root]:
		if container == null:
			continue
		for node in container.get_children():
			container.remove_child(node)
			node.queue_free()
	for p in _active_players_by_slot.values():
		if is_instance_valid(p) and p.has_method("reset_combat_state"):
			p.call("reset_combat_state")


func _clear_arena_entities() -> void:
	get_tree().call_group("arrows", "queue_free")
	get_tree().call_group("mine_traps", "queue_free")
	get_tree().call_group("decoys", "queue_free")
	for container in [players_root, arrows_root, powerups_root]:
		if container == null:
			continue
		for node in container.get_children():
			if node.is_in_group("players"):
				node.remove_from_group("players")
			container.remove_child(node)
			node.queue_free()


func _stop_network() -> void:
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null


func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	print("LAN peer connected: ", peer_id)
	_assign_device_to_next_slot(GameConfig.DEVICE_KEYBOARD, peer_id)
	_rpc_sync_lobby_slots.rpc_id(peer_id, _slot_devices, _slot_peers, GameConfig.slot_names, _selected_map_index)


func _on_peer_disconnected(peer_id: int) -> void:
	print("LAN peer disconnected: ", peer_id)
	if multiplayer.is_server():
		for i in range(GameConfig.MAX_PLAYERS):
			if _slot_peers[i] == peer_id:
				_slot_devices[i] = GameConfig.DEVICE_EMPTY
				_slot_peers[i] = 1
		_broadcast_lobby_state()
		_refresh_lobby_ui()


func _on_connected_to_server() -> void:
	print("Connected to LAN host cleanly.")
	_show_host_lobby()


func _on_connection_failed() -> void:
	push_warning("LAN connection failed.")
	_stop_network()
	_show_play_mode()
	if net_status_label:
		net_status_label.text = "Connection failed. Check Host IP & Port."


func _on_server_disconnected() -> void:
	push_warning("LAN host closed connection.")
	get_tree().paused = false
	GameConfig.reset_time_scale()
	_match_active = false
	_round_over = false
	_stop_network()
	_clear_arena_entities()
	_show_play_mode()
	if net_status_label:
		net_status_label.text = "Host closed the match."
