extends SceneTree

const FIXTURE = preload("res://tests/support/game_fixture.gd")
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const EFFECT = preload("res://src/features/quests/reward_fx.gd")

var failures: int = 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	run_checks.call_deferred()


func run_checks() -> void:
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1152, 648)
	await _check_onboarding()
	await _check_recovery()
	var previous = FIXTURE.SESSION.new()
	previous.legacy_quests = true
	var game = FIXTURE.create_game(root, previous)
	await process_frame
	var hud = game.get_node("QuestHud")
	var row := DESIGN.shape(hud, "Quest / HUD Row")
	check(not game.has_node("QuestToast"), "The central achievement card is removed")
	check(hud.current_id == "coin" and row.is_visible_in_tree(),
		"The first unclaimed quest is displayed on entry")
	check(DESIGN.shape(row, "Text / Count").text == "0/10",
		"The current quest displays its progress")
	game.session.facilities.alley.collected_cans = 5
	game.session.cans = 5
	game._refresh_ui()
	check(game.session.collected_cans() == 5, "Facility cans count once towards the quest")
	check(game.session.quest_status("can").ready and hud.current_id == "coin",
		"Background accumulation does not reveal a later ready quest")
	check(hud.claim_button.disabled, "A later ready goal cannot activate the current button")
	game._claim_quest("can")
	check(game.session.money == 0 and not game.session.can_quest_reward_claimed,
		"The Play claim boundary rejects a later quest even when it is ready")
	game._claim_quest("coin")
	check(game.session.money == 0, "An incomplete current quest cannot pay")
	game.session.quest_clicks = 10
	game._refresh_ui()
	game._process(21.0)
	check(hud.claim_button.is_visible_in_tree() and not game.has_node("QuestToast"),
		"A ready quest remains claimable without a timed achievement card")
	game._on_ability_button_pressed()
	game._claim_quest("coin")
	check(game.session.money == 0, "Information windows block quest claims")
	game._on_info_close_pressed()
	game.session.start_search_fever()
	var fever_before: float = game.session.search_fever_remaining
	game._process(1.0)
	check(game.session.search_fever_remaining < fever_before,
		"The current quest permits fever time to advance")
	var clicks_before: int = game.session.click_stack
	await tap(game.earn_button.get_global_rect().get_center())
	check(game.session.click_stack > clicks_before, "The current quest permits search input")
	await press_escape()
	check(game.pause_menu.overlay.visible, "Escape opens pause directly")
	await press_escape()
	await tap(hud.claim_button.get_global_rect().get_center())
	check(game.session.money == 5000 and game.session.quest_reward_claimed,
		"The first quest pays its reward exactly once")
	check(hud.current_id == "can" and row.is_visible_in_tree(),
		"Claiming advances immediately to the next quest")
	var next_title: String = game.tr(game.session.quest_status("can").title)
	check(row.position == Vector2.ZERO and row.get_node("Goal").text == next_title,
		"The next quest replaces the previous one in the same single row")
	check(not hud.claim_button.disabled,
		"Previously accumulated progress is immediately claimable on its turn")
	game._claim_quest("coin")
	check(game.session.money == 5000, "A stale claim from the previous row cannot pay again")
	var restored = FIXTURE.SESSION.new()
	FIXTURE.store_for(game).load_into(restored)
	check(restored.money == 5000 and restored.quest_reward_claimed,
		"The reward and completion flag are saved together")
	var resumed = FIXTURE.create_game(root, restored)
	check(resumed.get_node("QuestHud").current_id == "can",
		"Reload resumes at the first unclaimed quest")
	var resume_path: String = FIXTURE.store_for(resumed).path
	resumed.free()
	DirAccess.remove_absolute(resume_path)
	await _check_reward_effect(game)
	var paid_before: int = game.session.money
	game._on_shop_button_pressed()
	check(game.session.money < paid_before, "The current quest permits purchases")
	await FIXTURE.wait_for_purchase_effects(game)
	if game.ability_receipt_tween.is_running():
		await game.ability_receipt_tween.finished
	var final_reward_balance: int = game.session.money + 100
	for resolution: Vector2i in [
		Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1440, 900),
	]:
		root.size = resolution
		await process_frame
		await process_frame
		var factor: float = minf(resolution.x / 1152.0, resolution.y / 648.0)
		var origin: Vector2 = (Vector2(resolution) - Vector2(1152, 648) * factor) * 0.5
		for entry: Array in [
			[game.get_node("Navigation/AbilityButton"), "HUD / 능력 / normal", Vector2(24, 560)],
			[game.get_node("Design"), "UI / 버튼 / 시설", Vector2(112, 560)],
		]:
			var source: String = entry[1]
			var artwork := DESIGN.shape(entry[0], source)
			var expected := Rect2(origin + Vector2(entry[2]) * factor, Vector2(72, 72) * factor)
			check(artwork.get_global_rect().is_equal_approx(expected),
				"The two icons keep their size, spacing and bottom margin: " + source)
			var button: Button = artwork.get_parent() if artwork.get_parent() is Button else (
				artwork.get_node("Action")
			)
			check(button.get_global_rect().is_equal_approx(artwork.get_global_rect()),
				"The HUD artwork and input area keep the same bounds: " + source)
		check(hud.get_global_rect().end.is_equal_approx(origin + Vector2(1136, 60) * factor),
			"The single row keeps the game area's upper-right margin")
		check(hud.scale.is_equal_approx(Vector2.ONE * factor),
			"The row's art, text and input scale uniformly")
	game.session.cans = 0
	game._refresh_ui()
	check(game.session.quest_status("can").progress == 5,
		"Spending cans does not reduce lifetime quest progress")
	var preferences := root.get_node("Preferences")
	var reduced_before: bool = preferences.values.reduce_motion
	preferences.values.reduce_motion = true
	await tap(hud.claim_button.get_global_rect().get_center())
	_check_reduced_reward_effect(game)
	preferences.values.reduce_motion = reduced_before
	check(game.session.money == final_reward_balance and game.session.can_quest_reward_claimed,
		"The second quest pays its own reward")
	check(hud.current_id.is_empty() and not hud.claim_button.is_visible_in_tree(),
		"Completed goals no longer show any claim action")
	check(hud.visible == not game.session.practice_hint().is_empty(),
		"Only a currently available practice can keep the completed HUD visible")
	game._claim_quest("can")
	check(game.session.money == final_reward_balance, "Completed quests cannot be claimed twice")
	FIXTURE.store_for(game).load_into(restored)
	check(not restored.claim_quest("can") and restored.money == final_reward_balance,
		"Reloading cannot repay a completed quest")
	var completed = FIXTURE.create_game(root, restored)
	check(completed.get_node("QuestHud").current_id.is_empty(),
		"Completed saves do not reopen a paid goal on entry")
	var completed_path: String = FIXTURE.store_for(completed).path
	completed.free()
	DirAccess.remove_absolute(completed_path)
	var path: String = FIXTURE.store_for(game).path
	game.free()
	DirAccess.remove_absolute(path)
	var legacy = FIXTURE.SESSION.new()
	legacy.legacy_quests = true
	legacy.can_quest_reward_claimed = true
	legacy.quest_clicks = 10
	var legacy_game = FIXTURE.create_game(root, legacy)
	check(legacy_game.get_node("QuestHud").current_id == "coin",
		"Older independently claimed goals remain completed")
	legacy_game._claim_quest("coin")
	check(not legacy_game.get_node("QuestHud").visible and legacy.money == 5000,
		"Finishing an older save skips its already claimed second goal")
	var legacy_path: String = FIXTURE.store_for(legacy_game).path
	legacy_game.free()
	DirAccess.remove_absolute(legacy_path)
	await create_timer(0.15).timeout
	print("Sequential quest HUD checks: %d failures" % failures)
	quit(1 if failures else 0)


func _check_onboarding() -> void:
	var game = FIXTURE.create_game(root)
	var hud = game.get_node("QuestHud")
	check(hud.current_id == "first_coin", "A new game shows its first search goal")
	if hud.current_id != "first_coin":
		game.free()
		return
	while game.session.quest_clicks == 0:
		game.session.search()
	game._refresh_ui()
	await tap(hud.claim_button.get_global_rect().get_center())
	check(game.session.money >= 100 and hud.current_id == "first_purchase",
		"The first discovery leads directly to a playable first purchase")
	var prior_bonus: int = game.session.coin_bonus()
	game._on_shop_button_pressed()
	var gained: int = game.session.coin_bonus() - prior_bonus
	var drink_name: String = game.tr(game.session.DRINK_DATA[game.session.last_drink].name)
	var cans_before: int = game.session.cans
	await tap(hud.claim_button.get_global_rect().get_center())
	check(game.session.cans == cans_before + 4 and hud.current_id == "first_unlock",
		"The purchase goal pays cans and shows the first unlock")
	var drink_button: Button = game.get_node("Navigation/AbilityButton")
	check(drink_button.has_focus(), "The first affordable unlock points to the drink menu")
	game.earn_button.grab_focus()
	game._refresh_ui()
	game._claim_quest("first_purchase")
	check(game.earn_button.has_focus(), "A refresh or duplicate claim cannot redirect focus")
	var drink_art := DESIGN.shape(drink_button, "HUD / 능력 / normal")
	var drink_caption: Label = DESIGN.shape(drink_art, "Label / Action")
	var facility_art := DESIGN.shape(game.get_node("Design"), "UI / 버튼 / 시설")
	var facility_caption: Label = DESIGN.shape(facility_art, "Label / Action")
	var facility_action: Button = facility_art.get_node("Action")
	var facility_icon: TextureRect = facility_art.get_node("NavigationIcon")
	check(not drink_caption.is_visible_in_tree() and game.backpack_icon.is_visible_in_tree()
		and drink_button.accessibility_name == "가방"
		and not DESIGN.shape(drink_art, "Frame").is_visible_in_tree()
		and not DESIGN.shape(facility_art, "Frame / A / normal").is_visible_in_tree()
		and not facility_caption.is_visible_in_tree() and facility_icon.is_visible_in_tree()
		and facility_action.accessibility_name == "시설",
		"Both frameless icons keep accessible names")
	check(not drink_art.get_global_rect().intersects(facility_art.get_global_rect()),
		"Each destination has a separate target")
	var fx: Control
	var can_counter := DESIGN.shape(game.get_node("Design"), "Icon / 빈캔 / 원본 연결")
	for node in game.get_children():
		if node.get_script() == EFFECT and node.destination == can_counter:
			fx = node
			break
	check(fx != null and fx.get_node("RewardAmount").text == "+4",
		"Four reward cans fly to the can counter with their actual amount")
	await tap(facility_action.get_global_rect().get_center())
	check(is_instance_valid(game.facilities_screen), "Tapping the red machine opens facilities")
	game._on_escape_requested()
	await process_frame
	await tap(drink_button.get_global_rect().get_center())
	check(game.info_overlay.visible, "Tapping the backpack opens the first unlock destination")
	game._on_unlock_drink_requested(2)
	game._on_info_close_pressed()
	var before: int = game.session.money
	await tap(hud.claim_button.get_global_rect().get_center())
	check(game.session.money == before + 75 and hud.current_id.is_empty(),
		"An independent drink unlock finishes the tutorial and pays once")
	# 성장 실습은 다음 실제 수색까지 계속 보이고 클릭을 가로채지 않는다.
	check(hud.visible and hud.claim_button.disabled, "A practice hint has no claim action")
	check(gained > 0 and hud.goal.text == game.tr("%s · 발견 골드 +%d · 다시 수색") % [drink_name, gained],
		"The practice names the purchased drink and the actual increase in search gold")
	await FIXTURE.wait_for_purchase_effects(game)
	var path: String = FIXTURE.store_for(game).path
	game.free()
	DirAccess.remove_absolute(path)


func _check_recovery() -> void:
	var legacy = FIXTURE.SESSION.new()
	legacy.legacy_quests = true
	legacy.quest_reward_claimed = true
	legacy.can_quest_reward_claimed = true
	legacy.water_count = 10
	legacy.green_tea_count = 10
	legacy.ion_unlocked = true
	legacy.ion_count = 5
	legacy.cans = 5
	legacy.facilities.alley.trash_owned = true
	var game = FIXTURE.create_game(root, legacy)
	var hud = game.get_node("QuestHud")
	check(hud.current_id == "rescue_can" and hud.claim_button.is_visible_in_tree(),
		"Even a finished legacy HUD offers recovery when the drink pool is exhausted")
	await tap(hud.claim_button.get_global_rect().get_center())
	check(game.session.cans == 8 and hud.current_id.is_empty()
		and not hud.claim_button.is_visible_in_tree(),
		"One recovery claim restores exactly enough cans and closes the offer")
	game._claim_quest("rescue_can")
	check(game.session.cans == 8, "A repeated recovery input cannot duplicate the shortfall")
	game._on_ability_button_pressed()
	game._on_unlock_drink_requested(4)
	check(game.session.purchasable_drinks().has(4),
		"The recovered cans reopen a real purchase route through the normal ability screen")
	var path: String = FIXTURE.store_for(game).path
	game.free()
	DirAccess.remove_absolute(path)


func _check_reward_effect(game: Control) -> void:
	var effect: Control = game.get_children().filter(
		func(node: Node) -> bool: return node.get_script() == EFFECT
	)[0]
	effect.set_process(false)
	var clicks: int = game.session.click_stack
	await tap(game.earn_button.get_global_rect().get_center())
	check(game.session.click_stack > clicks, "The Gold animation permits search input")
	check(effect.particles.size() >= 24, "The reward produces a large burst of Gold")
	effect.elapsed = 0.0
	effect._process(0.20)
	var amount: Label = effect.get_node_or_null("RewardAmount")
	check(amount != null and amount.visible and amount.text == "+5,000" and amount.position.x > 750,
		"The claimed amount appears below the upper-right quest row")
	effect._process(0.92)
	check(effect.particles.all(func(p: Dictionary) -> bool:
		return p.node.position.y > 450 and p.node.position.x > 700
	), "Coins land along the right side of the floor")
	effect._process(0.38)
	check(effect.particles.any(func(p: Dictionary) -> bool: return p.node.position.y < 400)
		and effect.particles.any(func(p: Dictionary) -> bool: return p.node.position.y > 450),
		"Coins start moving towards the wallet at staggered times")
	effect._process(0.77)
	var icon := DESIGN.shape(game.get_node("Design"), "Icon / 골드 / 원본 연결")
	var wallet: Vector2 = (
		effect.get_global_transform().affine_inverse()
		* icon.get_global_rect().get_center()
	)
	check(effect.particles.all(func(p: Dictionary) -> bool:
		return (p.node.position + p.node.size * 0.5).distance_to(wallet) < 1.0
	), "Coins converge on the actual Gold HUD before disappearing")
	effect._process(0.26)
	await process_frame
	check(not is_instance_valid(effect), "Reward particles are removed after absorption")


func _check_reduced_reward_effect(game: Control) -> void:
	var effect: Control = game.get_node("QuestRewardFX")
	effect.elapsed = 0.0
	effect._process(0.32)
	check(effect.particles.size() < 24 and effect.particles.all(func(p: Dictionary) -> bool:
		return p.node.position.y < 80.0 and p.node.position.x < 900.0
	), "Reduced motion moves a few coins directly across the HUD")
	var amount: Label = effect.get_node("RewardAmount")
	check(amount.visible and amount.text == "+100",
		"The amount stays readable after the shorter coin animation")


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


func press_escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	await process_frame
