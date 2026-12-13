extends Node

## Single source of truth for collision layers, player colors, human names,
## powerup types, match constants, map metadata, settings, safe node lookups, and SFX.

enum PowerupType {
	NONE = -1,
	SPEED_BOOST = 0,
	SHIELD = 1,
	TRIPLE_SHOT = 2,
	BOUNCE_BOOST = 3,
	SHOCKWAVE = 4,
	GRAPPLE = 5,
	SMOKE = 6,
	PIERCE_SHOT = 7,
	AEGIS_BARRIER = 8,
	GRAVITY_PULL = 9,
	MINE_TRAP = 10,
	TIME_SLOW = 11,
	HASTE_SURGE = 12,
	DECOY = 13,
	PHASE_STEP = 14,
	CHAIN_PULSE = 15,
}

const LAYER_WALLS: int = 1 << 0     # Layer 1 (1)
const LAYER_PLAYERS: int = 1 << 1   # Layer 2 (2)
const LAYER_ARROWS: int = 1 << 2    # Layer 3 (4)
const LAYER_POWERUPS: int = 1 << 3  # Layer 4 (8)

const MASK_PLAYER: int = LAYER_WALLS                # 1
const MASK_ARROW: int = LAYER_WALLS | LAYER_PLAYERS # 3
const MASK_POWERUP: int = LAYER_PLAYERS             # 2

const MIN_PLAYERS := 2
const MAX_PLAYERS := 4
const ROUNDS_TO_WIN := 3
const PLAYER_MAX_HEALTH := 5.0
const PLAYER_MAX_AMMO := 3
const AMMO_REGEN_TIME := 0.90
const DEFAULT_PORT := 24567
const MAX_LAN_PEERS := 4

const DEVICE_KEYBOARD := -1
const DEVICE_BOT := -2
const DEVICE_EMPTY := -99

const PLAYER_COLORS: Array[Color] = [
	Color("#ff595e"), # Bopl Red
	Color("#3b8cff"), # Bopl Blue
	Color("#52d681"), # Bopl Green
	Color("#ffd23f"), # Bopl Yellow
]

const HUMAN_NAMES: Array[String] = [
	"Alex",
	"Sam",
	"Maya",
	"Leo",
	"Toby",
	"Nora",
	"Zack",
	"Mia",
	"Kai",
	"Ruby",
	"Owen",
	"Cleo",
]

const POWERUP_DATA: Dictionary = {
	PowerupType.SPEED_BOOST: {
		"name": "SPEED",
		"short": "SPD",
		"color": Color("#f2b84b"),
		"region": Rect2(0, 0, 16, 16),
		"shape": "diamond",
		"desc": "4s speed burst",
	},
	PowerupType.SHIELD: {
		"name": "SHIELD",
		"short": "SHD",
		"color": Color("#5ec4d4"),
		"region": Rect2(16, 0, 16, 16),
		"shape": "circle",
		"desc": "Blocks 1 hit",
	},
	PowerupType.TRIPLE_SHOT: {
		"name": "TRIPLE",
		"short": "TRP",
		"color": Color("#e8645a"),
		"region": Rect2(32, 0, 16, 16),
		"shape": "triangle",
		"desc": "3-arrow spread",
	},
	PowerupType.BOUNCE_BOOST: {
		"name": "RICOCHET",
		"short": "BNC",
		"color": Color("#b07ce8"),
		"region": Rect2(48, 0, 16, 16),
		"shape": "hex",
		"desc": "+3 bounces & speed",
	},
	PowerupType.SHOCKWAVE: {
		"name": "SHOCKWAVE",
		"short": "SHK",
		"color": Color("#5cd69a"),
		"region": Rect2(64, 0, 16, 16),
		"shape": "ring",
		"desc": "Push foes & parry arrows",
	},
	PowerupType.GRAPPLE: {
		"name": "BLINK ZIP",
		"short": "ZIP",
		"color": Color("#7bd88f"),
		"region": Rect2(80, 0, 16, 16),
		"shape": "diamond",
		"desc": "Blink toward aim",
	},
	PowerupType.SMOKE: {
		"name": "SMOKE BOMB",
		"short": "SMK",
		"color": Color("#9b8cff"),
		"region": Rect2(96, 0, 16, 16),
		"shape": "circle",
		"desc": "Blind & slow nearby foes",
	},
	PowerupType.PIERCE_SHOT: {
		"name": "PIERCE SHOT",
		"short": "PRC",
		"color": Color("#ff9f43"),
		"region": Rect2(112, 0, 16, 16),
		"shape": "triangle",
		"desc": "3 shots pierce enemies",
	},
	PowerupType.AEGIS_BARRIER: {
		"name": "AEGIS BARRIER",
		"short": "AEG",
		"color": Color("#5ec4d4"),
		"region": Rect2(128, 0, 16, 16),
		"shape": "hex",
		"desc": "Reflect arrows & block a hit",
	},
	PowerupType.GRAVITY_PULL: {
		"name": "GRAVITY PULL",
		"short": "GRV",
		"color": Color("#b07ce8"),
		"region": Rect2(144, 0, 16, 16),
		"shape": "ring",
		"desc": "Drag foes toward a point",
	},
	PowerupType.MINE_TRAP: {
		"name": "MINE TRAP",
		"short": "MIN",
		"color": Color("#ff595e"),
		"region": Rect2(160, 0, 16, 16),
		"shape": "triangle",
		"desc": "Drop a knockback mine",
	},
	PowerupType.TIME_SLOW: {
		"name": "TIME SLOW",
		"short": "TIM",
		"color": Color("#70d6ff"),
		"region": Rect2(176, 0, 16, 16),
		"shape": "ring",
		"desc": "Slow all nearby foes",
	},
	PowerupType.HASTE_SURGE: {
		"name": "HASTE SURGE",
		"short": "HST",
		"color": Color("#ffd23f"),
		"region": Rect2(192, 0, 16, 16),
		"shape": "diamond",
		"desc": "Speed & fire-rate surge",
	},
	PowerupType.DECOY: {
		"name": "DECOY",
		"short": "DEC",
		"color": Color("#52d681"),
		"region": Rect2(208, 0, 16, 16),
		"shape": "circle",
		"desc": "Spawn a distracting blob",
	},
	PowerupType.PHASE_STEP: {
		"name": "PHASE STEP",
		"short": "PHS",
		"color": Color("#c77dff"),
		"region": Rect2(224, 0, 16, 16),
		"shape": "hex",
		"desc": "Brief invulnerable step",
	},
	PowerupType.CHAIN_PULSE: {
		"name": "CHAIN ZAP",
		"short": "CHN",
		"color": Color("#ffd23f"),
		"region": Rect2(240, 0, 16, 16),
		"shape": "ring",
		"desc": "Zap & stun nearby foes",
	},
}

const MAPS: Array[Dictionary] = [
	{
		"id": "classic",
		"name": "Classic Arena",
		"subtitle": "Slate Night • Balanced cover & center fights",
		"path": "res://maps/map_classic.tscn",
		"accent": Color("#63a4ff"),
	},
	{
		"id": "pillars",
		"name": "Pillar Maze",
		"subtitle": "Mossy Temple • Tight 1-block gaps & ricochets",
		"path": "res://maps/map_pillars.tscn",
		"accent": Color("#52d681"),
	},
	{
		"id": "crossfire",
		"name": "Crossfire Bunker",
		"subtitle": "Amber Foundry • Central fort & side flanks",
		"path": "res://maps/map_crossfire.tscn",
		"accent": Color("#ff9f43"),
	},
	{
		"id": "bridges",
		"name": "Twin Bridges",
		"subtitle": "Frost Citadel • Dual lanes & narrow center cut",
		"path": "res://maps/map_bridges.tscn",
		"accent": Color("#70d6ff"),
	},
	{
		"id": "pinball",
		"name": "Pinball Pit",
		"subtitle": "Sunset Arcade • Bouncy bumpers & angled cover",
		"path": "res://maps/map_pinball.tscn",
		"accent": Color("#e07aff"),
	},
	{
		"id": "lanes",
		"name": "Split Lanes",
		"subtitle": "Desert Ruin • 3 staggered lanes & choke gates",
		"path": "res://maps/map_lanes.tscn",
		"accent": Color("#ffd23f"),
	},
	{
		"id": "volcano",
		"name": "Volcano Forge",
		"subtitle": "Obsidian Magma • Ringed forge & corner bumpers",
		"path": "res://maps/map_volcano.tscn",
		"accent": Color("#ff595e"),
	},
	{
		"id": "neon",
		"name": "Neon Grid",
		"subtitle": "Cyber Plum • Checkerboard ricochet maze",
		"path": "res://maps/map_neon.tscn",
		"accent": Color("#2ec4b6"),
	},
	{
		"id": "glacier",
		"name": "Glacier Vault",
		"subtitle": "Deep Arctic • Outer flanks & 1-tile center vault",
		"path": "res://maps/map_glacier.tscn",
		"accent": Color("#70d6ff"),
	},
	{
		"id": "crimson_spiral",
		"name": "Crimson Spiral",
		"subtitle": "Crimson Forge • Twisting spiral cover",
		"path": "res://maps/map_runtime.tscn",
		"layout": "spiral",
		"theme": "crimson",
		"variant": 0,
		"accent": Color("#ff6b6b"),
	},
	{
		"id": "emerald_lattice",
		"name": "Emerald Lattice",
		"subtitle": "Jade Grid • Broken lattice sightlines",
		"path": "res://maps/map_runtime.tscn",
		"layout": "checker",
		"theme": "emerald",
		"variant": 1,
		"accent": Color("#52d681"),
	},
	{
		"id": "violet_hourglass",
		"name": "Violet Hourglass",
		"subtitle": "Amethyst Hall • Pinched center, wide flanks",
		"path": "res://maps/map_runtime.tscn",
		"layout": "hourglass",
		"theme": "violet",
		"variant": 0,
		"accent": Color("#c77dff"),
	},
	{
		"id": "frost_diamond",
		"name": "Frost Diamond",
		"subtitle": "Pale Ice • Diamond ring with four gates",
		"path": "res://maps/map_runtime.tscn",
		"layout": "diamond",
		"theme": "frost",
		"variant": 0,
		"accent": Color("#8ee8ff"),
	},
	{
		"id": "amber_twin_forts",
		"name": "Amber Twin Forts",
		"subtitle": "Sun Foundry • Two forts, one bridge",
		"path": "res://maps/map_runtime.tscn",
		"layout": "twin_fort",
		"theme": "amber",
		"variant": 0,
		"accent": Color("#ffb703"),
	},
	{
		"id": "neon_gates",
		"name": "Neon Gates",
		"subtitle": "Cyber Plum • Gated cross-lanes",
		"path": "res://maps/map_runtime.tscn",
		"layout": "gates",
		"theme": "cyber",
		"variant": 0,
		"accent": Color("#2ec4b6"),
	},
	{
		"id": "obsidian_ring",
		"name": "Obsidian Ring",
		"subtitle": "Black Glass • Open ring, fast rotations",
		"path": "res://maps/map_runtime.tscn",
		"layout": "ring",
		"theme": "obsidian",
		"variant": 0,
		"accent": Color("#ff7b54"),
	},
	{
		"id": "desert_checker",
		"name": "Desert Checker",
		"subtitle": "Dune Ruin • Checkered cover",
		"path": "res://maps/map_runtime.tscn",
		"layout": "checker",
		"theme": "desert",
		"variant": 0,
		"accent": Color("#ffd23f"),
	},
	{
		"id": "arctic_hourglass",
		"name": "Arctic Hourglass",
		"subtitle": "Whiteout • Narrow center, open corners",
		"path": "res://maps/map_runtime.tscn",
		"layout": "hourglass",
		"theme": "arctic",
		"variant": 1,
		"accent": Color("#a9e8ff"),
	},
	{
		"id": "sunset_spiral",
		"name": "Sunset Spiral",
		"subtitle": "Dusk Arena • Rotating spiral fights",
		"path": "res://maps/map_runtime.tscn",
		"layout": "spiral",
		"theme": "sunset",
		"variant": 1,
		"accent": Color("#ff9f43"),
	},
	{
		"id": "emerald_gates",
		"name": "Emerald Gates",
		"subtitle": "Moss Temple • Four fortified gates",
		"path": "res://maps/map_runtime.tscn",
		"layout": "gates",
		"theme": "emerald",
		"variant": 1,
		"accent": Color("#6ee7a8"),
	},
	{
		"id": "violet_diamond",
		"name": "Violet Diamond",
		"subtitle": "Amethyst Ring • Diamond rotations",
		"path": "res://maps/map_runtime.tscn",
		"layout": "diamond",
		"theme": "violet",
		"variant": 1,
		"accent": Color("#d8a5ff"),
	},
	{
		"id": "crimson_twin_forts",
		"name": "Crimson Twin Forts",
		"subtitle": "Red Foundry • Fortify, flank, collapse",
		"path": "res://maps/map_runtime.tscn",
		"layout": "twin_fort",
		"theme": "crimson",
		"variant": 1,
		"accent": Color("#ff595e"),
	},
	{
		"id": "frost_lattice",
		"name": "Frost Lattice",
		"subtitle": "Glacier Grid • Cold ricochet lanes",
		"path": "res://maps/map_runtime.tscn",
		"layout": "checker",
		"theme": "frost",
		"variant": 1,
		"accent": Color("#70d6ff"),
	},
	{
		"id": "amber_ring",
		"name": "Amber Ring",
		"subtitle": "Golden Bowl • Ring-out pressure",
		"path": "res://maps/map_runtime.tscn",
		"layout": "ring",
		"theme": "amber",
		"variant": 1,
		"accent": Color("#f2b84b"),
	},
	{
		"id": "cyber_bridges",
		"name": "Cyber Bridges",
		"subtitle": "Neon Grid • Two central choke bridges",
		"path": "res://maps/map_runtime.tscn",
		"layout": "bridges",
		"theme": "cyber",
		"variant": 1,
		"accent": Color("#2ec4b6"),
	},
	{
		"id": "obsidian_lanes",
		"name": "Obsidian Lanes",
		"subtitle": "Black Glass • Three staggered lanes",
		"path": "res://maps/map_runtime.tscn",
		"layout": "lanes",
		"theme": "obsidian",
		"variant": 1,
		"accent": Color("#ff9f43"),
	},
	{
		"id": "moss_crossfire",
		"name": "Moss Crossfire",
		"subtitle": "Temple Yard • Central fort crossfire",
		"path": "res://maps/map_runtime.tscn",
		"layout": "crossfire",
		"theme": "moss",
		"variant": 1,
		"accent": Color("#52d681"),
	},
	{
		"id": "desert_pillars",
		"name": "Desert Pillars",
		"subtitle": "Sun Ruin • Tight pillar gaps",
		"path": "res://maps/map_runtime.tscn",
		"layout": "pillars",
		"theme": "desert",
		"variant": 1,
		"accent": Color("#ffd23f"),
	},
	{
		"id": "arctic_classic",
		"name": "Arctic Classic",
		"subtitle": "Whiteout • Balanced frozen cover",
		"path": "res://maps/map_runtime.tscn",
		"layout": "classic",
		"theme": "arctic",
		"variant": 1,
		"accent": Color("#a9e8ff"),
	},
	{
		"id": "sunset_gates",
		"name": "Sunset Gates",
		"subtitle": "Dusk Arena • Gate-control brawls",
		"path": "res://maps/map_runtime.tscn",
		"layout": "gates",
		"theme": "sunset",
		"variant": 0,
		"accent": Color("#ff9f43"),
	},
	{
		"id": "emerald_sanctuary",
		"name": "Emerald Sanctuary",
		"subtitle": "Forest Shrine • Four-corner cover",
		"path": "res://maps/map_runtime.tscn",
		"layout": "sanctuary",
		"theme": "emerald",
		"variant": 0,
		"accent": Color("#52d681"),
	},
	{
		"id": "crimson_bunker",
		"name": "Crimson Bunker",
		"subtitle": "Iron Bastion • Dual side bunkers",
		"path": "res://maps/map_runtime.tscn",
		"layout": "bunker",
		"theme": "crimson",
		"variant": 0,
		"accent": Color("#ff6b6b"),
	},
	{
		"id": "frost_alley",
		"name": "Frost Alley",
		"subtitle": "Ice Lanes • Staggered ricochet alleys",
		"path": "res://maps/map_runtime.tscn",
		"layout": "alley",
		"theme": "frost",
		"variant": 0,
		"accent": Color("#70d6ff"),
	},
]

# Editable player slot names (defaulted to Player 1..4)
var slot_names: Array[String] = ["Player 1", "Player 2", "Player 3", "Player 4"]

# Persistent runtime settings
var master_volume := 0.85
var sfx_enabled := true
var screen_shake_enabled := true
var screen_shake_scale := 1.0
var fullscreen_enabled := true
var gameplay_input_enabled := false

var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor := 0
var _hitstop_token := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	_build_sfx_cache()
	for i in range(8):
		var player := AudioStreamPlayer.new()
		player.volume_db = -10.0
		add_child(player)
		_sfx_players.append(player)
	apply_settings()


func apply_settings() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(master_volume, 0.001)))
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.01)

	if DisplayServer.get_name() != "headless":
		var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != target_mode:
			DisplayServer.window_set_mode(target_mode)


func pick_random_name(exclude: Array[String] = []) -> String:
	var pool: Array[String] = []
	for candidate in HUMAN_NAMES:
		if not exclude.has(candidate):
			pool.append(candidate)
	if pool.is_empty():
		pool = HUMAN_NAMES.duplicate()
	return pool[randi() % pool.size()]


func get_slot_name(slot: int) -> String:
	if slot >= 0 and slot < slot_names.size():
		var cleaned := slot_names[slot].strip_edges()
		if not cleaned.is_empty():
			return cleaned
	return "Player %d" % (slot + 1)


func toggle_fullscreen() -> void:
	fullscreen_enabled = not fullscreen_enabled
	apply_settings()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		toggle_fullscreen()


func get_node_safe(parent: Node, path: NodePath, context: String = "") -> Node:
	if parent == null:
		push_warning("GameConfig.get_node_safe: null parent for path '%s' (%s)" % [path, context])
		return null
	var node := parent.get_node_or_null(path)
	if node == null:
		var owner_label: String = str(parent.get_path()) if parent.is_inside_tree() else str(parent.name)
		push_warning("Missing node '%s' on '%s'%s" % [
			path,
			owner_label,
			(" (" + context + ")") if not context.is_empty() else ""
		])
	return node


func get_powerup_info(ptype: int) -> Dictionary:
	if POWERUP_DATA.has(ptype):
		return POWERUP_DATA[ptype]
	return {
		"name": "NONE",
		"short": "-",
		"color": Color("#e8dcc8"),
		"region": Rect2(0, 0, 16, 16),
		"shape": "circle",
		"desc": "",
	}


func trigger_hitstop(duration: float = 0.045, time_scale: float = 0.05) -> void:
	_hitstop_token += 1
	var my_token := _hitstop_token
	Engine.time_scale = clampf(time_scale, 0.01, 1.0)
	var timer := get_tree().create_timer(duration, true, false, true)
	await timer.timeout
	if _hitstop_token == my_token:
		Engine.time_scale = 1.0


func reset_time_scale() -> void:
	_hitstop_token += 1
	Engine.time_scale = 1.0


func play_sfx(kind: StringName, pitch_scale: float = 1.0, volume_offset_db: float = 0.0) -> void:
	if not sfx_enabled or _sfx_players.is_empty() or not _sfx_cache.has(kind):
		return
	var player := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stream = _sfx_cache[kind]
	player.pitch_scale = clampf(pitch_scale, 0.4, 2.5)
	player.volume_db = -10.0 + volume_offset_db
	player.play()


func device_label(device_id: int) -> String:
	if device_id == DEVICE_KEYBOARD:
		return "KB + Mouse"
	if device_id == DEVICE_BOT:
		return "Bot"
	if device_id >= 0:
		return "Controller %d" % (device_id + 1)
	return "Open"


func _build_sfx_cache() -> void:
	_sfx_cache[&"shoot"] = _make_tone(480.0, 220.0, 0.09, 0.4, false)
	_sfx_cache[&"power_shoot"] = _make_tone(780.0, 260.0, 0.14, 0.55, true)
	_sfx_cache[&"bounce"] = _make_tone(620.0, 880.0, 0.06, 0.35, false)
	_sfx_cache[&"shatter"] = _make_tone(240.0, 90.0, 0.11, 0.45, true)
	_sfx_cache[&"hit"] = _make_tone(190.0, 65.0, 0.14, 0.6, true)
	_sfx_cache[&"parry"] = _make_tone(920.0, 1480.0, 0.12, 0.5, false)
	_sfx_cache[&"dash"] = _make_tone(320.0, 140.0, 0.08, 0.3, true)
	_sfx_cache[&"bash"] = _make_tone(280.0, 110.0, 0.11, 0.5, true)
	_sfx_cache[&"shield"] = _make_tone(520.0, 1040.0, 0.16, 0.4, false)
	_sfx_cache[&"pulse"] = _make_tone(160.0, 520.0, 0.22, 0.55, true)
	_sfx_cache[&"pop"] = _make_tone(420.0, 120.0, 0.14, 0.65, true)
	_sfx_cache[&"empty"] = _make_tone(180.0, 140.0, 0.05, 0.25, false)
	_sfx_cache[&"win"] = _make_tone(523.25, 783.99, 0.28, 0.45, false)
	_sfx_cache[&"blink"] = _make_tone(1080.0, 420.0, 0.13, 0.42, false)
	_sfx_cache[&"smoke"] = _make_tone(260.0, 120.0, 0.24, 0.35, true)
	_sfx_cache[&"pierce"] = _make_tone(700.0, 1200.0, 0.12, 0.45, true)
	_sfx_cache[&"aegis"] = _make_tone(640.0, 1320.0, 0.2, 0.45, false)
	_sfx_cache[&"gravity"] = _make_tone(420.0, 110.0, 0.3, 0.4, true)
	_sfx_cache[&"mine"] = _make_tone(300.0, 80.0, 0.2, 0.6, true)
	_sfx_cache[&"slow"] = _make_tone(600.0, 260.0, 0.26, 0.4, false)
	_sfx_cache[&"haste"] = _make_tone(520.0, 1180.0, 0.2, 0.4, false)
	_sfx_cache[&"decoy"] = _make_tone(460.0, 300.0, 0.18, 0.38, false)
	_sfx_cache[&"phase"] = _make_tone(900.0, 1500.0, 0.16, 0.36, false)
	_sfx_cache[&"chain"] = _make_tone(1180.0, 320.0, 0.22, 0.55, true)


func _make_tone(freq_start: float, freq_end: float, duration: float, amp: float, noisy: bool) -> AudioStreamWAV:
	var mix_rate := 22050
	var count := maxi(1, int(duration * mix_rate))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(mix_rate)
		var wave := sin(phase)
		if noisy:
			wave = wave * 0.65 + randf_range(-0.35, 0.35)
		var env := (1.0 - t) * (1.0 - t)
		var sample := int(clampf(wave * amp * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav
