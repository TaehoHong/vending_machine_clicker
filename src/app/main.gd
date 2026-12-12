extends Control

const MENU = preload("res://src/features/main_menu/main_menu.tscn")
const PLAY = preload("res://src/features/play/play.tscn")
const SESSION = preload("res://src/game/game_session.gd")
const STORE = preload("res://src/integrations/saves/progress_store.gd")

var save_path: String = "user://progress.cfg"
var starting_game: bool = false
var last_backup_path: String = ""
var store: RefCounted
var session: SESSION
var view: Control
var background_music: AudioStreamPlayer
var quitting: bool = false


func _ready() -> void:
	get_tree().auto_accept_quit = false
	background_music = AudioStreamPlayer.new()
	background_music.name = "BackgroundMusic"
	background_music.stream = preload("res://assets/audio/neon_stroll_loop.wav")
	background_music.bus = &"Music"
	background_music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(background_music)
	background_music.play()
	store = STORE.new(save_path)
	view = MENU.instantiate()
	view.start_game_requested.connect(_start_game)
	view.exit_requested.connect(_quit_game, CONNECT_ONE_SHOT)
	add_child(view)
	view.update_save_status(store.exists(), store.summary() if store.exists() else "")


func _start_game(is_new_game: bool) -> void:
	if starting_game or (not is_new_game and not store.exists()):
		return
	if is_new_game and store.has_file():
		last_backup_path = store.backup()
		if last_backup_path.is_empty():
			view.show_backup_failure()
			return
	starting_game = true
	session = SESSION.new()
	if not is_new_game:
		store.load_into(session)
	view.queue_free()
	remove_child(view)
	view = PLAY.instantiate()
	view.session = session
	view.save_requested.connect(_save_game)
	view.quit_requested.connect(_quit_game, CONNECT_ONE_SHOT)
	add_child(view)
	if is_new_game:
		view._save_progress()


func _save_game() -> void:
	view.last_save_error = store.write(session)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or quitting:
		return
	if session:
		view.request_quit()
	else:
		_quit_game()


func _quit_game() -> void:
	quitting = true
	get_viewport().gui_disable_input = true
	background_music.stop()
	view.queue_free()
	# 믹서가 종료 직전까지 재생하던 스트림을 놓을 시간을 준다.
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()
