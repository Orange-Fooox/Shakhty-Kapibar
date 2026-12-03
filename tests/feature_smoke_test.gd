extends SceneTree

var game: Node
var save_exists := false
var original_save := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var save_path := "user://capybara_mines_v3.json"
	save_exists = FileAccess.file_exists(save_path)
	if save_exists:
		var original := FileAccess.open(save_path, FileAccess.READ)
		if original != null:
			original_save = original.get_as_text()
			original.close()

	var packed := load("res://Main.tscn") as PackedScene
	if packed == null:
		_fail("Main.tscn missing")
		return
	game = packed.instantiate()
	root.add_child(game)
	await process_frame
	# Main.tscn is hosted directly in this test, so explicitly enable input like the launcher does after Continue.
	game.set("gameplay_started", true)

	var state: Dictionary = game.get("state")
	for key in ["worker_traits", "forge_levels", "secret_room_pending", "expedition_active", "secret_room_next_depth"]:
		if not state.has(key):
			_fail("save migration did not add " + key)
			return
	print("SAVE_MIGRATION_OK depth=%d coins=%d" % [int(state["max_depth"]), int(state["coins"])])

	# Camera: automatic full-section framing, orbit and vertical pan.
	var camera: Camera3D = game.get("camera")
	if camera == null:
		_fail("camera missing")
		return
	var initial_edge: int = int(game.call("_camera_cutaway_edge"))
	if initial_edge < 0 or initial_edge > 3:
		_fail("cutaway edge invalid")
		return
	if absf(float(game.get("camera_pitch")) - 0.62) > 0.001 or int(state.get("camera_section_version", 0)) != 2:
		_fail("camera did not migrate to the side-section preset")
		return
	if not bool(game.get("camera_cutaway_enabled")):
		_fail("cutaway mode is not enabled by default")
		return
	game.set("camera_auto_follow", false)
	game.set("camera_focus_depth", 2.0)
	game.call("_update_camera", 0.25)
	var old_focus := float(game.get("camera_focus_depth"))
	var middle_down := InputEventMouseButton.new()
	middle_down.button_index = MOUSE_BUTTON_MIDDLE
	middle_down.pressed = true
	middle_down.position = Vector2(300, 300)
	game.call("_input", middle_down)
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(300, 340)
	game.call("_input", drag)
	var focus_after_drag := float(game.get("camera_focus_depth"))
	if is_equal_approx(old_focus, focus_after_drag):
		_fail("middle mouse did not pan vertical cutaway")
		return
	var middle_up := InputEventMouseButton.new()
	middle_up.button_index = MOUSE_BUTTON_MIDDLE
	middle_up.pressed = false
	middle_up.position = Vector2(300, 340)
	game.call("_input", middle_up)
	print("CAMERA_SECTION_OK edge=%d focus %.2f -> %.2f" % [initial_edge, old_focus, focus_after_drag])

	# Worker personality generation and persistence.
	state["coins"] = 1000000000
	var before_workers := int(game.call("_worker_count", "miner"))
	game.call("_hire_worker", "miner")
	var traits_by_type: Dictionary = state["worker_traits"]
	var miner_traits: Array = traits_by_type.get("miner", [])
	if int(game.call("_worker_count", "miner")) != before_workers + 1 or miner_traits.is_empty():
		_fail("worker hire did not create a saved personality")
		return
	var newest_trait: Dictionary = miner_traits[miner_traits.size() - 1]
	if not newest_trait.has("name") or not newest_trait.has("damage_mult"):
		_fail("worker trait is incomplete")
		return
	print("WORKER_TRAIT_OK %s" % str(newest_trait["name"]))

	# Forge: spend resources and increase the manual mining multiplier.
	state["coins"] = 1000000000
	state["gems"] = 1000
	var pick_before := float(game.call("_tap_power"))
	game.call("_craft_forge_item", "reinforced_pick")
	var pick_after := float(game.call("_tap_power"))
	if int(game.call("_forge_level", "reinforced_pick")) < 1 or pick_after <= pick_before:
		_fail("reinforced pick forge recipe did not upgrade tap power")
		return
	print("FORGE_OK tap_power %.2f -> %.2f" % [pick_before, pick_after])

	# Secret room: spawn, collect and remove its chest.
	var rooms_before := (state["secret_room_pending"] as Array).size()
	game.call("_spawn_secret_room", 999, 4, 4)
	var pending: Array = state["secret_room_pending"]
	if pending.size() != rooms_before + 1:
		_fail("secret room did not spawn")
		return
	var room: Dictionary = pending[pending.size() - 1]
	var coins_before := int(state["coins"])
	game.call("_open_secret_room", int(room["id"]))
	if int(state["coins"]) <= coins_before or (state["secret_room_pending"] as Array).size() != rooms_before:
		_fail("secret room did not grant reward and clear chest")
		return
	print("SECRET_ROOM_OK coins +%d" % (int(state["coins"]) - coins_before))

	# Expedition: dispatch and force the countdown to completion.
	state["worker_counts"]["miner"] = maxi(5, int(state["worker_counts"].get("miner", 0)))
	state["coins"] = 1000000000
	var runs_before := int(state["expedition_runs"])
	game.call("_start_expedition")
	if not bool(state["expedition_active"]):
		_fail("expedition did not start")
		return
	state["expedition_time"] = 0.01
	game.call("_update_expedition", 0.1)
	if bool(state["expedition_active"]) or int(state["expedition_runs"]) != runs_before + 1:
		_fail("expedition did not complete")
		return
	print("EXPEDITION_OK runs=%d" % int(state["expedition_runs"]))

	# All four tabs must be available and the forge page must update.
	game.call("_show_tab", "forge")
	if not (game.get("forge_scroll") as Control).visible:
		_fail("forge tab not visible")
		return
	game.call("_show_tab", "expeditions")
	if not (game.get("expedition_scroll") as Control).visible:
		_fail("expedition tab not visible")
		return
	print("UI_PAGES_OK")

	game.queue_free()
	await process_frame
	_restore_save()
	print("FEATURE_SMOKE_TEST_PASS")
	quit(0)


func _fail(message: String) -> void:
	push_error("FEATURE_SMOKE_TEST_FAIL: " + message)
	if is_instance_valid(game):
		game.queue_free()
	await process_frame
	_restore_save()
	quit(1)


func _restore_save() -> void:
	var save_path := "user://capybara_mines_v3.json"
	if save_exists:
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		if file != null:
			file.store_string(original_save)
			file.close()
	else:
		if FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
