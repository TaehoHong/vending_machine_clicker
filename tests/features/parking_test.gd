extends SceneTree

const FIXTURE = preload("res://tests/support/game_fixture.gd")
const SESSION = preload("res://src/game/game_session.gd")


class FixedSession extends SESSION:
	var miss := false

	func _search_is_empty() -> bool:
		return miss

	func _roll_double_click() -> bool:
		return false

	func _roll_double_reward() -> bool:
		return false

	func facility_roll() -> float:
		return 0.0


func _initialize() -> void:
	call_deferred("run_checks")
	create_timer(15).timeout.connect(func() -> void: quit(1))


func run_checks() -> void:
	var session := FixedSession.new()
	assert(not session.change_stage("parking"))
	session.extra_counts[7] = 1
	assert(session.acknowledge_parking())
	var game = FIXTURE.create_game(root, session)
	game.get_node("VendingInsert").stream = null
	await process_frame
	game.stage_button.pressed.emit()
	assert(session.stage == "parking" and game.parking_view.visible)
	assert(not game.get_node("QuestHud").visible)
	assert(game.parking_view._cups[0].visible and game.parking_view._cups[1].visible)
	assert(not game.parking_view._cups[2].visible)
	game.parking_menu.pressed.emit()
	assert(game.info_overlay.visible and game.parking_view.catalog.text.contains("골드 라면"))
	game._on_escape_requested()
	assert(not game.info_overlay.visible)
	game.shop_button.pressed.emit()
	assert(session.ramen_purchases == 0)
	session.money = 10000
	for i in 10:
		game.shop_button.pressed.emit()
		assert(session.ramen_purchases == i + 1 and not session.station_unlocked())
	assert(game.parking_view.status.text.contains("골드 라면 확정"))
	game.shop_button.pressed.emit()
	assert(session.station_unlocked() and session.ramen_count("gold_ramen") == 1)
	if DisplayServer.get_name() != "headless":
		game.ability_toast.hide()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/parking-verification/preview.png")
	game.shop_button.pressed.emit()
	assert(session.ramen_count("gold_ramen") == 1)
	assert(session.purchase_count == 0 and session.drinks == 0)

	session.ramen_counts.merge({
		"egg_chicken": 99, "seafood": 99, "hot_kimchi": 3, "tempura_udon": 5,
		"yakisoba": 5, "curry": 5, "cheese": 3
	}, true)
	session.spicy_remaining = 0
	assert(session.ramen_level("egg_chicken") == 5)
	session.miss = true
	session.parking_clicks = session.parking_clicks_required() - 1
	assert(session.search() == 0 and session.parking_streak == 0)
	assert(session.parking_clicks_required() == session.clicks_required() - 3)
	session.spicy_remaining = 8.0
	assert(session.parking_clicks_required() == 4)
	session.advance(8.0, false)
	assert(session.spicy_remaining == 0)
	session.miss = false
	session.parking_streak = 2
	session.parking_clicks = session.parking_clicks_required() - 1
	var balance := session.money
	var earned := session.search()
	assert(earned >= 18 and session.money == balance + earned and session.parking_streak == 0)
	var facility := session.FACILITIES.state(session)
	facility.auto_owned = true
	facility.remaining = 1.0
	session.parking_sale_remainder = 4
	assert(is_equal_approx(session.FACILITIES.cycle(session), 9.0))
	assert(session.advance_facilities(1.0).produced == 42)
	assert(session.parking_sale_remainder == 1)
	var store = FIXTURE.store_for(game)
	assert(store.write(session) == OK)
	var restored := SESSION.new()
	store.load_into(restored)
	assert(restored.stage == "parking" and restored.station_unlocked())
	assert(restored.ramen_purchases == 12 and restored.ramen_count("egg_chicken") == 99)
	assert(restored.parking_sale_remainder == 1)
	game.stage_button.pressed.emit()
	assert(session.stage == "alley" and not game.parking_view.visible)
	assert(session.FACILITIES.production(session) == 10)
	game.free()
	print("Parking movement, catalog, Gold Ramen, search, sales and save passed.")
	quit()
