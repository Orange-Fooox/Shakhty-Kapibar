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
    state["coins"] = 100000000
    state["gems"] = 200
    state["rebirths"] = 0
    state["skills"] = {}
    state["base_buildings"] = {}
    state["worker_counts"] = {}
    state["worker_levels"] = {}
    state["worker_traits"] = {}
    state["forge_levels"] = {}
    state["relics"] = [false, false, false, false, false, false, false, false]
    state["giant_time"] = 0.0
    state["fever_time"] = 0.0

    game.call("_reset_mine_world")
    var empty_columns: Array = []
    empty_columns.resize(81)
    for i in range(empty_columns.size()):
        empty_columns[i] = 0
    var first: Dictionary = game.call("_make_mine_site", "mine_1", "Главная шахта", 0.0, 0.0, empty_columns, 0)
    var second: Dictionary = game.call("_make_mine_site", "mine_2_test", "Восточная шахта", 220.0, 0.0, empty_columns, 0)
    state["mine_sites"] = [first, second]
    state["active_mine_id"] = "mine_1"
    state["max_depth"] = 0
    state["global_max_depth"] = 0
    state["goal_index"] = 0
    var columns: Array = game.get("column_depths")
    for i in range(columns.size()):
        columns[i] = 0
    game.get("world_root").position = Vector3.ZERO
    game.call("_rebuild_mine_from_save")
    game.call("_refresh_base_building_nodes")
    game.call("_refresh_site_building_nodes")
    game.call("_show_tab", "site")

    if not bool(game.get("site_scroll").visible):
        _fail("site infrastructure tab is not visible")
        return
    if str(game.get("active_tab")) != "site":
        _fail("site infrastructure tab was not selected")
        return
    print("SITE_INFRASTRUCTURE_TAB_OK")

    # Account-wide baseline makes the four local bonuses easy to isolate.
    var base_coin := float(game.call("_coin_multiplier"))
    var base_speed := float(game.call("_speed_multiplier"))
    var base_gem := float(game.call("_gem_chance"))
    var base_guard := float(game.call("_enemy_damage_multiplier"))
    if absf(base_coin - 1.0) > 0.0001 or absf(base_speed - 1.0) > 0.0001 or absf(base_gem - 0.03) > 0.0001 or absf(base_guard - 1.0) > 0.0001:
        _fail("unexpected baseline multipliers: %.3f %.3f %.3f %.3f" % [base_coin, base_speed, base_gem, base_guard])
        return

    var coins_before := int(state["coins"])
    for building_id in ["lift", "refinery", "survey", "guard"]:
        game.call("_upgrade_site_building", building_id)
    if int(state["coins"]) >= coins_before:
        _fail("site infrastructure did not charge coins")
        return
    for building_id in ["lift", "refinery", "survey", "guard"]:
        if int(game.call("_site_building_level", building_id)) != 1:
            _fail("site upgrade did not save level one: " + building_id)
            return
    if absf(float(game.call("_coin_multiplier")) - 1.07) > 0.001:
        _fail("refinery bonus is not local +7%")
        return
    if absf(float(game.call("_speed_multiplier")) - 1.05) > 0.001:
        _fail("lift bonus is not local +5%")
        return
    if absf(float(game.call("_gem_chance")) - 0.038) > 0.001:
        _fail("survey bonus is not local +0.8 percentage points")
        return
    if absf(float(game.call("_enemy_damage_multiplier")) - 0.95) > 0.001:
        _fail("guard post does not reduce local enemy damage by 5%")
        return
    var site_nodes: Dictionary = game.get("site_building_nodes")
    if site_nodes.size() != 4:
        _fail("four local structure models were not spawned")
        return
    print("SITE_BUILDINGS_AND_BONUSES_OK: lift +5%, refinery +7%, survey +0.8pp, guard -5%")

    # Switching sites must remove the previous site's buildings and load the other site's levels.
    game.call("_load_mine_site", "mine_2_test")
    if int(game.call("_site_building_level", "refinery")) != 0:
        _fail("second pit inherited the first pit's refinery")
        return
    if (game.get("site_building_nodes") as Dictionary).size() != 0:
        _fail("first pit's structures remained visible on the second pit")
        return
    game.call("_upgrade_site_building", "refinery")
    if int(game.call("_site_building_level", "refinery")) != 1:
        _fail("second pit could not build its own refinery")
        return
    game.call("_load_mine_site", "mine_1")
    if int(game.call("_site_building_level", "lift")) != 1 or int(game.call("_site_building_level", "refinery")) != 1:
        _fail("first pit's infrastructure was lost after switching back")
        return
    if (game.get("site_building_nodes") as Dictionary).size() != 4:
        _fail("first pit's physical structures did not return")
        return
    game.call("_save_game")
    game.call("_load_game")
    state = game.get("state")
    if (game.call("_get_active_mine") as Dictionary).get("site_buildings", {}).get("survey", 0) != 1:
        _fail("site infrastructure did not survive save/load")
        return
    if (state["mine_sites"] as Array).size() != 2:
        _fail("save/load changed the number of mine sites")
        return
    print("SITE_INFRASTRUCTURE_SWITCH_AND_SAVE_OK")

    # Rebirth resets the progress of every pit, but preserves locations, geology and infrastructure.
    var sites: Array = state["mine_sites"]
    for site_index in range(sites.size()):
        var site: Dictionary = sites[site_index]
        var deep_columns: Array = []
        deep_columns.resize(81)
        for i in range(deep_columns.size()):
            deep_columns[i] = 150
        site["column_depths"] = deep_columns
        site["max_depth"] = 150
        site["goal_index"] = 4
        sites[site_index] = site
    state["mine_sites"] = sites
    state["global_max_depth"] = 150
    state["max_depth"] = 150
    state["gems"] = 200
    state["coins"] = 999999
    game.call("_do_rebirth")
    if int(state["global_max_depth"]) != 0 or int(state["max_depth"]) != 0:
        _fail("rebirth left a stale global or active depth")
        return
    for site_value in state["mine_sites"]:
        var site: Dictionary = site_value
        if int(site.get("max_depth", -1)) != 0:
            _fail("rebirth did not reset every mine")
            return
        for depth_value in site.get("column_depths", []):
            if int(depth_value) != 0:
                _fail("rebirth left excavated columns behind")
                return
    if int(game.call("_site_building_level", "survey")) != 1:
        _fail("rebirth incorrectly deleted local infrastructure")
        return
    var rebirth_count := int(state["rebirths"])
    var coins_after_rebirth := int(state["coins"])
    var gems_after_rebirth := int(state["gems"])
    game.call("_do_rebirth")
    if int(state["rebirths"]) != rebirth_count or int(state["coins"]) != coins_after_rebirth or int(state["gems"]) != gems_after_rebirth:
        _fail("a second rebirth was possible without digging to the threshold again")
        return
    print("REBIRTH_ALL_PITS_RESET_AND_NO_FREE_REPEAT_OK")

    # A full wipe is different: it clears the capital and all per-pit infrastructure.
    state["base_buildings"] = {"warehouse": 3, "wall": 2}
    game.call("_reset_pit")
    if not (state["base_buildings"] as Dictionary).is_empty():
        _fail("full reset left capital building levels behind")
        return
    if (state["mine_sites"] as Array).size() != 1:
        _fail("full reset did not return to a single starting pit")
        return
    var reset_site: Dictionary = (state["mine_sites"] as Array)[0]
    if not (reset_site.get("site_buildings", {}) as Dictionary).is_empty():
        _fail("full reset left local infrastructure behind")
        return
    if int(state["global_max_depth"]) != 0:
        _fail("full reset left global depth behind")
        return
    print("FULL_RESET_CLEARS_CAPITAL_AND_SITE_INFRASTRUCTURE_OK")

    game.queue_free()
    await process_frame
    _restore_save()
    print("SITE_INFRASTRUCTURE_SMOKE_TEST_PASS")
    quit(0)

func _fail(message: String) -> void:
    push_error("SITE_INFRASTRUCTURE_SMOKE_TEST_FAIL: " + message)
    if is_instance_valid(game):
        game.queue_free()
    await process_frame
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
