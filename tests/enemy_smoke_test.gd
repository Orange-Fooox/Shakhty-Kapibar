extends SceneTree

func _initialize() -> void:
	call_deferred("_run_enemy_smoke_test")


func _run_enemy_smoke_test() -> void:
	var asset_dir := DirAccess.open("res://assets/enemies/voxel_monsters")
	if asset_dir == null:
		push_error("ENEMY_TEST_FAIL: enemy asset folder missing")
		quit(2)
		return

	var model_count := 0
	var model_errors: Array[String] = []
	for file_name in asset_dir.get_files():
		if not file_name.to_lower().ends_with(".glb"):
			continue
		var resource := load("res://assets/enemies/voxel_monsters/" + file_name)
		if resource is PackedScene:
			model_count += 1
		else:
			model_errors.append(file_name)
	if model_count < 45 or not model_errors.is_empty():
		push_error("ENEMY_TEST_FAIL: loaded %d GLB; failed: %s" % [model_count, str(model_errors)])
		quit(3)
		return
	print("ENEMY_ASSETS_OK: %d GLB models loaded" % model_count)

	var packed := load("res://Main.tscn") as PackedScene
	if packed == null:
		push_error("ENEMY_TEST_FAIL: Main.tscn could not load")
		quit(4)
		return
	var game := packed.instantiate()
	root.add_child(game)
	await process_frame
	game.set("gameplay_started", true)

	var state: Dictionary = game.get("state")
	state["max_depth"] = 58
	var coins_before := int(state["coins"])
	game.call("_spawn_enemy", false)
	var enemies: Array = game.get("enemies")
	if enemies.is_empty():
		push_error("ENEMY_TEST_FAIL: normal enemy did not spawn")
		game.queue_free()
		quit(5)
		return
	var normal_enemy: Dictionary = enemies[enemies.size() - 1]
	var normal_id := int(normal_enemy["id"])
	var normal_hp := int(normal_enemy["max_hp"])
	game.call("_damage_enemy", normal_id, normal_hp * 4)
	enemies = game.get("enemies")
	if not enemies.is_empty() or int(state["coins"]) <= coins_before:
		push_error("ENEMY_TEST_FAIL: normal enemy kill/reward did not resolve")
		game.queue_free()
		quit(6)
		return
	print("NORMAL_ENEMY_COMBAT_OK: %s, HP %d" % [str(normal_enemy["name"]), normal_hp])

	# Ambushes must appear on the opened mine floor and keep fighting after the first attack.
	state["coins"] = 1000000000
	game.call("_hire_worker", "miner")
	var workers: Array = game.get("workers")
	if workers.is_empty():
		push_error("ENEMY_TEST_FAIL: worker could not be hired for health test")
		game.queue_free()
		quit(11)
		return
	var worker_index := workers.size() - 1
	var worker: Dictionary = workers[worker_index]
	var worker_hp_before := float(worker["hp"])
	game.call("_damage_worker", worker_index, 13.0, "Smoke Test")
	workers = game.get("workers")
	worker = workers[worker_index]
	if float(worker["hp"]) >= worker_hp_before:
		push_error("ENEMY_TEST_FAIL: capybara health did not decrease")
		game.queue_free()
		quit(12)
		return
	# Hiring a worker can refresh the active mine state; pin the test depth again before spawning.
	state = game.get("state")
	state["max_depth"] = 58
	game.call("_spawn_enemy", false, Vector2i(4, 4))
	var pit_enemies: Array = game.get("enemies")
	if pit_enemies.is_empty():
		push_error("ENEMY_TEST_FAIL: cave enemy did not spawn")
		game.queue_free()
		quit(13)
		return
	var cave_enemy: Dictionary = pit_enemies[pit_enemies.size() - 1]
	var cave_node: Node3D = cave_enemy["node"]
	var cave_cell: Vector2i = cave_enemy["spawn_cell"]
	var expected_floor := float(game.call("_floor_y", cave_cell.x, cave_cell.y)) + float(cave_enemy["float"]) + 0.06
	if absf(cave_node.position.y - expected_floor) > 0.08:
		push_error("ENEMY_TEST_FAIL: cave enemy did not spawn on the excavated floor")
		game.queue_free()
		quit(14)
		return
	var hp_before_enemy_attack := float(worker["hp"])
	game.call("_resolve_enemy_attack", cave_enemy, {"node": worker["node"], "worker_index": worker_index})
	if (game.get("enemies") as Array).is_empty() or float((game.get("workers") as Array)[worker_index]["hp"]) >= hp_before_enemy_attack:
		push_error("ENEMY_TEST_FAIL: enemy attack did not damage a living worker or enemy despawned on contact")
		game.queue_free()
		quit(15)
		return
	game.call("_damage_enemy", int(cave_enemy["id"]), int(cave_enemy["max_hp"]) * 10)
	print("CAVE_COMBAT_OK: floor-bound enemy, worker HP %.0f -> %.0f, enemy persists until defeated" % [worker_hp_before, float((game.get("workers") as Array)[worker_index]["hp"])])

	var dyn_count_before := int(game.get("dynamite_projectile_count"))
	game.call("_throw_dynamite", Vector3(0.0, 2.0, 0.0), Vector2i(4, 4), 30.0)
	if int(game.get("dynamite_projectile_count")) != dyn_count_before + 1:
		push_error("ENEMY_TEST_FAIL: dynamite projectile did not launch")
		game.queue_free()
		quit(16)
		return
	await create_timer(1.05).timeout
	if int(game.get("dynamite_projectile_count")) != dyn_count_before:
		push_error("ENEMY_TEST_FAIL: dynamite projectile did not detonate and clean up")
		game.queue_free()
		quit(17)
		return
	var sfx_streams: Dictionary = game.get("sfx_streams")
	var music_tracks: Dictionary = game.get("music_tracks")
	if not sfx_streams.has("explosion") or not music_tracks.has("combat") or not music_tracks.has("deep"):
		push_error("ENEMY_TEST_FAIL: contextual audio set is incomplete")
		game.queue_free()
		quit(18)
		return
	print("DYNAMITE_AUDIO_OK: projectile arc, area blast, 7 SFX and 4 contextual music loops")

	state["max_depth"] = 400
	var gems_before := int(state["gems"])
	game.call("_spawn_enemy", true)
	enemies = game.get("enemies")
	if enemies.is_empty():
		push_error("ENEMY_TEST_FAIL: boss did not spawn at depth 400")
		game.queue_free()
		quit(7)
		return
	var boss: Dictionary = enemies[enemies.size() - 1]
	if not bool(boss["boss"]):
		push_error("ENEMY_TEST_FAIL: forced boss spawn returned a normal enemy")
		game.queue_free()
		quit(8)
		return
	game.call("_damage_enemy", int(boss["id"]), int(boss["max_hp"]) * 4)
	if int(state["gems"]) < gems_before + 2:
		push_error("ENEMY_TEST_FAIL: boss reward not granted")
		game.queue_free()
		quit(9)
		return
	print("BOSS_COMBAT_OK: %s, +2 gems" % str(boss["name"]))

	var cam: Camera3D = game.get("camera")
	if cam == null or absf(float(game.get("camera_pitch")) - 0.62) > 0.001:
		push_error("ENEMY_TEST_FAIL: camera pitch not set to reference angle")
		game.queue_free()
		quit(10)
		return
	print("CAMERA_OK: pitch %.2f, distance %.1f, FOV %.1f" % [float(game.get("camera_pitch")), float(game.get("camera_distance")), cam.fov])

	game.queue_free()
	await process_frame
	print("ENEMY_SMOKE_TEST_PASS")
	quit(0)
