extends SceneTree

const SESSION = preload("res://src/game/game_session.gd")
const FIXTURE = preload("res://tests/support/game_fixture.gd")


func _initialize() -> void:
	call_deferred("run_checks")
	create_timer(30).timeout.connect(func() -> void: quit(1))


func run_checks() -> void:
	var state := SESSION.new()
	state.extra_counts[7] = 1
	state.acknowledge_parking()
	assert(not state.change_stage("station"))
	state.ramen_counts["gold_ramen"] = 1
	if not state.change_stage("station"):
		push_error("Gold Ramen must open the station")
		quit(1)
		return
	assert(not state.change_stage("bath"))
	var store := FIXTURE.STORE.new("res://.godot/route_%d.cfg" % Time.get_ticks_usec())
	assert(state.buy_local(0) == -1)
	state.money = 100000
	assert(state.stage_action("topic", 1))
	assert(state.buy_local(1) == -1 and state.money == 100000)
	state.facilities.alley.gold = 3000
	assert(state.collect_facility_gold() == 3000)
	assert(state.buy_local(1) == 1 and state.buy_local(1) == -1)
	assert(not state.change_stage("bath"))
	assert(state.stage_action("topic", 0))
	state.campaign.search_notes = state.ROUTE.NOTES[0] - 1
	while state.search() <= 0:
		pass
	assert(store.write(state) == OK)
	state = SESSION.new()
	store.load_into(state)
	assert(state.stage == "station" and state.campaign.issues == 1)
	assert(state.buy_local(0) == 0 and state.change_stage("bath"))
	var gold := state.money
	assert(not state.stage_action("recommend", 20))
	assert(state.buy_local(20) == 20 and state.money < gold)
	state.extra_counts[6] = 1
	assert(state.stage_action("recommend", 20))
	assert(not state.stage_action("recommend", 20))
	assert(state.stage_action("recommend", 26))
	assert(state.buy_local(24) == 24 and state.stage_action("recommend", 24))
	assert(state.change_stage("market"))
	assert(state.buy_local(4) == -1)
	assert(state.stage_action("order", 0))
	assert(state.buy_local(2) == 2)
	assert(not state.stage_action("order", 1))
	assert(store.write(state) == OK)
	state = SESSION.new()
	store.load_into(state)
	assert(state.campaign.slices == 1 and state.buy_local(3) == 3)
	assert(state.stage_action("order", 1))
	assert(state.campaign.slices == 1 and state.buy_local(3) == -1)
	assert(state.buy_local(4) == 4)
	assert(state.stage_action("order", 1))
	assert(state.campaign.slices == 1 and state.buy_local(5) == 5)
	assert(state.stage_buys.market == 4 and state.stage_spent.market == 14000)
	assert(state.ROUTE.count(state, 3) == 1 and state.ROUTE.count(state, 4) == 1)
	assert(state.change_stage("river"))
	assert(state.stage_action("left", 2) and not state.stage_action("serve", 0))
	assert(state.buy_local(40) == 40 and state.stage_action("right", 40))
	assert(not state.stage_action("serve", 0))
	assert(state.stage_action("left", 3))
	gold = state.money
	assert(state.stage_action("serve", 0) and not state.stage_action("serve", 0))
	assert(not state.stage_action("serve", 1) and state.money == gold + 500)
	assert(store.write(state) == OK)
	state = SESSION.new()
	store.load_into(state)
	assert(state.ROUTE.progress(state, "river") == 1 and not state.change_stage("toys"))
	assert(state.buy_local(41) == 41 and state.stage_action("left", 41))
	assert(state.stage_action("serve", 1) and not state.change_stage("toys"))
	assert(state.stage_action("right", 2) and state.stage_action("serve", 2))
	assert(state.stage_action("left", 4) and state.stage_action("serve", 3))
	assert(state.stage_action("right", 5) and state.stage_action("serve", 4))
	assert(state.stage_action("left", 3) and state.stage_action("serve", 5))
	assert(not state.stage_action("serve", 6) and state.change_stage("toys"))
	state.money = 100000
	var first := state.buy_local(6)
	assert(state.stage_action("place", first) and not state.stage_action("place", first))
	state.stage_items.toys[first] = 3
	assert(state.stage_action("exchange", first ^ 1))
	assert(state.ROUTE.count(state, first) == 1 and state.stage_items.toys[first] == 3)
	assert(not state.stage_action("exchange", first ^ 1))
	assert(state.stage_action("place", state.buy_local(8)))
	assert(state.change_stage("festival") and state.campaign.display == 3)
	assert((state.campaign.variants & 1) == first % 2)
	assert(not state.stage_action("finish", 14))
	assert(state.stage_action("place", state.buy_local(10)))
	assert(state.stage_action("place", state.buy_local(12)))
	assert(state.ROUTE.count(state, 14) == 1)
	assert(store.write(state) == OK)
	state = SESSION.new()
	store.load_into(state)
	assert(state.ROUTE.count(state, first) == 1)
	assert(not state.stage_action("finish", 10))
	assert(state.stage == "festival" and state.stage_action("finish", 14))
	assert(not state.stage_action("finish", 14))
	# 이전 버전의 두 팀 완료 기록으로도 축제장과 엔딩을 유지한다.
	state.campaign.erase("river_orders")
	state.campaign.served = 2
	assert(store.write(state) == OK)
	state = SESSION.new()
	store.load_into(state)
	assert(state.stage == "festival" and state.campaign.ending == 1)
	assert(state.ROUTE.progress(state, "river") == 6)
	assert(state.change_stage("alley") and state.change_stage("festival"))
	assert(state.buy_local(10) >= 10 and state.ROUTE.count(state, 14) == 1)
	DirAccess.remove_absolute(store.path)
	if not await play_ui():
		quit(1)
		return
	print("Campaign checks passed.")
	quit()


func play_ui() -> bool:
	var state := SESSION.new()
	state.extra_counts[7] = 1
	state.acknowledge_parking()
	state.ramen_counts = {"gold_ramen": 1, "egg_chicken": 1}
	state.money = 180000
	state.cans = 25
	assert(state.purchase_facility("auto"))
	assert(state.purchase_facility("trash"))
	assert(state.change_stage("parking"))
	var game := FIXTURE.create_game(root, state)
	var view := game.local_view
	game.get_node("VendingInsert").stream = null
	game.get_node("VendingDraw").stream = null
	var payment := game.shop_button.get_global_rect() as Rect2
	var search := game.earn_button.get_global_rect() as Rect2
	var hud := game.get_node("QuestHud/Row") as Control
	assert(hud.is_visible_in_tree())
	await capture("parking-facilities")
	await click(game.next_button)
	assert(state.stage == "station")
	assert(game.shop_button.get_global_rect().is_equal_approx(payment), "공통 투입구 위치")
	assert(game.shop_button.disabled and not game.price_label.visible)
	assert(not game.stage_button.get_global_rect().intersects(game.earn_button.get_global_rect()))
	for locale: String in ["en", "ja", "zh_CN", "zh_TW", "ko"]:
		TranslationServer.set_locale(locale)
		await process_frame
		assert(hud.is_visible_in_tree() and hud.get_node("Goal").text == tr("잡지 발행"))
		assert(hud.get_node("Goal").get_rect().end.x <= hud.get_node("Count").position.x)
	await capture("station")
	view.shelf[1].grab_focus()
	await press_key(KEY_ENTER)
	assert(state.campaign.topic == 1 and not state.stage_buys.has("station"))
	await click(view.shelf[0])
	for i in 2:
		state.campaign.search_notes = state.ROUTE.NOTES[0]
		game._refresh_ui()
		await click(game.shop_button)
	assert(state.campaign.issues == 2 and game.stage_button.disabled)
	await travel(game, "bath")
	assert(view.shelf[0].icon is AtlasTexture)
	assert(view.shelf[0].icon != state.STAGES.texture(20, "alley"))
	await capture("bath")
	for index: int in [0, 2, 4]:
		await click(view.shelf[index])
		await click(game.shop_button)
		var art: TextureRect = game._purchase_effects.values().back().drink.art
		assert(art.texture.atlas == view.shelf[index].icon.atlas)
		assert(art.texture.region == view.shelf[index].icon.region)
		assert(art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		await click(view._controls.get_node("recommend%d" % view.selected))
	assert(state.campaign.taste == 3)
	await travel(game, "market")
	var naples_slice: AtlasTexture = view.shelf[1].icon
	await capture("market")
	await click(view._controls.find_child("order1", true, false))
	await process_frame
	var target := game.shop_button.get_global_rect() as Rect2
	var repeat := target.position + target.size * Vector2(0.7, 0.5)
	await tap(repeat)
	await tap(repeat)
	await process_frame
	for choice in ["order0", "order1"]:
		assert(not target.intersects(view._controls.find_child(choice, true, false).get_global_rect()))
	await tap(repeat)
	# 결제 중 Enter를 한 번 더 눌러도 다음 주문이 선택되지 않는다.
	await press_key(KEY_ENTER)
	await capture("market-repeat")
	assert(state.campaign.order == -1 and state.stage_buys.market == 2)
	await press_key(KEY_TAB)
	assert(view._controls.find_child("order0", true, false).has_focus())
	for i in 2:
		await click(view._controls.find_child("order1", true, false))
		await click(game.shop_button)
	assert(state.campaign.tickets == 3 and state.stage_buys.market == 4)
	await travel(game, "river")
	assert(view.shelf[3].icon.atlas != naples_slice.atlas)
	assert(view.shelf[0].icon.atlas != state.STAGES.texture(40, "parking").atlas)
	await click(view._controls.find_child("left40", true, false))
	await click(view.shelf[3])
	await click(view._controls.find_child("right3", true, false))
	var rack_slice: AtlasTexture = view._controls.find_child("right3", true, false).icon
	assert(rack_slice.atlas == view.shelf[3].icon.atlas)
	assert(rack_slice.region == view.shelf[3].icon.region)
	await capture("river")
	await click(view._controls.get_node("serve0"))
	assert(view._controls.get_node("serve1").disabled)
	await click(view.shelf[1])
	await click(game.shop_button)
	await click(view._controls.find_child("right41", true, false))
	await click(view._controls.get_node("serve1"))
	await click(view.shelf[2])
	await click(game.shop_button)
	await click(view._controls.find_child("left2", true, false))
	await click(view._controls.get_node("serve2"))
	await click(view.shelf[4])
	await click(view._controls.find_child("right4", true, false))
	await click(view._controls.get_node("serve3"))
	await click(view.shelf[5])
	await click(view._controls.find_child("left5", true, false))
	await click(view._controls.get_node("serve4"))
	await click(view.shelf[3])
	await click(view._controls.find_child("right3", true, false))
	await click(view._controls.get_node("serve5"))
	assert(state.ROUTE.progress(state, "river") == 6)
	root.get_node("Preferences").values.reduce_motion = true
	for place: String in ["toys", "festival"]:
		await travel(game, place)
		assert(not has_group("search_coin_effects"), "이전 장소의 보상은 새 자판기를 가리지 않는다")
		assert(hud.is_visible_in_tree())
		assert(hud.get_node("Count").text == ("0/2" if place == "toys" else "2/5"))
		await capture(place)
		for index: int in [0, 2]:
			var balance := state.money
			await click(view.shelf[index])
			await process_frame
			assert(state.money == balance and not view._controls.has_node("Buy"))
			var buy: Button = game.shop_button
			var price_area := buy.get_global_rect()
			await click(buy)
			await process_frame
			assert(game.shop_button.get_global_rect() == price_area)
			assert(state.stage_buys.get(place, 0) == 1 + (index >> 1))
			if place == "festival" and index == 0:
				await capture("festival-draw")
				await click(game.get_node("Navigation/AbilityButton"))
				await click(game.collection.find_child("place*", true, false))
				assert(state.campaign.display == 7 and not game.info_overlay.visible)
			else:
				await click(view._controls.find_child("place*", true, false))
	await click(view.shelf[1])
	assert(state.campaign.display == 15 and not state.campaign.ending)
	await click(view._controls.get_node("finish14"))
	assert(state.campaign.ending == 1 and game.result_overlay.visible)
	assert(game.get_node("ResultOverlay/Card/Margin/Contents/Heading").text == "8 / 8")
	await capture("ending")
	await click(game.close_button)
	await click(game.get_node("Navigation/AbilityButton"))
	assert(game.info_overlay.visible)
	await capture("collection")
	var close := root.gui_get_focus_owner()
	for reverse in [false, true]:
		await press_key(KEY_TAB, reverse)
		assert(root.gui_get_focus_owner() == close and game.collection.is_ancestor_of(close))
	game._on_escape_requested()
	assert(not game.info_overlay.visible and game.get_node("Navigation/AbilityButton").has_focus())
	# 두 장을 교환해도 진열한 한 장과 현재 잔액은 유지된다.
	var owned: int = 10 if state.ROUTE.count(state, 10) else 11
	state.stage_items.festival[owned] = 3
	var prior := state.money
	await click(game.get_node("Navigation/AbilityButton"))
	await press_key(KEY_TAB)
	var exchange := game.collection.find_child("exchange*", true, false) as Button
	assert(exchange and exchange.has_focus())
	await click(exchange)
	assert(not game.info_overlay.visible and state.money == prior)
	assert(state.ROUTE.count(state, owned) == 1 and state.ROUTE.count(state, owned ^ 1) == 1)
	for i in range(7, 0, -1):
		for effect: Dictionary in game._purchase_effects.values():
			effect.animation.custom_step(3.0)
		await click(game.stage_button)
		assert(state.stage == state.STAGES.IDS[i - 1])
		assert(game.shop_button.get_global_rect().is_equal_approx(payment))
		assert(game.earn_button.get_global_rect().is_equal_approx(search))
	await capture("alley-facilities")
	game.free()
	await process_frame
	return true


func travel(game: Control, place: String) -> void:
	for effect: Dictionary in game._purchase_effects.values():
		effect.animation.custom_step(3.0)
	await process_frame
	assert(game.next_button.visible and not game.next_button.disabled)
	await click(game.next_button)
	assert(game.session.stage == place)


func press_key(code: Key, reverse: bool = false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.shift_pressed = reverse
		key.pressed = down
		root.push_input(key, true)
		await process_frame


func click(button: Button) -> void:
	await process_frame
	assert(button and button.is_visible_in_tree() and not button.disabled)
	await tap(button.get_global_rect().get_center())


func capture(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.38 if file == "festival-draw" else 0.85).timeout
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
