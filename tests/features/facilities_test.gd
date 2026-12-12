extends SceneTree

const SESSION = preload("res://src/game/game_session.gd")
const RULES = preload("res://src/game/automation/facility_rules.gd")
const FIXTURE = preload("res://tests/support/game_fixture.gd")
const SCREEN = preload("res://src/features/facilities/facilities_screen.tscn")
const DESIGN = preload("res://src/shared/ui/design_view.gd")

class SaleSession:
	extends SESSION
	var roll: float = 0.9

	func facility_roll() -> float:
		return roll


func _initialize() -> void:
	call_deferred("run_checks")
	create_timer(20).timeout.connect(func() -> void: quit(1))


func run_checks() -> void:
	var session := SESSION.new()
	session.money = 1500
	session.cans = 25
	var preview: Control = SCREEN.instantiate()
	root.add_child(preview)
	preview.open(session)
	var can_wallet := DESIGN.shape(preview.canvas, "Header / Cans")
	assert(can_wallet != null, "시설 구매창 안에서 구매 재화의 보유량을 표시해야 합니다.")
	assert(can_wallet.text == "25")
	session.money = 9223372036854775807
	session.cans = 1000000000
	preview.refresh()
	for name: String in ["Header / Wallet", "Header / Cans"]:
		var value: Label = DESIGN.shape(preview.canvas, name)
		var rendered_width := value.get_theme_font("font").get_string_size(
			value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, value.get_theme_font_size("font_size")
		).x
		assert(rendered_width <= value.size.x, "큰 보유량도 재화 단위까지 잘리지 않아야 합니다.")
	session.money = 1500
	session.cans = 25
	preview.refresh()
	var before := session.facilities.duplicate(true)
	var money: int = session.money
	var cans: int = session.cans
	preview._preview("auto")
	await process_frame
	preview._preview("trash")
	await process_frame
	assert(session.facilities == before and session.money == money and session.cans == cans)
	preview.free()
	var sales := SaleSession.new()
	var game = FIXTURE.create_game(root, sales)
	game.session.money = 2200
	game.session.cans = 25
	game._open_facilities()
	var screen: Control = game.facilities_screen
	await tap(screen.actions.auto)
	assert(RULES.state(game.session).auto_owned and game.session.cans == 15)
	assert(game.session.money == 2200)
	var auto_frame := DESIGN.shape(screen.canvas, "Action / Buy Auto")
	assert(DESIGN.shape(auto_frame, "Label").visible)
	assert(DESIGN.shape(auto_frame, "Label").text == "업그레이드")
	assert(not DESIGN.shape(auto_frame, "Price / Value").visible)
	await tap(screen.actions.auto)
	assert(screen.page == "auto_upgrade")
	assert(DESIGN.shape(screen.canvas, "Upgrade / production / Current").text == "10")
	assert(DESIGN.shape(screen.canvas, "Upgrade / production / Next").text == "20 Gold/회")
	await tap(screen.actions.production)
	assert(RULES.state(game.session).production == 1 and game.session.money == 2100)
	assert(DESIGN.shape(screen.canvas, "Upgrade / production / Current").text == "20")
	assert(DESIGN.shape(screen.canvas, "Upgrade / production / Next").text == "30 Gold/회")
	assert(DESIGN.shape(screen.canvas, "Upgrade / production / Level").text == "1/5")
	assert(DESIGN.shape(screen.actions.production.get_parent(), "Label").text == "200")
	assert(DESIGN.shape(screen.canvas, "Header / Cans").text == "15")
	screen.go_back()
	assert(screen.page == "purchase")
	await tap(screen.actions.trash)
	assert(RULES.state(game.session).trash_owned and game.session.cans == 0)
	assert(game.session.money == 2100)
	var trash_frame := DESIGN.shape(screen.canvas, "Action / Buy Trash")
	assert(DESIGN.shape(trash_frame, "Label").visible)
	assert(DESIGN.shape(trash_frame, "Label").text == "업그레이드")
	assert(not DESIGN.shape(trash_frame, "Price / Value").visible)
	await tap(screen.actions.trash)
	assert(screen.page == "trash_upgrade")
	var collection_hint := DESIGN.shape(screen.canvas, "Upgrade / capacity / Hint")
	assert(collection_hint.visible)
	RULES.state(game.session).items = 1
	screen.refresh()
	assert(not collection_hint.visible)
	await tap(screen.actions.chance)
	assert(RULES.state(game.session).chance == 1 and game.session.money == 2000)
	assert(DESIGN.shape(screen.canvas, "Upgrade / chance / Current").text == "60%")
	assert(DESIGN.shape(screen.canvas, "Upgrade / chance / Next").text == "70%")
	game.session.money = 199
	screen.refresh()
	assert(screen.actions.chance.disabled)
	assert(DESIGN.shape(screen.canvas, "Upgrade / chance / Shortage").visible)
	await tap(screen.actions.chance)
	assert(game.session.money == 199 and RULES.state(game.session).chance == 1)
	RULES.state(game.session).chance = 5
	screen.refresh()
	assert(DESIGN.shape(screen.canvas, "Upgrade / chance / Max").visible)
	assert(not screen.actions.chance.get_parent().visible)
	assert(not DESIGN.shape(screen.canvas, "Upgrade / chance / Next").visible)
	game.session.money = 2000
	screen.go_back()
	assert(screen.page == "purchase")
	var clicks: int = game.session.quest_clicks
	game._on_earn_button_pressed()
	game._on_shop_button_pressed()
	assert(game.session.quest_clicks == clicks and game.session.purchase_count == 0)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape)
	await process_frame
	assert(game.facilities_screen == null and not paused)
	var auto_body := DESIGN.shape(
		game.facility_world, "시설 / 자동 자판기 / 설치 · 02 인스턴스"
	)
	var trash_body := DESIGN.shape(
		game.facility_world, "시설 / 쓰레기통 / 설치 · 02 인스턴스"
	)
	await tap(auto_body)
	assert(game.facilities_screen == null)
	await tap(trash_body)
	assert(game.facilities_screen == null)
	RULES.state(game.session).drops = [{"id": 1, "amount": 2, "remaining": 15.0}]
	game.facility_world.refresh()
	var drop: Button = game.facility_world.drops[1]
	assert(drop.get_tooltip().is_empty(), "Dropped cans have no hover popup")
	var drop_start: Vector2 = drop.position
	game.pause_menu.set_open(true)
	await create_timer(0.05).timeout
	assert(drop.position == drop_start, "Can motion follows the gameplay pause")
	game.pause_menu.set_open(false)
	await create_timer(1.15).timeout
	assert(drop.position.x > drop_start.x, "The can rolls to the right after falling")
	assert(is_equal_approx(drop.rotation, -PI * 0.5), "The can settles without an extra turn")
	assert(drop.scale == Vector2(2, 2), "착지한 빈캔은 그림과 클릭 영역을 두 배로 표시해야 합니다.")
	var floor_y: float = game.facility_world.customer_flow.reward_origin().y
	var art_size := preload("res://src/shared/ui/icons/can_icon.svg").get_size()
	art_size *= 39.0 / art_size.y
	for time: float in [0.58, 0.71, 0.84, 0.97, 1.10]:
		game.facility_world._set_can_drop_pose(time, drop, drop_start, floor_y)
		var center: Vector2 = drop.position + drop.pivot_offset
		var bottom := -INF
		for corner: Vector2 in [
			Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1),
		]:
			var point := center + (corner * art_size * drop.scale * 0.5).rotated(drop.rotation)
			bottom = maxf(bottom, point.y)
		if time == 0.71:
			assert(bottom < floor_y - 10.0, "The can bounces visibly off the floor")
		else:
			assert(is_equal_approx(bottom, floor_y), "The can lands without sinking into the floor")
	game._open_facilities()
	await tap(drop)
	assert(game.session.cans == 0 and RULES.state(game.session).drops.size() == 1,
		"시설창 뒤에 있는 빈캔은 모달 위에서 클릭해도 수령하지 않아야 합니다.")
	game.facilities_screen.close()
	await process_frame
	await tap(drop, Vector2(0.15, 0.5))
	assert(game.session.cans == 2 and game.session.drinks == 0)
	var pickup: Label = game.facility_world.get_node_or_null("FacilityCanReceipt/Amount")
	assert(pickup != null and pickup.text == "+2", "The pickup displays the actual number collected")
	assert(game.session.collect_facility_item(1) == 0)
	assert(game.session.cans == 2)
	var can_preferences: Node = root.get_node("Preferences")
	var can_reduced_before: bool = can_preferences.values.reduce_motion
	can_preferences.values.reduce_motion = true
	RULES.state(game.session).drops = [{"id": 2, "amount": 1, "remaining": 15.0}]
	game.facility_world.refresh()
	var still_drop: Button = game.facility_world.drops[2]
	assert(is_equal_approx(still_drop.rotation, -PI * 0.5))
	assert(still_drop.scale == Vector2(2, 2), "모션 감소에서도 두 배 크기로 정착해야 합니다.")
	assert(still_drop.position.y > 450, "Reduced motion uses the same floor without falling")
	# 이미 떨어진 캔도 장소를 따라 옮겨지고 하단 클릭이 다음 장소로 새지 않아야 한다.
	game.session.extra_counts[7] = 1
	game.session.acknowledge_parking()
	game.session.ramen_counts["gold_ramen"] = 1
	game.session.stage_confirmed.parking = true
	game.session.legacy_reached = 3
	game._refresh_ui()
	var alley_position := trash_body.get_global_rect().position
	await tap(game.stage_button)
	await tap(game.get_node("TravelMap").destinations.parking)
	var parking_view: Control = game.parking_view
	var parking_space := parking_view.get_global_transform_with_canvas().affine_inverse()
	var shadow := DESIGN.shape(game.facility_world, "접지 / 자동 자판기")
	var parking_ground: Vector2 = parking_space * shadow.get_global_rect().get_center()
	assert(absf(parking_ground.y - 500) < 5, "자동 자판기는 주차장 노면에 닿아야 한다")
	assert(parking_ground.x - 73 > 865, "자동 자판기가 주차 표지판을 가리면 안 된다")
	var bin_base: Vector2 = parking_space * trash_body.get_global_rect().end
	assert(absf(bin_base.y - 500) < 5, "쓰레기통이 주차장 울타리 위에 뜨면 안 된다")
	var can_edge := still_drop.size * Vector2(0.5, 1)
	var can_right := still_drop.get_global_transform_with_canvas() * can_edge
	assert(can_right.x < trash_body.get_global_rect().position.x,
		"가장 오른쪽까지 굴러간 캔도 휴지통과 떨어져야 한다")
	await tap(game.stage_button)
	await tap(game.get_node("TravelMap").destinations.station)
	assert(game.session.stage == "station" and game.stage_button.visible)
	var edge := still_drop.get_global_transform_with_canvas() * (still_drop.size * Vector2(0.05, 0.5))
	var ground := shadow.get_global_rect().get_center()
	var stage_space: Transform2D = game.local_view.get_global_transform_with_canvas().affine_inverse()
	assert(absf((stage_space * ground).y - 530) < 5, "The machine must rest on the pavement")
	assert(absf((stage_space * edge).y - 530) < 5, "The can must follow the new pavement")
	assert(edge.y < game.stage_button.get_global_rect().position.y)
	await tap(still_drop, Vector2(0.05, 0.5))
	assert(game.session.stage == "station" and game.session.cans == 3)
	await tap(game.stage_button)
	await tap(game.get_node("TravelMap").destinations.parking)
	var return_ground: Vector2 = parking_space * shadow.get_global_rect().get_center()
	assert(return_ground.is_equal_approx(parking_ground))
	await tap(game.stage_button)
	await tap(game.get_node("TravelMap").destinations.alley)
	assert(game.session.stage == "alley")
	assert(trash_body.get_global_rect().position.is_equal_approx(alley_position))
	can_preferences.values.reduce_motion = can_reduced_before
	RULES.state(game.session).drops.clear()
	game.facility_world.refresh()
	game.set_process(false)
	var receipts: Array[Vector2i] = []
	game.facility_world.changed.connect(func() -> void:
		if game.session.money > 2000:
			receipts.append(Vector2i(game.session.money, RULES.state(game.session).gold))
	)
	game.facility_world.advance(10.0)
	var light := trash_body.get_node("CollectionLight") as ColorRect
	assert(not light.is_visible_in_tree())
	sales.roll = 0.0
	can_preferences.values.reduce_motion = true
	game.facility_world.advance(10.0)
	assert(sales.cans == 4 and light.is_visible_in_tree(),
		"실제 자동 수집 성공 시에만 투입구가 밝아져야 한다")
	await process_frame
	can_preferences.values.reduce_motion = can_reduced_before
	sales.roll = 0.9
	assert(game.session.money == 2000 and RULES.state(game.session).gold == 40)
	var gold_effect: Control = game.facility_world.get_node("FacilityGoldEffect")
	game.facility_world.advance(0.6)
	assert(not light.visible, "수집 표시가 계속 남으면 안 된다")
	await create_timer(0.8).timeout
	assert(game.session.money == 2000 and not gold_effect.visible,
		"예정된 지급 전에 잔액이나 골드 획득 표시가 올라가지 않아야 합니다.")
	await create_timer(1.4).timeout
	assert(game.session.money == 2040, "생산 골드는 클릭 없이 연출 후 자동 수령해야 합니다.")
	var gold_amount: Label = gold_effect.get_node_or_null("Amount")
	assert(gold_effect.visible and gold_effect.modulate.a == 1.0 and gold_amount != null
		and gold_amount.text == "+20", "골드 지급과 함께 실제 금액을 표시해야 합니다.")
	assert(receipts == [Vector2i(2020, 20), Vector2i(2040, 0)],
		"각 연출은 뒤 생산분을 먼저 수령하지 않고 자신의 금액만 지급해야 합니다.")
	var saved := ConfigFile.new()
	var save_path: String = FIXTURE.store_for(game).path
	assert(saved.load(save_path) == OK)
	assert(saved.get_value("progress", "money") == 2040)
	assert(saved.get_value("progress", "facilities").alley.gold == 0)
	game.facility_world.advance(10.0)
	game.facility_world._finish_gold_effect(gold_effect)
	assert(game.session.money == 2040 and RULES.state(game.session).gold == 20,
		"Repeating an earlier receipt cannot collect a later production")
	assert(saved.load(save_path) == OK)
	assert(saved.get_value("progress", "money") == 2040)
	assert(saved.get_value("progress", "facilities").alley.gold == 20)
	game.free()
	var app: Control = preload("res://src/app/main.tscn").instantiate()
	app.save_path = save_path
	root.add_child(app)
	app._start_game(false)
	assert(app.session.money == 2060 and RULES.state(app.session).gold == 0,
		"연출 중 종료한 골드는 재진입 때 한 번 자동 수령해야 합니다.")
	app.free()
	app = preload("res://src/app/main.tscn").instantiate()
	app.save_path = save_path
	root.add_child(app)
	app._start_game(false)
	assert(app.session.money == 2060 and RULES.state(app.session).gold == 0,
		"복구 후 다시 재진입해도 같은 골드를 중복 지급하지 않아야 합니다.")
	var preferences: Node = root.get_node("Preferences")
	var reduced_before: bool = preferences.values.reduce_motion
	preferences.values.reduce_motion = true
	app.view.set_process(false)
	app.view.facility_world.advance(10.0)
	await create_timer(0.8).timeout
	assert(app.session.money == 2060, "모션 감소에서도 골드 표시를 읽을 시간을 줘야 합니다.")
	await create_timer(1.4).timeout
	assert(app.session.money == 2080 and RULES.state(app.session).gold == 0,
		"모션 감소에서도 같은 생산액을 클릭 없이 한 번만 지급해야 합니다.")
	app.view.facility_world.advance(10.0)
	paused = true
	await create_timer(0.3).timeout
	assert(app.session.money == 2080 and RULES.state(app.session).gold == 20,
		"ESC 일시정지 중에는 진행 중인 골드 연출과 수령을 보류해야 합니다.")
	paused = false
	await create_timer(2.2).timeout
	assert(app.session.money == 2100 and RULES.state(app.session).gold == 0,
		"재개한 골드 연출은 같은 보상을 한 번만 지급해야 합니다.")
	preferences.values.reduce_motion = reduced_before
	app.free()
	DirAccess.remove_absolute(save_path)
	# 앱의 BGM을 해제한 뒤 기존 메뉴 회귀처럼 오디오 믹서 정리를 기다린다.
	await create_timer(0.15).timeout
	print("Facility purchase, upgrades, automatic gold, overlapping payouts and reload passed.")
	quit()


func tap(control: Control, ratio: Vector2 = Vector2(0.5, 0.5)) -> void:
	var point := control.get_global_transform_with_canvas() * (control.size * ratio)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
		await process_frame
