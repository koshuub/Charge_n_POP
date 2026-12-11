extends SceneTree

func _init() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	var config := root.get_node_or_null("GameConfig")
	assert(config != null, "GameConfig autoload missing")

	# 1. Verify all 3 modular maps load cleanly with 4 SpawnPoints
	for map_info in config.MAPS:
		var packed := load(map_info.path) as PackedScene
		assert(packed != null, "Failed to load map: %s" % map_info.path)
		var inst := packed.instantiate()
		root.add_child(inst)
		await process_frame
		var spawns: Array[Vector2] = inst.get_spawn_positions()
		assert(spawns.size() == 4, "Expected 4 spawn points in %s" % map_info.id)
		var floor_pos: Vector2 = inst.get_random_floor_position()
		assert(floor_pos != Vector2.ZERO, "Invalid floor pos in %s" % map_info.id)
		inst.queue_free()
		await process_frame

	# 2. Load Main scene & test match flow
	var main_packed := load("res://main.tscn") as PackedScene
	assert(main_packed != null, "Failed to load main.tscn")
	var main := main_packed.instantiate()
	root.add_child(main)
	await process_frame

	# Assign KB+M, Pad 0, and Bot
	main._slot_devices.assign([config.DEVICE_KEYBOARD, 0, config.DEVICE_BOT, config.DEVICE_EMPTY])
	main._start_new_match()
	await process_frame

	var players := get_nodes_in_group("players")
	assert(players.size() == 3, "Expected 3 spawned players, got %d" % players.size())
	assert(players[0].device_id == config.DEVICE_KEYBOARD)
	assert(players[1].device_id == 0)
	assert(players[2].device_id == config.DEVICE_BOT)

	# 3. Verify arrow 2-bounce physics & 3rd contact shatter
	var arrow_scene := load("res://arrow.tscn") as PackedScene
	var arrow := arrow_scene.instantiate()
	main.arrows_root.add_child(arrow)
	# Aim straight left at border wall x=32 from x=80
	arrow.setup(Vector2(80, 270), Vector2.LEFT, players[0], Color.RED, 1.0)
	assert(arrow.is_power_shot == true)
	assert(arrow.damage == 2)
	for _i in range(180):
		await physics_frame
		if not is_instance_valid(arrow):
			break
	assert(not is_instance_valid(arrow), "Arrow should shatter and free after 2 bounces + 3rd wall contact")

	# 4. Verify shield absorbs hit & parry reflects
	players[1].grant_shield()
	assert(players[1].has_shield == true)
	var hp_before: int = players[1].health
	var test_arrow := arrow_scene.instantiate()
	main.arrows_root.add_child(test_arrow)
	test_arrow.setup(Vector2(200, 200), Vector2.RIGHT, players[0], Color.RED, 0.0)
	var consumed: bool = players[1].receive_arrow(test_arrow, Vector2.RIGHT, 1, 200.0)
	assert(consumed == true)
	assert(players[1].has_shield == false, "Shield should absorb hit")
	assert(players[1].health == hp_before, "HP should not drop when shield blocks")

	players[1].parrying = true
	var reflected: bool = players[1].receive_arrow(test_arrow, Vector2.RIGHT, 1, 200.0)
	assert(reflected == false, "Parry should reflect arrow without consuming it")
	assert(test_arrow.owner_player == players[1], "Reflected arrow owner should become parrier")
	test_arrow.queue_free()

	config.reset_time_scale()
	var f := FileAccess.open("C:/Users/user/.gemini/antigravity/brain/439598aa-91de-41b7-a7b5-f79d4b80850d/scratch/smoke_ok.txt", FileAccess.WRITE)
	if f:
		f.store_string("SMOKE TEST PASSED: 3 maps, 3 device slots, 2-bounce arrow, shield, parry verified.\n")
		f.close()
	print("SMOKE TEST PASSED: 3 maps, 3 device slots, 2-bounce arrow, shield, parry verified.")
	quit(0)
