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
		_fail("Main scene failed to load")
		return
	game = packed.instantiate()
	root.add_child(game)
	await process_frame
	game.set("gameplay_started", true)

	var state: Dictionary = game.get("state")
	state["coins"] = 100000
	var columns: Array = []
	columns.resize(81)
	columns.fill(0)
	var site: Dictionary = game.call("_make_mine_site", "input_test_mine", "Тестовая шахта", 0.0, 0.0, columns, 24)
	state["mine_sites"] = [site]
	state["active_mine_id"] = "input_test_mine"
	state["max_depth"] = 24
	state["global_max_depth"] = 24
	game.set("column_depths", columns)
	game.call("_refresh_mine_controls")
	game.call("_refresh_ui")

	# Middle mouse drag pans the camera focus in world space.
	game.set("camera_view_mode", "surface")
	game.set("camera_focus_world", Vector2.ZERO)
	game.set("camera_pan_dragging", false)
	game.set("camera_dragging", false)
	var middle_down := InputEventMouseButton.new()
	middle_down.button_index = MOUSE_BUTTON_MIDDLE
	middle_down.pressed = true
	middle_down.position = Vector2(600, 400)
	game.call("_input", middle_down)
	var middle_move := InputEventMouseMotion.new()
	middle_move.position = Vector2(740, 465)
	game.call("_input", middle_move)
	var middle_up := InputEventMouseButton.new()
	middle_up.button_index = MOUSE_BUTTON_MIDDLE
	middle_up.pressed = false
	middle_up.position = Vector2(740, 465)
	game.call("_input", middle_up)
	var middle_focus: Vector2 = game.get("camera_focus_world")
	if middle_focus.length() < 0.1:
		_fail("middle mouse camera pan did not move focus")
		return
	print("MIDDLE_MOUSE_CAMERA_PAN_OK: %.2f, %.2f" % [middle_focus.x, middle_focus.y])

	# Left mouse drag pans on the surface map without mining/placing.
	game.set("camera_focus_world", Vector2.ZERO)
	var left_down := InputEventMouseButton.new()
	left_down.button_index = MOUSE_BUTTON_LEFT
	left_down.pressed = true
	left_down.position = Vector2(650, 420)
	game.call("_input", left_down)
	var left_move := InputEventMouseMotion.new()
	left_move.position = Vector2(770, 480)
	game.call("_input", left_move)
	var left_up := InputEventMouseButton.new()
	left_up.button_index = MOUSE_BUTTON_LEFT
	left_up.pressed = false
	left_up.position = Vector2(770, 480)
	game.call("_input", left_up)
	var left_focus: Vector2 = game.get("camera_focus_world")
	if left_focus.length() < 0.1:
		_fail("left mouse surface drag did not pan the map")
		return
	print("LEFT_MOUSE_SURFACE_PAN_OK: %.2f, %.2f" % [left_focus.x, left_focus.y])

	# Right mouse drag rotates the camera.
	game.set("camera_angle", 0.0)
	game.set("camera_pitch", 0.88)
	var right_down := InputEventMouseButton.new()
	right_down.button_index = MOUSE_BUTTON_RIGHT
	right_down.pressed = true
	right_down.position = Vector2(600, 400)
	game.call("_input", right_down)
	var right_move := InputEventMouseMotion.new()
	right_move.position = Vector2(710, 470)
	game.call("_input", right_move)
	var right_up := InputEventMouseButton.new()
	right_up.button_index = MOUSE_BUTTON_RIGHT
	right_up.pressed = false
	right_up.position = Vector2(710, 470)
	game.call("_input", right_up)
	if absf(float(game.get("camera_angle"))) < 0.1 or absf(float(game.get("camera_pitch")) - 0.88) < 0.05:
		_fail("right mouse drag did not rotate/orbit the camera")
		return
	print("RIGHT_MOUSE_CAMERA_ORBIT_OK")

	# WASD moves the camera in surface mode without requiring Shift.
	game.set("camera_focus_world", Vector2.ZERO)
	var move_key := InputEventKey.new()
	move_key.keycode = KEY_D
	move_key.pressed = true
	game.call("_input", move_key)
	var key_focus: Vector2 = game.get("camera_focus_world")
	if key_focus.length() < 0.1:
		_fail("surface WASD did not pan camera")
		return
	print("SURFACE_WASD_CAMERA_PAN_OK")

	# This was the regression: the view toggle used to switch to the surface and clear placement mode.
	game.set("camera_view_mode", "underground")
	game.set("mine_placement_mode", false)
	game.call("_start_new_mine_placement")
	if str(game.get("camera_view_mode")) != "surface" or not bool(game.get("mine_placement_mode")):
		_fail("new-mine placement mode was cleared when switching to surface view")
		return
	if str(game.get("mine_new_button").text).find("КЛИКНИ ПО КАРТЕ") < 0:
		_fail("placement button did not display the click-to-place hint")
		return
	print("PIT_PLACEMENT_MODE_PERSISTS_AFTER_CAMERA_SWITCH_OK")

	# Send a real left-click through the camera ray onto free map ground.
	game.set("camera_focus_world", Vector2(400.0, 400.0))
	game.set("camera_distance", 100.0)
	game.set("camera_pitch", 0.88)
	game.set("camera_angle", 0.0)
	game.set("camera_auto_follow", false)
	game.set("camera_auto_zoom", false)
	game.call("_update_camera", 1.0)
	await process_frame
	await process_frame
	var world_point := Vector3(400.0, -0.16, 400.0)
	var click_position: Vector2 = (game.get("camera") as Camera3D).unproject_position(world_point)
	var viewport_size := game.get_viewport().get_visible_rect().size
	if click_position.x < 120.0 or click_position.x > viewport_size.x - 440.0 or click_position.y < 112.0 or click_position.y > viewport_size.y - 112.0:
		_fail("free map click projected under a UI panel: " + str(click_position))
		return
	var left_place_down := InputEventMouseButton.new()
	left_place_down.button_index = MOUSE_BUTTON_LEFT
	left_place_down.pressed = true
	left_place_down.position = click_position
	game.call("_input", left_place_down)
	var left_place_up := InputEventMouseButton.new()
	left_place_up.button_index = MOUSE_BUTTON_LEFT
	left_place_up.pressed = false
	left_place_up.position = click_position
	game.call("_input", left_place_up)
	var placed_sites: Array = state.get("mine_sites", [])
	if placed_sites.size() != 2 or not str(state.get("active_mine_id", "")).begins_with("mine_2_"):
		_fail("surface ground click did not create and activate the second mine; projected=" + str(click_position) + " sites=" + str(placed_sites.size()))
		return
	if bool(game.get("mine_placement_mode")):
		_fail("successful mine placement did not exit placement mode")
		return
	print("ACTUAL_SURFACE_CLICK_CREATES_SECOND_MINE_OK: " + str(click_position))

	game.queue_free()
	await process_frame
	_restore_save()
	print("CAMERA_AND_PIT_PLACEMENT_INPUT_TEST_PASS")
	quit(0)


func _fail(message: String) -> void:
	push_error("CAMERA_AND_PIT_PLACEMENT_INPUT_TEST_FAIL: " + message)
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
