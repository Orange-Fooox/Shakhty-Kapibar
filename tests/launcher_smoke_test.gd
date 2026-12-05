extends SceneTree

var launcher: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://Launcher.tscn") as PackedScene
	if packed == null:
		_fail("Launcher.tscn could not be loaded")
		return

	launcher = packed.instantiate()
	root.add_child(launcher)
	await process_frame

	var game := launcher.get_node_or_null("Game")
	if not is_instance_valid(game):
		_fail("launcher did not instantiate its Game child")
		return
	if bool(game.get("gameplay_started")):
		_fail("gameplay started behind the launcher before player input")
		return

	var canvas := game.get("canvas_root") as Control
	if not is_instance_valid(canvas) or canvas.visible:
		_fail("game HUD should be hidden while the title screen is open")
		return
	if not is_instance_valid(launcher.get("play_button")):
		_fail("title screen PLAY button was not created")
		return
	if not is_instance_valid(launcher.get("menu_panel")):
		_fail("main menu panel was not created")
		return

	launcher.call("_open_main_menu")
	if bool(launcher.get("play_button").visible) or not bool(launcher.get("menu_panel").visible):
		_fail("PLAY button did not open the main menu")
		return

	launcher.call("_on_continue_pressed")
	if not bool(game.get("gameplay_started")):
		_fail("CONTINUE did not start gameplay")
		return
	if not canvas.visible:
		_fail("game HUD remained hidden after CONTINUE")
		return
	if bool(launcher.get("background").visible):
		_fail("title background remained visible after entering the game")
		return

	print("LAUNCHER_STARTUP_MENU_AND_CONTINUE_OK")
	launcher.free()
	await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error("LAUNCHER_SMOKE_TEST_FAIL: " + message)
	if is_instance_valid(launcher):
		launcher.free()
	quit(1)
