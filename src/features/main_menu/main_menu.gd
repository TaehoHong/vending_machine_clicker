extends Control

signal start_game_requested(is_new_game: bool)
signal exit_requested

const DESIGN = preload("res://src/shared/ui/design_view.gd")
var load_button: Button
var new_game_button: Button
var menu_status: Label
var settings: Control
var _hidden_menu_parts: Array[CanvasItem] = []


func _ready() -> void:
	new_game_button = _text_action("새 게임 / text", _on_new_game_button_pressed)
	load_button = _text_action("이어하기 / text", _on_load_game_button_pressed)
	_text_action("종료 / text", _on_exit_button_pressed)
	_text_action("설정 / text", _open_settings)
	menu_status = DESIGN.shape(
		$Design, "MenuBox / Status / 기존 저장을 백업하지 못했습니다. 다시 시도해주세요."
	)
	resized.connect(_layout)
	_layout()
	new_game_button.grab_focus()


func _text_action(source_name: String, callback: Callable) -> Button:
	var button := DESIGN.action($Design, source_name, callback)
	var label: Label = DESIGN.shape(button.get_parent(), "Label")
	button.text = label.text
	button.add_theme_color_override(
		"font_hover_color", DESIGN.THEME.get_color("accent_color", "Label")
	)
	button.add_theme_color_override(
		"font_focus_color", DESIGN.THEME.get_color("accent_color", "Label")
	)
	button.add_theme_color_override(
		"font_pressed_color", DESIGN.THEME.get_color("secondary_color", "Label")
	)
	label.hide()
	return button


func _layout() -> void:
	DESIGN.fit($Design, size)


func update_save_status(available: bool, _summary: String) -> void:
	load_button.disabled = not available
	new_game_button.text = "새 게임"
	menu_status.hide()
	if available:
		load_button.grab_focus()
	else:
		new_game_button.grab_focus()


func show_backup_failure() -> void:
	menu_status.show()
	new_game_button.text = "다시 시도"


func _open_settings() -> void:
	if not is_instance_valid(settings):
		settings = preload("res://src/features/settings/settings_screen.tscn").instantiate()
		add_child(settings)
		settings.closed.connect(_restore_menu)
	var parts: Array[CanvasItem] = [
		DESIGN.shape($Design, "World / 배경 / 화면 음영"),
		DESIGN.shape($Design, "MenuBox"),
		menu_status,
	]
	for part in parts:
		if part.visible:
			_hidden_menu_parts.append(part)
			part.hide()
	settings.open(true)


func _restore_menu() -> void:
	for part in _hidden_menu_parts:
		part.show()
	_hidden_menu_parts.clear()
	(new_game_button if load_button.disabled else load_button).grab_focus()


func _on_new_game_button_pressed() -> void:
	start_game_requested.emit(true)


func _on_load_game_button_pressed() -> void:
	start_game_requested.emit(false)


func _on_exit_button_pressed() -> void:
	exit_requested.emit()
