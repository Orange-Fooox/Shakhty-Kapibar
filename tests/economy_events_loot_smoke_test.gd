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
    state["coins"] = 100000
    state["gems"] = 0
    state["forge_blueprints"] = 0
    state["rebirths"] = 0
    state["skills"] = {}
    state["base_buildings"] = {}
    state["worker_counts"] = {}
    state["worker_levels"] = {}
    state["worker_traits"] = {}
    state["forge_levels"] = {}
    state["relics"] = [false, false, false, false, false, false, false, false]

    var columns: Array = []
    columns.resize(81)
    for i in range(columns.size()):
        columns[i] = 0
    var site: Dictionary = game.call("_make_mine_site", "economy_test", "Экономическая шахта", 0.0, 0.0, columns, 100)
    site["geology"] = "gold"
    site["richness"] = 1.15
    site["site_buildings"] = {"extractor": 2, "smelter": 2, "warehouse": 1, "trade_route": 1}
    site["ore_stock"] = 65.0
    site["ingot_stock"] = 0.0
    site["economy_last_unix"] = Time.get_unix_time_from_system()
    state["mine_sites"] = [site]
    state["active_mine_id"] = "economy_test"
    state["max_depth"] = 100
    state["global_max_depth"] = 100
    state["column_depths"] = columns
    game.get("column_depths").fill(0)
    game.call("_refresh_site_building_nodes")
    game.call("_refresh_ui")

    # Stock limits and staged production.
    var rates: Dictionary = game.call("_site_economy_rates", site)
    if int(rates["capacity"]) != 260 or float(rates["ore_per_min"]) <= 0.0 or float(rates["smelt_per_min"]) <= 0.0 or float(rates["sell_per_min"]) <= 0.0:
        _fail("mine production rates or warehouse capacity are invalid")
        return
    var starting_coins := int(state["coins"])
    var processed: int = game.call("_tick_site_economy", site, 60.0)
    if processed <= 0 or float(site["ingot_stock"]) < 0.0 or float(site["ore_stock"]) < 0.0:
        _fail("ore-to-ingot-to-sale chain did not produce income")
        return
    if float(site["ore_stock"]) > 260.001 or float(site["ingot_stock"]) > 260.001:
        _fail("economy exceeded warehouse storage limit")
        return
    print("ORE_SMELT_TRADE_CHAIN_OK: earned=%d ore=%.2f ingots=%.2f" % [processed, float(site["ore_stock"]), float(site["ingot_stock"])])

    # Two linked trade routes increase sale value once, not twice.
    var second: Dictionary = game.call("_make_mine_site", "economy_test_2", "Вторая шахта", 220.0, 0.0, columns, 70)
    second["site_buildings"] = {"trade_route": 1}
    var sites: Array = [site, second]
    state["mine_sites"] = sites
    var network_bonus := float(game.call("_trade_network_bonus"))
    if absf(network_bonus - 1.08) > 0.001:
        _fail("trade network multiplier should be +8% for two connected sites")
        return
    print("INTERMINE_TRADE_NETWORK_OK: multiplier=%.2f" % network_bonus)

    # Mining produces raw ore even when no extractor is built; the extractor improves yield.
    state["mine_sites"] = [site]
    state["active_mine_id"] = "economy_test"
    site["ore_stock"] = 0.0
    sites = [site]
    state["mine_sites"] = sites
    var mined_ore: float = game.call("_add_site_ore_from_block", 110.0, 90)
    if mined_ore <= 0.0 or float((game.call("_get_active_mine") as Dictionary)["ore_stock"]) <= 0.0:
        _fail("breaking a block did not add local ore")
        return
    print("BLOCK_TO_ORE_OK: +%.2f raw ore" % mined_ore)

    # Manual sale uses the same geology/market price formula as passive sale.
    var active: Dictionary = game.call("_get_active_mine")
    active["ingot_stock"] = 10.0
    active["market_boost_time_left"] = 0.0
    active["economy_coin_remainder"] = 0.0
    sites = state["mine_sites"]
    var active_index: int = game.call("_find_mine_site_index", "economy_test")
    sites[active_index] = active
    state["mine_sites"] = sites
    var before_sale := int(state["coins"])
    var sale_amount: int = game.call("_sell_site_ingots", true)
    if sale_amount <= 0 or int(state["coins"]) != before_sale + sale_amount or float((game.call("_get_active_mine") as Dictionary)["ingot_stock"]) > 0.001:
        _fail("manual ingot sale failed or credited currency more than once")
        return
    print("MANUAL_TRADE_OK: +%d coins" % sale_amount)

    # Background production continues for every mine, including inactive sites.
    var now := Time.get_unix_time_from_system()
    var offline_site: Dictionary = game.call("_make_mine_site", "offline_test", "Офлайн-площадка", 440.0, 0.0, columns, 90)
    offline_site["site_buildings"] = {"extractor": 1, "smelter": 1, "trade_route": 1, "warehouse": 1}
    offline_site["ore_stock"] = 120.0
    offline_site["active_event_id"] = "gold_rush"
    offline_site["event_time_left"] = 90.0
    offline_site["event_cooldown"] = 0.0
    offline_site["economy_last_unix"] = now - 300.0
    state["mine_sites"] = [offline_site]
    state["active_mine_id"] = "offline_test"
    state["coins"] = 500
    game.call("_apply_offline_site_economy")
    if int(state["coins"]) <= 500 or int(state.get("offline_economy_reward", 0)) <= 0:
        _fail("offline production did not grant accumulated trade income")
        return
    var offline_after: Dictionary = game.call("_get_active_mine")
    if not str(offline_after.get("active_event_id", "")).is_empty() or float(offline_after.get("event_cooldown", 0.0)) <= 0.0:
        _fail("offline event timer did not expire the event and start its cooldown")
        return
    print("OFFLINE_ECONOMY_AND_EVENT_EXPIRY_OK: +%d coins" % int(state["offline_economy_reward"]))

    # Each geology owns a different event and claim reward/effect.
    var geology_ids := ["balanced", "gold", "crystal", "ancient", "abyss"]
    var expected_ids := ["caravan", "gold_rush", "crystal_resonance", "lost_expedition", "rift_surge"]
    var event_sites: Array = []
    for i in range(geology_ids.size()):
        var event_site: Dictionary = game.call("_make_mine_site", "event_%s" % geology_ids[i], "Событие %s" % geology_ids[i], float(i) * 220.0, 0.0, columns, 120)
        event_site["geology"] = geology_ids[i]
        event_sites.append(event_site)
    state["mine_sites"] = event_sites
    state["coins"] = 500
    state["gems"] = 0
    state["forge_blueprints"] = 0
    for i in range(geology_ids.size()):
        var site_id := "event_%s" % geology_ids[i]
        state["active_mine_id"] = site_id
        var triggered: bool = game.call("_trigger_geology_event", site_id)
        if not triggered:
            _fail("geology event did not trigger: " + geology_ids[i])
            return
        var current_event: Dictionary = game.call("_get_active_mine")
        if str(current_event.get("active_event_id", "")) != expected_ids[i]:
            _fail("wrong unique event for geology " + geology_ids[i])
            return
        if not bool(game.get("event_panel").visible):
            _fail("active geology event panel is hidden")
            return
        game.call("_claim_current_mine_event")
        current_event = game.call("_get_active_mine")
        if not str(current_event.get("active_event_id", "")).is_empty():
            _fail("claimed event remained active")
            return
        if bool(game.get("event_panel").visible):
            _fail("claimed event panel did not close")
            return
    if int(state["forge_blueprints"]) < 1:
        _fail("ancient expedition did not award a blueprint")
        return
    var gold_site: Dictionary = state["mine_sites"][1]
    var crystal_site: Dictionary = state["mine_sites"][2]
    var abyss_site: Dictionary = state["mine_sites"][4]
    if float(gold_site.get("market_boost_time_left", 0.0)) <= 0.0 or float(crystal_site.get("gem_boost_time_left", 0.0)) <= 0.0 or float(abyss_site.get("event_enemy_boost_time_left", 0.0)) <= 0.0:
        _fail("geology event did not apply its unique temporary bonus")
        return
    print("FIVE_GEOLOGY_EVENTS_AND_REWARDS_OK")

    # A triggered event expires safely and starts a fresh cooldown.
    var cooldown_site: Dictionary = event_sites[0].duplicate(true)
    cooldown_site["id"] = "event_expiry"
    cooldown_site["active_event_id"] = "caravan"
    cooldown_site["event_time_left"] = 0.1
    cooldown_site["event_cooldown"] = 0.0
    state["mine_sites"] = [cooldown_site]
    state["active_mine_id"] = "event_expiry"
    game.set("mine_event_tick_timer", 0.0)
    game.call("_update_mine_events", 0.6)
    var expired_site: Dictionary = game.call("_get_active_mine")
    if not str(expired_site.get("active_event_id", "")).is_empty() or float(expired_site.get("event_cooldown", 0.0)) <= 0.0:
        _fail("expired geology event did not reset to cooldown")
        return
    print("EVENT_EXPIRY_AND_COOLDOWN_OK")

    # Clickable coins grant one reward, increment the combo, and create a cleanup-safe visual burst.
    var clean_site: Dictionary = game.call("_make_mine_site", "loot_test", "Монетная шахта", 0.0, 0.0, columns, 100)
    state["mine_sites"] = [clean_site]
    state["active_mine_id"] = "loot_test"
    state["coins"] = 1000
    state["gems"] = 0
    state["skills"] = {}
    state["rebirths"] = 0
    state["base_buildings"] = {}
    game.set("coin_combo_count", 0)
    game.set("coin_combo_timer", 0.0)
    game.set("pickup_effect_count", 0)
    game.get("drops").clear()
    game.call("_spawn_drop", Vector3(0.0, 0.0, 0.0), 20, false)
    var loot: Array = game.get("drops")
    if loot.size() != 1:
        _fail("clickable coin was not spawned")
        return
    var loot_node: Area3D = loot[0]["node"]
    if not loot_node.input_ray_pickable or loot_node.get_node_or_null("DropHitShape") == null or not loot_node.has_meta("mine_drop_id"):
        _fail("coin does not have a working ray-pick collider")
        return
    var drop_id := int(loot[0]["id"])
    var before_click := int(state["coins"])
    var click_reward := int(round(20.0 * float(game.call("_coin_multiplier")) * 1.138))
    var collected: bool = game.call("_collect_drop_by_id", drop_id, true)
    if not collected or (game.get("drops") as Array).size() != 0 or int(state["coins"]) != before_click + click_reward:
        _fail("manual coin click did not award the expected single payout")
        return
    var after_first_click := int(state["coins"])
    if bool(game.call("_collect_drop_by_id", drop_id, true)) or int(state["coins"]) != after_first_click:
        _fail("the same coin could be collected more than once")
        return
    if int(game.get("coin_combo_count")) != 1 or int(game.get("pickup_effect_count")) <= 0:
        _fail("manual coin click missed combo or pickup burst effect")
        return
    game.call("_spawn_drop", Vector3(0.5, 0.0, 0.0), 20, false)
    loot = game.get("drops")
    var second_id := int(loot[0]["id"])
    var combo_before := int(state["coins"])
    game.call("_collect_drop_by_id", second_id, true)
    if int(game.get("coin_combo_count")) != 2 or int(state["coins"]) <= combo_before + 20:
        _fail("rapid manual clicks did not build a combo bonus")
        return
    game.call("_spawn_drop", Vector3.ZERO, 2, true)
    loot = game.get("drops")
    var gem_id := int(loot[0]["id"])
    var gems_before := int(state["gems"])
    game.call("_collect_drop_by_id", gem_id, true)
    if int(state["gems"]) != gems_before + 2:
        _fail("clickable gem did not grant its value")
        return
    await create_timer(0.95).timeout
    if int(game.get("pickup_effect_count")) != 0:
        _fail("coin pickup particles/ring/light did not clean up")
        return
    print("CLICKABLE_COIN_GEM_COMBO_AND_CINEMATIC_CLEANUP_OK")

    # Automatic collection still works after its grace window.
    game.call("_spawn_drop", Vector3.ZERO, 4, false)
    game.call("_update_drops", 13.0)
    if (game.get("drops") as Array).size() != 0:
        _fail("automatic loot pickup regressed")
        return
    print("AUTO_PICKUP_REMAINS_COMPATIBLE_OK")

    game.queue_free()
    await process_frame
    _restore_save()
    print("ECONOMY_EVENTS_LOOT_SMOKE_TEST_PASS")
    quit(0)

func _fail(message: String) -> void:
    push_error("ECONOMY_EVENTS_LOOT_SMOKE_TEST_FAIL: " + message)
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
