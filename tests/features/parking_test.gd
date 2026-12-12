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
	create_timer(25).timeout.connect(func() -> void: quit(1))


func run_checks() -> void:
	var preferences := root.get_node("Preferences")
	var original_motion: bool = preferences.values.reduce_motion
	preferences.values.reduce_motion = false
	var session := FixedSession.new()
	assert(not session.change_stage("parking"))
	session.extra_counts[7] = 1
	assert(session.acknowledge_parking())
	var game = FIXTURE.create_game(root, session)
	game.get_node("VendingInsert").stream = null
	game.get_node("VendingDraw").stream = null
	await process_frame
	await process_frame
	var backpack: Button = game.get_node("Navigation/AbilityButton")
	var backpack_rect := backpack.get_global_rect()
	game.stage_button.pressed.emit()
	game.get_node("TravelMap").destinations.parking.pressed.emit()
	assert(session.stage == "parking" and game.parking_view.visible)
	assert(game.get_node("QuestHud").visible and game.get_node("QuestHud/Row/Count").text == "0/1")
	assert(game.parking_view._cups[0].visible and game.parking_view._cups[1].visible)
	assert(not game.parking_view._cups[2].visible)
	assert(backpack.is_visible_in_tree() and backpack.get_global_rect() == backpack_rect)
	assert(game.backpack_icon.is_visible_in_tree() and backpack.tooltip_text == game.tr("가방"))
	await capture("entry")
	await tap(backpack_rect.get_center())
	var bag := game.get_node("InfoOverlay/Card/SkillTree")
	assert(game.info_overlay.visible and bag.products.size() == 15)
	await tap(bag.products[12].get_global_rect().get_center())
	assert(bag.detail_effect.text.contains(game.tr("첫 골목") + " · " + game.tr("멜론 소다")))
	assert(bag.detail_effect.text.contains("0.0%"))
	game._on_escape_requested()
	assert(not game.info_overlay.visible and backpack.has_focus())
	game.shop_button.pressed.emit()
	assert(session.ramen_purchases == 0)
	session.money = 10000
	game._refresh_ui()
	var view = game.parking_view
	await capture("parking")
	for i in 8:
		game.shop_button.pressed.emit()
		assert(session.ramen_purchases == i + 1 and not session.station_unlocked())
		assert(not view._cups[2].visible and session.ramen_stamps == i + 1)
	assert(game._purchase_effects.size() == 8 and game.stage_button.disabled)
	assert(game.shop_button.disabled and not game.price_label.visible)
	assert(not session.unlock_ramen(8) and session.purchase_stage() == -1)
	assert(session.ramen_stamps == 8 and session.cans == 0)
	await tap(backpack_rect.get_center())
	await tap(bag.products[3].get_global_rect().get_center())
	assert(bag.selected_index == 3 and not bag.get_unlock_button(3).disabled)
	await capture("catalog")
	await tap(bag.get_unlock_button(3).get_global_rect().get_center())
	assert(view._cups[3].visible and session.ramen_stamps == 3 and not session.unlock_ramen(2))
	assert(session.stage_count(3) == 0)
	game._on_escape_requested()
	for i in 3:
		game.shop_button.pressed.emit()
	assert(not session.station_unlocked() and session.ramen_stamps == 6)
	var hud = game.get_node("QuestHud")
	assert(hud.visible and hud.current_id == "rescue_stamp")
	await tap(hud.claim_button.get_global_rect().get_center())
	assert(session.ramen_stamps == 8 and not session.claim_quest("rescue_stamp"))
	assert(session.unlock_ramen(3) and session.ramen_stamps == 0)
	assert(session.gold_ramen_chance() == 0)
	session.ramen_stamps = 77
	assert(session.unlock_ramen(8) and session.ramen_stamps == 47)
	assert(is_equal_approx(session.gold_ramen_chance(), 0.001))
	session.extra_counts[13] = 3
	assert(is_equal_approx(session.gold_ramen_chance(), 0.031))
	session.extra_counts[13] = 10
	assert(is_equal_approx(session.gold_ramen_chance(), 0.1))
	for i in range(4, 8):
		assert(session.unlock_ramen(i))
	assert(session.ramen_stamps == 0)
	session.ramen_counts.merge({
		"egg_chicken": 99, "seafood": 99, "hot_kimchi": 3, "tempura_udon": 5,
		"yakisoba": 5, "curry": 5, "cheese": 3, "extra_hot": 1
	}, true)
	assert(session.gold_ramen_chance() == 0.1)
	session.ramen_stamps = 85
	for i in range(9, 15):
		assert(session.unlock_ramen(i))
		session.ramen_counts[session.RAMEN.DATA[i][0]] = session.RAMEN.DATA[i][3]
	game._refresh_ui()
	assert(session.gold_ramen_chance() == 1.0)
	assert(game.get_node("QuestHud/Row/Goal").text.contains(game.tr("골드 라면 확정")))
	while not game._purchase_effects.is_empty():
		await process_frame
	game.shop_button.grab_focus()
	await capture("full")
	await tap(game.shop_button.get_global_rect().get_center())
	assert(session.station_unlocked() and session.ramen_count("gold_ramen") == 1)
	var effect: Dictionary = game._purchase_effects.values()[0]
	assert(effect.drink.is_gold and effect.coin.winner == 8)
	if DisplayServer.get_name() != "headless":
		while effect.drink.elapsed < 1.37:
			await process_frame
		await capture("gold")
	preferences.values.reduce_motion = true
	game.shop_button.pressed.emit()
	assert(game._purchase_effects.values().back().drink.reduced)
	preferences.values.reduce_motion = original_motion
	assert(session.ramen_count("gold_ramen") == 1)
	assert(session.ramen_count("extra_hot") + session.ramen_count("garlic_soy") == 3)
	assert(session.purchase_count == 0 and session.drinks == 0)
	for entry: Dictionary in game._purchase_effects.values():
		entry.animation.custom_step(3.0)
	assert(game.result_overlay.visible)
	await tap(game.close_button.get_global_rect().get_center())
	session.advance(25.0, false)
	game._refresh_ui()
	assert(session.ramen_level("egg_chicken") == 5)
	session.miss = true
	session.parking_clicks = session.parking_clicks_required() - 1
	assert(session.search() == 0 and session.parking_streak == 0)
	assert(session.parking_clicks_required() == 5)
	session.spicy_remaining = 8.0
	assert(session.parking_clicks_required() == 3)
	session.advance(8.0, false)
	assert(session.spicy_remaining == 0)
	session.miss = false
	session.parking_streak = 2
	session.parking_clicks = session.parking_clicks_required() - 1
	var balance := session.money
	var earned := session.search()
	assert(earned >= 98 and session.money == balance + earned and session.parking_streak == 0)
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
	assert(restored.ramen_purchases == 13 and restored.ramen_count("egg_chicken") == 99)
	assert(restored.parking_sale_remainder == 1)
	assert(restored.ramen_stamps == 2 and restored.unlocked_ramen.size() == 13)
	assert(restored.stats.spent_ramen == session.stats.spent_products)
	while not game._purchase_effects.is_empty():
		await process_frame
	assert(game.backpack_icon.texture == game.backpack_closed_art)
	game.stage_button.pressed.emit()
	game.get_node("TravelMap").destinations.alley.pressed.emit()
	await process_frame
	assert(session.stage == "alley" and not game.parking_view.visible)
	assert(backpack.tooltip_text == game.tr("가방"))
	await tap(backpack.get_global_rect().get_center())
	assert(game.info_overlay.visible)
	assert(game.get_node("InfoOverlay/Card/SkillTree").is_visible_in_tree())
	assert(session.FACILITIES.production(session) == 10)
	game.free()
	var resumed := FIXTURE.create_game(root, restored)
	await process_frame
	assert(resumed.parking_view.visible and resumed.parking_view._cups[12].visible)
	assert(not resumed.get_node("QuestHud").visible and resumed.can_count_label.text == "2")
	assert(not resumed.shop_button.disabled and resumed._purchase_effects.is_empty())
	resumed.free()
	await process_frame
	print("Parking movement, catalog, Gold Ramen, search, sales and save passed.")
	quit()


func capture(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var folder := "res://.godot/parking-verification"
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join("%s.png" % file))


func tap(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	await process_frame
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame
