extends SceneTree

const FIXTURE = preload("res://tests/support/game_fixture.gd")


class PreviewGame:
	extends "res://src/game/game_session.gd"

	var next_result: int = 0
	var empty: bool = true

	func _roll_drink() -> int:
		var sequence: Array[int] = [6, 14, 1, 0]
		var selected: int = sequence[next_result]
		next_result += 1
		return selected

	func _search_is_empty() -> bool:
		return empty


func _initialize() -> void:
	call_deferred("run_checks")


func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var folder: String = "res://.godot/test_artifacts/overlapping-purchase"
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))


func run_checks() -> void:
	var preferences := root.get_node("Preferences")
	var original_reduce_motion: bool = preferences.values.reduce_motion
	preferences.values.reduce_motion = false
	var game = FIXTURE.create_game(root, PreviewGame.new())
	game.session.money = 307
	game.session.unlocked_drinks.assign([6, 14])
	game._on_shop_button_pressed()
	var first: Dictionary = game._purchase_effects[1]
	first.animation.pause()
	first.animation.custom_step(0.1)
	game._on_shop_button_pressed()
	var second: Dictionary = game._purchase_effects[2]
	second.animation.pause()
	assert(first.coin.visible and second.coin.visible)
	assert(first.coin != second.coin, "Each click immediately creates its own coin")
	assert(first.coin.coin_position != second.coin.coin_position)
	first.animation.custom_step(0.04)
	second.animation.custom_step(0.04)
	assert(first.coin.opacity > 0 and second.coin.opacity > 0)
	await capture("overlapping-coins")
	game._on_shop_button_pressed()
	var third: Dictionary = game._purchase_effects[3]
	third.animation.pause()
	assert(game.session.money == 0 and game.session.drinks == 3 and game.session.cans == 3)
	assert(game.session.pending_purchases == {1: 6, 2: 14, 3: 1})
	assert(game.session.current_draw_price() == 107)
	game._on_shop_button_pressed()
	assert(game._purchase_effects.size() == 3, "Insufficient funds creates no effect")
	game.ability_toast.animation.pause()
	game._on_earn_button_pressed()
	assert(game.session.click_stack == 1, "Search works during overlapping purchases")
	game._on_ability_button_pressed()
	assert(game.info_overlay.visible)
	for entry: Dictionary in game._purchase_effects.values():
		assert(entry.coin.get_index() < game.info_overlay.get_index())
		assert(entry.drink.get_index() < game.info_overlay.get_index())
	game._on_earn_button_pressed()
	assert(game.session.click_stack == 1, "The modal still blocks background search")
	await capture("ability-during-purchase")
	game._on_info_close_pressed()
	game._save_progress()
	var restored: RefCounted = FIXTURE.SESSION.new()
	FIXTURE.store_for(game).load_into(restored)
	assert(restored.drinks == 3 and restored.cans == 3 and restored.money == 0)
	assert(restored.pending_purchases.is_empty() and restored.current_draw_price() == 107)
	var cabinet: Control = game.get_node("VendingMachine")
	var feet := Vector2(137.6, 398.0)
	var feet_before := cabinet.get_global_transform() * feet
	var purchase_area: Rect2 = game.shop_button.get_global_rect()
	third.animation.custom_step(0.45)
	assert(third.coin.lamp_slot in [0, 1, 13, 14], "The reel uses unlocked shelf slots")
	third.animation.custom_step(0.64)
	assert(third.coin.lamp_slot == 1, "The reel stops at green tea's actual shelf slot")
	assert(absf(cabinet.rotation) > 0.02, "The cabinet recoils as the bottle launches")
	assert((cabinet.get_global_transform() * feet).is_equal_approx(feet_before))
	assert(game.shop_button.get_global_rect() == purchase_area)
	first.animation.custom_step(1.1)
	second.animation.custom_step(1.1)
	assert(first.drink.visible and second.drink.visible)
	assert(game.session.pending_purchases.size() == 3, "Both drinks precede first completion")
	assert(first.drink.art.texture.resource_path == game.session.DRINK_DATA[6].asset)
	assert(second.drink.art.texture.resource_path == game.session.DRINK_DATA[14].asset)
	assert(first.drink.center.y < first.drink.outlet.y - 30, "The bottle springs out of the tray")
	assert(first.drink.get_node("Bonus").text.is_empty(), "Queued fever shows no numeric gain")
	assert(third.drink.get_node("Bonus").text == "발견 골드 +3")
	await capture("overlapping-drinks")
	var before: Vector2 = first.drink.get_transform() * first.drink.destination
	game.set_anchors_preset(Control.PRESET_TOP_LEFT)
	game.size = Vector2(1360, 720)
	await process_frame
	game._position_coin_slot()
	assert(first.drink.get_transform() * first.drink.destination != before)
	for entry: Dictionary in game._purchase_effects.values():
		var target: Vector2 = entry.drink.get_transform() * entry.drink.destination
		assert(target.is_equal_approx(game.ability_receipt_position()))
	first.animation.play()
	second.animation.play()
	game.pause_menu.set_open(true)
	var elapsed: float = first.coin.elapsed
	var center: Vector2 = first.drink.center
	await create_timer(0.1).timeout
	assert(first.coin.elapsed == elapsed and first.drink.center == center)
	game.pause_menu.set_open(false)
	first.animation.pause()
	second.animation.pause()
	assert(game.backpack_icon.texture == game.backpack_closed_art)
	first.animation.custom_step(0.99)
	assert(game.backpack_icon.texture == game.backpack_open_art)
	assert(first.drink.art.visible and first.drink.center.x < first.drink.outlet.x)
	game.size = Vector2(root.size)
	game._position_coin_slot()
	await capture("bottle-into-backpack")
	first.animation.custom_step(2.0)
	assert(not game.session.pending_purchases.has(1))
	assert(game.backpack_icon.texture == game.backpack_open_art)
	assert(game.session.search_fever_remaining == 0 and game.session.search_fever_pending)
	assert(not game.session.finish_purchase(1), "Duplicate completion cannot trigger fever")
	assert(game.ability_toast.title.text == "골드 부족", "Earlier feedback keeps its order")
	game.ability_toast.animation.pause()
	second.animation.custom_step(2.0)
	assert(game.session.punch_fever_remaining == 0 and game.session.punch_fever_pending)
	game._save_progress()
	var fever_restored: RefCounted = FIXTURE.SESSION.new()
	FIXTURE.store_for(game).load_into(fever_restored)
	assert(fever_restored.queued_search_fevers == 0 and fever_restored.queued_punch_fevers == 0)
	assert(fever_restored.punch_purchase_delay == 0 and fever_restored.drinks == 3)
	assert(game.ability_toast.title.text == "골드 부족", "New arrivals do not overwrite a toast")
	third.animation.custom_step(3.0)
	assert(game._purchase_effects.is_empty() and not game.session.inserting_coin)
	assert(game.backpack_icon.texture == game.backpack_open_art)
	game.ability_receipt_tween.custom_step(0.36)
	assert(game.backpack_icon.texture == game.backpack_closed_art)
	assert(game.session.search_fever_remaining == 10 and game.session.punch_fever_remaining == 0)
	game._process(10.0)
	assert(game.session.search_fever_remaining == 0 and game.session.punch_fever_remaining == 5)
	game._on_shop_button_pressed()
	assert(game.session.drinks == 3, "Queued punch fever keeps cabinet clicks as punches")
	game.ability_toast.animation.custom_step(0.95)
	assert(is_equal_approx(game.ability_toast.modulate.a, 1.0))
	game.ability_toast.animation.custom_step(0.35)
	assert(game.ability_toast.modulate.a > 0 and game.ability_toast.modulate.a < 1)
	game.ability_toast.animation.custom_step(0.4)
	assert(not game.ability_toast.visible)
	assert(not game.session.finish_purchase(3))
	# Completion identity must also work out of order and for duplicate drink results.
	var session: RefCounted = FIXTURE.SESSION.new()
	session.pending_purchases = {1: 6, 2: 14, 3: 6}
	assert(session.finish_purchase(2) and session.punch_fever_remaining == 0)
	assert(session.search_fever_remaining == 0 and session.pending_purchases.size() == 2)
	assert(session.finish_purchase(3) and session.search_fever_remaining == 0)
	assert(session.pending_purchases == {1: 6} and not session.finish_purchase(3))
	assert(session.finish_purchase(1) and session.search_fever_remaining == 20)
	assert(session.queued_punch_fevers == 1 and session.punch_fever_remaining == 0)
	check_fever_batches()
	game.free()
	preferences.values.reduce_motion = true
	check_reduced_fever_finish()
	check_reduced_receipts()
	preferences.values.reduce_motion = original_reduce_motion
	await create_timer(0.15).timeout
	print("Overlapping purchases, reel, recoil, receipts, input, save and pause/resize passed.")
	quit()


func check_reduced_receipts() -> void:
	var session := PreviewGame.new()
	session.next_result = 2
	session.green_tea_count = 9
	session.money = 202
	var game := FIXTURE.create_game(root, session)
	var cabinet: Control = game.get_node("VendingMachine")
	var baseline := cabinet.get_global_transform()
	game._on_shop_button_pressed()
	var tea: Dictionary = game._purchase_effects[1]
	tea.animation.pause()
	tea.animation.custom_step(0.25)
	assert(tea.drink.art.visible and is_zero_approx(tea.drink.art.rotation))
	assert(cabinet.get_global_transform().is_equal_approx(baseline))
	assert(tea.coin.lamp_slot == 1 and tea.coin.coin_position == tea.coin.target)
	game._on_shop_button_pressed()
	var water: Dictionary = game._purchase_effects[2]
	water.animation.pause()
	tea.animation.custom_step(0.5)
	assert(game.backpack_icon.texture == game.backpack_open_art)
	var tea_label: Label = tea.drink.get_node("Bonus")
	assert(tea_label.visible and tea_label.text == "발견 골드 +3")
	assert(session.green_tea_count == 10 and session.enhancement_complete(1))
	water.animation.custom_step(1.0)
	var water_label: Label = water.drink.get_node("Bonus")
	assert(water_label.visible and water_label.text == "발견 골드 +1")
	assert(not tea_label.visible, "A newer receipt leaves one legible bonus near the button")
	assert(session.pending_purchases == {1: 1, 2: 0}, "The receipt precedes purchase completion")
	tea.animation.custom_step(2.0)
	water.animation.custom_step(2.0)
	assert(not session.inserting_coin and session.money == 0)
	game.ability_receipt_tween.custom_step(0.36)
	assert(game.backpack_icon.texture == game.backpack_closed_art)
	game.free()


func check_reduced_fever_finish() -> void:
	var session := PreviewGame.new()
	session.money = 100
	session.unlocked_drinks.append(6)
	var game := FIXTURE.create_game(root, session)
	game._on_shop_button_pressed()
	var purchase: Dictionary = game._purchase_effects[1]
	purchase.animation.pause()
	purchase.animation.custom_step(0.75)
	assert(game.ability_receipt_tween.is_valid(), "Reduced motion shows the early ability pulse")
	assert(session.inserting_coin and session.search_fever_remaining == 0)
	purchase.animation.custom_step(1.58)
	assert(session.inserting_coin and session.search_fever_remaining == 0)
	purchase.animation.custom_step(0.02)
	assert(not session.inserting_coin and session.search_fever_remaining == 10)
	game.free()


func check_fever_batches() -> void:
	var session: RefCounted = FIXTURE.SESSION.new()
	session.pending_purchases = {1: 6, 2: 6, 3: 14, 4: 6, 5: 14}
	for id: int in [3, 2, 5, 4]:
		assert(session.finish_purchase(id))
		assert(session.search_fever_remaining == 0 and session.punch_fever_remaining == 0)
	assert(session.finish_purchase(1) and not session.finish_purchase(1))
	assert(session.search_fever_remaining == 30 and session.queued_punch_fevers == 2)
	session.advance(7.0, true)
	assert(session.search_fever_remaining == 30, "Blocked time cannot consume a queued phase")
	session.advance(31.0, false)
	assert(session.search_fever_remaining == 0 and session.punch_fever_remaining == 9)
	session.advance(9.5, false)
	assert(session.punch_fever_remaining == 0 and session.punch_purchase_delay == 0.5)
	session.money = 1000
	assert(not session.purchase() and session.money == 1000 and session.purchase_count == 0)
	session.advance(10.0, true)
	assert(session.punch_purchase_delay == 0.5, "Pause also freezes the purchase delay")
	session.advance(0.5, false)
	assert(session.punch_purchase_delay == 0 and session.purchase())
	var extended: RefCounted = FIXTURE.SESSION.new()
	extended.pending_purchases = {1: 6}
	extended.finish_purchase(1)
	extended.advance(3.0, false)
	extended.pending_purchases = {2: 14, 3: 6}
	extended.finish_purchase(2)
	assert(extended.punch_fever_remaining == 0)
	extended.finish_purchase(3)
	assert(extended.search_fever_remaining == 17 and extended.search_fever_total == 20)
	assert(extended.queued_punch_fevers == 1)
	var upgraded: RefCounted = FIXTURE.SESSION.new()
	upgraded.extra_counts = {12: 10, 5: 10}
	upgraded.pending_purchases = {1: 6, 2: 14, 3: 6, 4: 14, 5: 6}
	for id: int in [1, 2, 3, 4, 5]:
		upgraded.finish_purchase(id)
	assert(upgraded.search_fever_remaining == 60)
	upgraded.advance(60.0, false)
	assert(upgraded.punch_fever_remaining == 30, "Per-drink caps do not cap accumulated time")
	upgraded.advance(30.25, false)
	assert(upgraded.punch_fever_remaining == 0 and upgraded.punch_purchase_delay == 0.75)
