extends SceneTree

const SESSION = preload("res://src/game/game_session.gd")
const FIXTURE = preload("res://tests/support/game_fixture.gd")


class GoldenSession extends SESSION:
	func _stage_roll() -> float:
		return 0.0


func _initialize() -> void:
	call_deferred("run_checks")
	create_timer(75).timeout.connect(func() -> void: quit(1))


func run_checks() -> void:
	var state := GoldenSession.new()
	state.extra_counts[7] = 1
	state.acknowledge_parking()
	assert(not state.change_stage("station"))
	state.cans = 25
	assert(state.purchase_facility("auto") and state.purchase_facility("trash"))
	state.money = 180000
	var game := FIXTURE.create_game(root, state)
	game.get_node("VendingInsert").stream = null
	game.get_node("VendingDraw").stream = null
	var payment := game.shop_button.get_global_rect() as Rect2
	var search := game.earn_button.get_global_rect() as Rect2
	var hud := game.get_node("QuestHud/Row") as Control
	var bag := game.get_node("InfoOverlay/Card/SkillTree")
	var backpack := game.get_node("Navigation/AbilityButton") as Button
	await capture("alley")
	state.ion_unlocked = true
	for index in range(3, 15):
		state.unlocked_drinks.append(index)
	game._refresh_ui()
	await capture("alley-full")
	await click(backpack)
	var original_slot: Rect2 = bag.products[0].get_global_rect()
	await capture("alley-bag")
	game._on_escape_requested()
	await click(game.stage_button)
	for place: String in state.STAGES.IDS.slice(1):
		assert(state.stage == place)
		for child in game.get_children():
			assert(not is_instance_of(child, game.DRINK_DISPENSE_FX) or not child.visible, "이전 장소 배출 잔상")
		assert(game.shop_button.get_global_rect().is_equal_approx(payment))
		assert(game.earn_button.get_global_rect().is_equal_approx(search))
		assert(not game.stage_button.get_global_rect().intersects(search))
		assert(not game.shop_button.disabled and game.price_label.text == "100")
		assert(hud.is_visible_in_tree() and hud.get_node("Count").text == "0/1")
		var view := game.parking_view if place == "parking" else game.local_view
		assert(view.shelf.size() == 15)
		assert(view.shelf[0].visible and view.shelf[1].visible and not view.shelf[2].visible)
		await capture(place)
		await tap(view.shelf[0].get_global_rect().get_center())
		assert(state.stage_serial() == 0)
		# 가격창과 동전 투입부 모두 같은 구매를 시작한다.
		var balance := state.money
		await tap(payment.position + payment.size * Vector2(0.5, 0.2))
		await tap(payment.position + payment.size * Vector2(0.5, 0.8))
		assert(state.stage_serial() == 2 and state.stage_material() == 2)
		assert(state.money == balance - 202)
		assert(game.stage_button.disabled and state.stage_count(0) == 2)
		var art: TextureRect = game._purchase_effects.values().back().drink.art
		var product := view.shelf[0].texture as AtlasTexture
		assert(art.texture.atlas == product.atlas and art.texture.region == product.region)
		await click(game.shop_button)
		await click(game.shop_button)
		await click(game.shop_button)
		assert(state.money == balance - 523 and state.stage_material() == 5)
		await click(backpack)
		assert(game.info_overlay.visible and bag.products.size() == 15)
		var body := bag.canvas.find_child("StageCabinet", true, false) as TextureRect
		assert(body and body.is_visible_in_tree(), "능력창에 현재 지역 본체가 필요합니다")
		assert(body.texture == view.cabinet.texture)
		for i in 15:
			var cell: Rect2 = bag.products[i].get_global_rect()
			assert(cell.is_equal_approx(bag.slot_states[i].get_global_rect()))
			var center: Vector2 = view.shelf[i].get_rect().get_center() / view.cabinet.size
			var expected := body.get_global_rect().position + center * body.get_global_rect().size
			assert(cell.has_point(expected) and body.get_global_rect().encloses(cell))
			var icon: TextureRect = bag.product_artwork[i].get_child(0)
			assert(icon.get_global_rect().get_center().distance_to(expected) < 2)
		await click(bag.products[3])
		assert(not body.get_global_rect().intersects(bag.detail_panel.get_global_rect()))
		await capture(place + "-bag")
		await click(bag.get_unlock_button(3))
		assert(bag.products[3].has_focus() and state.stage_material() == 0)
		assert(view.shelf[3].visible and not view.shelf[2].visible and state.stage_count(3) == 0)
		game._on_escape_requested()
		assert(backpack.has_focus() and not game.info_overlay.visible)
		for entry: Dictionary in game._purchase_effects.values():
			entry.animation.custom_step(3.0)
		# 나머지 칸은 한 번에 열어 전체 진열과 황금 배출을 확인한다.
		if place == "parking":
			state.ramen_stamps = 170
		else:
			state.stage_stamps[place] = 165
		for slot in range(2, 15):
			if slot != 3:
				assert(state.unlock_stage_item(slot))
		assert(state.stage_material() == 0)
		game._refresh_ui()
		for slot in view.shelf:
			assert(slot.visible and not slot.get_global_rect().intersects(payment))
			assert(slot.texture.get_width() > 0 and slot.texture.atlas != null)
		await capture(place + "-full")
		if place == "market":
			for locale in ["en", "ja", "zh_CN", "zh_TW", "ko"]:
				TranslationServer.set_locale(locale)
				await process_frame
				assert(hud.get_node("Goal").get_rect().end.x <= hud.get_node("Count").position.x)
			root.get_node("Preferences").values.reduce_motion = true
		await click(game.shop_button)
		assert(state.stage_complete() and not game.result_overlay.visible)
		assert(not game.next_button.visible and state.stage_material() == 1)
		var effect: Dictionary = game._purchase_effects.values().back()
		assert(effect.drink.is_gold)
		effect.animation.custom_step(3.0)
		await process_frame
		assert(game.result_overlay.visible and game.close_button.has_focus())
		if place == "festival":
			assert(not state.campaign.ending)
			await capture("ending")
		await click(game.close_button)
		assert(state.stage_confirmed[place] and not game.result_overlay.visible)
		if place != "festival":
			await click(game.next_button)
	assert(state.campaign.ending and not game.next_button.visible)
	for i in range(7, 0, -1):
		await click(game.stage_button)
		assert(state.stage == state.STAGES.IDS[i - 1])
		assert(not game.result_overlay.visible)
		assert(game.shop_button.get_global_rect().is_equal_approx(payment))
		assert(game.earn_button.get_global_rect().is_equal_approx(search))
	await click(backpack)
	assert(not bag.canvas.find_child("StageCabinet", true, false).is_visible_in_tree())
	assert(original_slot.is_equal_approx(bag.products[0].get_global_rect()))
	await click(bag.products[2])
	assert(bag.selected_index == 2)
	game.free()
	await process_frame
	print("Campaign checks passed.")
	quit()


func click(button: Button) -> void:
	await process_frame
	assert(button and button.is_visible_in_tree() and not button.disabled)
	await tap(button.get_global_rect().get_center())


func capture(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(1.1 if file.ends_with("-full") else 0.1).timeout
	await RenderingServer.frame_post_draw
	var folder := "res://.godot/campaign-verification"
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder.path_join("%s.png" % file))


func tap(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await process_frame
