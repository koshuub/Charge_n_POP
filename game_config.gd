extends Node

## Single source of truth for collision layers, player colors, match constants,
## map metadata, safe node lookups, and lightweight procedural retro SFX.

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
const PLAYER_MAX_HEALTH := 3

const DEVICE_KEYBOARD := -1
const DEVICE_BOT := -2
const DEVICE_EMPTY := -99

const PLAYER_COLORS: Array[Color] = [
	Color("#ff4545"), # Red
	Color("#438aff"), # Blue
	Color("#49db78"), # Green
	Color("#ffd447"), # Yellow
]

const PLAYER_NAMES: Array[String] = [
	"Red",
	"Blue",
	"Green",
	"Yellow",
]

const MAPS: Array[Dictionary] = [
	{
		"id": "classic",
		"name": "Classic Arena",
		"subtitle": "Balanced cover & open center skirmishes",
		"path": "res://maps/map_classic.tscn",
	},
	{
		"id": "pillars",
		"name": "Pillar Maze",
		"subtitle": "Angled stone columns built for 2-bounce trick shots",
		"path": "res://maps/map_pillars.tscn",
	},
	{
		"id": "crossfire",
		"name": "Crossfire Bunker",
		"subtitle": "Central stronghold & fast flanking lanes",
		"path": "res://maps/map_crossfire.tscn",
	},
]

var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor := 0
var _hitstop_token := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_build_sfx_cache()
	for i in range(8):
		var player := AudioStreamPlayer.new()
		player.volume_db = -10.0
		add_child(player)
		_sfx_players.append(player)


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
	if _sfx_players.is_empty() or not _sfx_cache.has(kind):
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
		return "AI Bot"
	if device_id >= 0:
		return "Pad %d" % (device_id + 1)
	return "Empty"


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
	_sfx_cache[&"win"] = _make_tone(523.25, 783.99, 0.28, 0.45, false)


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
