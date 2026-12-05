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
	var site: Dictionary = game.call("_make_mine_site", "contract_test", "Тестовая шахта", 0.0, 0.0, columns, 120)
	site["geology"] = "gold"
	site["site_buildings"] = {"smelter": 2, "trade_route": 1, "warehouse": 1}
	state["mine_sites"] = [site]
	state["active_mine_id"] = "contract_test"
	state["coins"] = 1000
	state["gems"] = 0
	game.call("_refresh_site_building_ui")

	# Excavation progress is stored on the active site and completion is one-shot.
	site["contract_kind"] = "excavate"
	site["contract_progress"] = 0.0
	site["contract_target"] = 2.0
	site["contract_reward_coins"] = 5000
	site["contract_reward_gems"] = 1
	site["contract_complete"] = false
	state["mine_sites"] = [site]
	game.call("_progress_active_site_contract", "excavate", 1.0)
	var current: Dictionary = game.call("_get_active_mine")
	if absf(float(current["contract_progress"]) - 1.0) > 0.001 or bool(current["contract_complete"]):
		_fail("excavation contract progress was not recorded")
		return
	game.call("_progress_active_site_contract", "excavate", 1.0)
	current = game.call("_get_active_mine")
	if not bool(current["contract_complete"]):
		_fail("excavation contract did not complete at its target")
		return
	var coins_before := int(state["coins"])
	var gems_before := int(state["gems"])
	game.call("_claim_site_contract")
	current = game.call("_get_active_mine")
	if int(state["coins"]) != coins_before + 5000 or int(state["gems"]) != gems_before + 1:
		_fail("contract reward was not paid exactly once")
		return
	if int(current["contract_cycle"]) != 1 or bool(current["contract_complete"]) or float(current["contract_progress"]) != 0.0 or str(current["contract_kind"]) == "excavate":
		_fail("next contract was not rotated and reset")
		return
	var claimed_coins := int(state["coins"])
	game.call("_claim_site_contract")
	if int(state["coins"]) != claimed_coins:
		_fail("the same contract reward could be claimed twice")
		return
	print("EXCAVATION_CONTRACT_REWARD_ROTATION_AND_ANTI_DUPLICATE_OK")

	# Smelting and passive trade both advance production contracts.
	current = game.call("_get_active_mine")
	current["contract_kind"] = "smelt"
	current["contract_progress"] = 0.0
	current["contract_target"] = 1.0
	current["contract_complete"] = false
	current["ore_stock"] = 100.0
	current["ingot_stock"] = 0.0
	current["site_buildings"] = {"smelter": 1}
	game.set("state", state)
	state["mine_sites"] = [current]
	var processed: int = game.call("_tick_site_economy", current, 60.0)
	if processed < 0 or not bool(current["contract_complete"]):
		_fail("smelt contract did not progress from refined ore")
		return
	current["contract_kind"] = "sell"
	current["contract_progress"] = 0.0
	current["contract_target"] = 1.0
	current["contract_complete"] = false
	current["ore_stock"] = 0.0
	current["ingot_stock"] = 8.0
	current["site_buildings"] = {}
	state["mine_sites"] = [current]
	state["coins"] = int(state["coins"])
	var sold: int = game.call("_sell_site_ingots", true)
	current = game.call("_get_active_mine")
	if sold <= 0 or not bool(current["contract_complete"]):
		_fail("manual sale did not progress the delivery contract")
		return
	print("SMELT_AND_TRADE_CONTRACTS_OK")

	# Manual collection, not auto-magnet pickup, advances the click-loot contract.
	current["contract_kind"] = "collect"
	current["contract_progress"] = 0.0
	current["contract_target"] = 1.0
	current["contract_complete"] = false
	state["mine_sites"] = [current]
	state["coins"] = 500
	game.get("drops").clear()
	game.call("_spawn_drop", Vector3.ZERO, 10, false)
	var loot: Array = game.get("drops")
	if loot.size() != 1:
		_fail("test coin did not spawn")
		return
	var drop_id := int(loot[0]["id"])
	if not bool(game.call("_collect_drop_by_id", drop_id, true)):
		_fail("manual coin collection failed")
		return
	current = game.call("_get_active_mine")
	if not bool(current["contract_complete"]):
		_fail("manual coin click did not complete collection contract")
		return
	print("CLICK_LOOT_CONTRACT_OK")

	# Old saves receive a valid contract without losing other site data.
	var legacy_site: Dictionary = {"id": "legacy_site", "max_depth": 45, "geology": "crystal"}
	game.call("_ensure_site_contract", legacy_site)
	if not ["excavate", "smelt", "sell", "collect"].has(str(legacy_site.get("contract_kind", ""))) or float(legacy_site.get("contract_target", 0.0)) <= 0.0:
		_fail("legacy mine was not migrated to a valid contract")
		return
	var contract_label := game.get("site_contract_label") as Label
	var contract_button := game.get("site_contract_button") as Button
	if contract_label == null or contract_button == null:
		_fail("contract UI widgets were not created")
		return
	print("LEGACY_SAVE_MIGRATION_AND_CONTRACT_UI_OK")

	_restore_save()
	print("SITE_CONTRACTS_SMOKE_TEST_PASS")
	quit(0)


func _fail(message: String) -> void:
	push_error("SITE_CONTRACTS_SMOKE_TEST_FAIL: " + message)
	_restore_save()
	quit(1)


func _restore_save() -> void:
	if save_existed:
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		if file != null:
			file.store_string(saved_data)
			file.close()
	else:
		if FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
