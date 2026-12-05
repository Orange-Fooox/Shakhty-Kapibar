extends SceneTree

const MAIN_SAVE := "user://capybara_mines_v3.json"
const BACKUP_SAVE := "user://capybara_mines_v3.json.bak"
const TEMP_SAVE := "user://capybara_mines_v3.json.tmp"

var original_files: Dictionary = {}
var test_game: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for path in [MAIN_SAVE, BACKUP_SAVE, TEMP_SAVE]:
		original_files[path] = _read_text(path)

	var packed := load("res://Main.tscn") as PackedScene
	if packed == null:
		_fail("Main.tscn missing")
		return
	test_game = packed.instantiate()
	root.add_child(test_game)
	await process_frame

	var state: Dictionary = test_game.get("state")
	state["coins"] = 123456
	test_game.call("_save_game")
	state = test_game.get("state")
	state["coins"] = 654321
	test_game.call("_save_game")

	var primary := _read_text(MAIN_SAVE)
	var backup := _read_text(BACKUP_SAVE)
	var primary_data: Variant = JSON.parse_string(primary)
	var backup_data: Variant = JSON.parse_string(backup)
	if not primary_data is Dictionary or int(primary_data.get("coins", -1)) != 654321:
		_fail("latest save was not committed")
		return
	if not backup_data is Dictionary or int(backup_data.get("coins", -1)) != 123456:
		_fail("previous valid save was not retained as backup")
		return
	if FileAccess.file_exists(TEMP_SAVE):
		_fail("temporary save file remained after successful commit")
		return

	var corrupt := FileAccess.open(MAIN_SAVE, FileAccess.WRITE)
	if corrupt == null:
		_fail("could not create corrupted-save fixture")
		return
	corrupt.store_string("{ definitely not valid JSON")
	corrupt.close()

	test_game.call("_load_game")
	state = test_game.get("state")
	if int(state.get("coins", -1)) != 123456:
		_fail("corrupted primary save did not recover previous valid backup")
		return

	# Следующая запись не должна переносить повреждённый primary поверх рабочей backup.
	state["coins"] = 777777
	test_game.call("_save_game")
	primary_data = JSON.parse_string(_read_text(MAIN_SAVE))
	backup_data = JSON.parse_string(_read_text(BACKUP_SAVE))
	if not primary_data is Dictionary or int(primary_data.get("coins", -1)) != 777777:
		_fail("new save after recovery was not committed")
		return
	if not backup_data is Dictionary or int(backup_data.get("coins", -1)) != 123456:
		_fail("valid backup was overwritten after recovery")
		return

	print("SAVE_ATOMIC_COMMIT_BACKUP_RECOVERY_AND_NEXT_SAVE_OK")
	test_game.queue_free()
	await process_frame
	_restore_files()
	quit(0)


func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var value := file.get_as_text()
	file.close()
	return value


func _restore_files() -> void:
	for path in original_files:
		var previous: String = original_files[path]
		if previous.is_empty():
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_string(previous)
				file.close()


func _fail(message: String) -> void:
	if is_instance_valid(test_game):
		test_game.free()
	push_error("SAVE_INTEGRITY_TEST_FAIL: " + message)
	_restore_files()
	quit(1)
