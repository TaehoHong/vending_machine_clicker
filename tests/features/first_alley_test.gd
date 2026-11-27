extends SceneTree

const FIXTURE = preload("res://tests/support/game_fixture.gd")
const SESSION = preload("res://src/game/game_session.gd")


class RollSession extends SESSION:
	var roll: float = 0.999

	func _roll_drink() -> int:
		return DRINKS.draw_for_roll(self, roll)


func _initialize() -> void:
	call_deferred("run_checks")
	create_timer(20.0).timeout.connect(func() -> void: quit(1))


func run_checks() -> void:
	var session := RollSession.new()
	session.money = 202
	session.cans = 30
	assert(session.unlock(7))
	session.water_count = 10
	session.green_tea_count = 10
	var game = FIXTURE.create_game(root, session)
	await process_frame
	game.shop_button.pressed.emit()
	assert(session.last_drink == 0 and session.water_count == 11 and session.coin_bonus() == 40)
	assert(session.money == 102 and session.cans == 1 and not session.parking_unlocked())
	game._on_ability_button_pressed()
	var tree = game.get_node("InfoOverlay/Card/SkillTree")
	tree.select_drink(0)
	assert(tree.detail_status.text.contains("10/10"))
	assert(not tree.detail_status.text.contains("추첨 제외"))
	game._on_info_close_pressed()
	session.roll = 0.0
	game.shop_button.pressed.emit()
	assert(session.money == 0 and session.cans == 2)
	assert(session.parking_unlocked() and not game.result_overlay.visible)
	game._on_ability_button_pressed()
	await FIXTURE.wait_for_purchase_effects(game)
	assert(game.info_overlay.visible and not game.result_overlay.visible)
	game._on_info_close_pressed()
	await process_frame
	assert(game.result_overlay.visible, "The first golden drink reveals the stage milestone")
	assert(game.result_title.text == "주차장 해금" and game.close_button.has_focus())
	var balance: int = session.money
	game._on_earn_button_pressed()
	assert(session.money == balance and session.click_stack == 0)
	var store = FIXTURE.store_for(game)
	game.free()
	var restored := SESSION.new()
	store.load_into(restored)
	game = FIXTURE.create_game(root, restored)
	FIXTURE.store_for(game).path = store.path
	await process_frame
	assert(game.result_overlay.visible and restored.drink_count(7) == 1,
		"A saved purchase still has its unread ending after reopening")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/test_artifacts/first-alley.png")
	game.close_button.pressed.emit()
	assert(not game.result_overlay.visible)
	game.free()
	var acknowledged := SESSION.new()
	store.load_into(acknowledged)
	game = FIXTURE.create_game(root, acknowledged)
	await process_frame
	assert(not game.result_overlay.visible and acknowledged.drink_count(7) == 1)
	game.free()
	DirAccess.remove_absolute(store.path)
	await create_timer(0.15).timeout
	print("First alley completion, modal ordering and save acknowledgement passed.")
	quit()
