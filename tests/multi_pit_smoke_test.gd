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
    state["worker_counts"] = {}
    state["worker_levels"] = {}
    state["worker_traits"] = {}

    # Build a controlled two-pit scenario in memory; the user's real save is restored below.
    game.call("_reset_mine_world")
    var columns: Array = []
    columns.resize(81)
    for i in range(columns.size()):
        columns[i] = 0
    columns[40] = 4
    var first_site: Dictionary = game.call("_make_mine_site", "test_mine_1", "Тестовая шахта", 0.0, 0.0, columns, 4)
    state["mine_sites"] = [first_site]
    state["active_mine_id"] = "test_mine_1"
    state["max_depth"] = 4
    state["global_max_depth"] = 4
    state["goal_index"] = 0
    state["secret_room_next_depth"] = 30
    state["secret_room_pending"] = []
    state["secret_rooms_opened"] = 0
    var initial_columns: Array = game.get("column_depths")
    initial_columns[40] = 4
    game.get("world_root").position = Vector3.ZERO
    game.call("_rebuild_mine_from_save")
    game.call("_store_active_mine")

    # Create a new mine on an unoccupied map coordinate.
    game.call("_create_new_mine_at", Vector3(220.0, 0.0, 0.0))
    var sites: Array = state["mine_sites"]
    if sites.size() != 2:
        _fail("second site did not get created")
        return
    var active_id := str(state["active_mine_id"])
    if active_id == "test_mine_1":
        _fail("new mine did not become active")
        return
    if int(state["max_depth"]) != 0:
        _fail("new pit inherited the old pit's depth")
        return
    print("SECOND_PIT_CREATED_OK: sites=%d active=%s" % [sites.size(), active_id])
    var new_site_index: int = game.call("_find_mine_site_index", active_id)
    var new_site: Dictionary = sites[new_site_index]
    var geology: Dictionary = game.call("_mine_geology_data", str(new_site.get("geology", "balanced")))
    if str(new_site.get("geology", "balanced")) == "balanced" or str(geology.get("id", "")) != str(new_site.get("geology", "")):
        _fail("new pit did not receive a valid special geology")
        return
    if bool(game.call("_world_site_position_valid", Vector3(230.0, 0.0, 0.0))) or bool(game.call("_world_site_position_valid", Vector3(2500.0, 0.0, 0.0))):
        _fail("occupied or out-of-bounds locations were accepted")
        return
    if (game.get("map_root") as Node3D).get_child_count() < 100:
        _fail("large world map decoration layer is incomplete")
        return
    print("WORLD_MAP_GEOLOGY_OK: %s · %s" % [str(geology["name"]), str(geology["description"])])

    # Dig in the second mine, save it, then switch back and verify the first mine remains intact.
    var active_columns: Array = game.get("column_depths")
    active_columns[40] = 8
    state["max_depth"] = 8
    game.call("_store_active_mine")
    var saved_sites: Array = state["mine_sites"]
    var old_saved: Dictionary = saved_sites[game.call("_find_mine_site_index", "test_mine_1")]
    var new_saved: Dictionary = saved_sites[game.call("_find_mine_site_index", active_id)]
    game.call("_load_mine_site", "test_mine_1")
    var restored_columns: Array = game.get("column_depths")
    if int(restored_columns[40]) != 4 or int(state["max_depth"]) != 4:
        _fail("first mine's depth was not isolated from the second")
        return
    print("PIT_PROGRESS_ISOLATION_OK: mine_1=4m mine_2=8m")

    # Camera modes, free pan and quick pit cycling.
    var old_focus: Vector2 = game.get("camera_focus_world")
    game.call("_pan_camera_by_keys", KEY_D)
    var new_focus: Vector2 = game.get("camera_focus_world")
    if old_focus.is_equal_approx(new_focus):
        _fail("free camera pan did not move the world focus")
        return
    game.call("_toggle_camera_view")
    if str(game.get("camera_view_mode")) != "surface":
        _fail("surface camera mode did not activate")
        return
    game.call("_toggle_camera_view")
    if str(game.get("camera_view_mode")) != "underground":
        _fail("underground camera mode did not activate")
        return
    game.call("_cycle_mine_site", 1)
    if str(state["active_mine_id"]) == "test_mine_1":
        _fail("pit cycling did not change the active mine")
        return
    game.call("_cycle_mine_site", -1)
    if str(state["active_mine_id"]) != "test_mine_1":
        _fail("pit cycling did not return to the first mine")
        return
    print("CAMERA_AND_PIT_SWITCH_OK")

    # Effects and audio assets must be registered and instantiate correctly.
    var audio: Dictionary = game.get("sfx_streams")
    for cue in ["enemy_down", "capybara_battle", "site_switch", "site_create", "surface_whoosh", "block_shatter"]:
        if not audio.has(cue) or not audio[cue] is AudioStreamWAV:
            _fail("missing new sound cue: " + cue)
            return
    game.call("_spawn_explosion_effect", Vector3.ZERO, 2.5, Color("#ff9a44"))
    game.call("_spawn_block_fragments", Vector3.ZERO, Color("#946340"), 1.0)
    game.call("_spawn_enemy_hit_sparks", Vector3(0.0, 1.0, 0.0))
    if game.get("map_root") == null:
        _fail("world map root missing")
        return
    print("COMBAT_FX_AUDIO_OK")

    # A defeated enemy must leave combat immediately, visibly fall, and only then be deleted.
    state["max_depth"] = 140
    game.call("_spawn_enemy", false, Vector2i(4, 4))
    var spawned_enemies: Array = game.get("enemies")
    if spawned_enemies.is_empty():
        _fail("test enemy could not spawn for fall animation")
        return
    var test_enemy: Dictionary = spawned_enemies[spawned_enemies.size() - 1]
    var enemy_node: Node3D = test_enemy["node"]
    var enemy_id := int(test_enemy["id"])
    game.call("_damage_enemy", enemy_id, int(test_enemy["max_hp"]) * 10)
    if not (game.get("enemies") as Array).is_empty():
        _fail("dead enemy still participates in combat")
        return
    if not is_instance_valid(enemy_node):
        _fail("enemy disappeared instantly instead of falling")
        return
    await create_timer(0.48).timeout
    if not is_instance_valid(enemy_node) or absf(enemy_node.rotation.z) < 0.35:
        _fail("enemy fall animation was not visible")
        return
    await create_timer(0.52).timeout
    if is_instance_valid(enemy_node):
        _fail("enemy death animation did not clean up the body")
        return
    print("ENEMY_DEATH_ANIMATION_OK")

    await create_timer(0.20).timeout
    if int(game.get("block_fragment_count")) != 0 or int(game.get("explosion_effect_count")) != 0:
        _fail("temporary visual effects did not clean up")
        return
    print("FX_CLEANUP_OK")

    game.queue_free()
    await process_frame
    _restore_save()
    print("MULTI_PIT_SMOKE_TEST_PASS")
    quit(0)

func _fail(message: String) -> void:
    push_error("MULTI_PIT_SMOKE_TEST_FAIL: " + message)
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
