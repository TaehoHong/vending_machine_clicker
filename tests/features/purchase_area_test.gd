extends SceneTree

const FIXTURE = preload("res://tests/support/game_fixture.gd")


func _initialize() -> void:
	call_deferred("run_checks")
	create_timer(15).timeout.connect(func() -> void: quit(1))


func tap(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame


func run_checks() -> void:
	var game = FIXTURE.create_game(root)
	game.session.money = 1000
	game._refresh_ui()
	await process_frame
	var design: Control = game.get_node("Design")
	for viewport_size: Vector2i in [Vector2i(1152, 648), Vector2i(1280, 800)]:
		root.size = viewport_size
		await process_frame
		await process_frame
		game.session.click_stack = 0
		var balance: int = game.session.money
		for point in [Vector2(620, 323), Vector2(495, 175)]:
			await tap(design.get_global_transform() * point)
			assert(
				game.session.money == balance and game.session.drinks == 0,
				"An empty shelf and a displayed bottle must not take payment"
			)
		await tap(design.get_global_transform() * Vector2(590, 458))
		assert(game.session.click_stack == 0, "Above the bottom 2% must not search")
		await tap(design.get_global_transform() * Vector2(590, 459))
		assert(game.session.click_stack == 1, "The bottom 2% of the cabinet must search")
		await tap(design.get_global_transform() * Vector2(590, 540))
		assert(game.session.click_stack == 2, "The existing floor region must still search")
		await tap(design.get_global_transform() * Vector2(590, 542))
		assert(game.session.click_stack == 2, "Below the floor region must not search")
	game.session.click_stack = 0
	root.size = Vector2i(1152, 648)
	await process_frame
	await process_frame
	# The displayed price and the opening directly below it are one payment control.
	for point in [Vector2(675, 226), Vector2(675, 253)]:
		var before: int = game.session.drinks
		await tap(design.get_global_transform() * point)
		assert(game.session.inserting_coin and game.session.drinks == before + 1)
		assert(game._purchase_effects.values()[0].coin.get_child_count() == 0)
		await FIXTURE.wait_for_purchase_effects(game)
		assert(not game.result_overlay.visible and not game.session.inserting_coin)
		assert(not game.ability_toast.visible, "Successful purchases have no acquisition toast")
	var before: int = game.session.drinks
	await tap(design.get_global_transform() * Vector2(570, 410))
	assert(
		game.session.drinks == before and not game.session.inserting_coin,
		"The dispensing tray must not purchase"
	)
	assert(not game.shop_button.get_global_rect().intersects(game.earn_button.get_global_rect()))
	game.session.quest_clicks = 4
	game._refresh_ui()
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame
	var quest_hud: Control = game.get_node("QuestHud")
	assert(quest_hud.scale.is_equal_approx(design.scale))
	assert(quest_hud.position.is_equal_approx(
		design.position + Vector2(832, 16) * design.scale
	), "Permanent quests keep their upper-right margin after resizing")
	assert(quest_hud.visible and quest_hud.current_id == "first_coin")
	game.session.money = 15550
	game._refresh_ui()
	var hover := InputEventMouseMotion.new()
	hover.position = game.money_label.get_global_rect().get_center()
	root.push_input(hover, true)
	await process_frame
	assert(game.wallet_tooltip.visible)
	assert(game.DESIGN.shape(game.wallet_tooltip, "Text / Amount").text == "15,550 골드")
	hover.position = Vector2(850, 560)
	root.push_input(hover, true)
	await process_frame
	assert(not game.wallet_tooltip.visible)
	hover.position = game.can_count_label.get_global_rect().get_center()
	root.push_input(hover, true)
	await process_frame
	assert(not game.wallet_tooltip.visible, "Can balance has no hover popup")
	while game.ability_toast.visible:
		await process_frame
	game.session.money = 0
	before = game.session.purchase_count
	game._on_shop_button_pressed()
	assert(game.session.purchase_count == before and game.session.money == 0)
	assert(game.ability_toast.visible and game.ability_toast.title.text == "골드 부족")
	assert(game.feedback_label.text.is_empty(), "Shortage uses the original top feedback frame")
	game.ability_toast.animation.pause()
	game._on_shop_button_pressed()
	game._show_acquired_ability()
	game.ability_toast.animation.custom_step(2.0)
	assert(game.ability_toast.title.text == "골드 부족", "Repeated failures remain in order")
	game.ability_toast.animation.pause()
	game.ability_toast.animation.custom_step(2.0)
	assert(not game.ability_toast.visible, "Ability receipt never queues an acquisition toast")
	game.session.water_count = 10
	game.session.green_tea_count = 10
	game.session.money = 10000
	game._refresh_ui()
	assert(game.shop_button.disabled and not game.price_label.visible)
	assert(not game.get_node("VendingMachine/ControlsArt")._purchase_enabled)
	game.free()
	await create_timer(0.15).timeout
	print("Payment panel, inert display shelves, search and coin feedback checks passed.")
	quit()
