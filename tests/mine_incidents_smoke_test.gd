extends SceneTree

var game: Node
var save_path := "user://capybara_mines_v3.json"
var save_existed := false
var saved_data := ""

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	save_existed = FileAccess.file_exists(save_path)
	if save_existed:
		var file := FileAccess.open(save_path, FileAccess.READ)
		if file != null:
			saved_data = file.get_as_text()
			file.close()

	var packed := load("res://Main.tscn") as PackedScene
	if packed == null:
		_fail("Main.tscn could not load")
		return
	game = packed.instantiate()
	root.add_child(game)
	await process_frame
	game.set("gameplay_started", true)

	var state: Dictionary = game.get("state")
	var columns: Array = []
	columns.resize(81)
	columns.fill(0)
	var site: Dictionary = game.call("_make_mine_site", "incident_test", "Тестовая шахта", 0.0, 0.0, columns, 120)
	site["geology"] = "gold"
	site["site_buildings"] = {"extractor": 2, "smelter": 2, "trade_route": 1, "warehouse": 1}
	state["mine_sites"] = [site]
	state["active_mine_id"] = "incident_test"
	state["coins"] = 10000
	state["gems"] = 0
	state["forge_blueprints"] = 0
	game.call("_refresh_ui")

	# Rich vein: block rewards gain a multiplier, progress is tracked and the reward is claimable only at target.
	if not bool(game.call("_trigger_mine_incident", "incident_test", "gold_vein")):
		_fail("gold vein incident did not trigger")
		return
	var current: Dictionary = game.call("_get_active_mine")
	if str(current.get("incident_id", "")) != "gold_vein" or not bool(game.get("incident_panel").visible):
		_fail("gold vein panel or state missing")
		return
	var target := int(current.get("incident_target", 0))
	if target < 6:
		_fail("gold vein target is below its minimum")
		return
	var coins_before := int(state["coins"])
	game.call("_resolve_mine_incident")
	if str((game.call("_get_active_mine") as Dictionary).get("incident_id", "")) != "gold_vein" or int(state["coins"]) != coins_before:
		_fail("gold vein was claimable before mining its target")
		return
	for i in range(target):
		game.call("_progress_mine_incident_from_block")
	current = game.call("_get_active_mine")
	if absf(float(current.get("incident_progress", 0.0)) - float(target)) > 0.001:
		_fail("gold vein progress did not reach its target")
		return
	coins_before = int(state["coins"])
	game.call("_resolve_mine_incident")
	current = game.call("_get_active_mine")
	if int(state["coins"]) <= coins_before or not str(current.get("incident_id", "")).is_empty():
		_fail("gold vein reward was not paid and cleared")
		return
	var coins_after_claim := int(state["coins"])
	game.call("_resolve_mine_incident")
	if int(state["coins"]) != coins_after_claim:
		_fail("gold vein reward could be claimed more than once")
		return
	print("GOLD_VEIN_PROGRESS_REWARD_AND_ANTI_DUPLICATE_OK")

	# Cave-in slows this site only; it can be cleared with coins or left to expire.
	var normal_speed := float(game.call("_speed_multiplier"))
	if not bool(game.call("_trigger_mine_incident", "incident_test", "cave_in")):
		_fail("cave-in did not trigger")
		return
	var cave_speed := float(game.call("_speed_multiplier"))
	current = game.call("_get_active_mine")
	var cave_cost := int(current.get("incident_clear_cost", 0))
	if cave_speed >= normal_speed or cave_cost <= 0 or not bool(game.get("incident_panel").visible):
		_fail("cave-in did not apply its speed penalty or price")
		return
	state["coins"] = cave_cost - 1
	game.call("_resolve_mine_incident")
	if str((game.call("_get_active_mine") as Dictionary).get("incident_id", "")) != "cave_in":
		_fail("cave-in cleared without payment")
		return
	state["coins"] = cave_cost + 100
	game.call("_resolve_mine_incident")
	current = game.call("_get_active_mine")
	if not str(current.get("incident_id", "")).is_empty() or absf(float(game.call("_speed_multiplier")) - normal_speed) > 0.001:
		_fail("cave-in did not clear and restore work speed")
		return
	print("CAVE_IN_PENALTY_AND_PAID_CLEAR_OK")

	# Flood reduces extractor capacity while present and is cleared by pumping.
	current = game.call("_get_active_mine")
	current["site_buildings"] = {"extractor": 2}
	state["mine_sites"] = [current]
	var dry_rate: Dictionary = game.call("_site_economy_rates", current)
	if not bool(game.call("_trigger_mine_incident", "incident_test", "flood")):
		_fail("flood incident did not trigger")
		return
	current = game.call("_get_active_mine")
	var wet_rate: Dictionary = game.call("_site_economy_rates", current)
	var pump_cost := int(current.get("incident_clear_cost", 0))
	if float(wet_rate["ore_per_min"]) >= float(dry_rate["ore_per_min"]) or pump_cost <= 0:
		_fail("flood did not reduce extractor production")
		return
	state["coins"] = pump_cost + 100
	game.call("_resolve_mine_incident")
	current = game.call("_get_active_mine")
	if not str(current.get("incident_id", "")).is_empty():
		_fail("flood did not clear after pumping")
		return
	print("FLOOD_PRODUCTION_PENALTY_AND_PUMP_OK")

	# Ancient cache rewards coins, gems and possibly a blueprint exactly once.
	if not bool(game.call("_trigger_mine_incident", "incident_test", "ancient_cache")):
		_fail("ancient cache did not trigger")
		return
	current = game.call("_get_active_mine")
	var ancient_coins := int(current.get("incident_reward_coins", 0))
	var ancient_gems := int(current.get("incident_reward_gems", 0))
	var ancient_blueprints := int(current.get("incident_reward_blueprints", 0))
	coins_before = int(state["coins"])
	var gems_before := int(state["gems"])
	var blueprints_before := int(state["forge_blueprints"])
	game.call("_resolve_mine_incident")
	current = game.call("_get_active_mine")
	if int(state["coins"]) != coins_before + ancient_coins or int(state["gems"]) != gems_before + ancient_gems or int(state["forge_blueprints"]) != blueprints_before + ancient_blueprints:
		_fail("ancient cache rewards were not granted correctly")
		return
	if not str(current.get("incident_id", "")).is_empty():
		_fail("ancient cache remained active after opening")
		return
	coins_after_claim = int(state["coins"])
	game.call("_resolve_mine_incident")
	if int(state["coins"]) != coins_after_claim:
		_fail("ancient cache reward could be claimed twice")
		return
	print("ANCIENT_CACHE_REWARD_AND_ANTI_DUPLICATE_OK")

	# Expiration is safe and starts a new cooldown; old saves are migrated.
	if not bool(game.call("_trigger_mine_incident", "incident_test", "gold_vein")):
		_fail("expiration incident setup failed")
		return
	current = game.call("_get_active_mine")
	current["incident_time_left"] = 0.1
	var sites: Array = state["mine_sites"]
	sites[0] = current
	state["mine_sites"] = sites
	game.set("mine_incident_tick_timer", 0.0)
	game.call("_update_mine_incidents", 0.6)
	current = game.call("_get_active_mine")
	if not str(current.get("incident_id", "")).is_empty() or float(current.get("incident_cooldown", 0.0)) <= 0.0:
		_fail("expired incident did not clear and start its cooldown")
		return
	var legacy_site: Dictionary = {"id": "legacy_incident_site", "max_depth": 55}
	game.call("_ensure_site_incident", legacy_site)
	if not str(legacy_site.get("incident_id", "")).is_empty() or float(legacy_site.get("incident_cooldown", -1.0)) < 0.0:
		_fail("legacy site did not receive safe incident defaults")
		return
	if bool(game.get("incident_panel").visible):
		_fail("incident panel remained visible after incident expiration")
		return
	print("INCIDENT_EXPIRY_COOLDOWN_AND_LEGACY_MIGRATION_OK")

	# Cooldowns roll incidents automatically, and offline time expires temporary hazards.
	var auto_site: Dictionary = game.call("_make_mine_site", "incident_auto", "Автоматическая шахта", 0.0, 0.0, columns, 125)
	auto_site["incident_cooldown"] = 0.0
	state["mine_sites"] = [auto_site]
	state["active_mine_id"] = "incident_auto"
	game.set("mine_incident_tick_timer", 0.0)
	game.call("_update_mine_incidents", 0.6)
	current = game.call("_get_active_mine")
	if not ["gold_vein", "cave_in", "flood", "ancient_cache"].has(str(current.get("incident_id", ""))):
		_fail("incident cooldown did not roll a random mine incident")
		return
	var offline_site: Dictionary = game.call("_make_mine_site", "incident_offline", "Офлайн шахта", 0.0, 0.0, columns, 125)
	offline_site["incident_id"] = "flood"
	offline_site["incident_time_left"] = 25.0
	offline_site["economy_last_unix"] = Time.get_unix_time_from_system() - 240.0
	state["mine_sites"] = [offline_site]
	state["active_mine_id"] = "incident_offline"
	game.call("_apply_offline_site_economy")
	current = game.call("_get_active_mine")
	if not str(current.get("incident_id", "")).is_empty() or float(current.get("incident_cooldown", 0.0)) <= 0.0:
		_fail("offline elapsed time did not expire the mine incident")
		return
	print("AUTOMATIC_INCIDENT_ROLL_AND_OFFLINE_EXPIRY_OK")

	# A different site keeps its own incident timer/state.
	var first_site: Dictionary = game.call("_make_mine_site", "incident_test", "Первая шахта", 0.0, 0.0, columns, 120)
	var second: Dictionary = game.call("_make_mine_site", "incident_test_2", "Вторая шахта", 250.0, 0.0, columns, 100)
	var two_sites: Array = [first_site, second]
	state["mine_sites"] = two_sites
	state["active_mine_id"] = "incident_test_2"
	if not bool(game.call("_trigger_mine_incident", "incident_test_2", "ancient_cache")):
		_fail("second site incident did not trigger")
		return
	state["active_mine_id"] = "incident_test"
	game.call("_refresh_mine_incident_ui")
	current = game.call("_get_active_mine")
	if not str(current.get("incident_id", "")).is_empty() or bool(game.get("incident_panel").visible):
		_fail("incident state or UI leaked from the second mine into the first")
		return
	state["active_mine_id"] = "incident_test_2"
	game.call("_refresh_mine_incident_ui")
	if not bool(game.get("incident_panel").visible) or str((game.call("_get_active_mine") as Dictionary).get("incident_id", "")) != "ancient_cache":
		_fail("incident UI did not follow the active mine")
		return
	print("INCIDENT_STATE_AND_UI_ISOLATED_PER_MINE_OK")

	_restore_save()
	print("MINE_INCIDENTS_SMOKE_TEST_PASS")
	quit(0)


func _fail(message: String) -> void:
	push_error("MINE_INCIDENTS_SMOKE_TEST_FAIL: " + message)
	_restore_save()
	quit(1)


func _restore_save() -> void:
	if save_existed:
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		if file != null:
			file.store_string(saved_data)
			file.close()
	elif FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
