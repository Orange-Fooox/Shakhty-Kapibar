extends Node3D

var game: Node3D
var overlay: CanvasLayer
var background: TextureRect
var play_button: Button
var menu_panel: PanelContainer
var settings_panel: PanelContainer
var confirm_new_game: ConfirmationDialog
var graphics_option: OptionButton
var audio_option: OptionButton
var volume_slider: HSlider
var fullscreen_check: CheckButton
var menu_buttons: Array[Button] = []


func _ready() -> void:
	game = get_node_or_null("Game") as Node3D
	if not is_instance_valid(game):
		push_error("Launcher: child Game was not found.")
		return
	game.set("gameplay_started", false)
	var game_canvas := game.get("canvas_root") as Control
	if is_instance_valid(game_canvas):
		game_canvas.visible = false
	var music := game.get("music_player") as AudioStreamPlayer
	if is_instance_valid(music):
		music.stop()
	_create_overlay()


func _create_overlay() -> void:
	overlay = CanvasLayer.new()
	overlay.layer = 100
	add_child(overlay)

	var root := Control.new()
	root.name = "LauncherRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(root)

	background = TextureRect.new()
	background.name = "CoverArt"
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cover: Texture2D
	var external_cover_path := OS.get_executable_path().get_base_dir().path_join("title_cover.webp")
	var external_cover := Image.new()
	if FileAccess.file_exists(external_cover_path) and external_cover.load(external_cover_path) == OK:
		cover = ImageTexture.create_from_image(external_cover)
	if cover == null and ResourceLoader.exists("res://assets/ui/title_cover.webp"):
		cover = load("res://assets/ui/title_cover.webp") as Texture2D
	if cover == null and ResourceLoader.exists("res://assets/ui/title_cover.jpg"):
		cover = load("res://assets/ui/title_cover.jpg") as Texture2D
	if cover != null:
		background.texture = cover
	else:
		background.modulate = Color("#171d2c")
	root.add_child(background)

	# Небольшая виньетка делает белую кнопку PLAY заметной даже на ярком фоне.
	var vignette := ColorRect.new()
	vignette.color = Color(0.02, 0.025, 0.04, 0.12)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)

	play_button = Button.new()
	play_button.name = "CoverPlayButton"
	play_button.text = "▶"
	play_button.tooltip_text = "Открыть главное меню"
	play_button.anchor_left = 0.5
	play_button.anchor_right = 0.5
	play_button.anchor_top = 0.485
	play_button.anchor_bottom = 0.485
	play_button.offset_left = -58
	play_button.offset_right = 58
	play_button.offset_top = -58
	play_button.offset_bottom = 58
	play_button.add_theme_font_size_override("font_size", 48)
	play_button.add_theme_color_override("font_color", Color("#fff4d9"))
	play_button.add_theme_color_override("font_hover_color", Color("#ffd36e"))
	play_button.add_theme_stylebox_override("normal", _circle_style(Color(0.08, 0.10, 0.16, 0.50), Color("#fff0d0"), 3))
	play_button.add_theme_stylebox_override("hover", _circle_style(Color(0.28, 0.18, 0.08, 0.82), Color("#ffd36e"), 4))
	play_button.add_theme_stylebox_override("pressed", _circle_style(Color(0.06, 0.07, 0.11, 0.9), Color("#cf9c3b"), 3))
	play_button.pressed.connect(_open_main_menu)
	root.add_child(play_button)

	menu_panel = _create_menu_panel()
	root.add_child(menu_panel)
	menu_panel.visible = false

	settings_panel = _create_settings_panel()
	root.add_child(settings_panel)
	settings_panel.visible = false

	confirm_new_game = ConfirmationDialog.new()
	confirm_new_game.title = "Новая игра"
	confirm_new_game.dialog_text = "Начать новое прохождение? Текущее сохранение будет сохранено в резервную копию."
	confirm_new_game.ok_button_text = "НАЧАТЬ НОВУЮ"
	confirm_new_game.cancel_button_text = "ОТМЕНА"
	confirm_new_game.confirmed.connect(_on_new_game_confirmed)
	root.add_child(confirm_new_game)


func _create_menu_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "MainMenu"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -230
	panel.offset_right = 230
	panel.offset_top = -230
	panel.offset_bottom = 230
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.065, 0.10, 0.94), Color("#be8b39"), 3, 18))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 23)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 13)
	margin.add_child(column)

	var heading := Label.new()
	heading.text = "ВЫБЕРИ СВОЙ ПУТЬ"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", Color("#ffe2a0"))
	column.add_child(heading)

	var note := Label.new()
	note.text = "ТВОЯ ШАХТА. ТВОЯ БРИГАДА. ТВОЯ ЛЕГЕНДА."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 10)
	note.add_theme_color_override("font_color", Color("#b4bed1"))
	column.add_child(note)

	_add_menu_button(column, "НОВАЯ ИГРА", _on_new_game_pressed)
	_add_menu_button(column, "ПРОДОЛЖИТЬ", _on_continue_pressed)
	_add_menu_button(column, "НАСТРОЙКИ", _on_settings_pressed)
	_add_menu_button(column, "ВЫХОД", _on_exit_pressed)
	return panel


func _create_settings_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "SettingsPanel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -270
	panel.offset_bottom = 270
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.065, 0.10, 0.96), Color("#be8b39"), 3, 18))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var heading := Label.new()
	heading.text = "НАСТРОЙКИ"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", Color("#ffe2a0"))
	column.add_child(heading)

	var current_settings: Dictionary = game.get("state").get("settings", {}) if game.get("state") is Dictionary else {}
	graphics_option = OptionButton.new()
	graphics_option.add_item("Низкое")
	graphics_option.add_item("Среднее")
	graphics_option.add_item("Реалистичное")
	graphics_option.select(_graphics_index(str(current_settings.get("graphics_quality", "medium"))))
	graphics_option.item_selected.connect(_on_graphics_selected)
	_add_setting_row(column, "Качество графики", graphics_option)

	audio_option = OptionButton.new()
	audio_option.add_item("Стандартное · 22 кГц")
	audio_option.add_item("Высокое · 44,1 кГц")
	audio_option.select(1 if str(current_settings.get("audio_quality", "high")) == "high" else 0)
	audio_option.item_selected.connect(_on_audio_selected)
	_add_setting_row(column, "Качество звука", audio_option)

	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 100.0
	volume_slider.step = 1.0
	volume_slider.value = float(current_settings.get("master_volume", 0.82)) * 100.0
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_slider.value_changed.connect(_on_volume_changed)
	_add_setting_row(column, "Громкость", volume_slider)

	fullscreen_check = CheckButton.new()
	fullscreen_check.text = "Полноэкранный режим"
	fullscreen_check.button_pressed = bool(current_settings.get("fullscreen", false))
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	column.add_child(fullscreen_check)

	var description := Label.new()
	description.text = "Реалистичный режим включает более детальные текстуры блоков, нормали, мягкие тени и дополнительную детализацию капибар. Может требовать больше ресурсов."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 11)
	description.add_theme_color_override("font_color", Color("#adb7c9"))
	column.add_child(description)

	var back := _add_menu_button(column, "НАЗАД", _on_settings_back)
	back.custom_minimum_size.y = 48
	return panel


func _add_setting_row(parent: VBoxContainer, label_text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 165
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color("#e7d5ae"))
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)


func _add_menu_button(parent: VBoxContainer, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 58)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color("#fff0cf"))
	button.add_theme_color_override("font_hover_color", Color("#fff6dc"))
	button.add_theme_stylebox_override("normal", _panel_style(Color("#4b3023"), Color("#bd8b3d"), 2, 11))
	button.add_theme_stylebox_override("hover", _panel_style(Color("#70472b"), Color("#ffcf62"), 3, 11))
	button.add_theme_stylebox_override("pressed", _panel_style(Color("#31231e"), Color("#9a6c2b"), 2, 11))
	button.pressed.connect(action)
	parent.add_child(button)
	menu_buttons.append(button)
	return button


func _panel_style(fill: Color, border_color: Color, border_width: int, corner: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(corner)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 12
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _circle_style(fill: Color, border_color: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(64)
	return style


func _open_main_menu() -> void:
	play_button.visible = false
	menu_panel.visible = true


func _on_new_game_pressed() -> void:
	confirm_new_game.popup_centered(Vector2i(430, 170))


func _on_new_game_confirmed() -> void:
	game.call("_new_game_from_launcher")
	_enter_game()


func _on_continue_pressed() -> void:
	_enter_game()


func _on_settings_pressed() -> void:
	menu_panel.visible = false
	settings_panel.visible = true


func _on_settings_back() -> void:
	settings_panel.visible = false
	menu_panel.visible = true


func _on_exit_pressed() -> void:
	game.call("_save_game")
	get_tree().quit()


func _enter_game() -> void:
	settings_panel.visible = false
	menu_panel.visible = false
	background.visible = false
	play_button.visible = false
	var game_canvas := game.get("canvas_root") as Control
	if is_instance_valid(game_canvas):
		game_canvas.visible = true
	game.set("gameplay_started", true)
	var music := game.get("music_player") as AudioStreamPlayer
	if is_instance_valid(music):
		var settings: Dictionary = game.get("state").get("settings", {})
		if music.stream_paused:
			music.stream_paused = false
		if music.playing == false:
			music.play()
	game.call("_refresh_ui")
	game.call("_save_game")


func _on_graphics_selected(index: int) -> void:
	var values := ["low", "medium", "realistic"]
	game.call("_set_setting", "graphics_quality", values[clampi(index, 0, values.size() - 1)])


func _on_audio_selected(index: int) -> void:
	game.call("_set_setting", "audio_quality", "high" if index == 1 else "standard")


func _on_volume_changed(value: float) -> void:
	game.call("_set_setting", "master_volume", value / 100.0)


func _on_fullscreen_toggled(enabled: bool) -> void:
	game.call("_set_setting", "fullscreen", enabled)


func _graphics_index(value: String) -> int:
	match value:
		"low":
			return 0
		"realistic":
			return 2
		_:
			return 1
