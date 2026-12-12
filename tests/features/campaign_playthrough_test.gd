extends SceneTree

const SESSION = preload("res://src/game/game_session.gd")
const STORE = preload("res://src/integrations/saves/progress_store.gd")
const STEP := 0.4
var s: SESSION
var times: Array[int]


class RollSession extends SESSION:
	var roll := 0.999

	func _stage_roll() -> float:
		return roll


func _initialize() -> void:
	call_deferred("run_checks")
	create_timer(30).timeout.connect(func() -> void: quit(1))


func earn() -> void:
	s.advance(STEP, false)
	if s.facilities.alley.auto_owned:
		s.advance_facilities(STEP)
		s.collect_facility_gold()
		for drop: Dictionary in s.facilities.alley.drops.duplicate():
			s.collect_facility_item(drop.id)
	if s.punch_fever_remaining > 0:
		s.punch()
	else:
		s.search()


func finish_fevers() -> void:
	while (s.punch_fever_remaining + s.search_fever_remaining
			+ s.punch_purchase_delay + s.spicy_remaining > 0):
		assert(s.stats.play_seconds < 86400, s.stage)
		earn()


func travel(place: String) -> void:
	finish_fevers()
	assert(s.change_stage(place))
	times.append(roundi(s.stats.play_seconds))
	assert(s.stage_price() == 100 and s.stage_material() == 0, place)
	for slot in 15:
		assert(s.stage_visible(slot) == (slot < 2) and s.stage_count(slot) == 0, place)
	if place != "parking":
		assert(s.coin_bonus() == 0 and s.double_click_chance() == 0, place)


func buy() -> bool:
	var price := s.stage_price()
	while s.money < price or s.punch_fever_remaining > 0 or s.punch_purchase_delay > 0:
		if s.stats.play_seconds >= 86400:
			return false
		earn()
	var gold := s.money
	var stamps := s.stage_material()
	var slot := s.purchase_stage()
	if slot < 0 or not s.stage_visible(slot):
		return false
	if s.money != gold - price or s.stage_material() != stamps + 1:
		return false
	return s.finish_purchase(s.stage_serial())


func recover_in_london() -> void:
	for i in 20:
		assert(buy())
	assert(not s.stage_can_buy() and not s.claim_quest("rescue_stamp"))
	assert(s.unlock_stage_item(11))
	for i in 10:
		assert(buy())
	assert(s.unlock_stage_item(4))
	for i in 5:
		assert(buy())
	assert(s.unlock_stage_item(3))
	for i in 5:
		assert(buy())
	assert(not s.stage_can_buy() and s.stage_material() == 7)
	assert(s.claim_quest("rescue_stamp") and s.stage_material() == 8)
	assert(not s.claim_quest("rescue_stamp"))
	assert(s.unlock_stage_item(2) and s.stage_material() == 0)
	assert(s.stage_can_buy())


func finish_region() -> void:
	# 도장을 저축할 동안에도 반복 당첨되는 피버 상품을 먼저 연다.
	for slot: int in [2, 13, 14, 12, 11, 7, 10]:
		if s.stage_visible(slot) or s.stage_complete():
			continue
		while s.stage_material() < s.stage_cost(slot) and not s.stage_complete():
			assert(buy(), s.stage)
		if not s.stage_complete():
			assert(s.unlock_stage_item(slot))
			assert(not s.unlock_stage_item(slot) and s.stage_count(slot) == 0)
	while not s.stage_complete():
		assert(s.stage_serial() < 300 and buy(), s.stage)
	assert(s.stage_count(12) == 1 and s.stage_chance() == 0.0)
	assert(s.confirm_stage() and not s.confirm_stage())


func play(auto: bool) -> void:
	seed(2403)
	s = SESSION.new()
	times.clear()
	while not s.parking_unlocked():
		assert(s.stats.play_seconds < 36000, s.stage)
		earn()
		if s.tutorial_step < 3:
			s.claim_quest(s.QUESTS.TUTORIAL[s.tutorial_step])
		s.unlock(2)
		if auto:
			if not s.facilities.alley.auto_owned:
				s.purchase_facility("auto")
			elif s.facilities.alley.items < 2:
				s.upgrade_facility("items")
		else:
			s.unlock(6)
		if s.drink_unlocked(13):
			s.unlock(7)
		else:
			s.unlock(13)
		if s.money >= s.current_draw_price() and s.purchase():
			s.finish_purchase(s.purchase_count)
	assert(s.acknowledge_parking())
	assert((s.stats.gold_facility > 0) == auto)
	for place: String in ["parking", "station", "bath", "market", "river", "toys"]:
		travel(place)
		if place == "station" and not auto:
			recover_in_london()
		finish_region()
	finish_fevers()
	var store := STORE.new("res://.godot/playthrough_%d.cfg" % Time.get_ticks_usec())
	assert(store.write(s) == OK)
	s = SESSION.new()
	store.load_into(s)
	DirAccess.remove_absolute(store.path)
	assert(s.stage == "toys" and s.stage_complete())
	travel("festival")
	finish_region()
	times.append(roundi(s.stats.play_seconds))
	print("auto=", auto, " cumulative seconds=", times, " purchases=",
		s.purchase_count, "/", s.ramen_purchases, "/", s.stage_buys)
	assert(buy())
	assert(s.campaign.ending == 1 and s.stage_count(12) == 1)
	finish_fevers()
	assert(s.change_stage("toys") and s.stage_complete())


func check_parking_batch() -> void:
	var rolls := RollSession.new()
	s = rolls
	s.stage = "parking"
	s.ramen_stamps = 25
	assert(s.unlock_stage_item(13) and s.unlock_stage_item(14))
	while s.money < 523:
		assert(s.stats.play_seconds < 36000)
		earn()
	var gold := s.money
	rolls.roll = 0.6
	assert(s.purchase_stage() == 13 and s.purchase_stage() == 13)
	rolls.roll = 0.99
	assert(s.purchase_stage() == 14)
	assert(s.finish_purchase(3) and s.finish_purchase(1))
	assert(s.spicy_remaining == 0 and s.punch_fever_remaining == 0)
	assert(s.finish_purchase(2) and s.spicy_remaining == 16)
	s.advance(16, false)
	assert(s.punch_fever_remaining == 5 and s.purchase_stage() == -1)
	s.advance(5, false)
	assert(s.punch_purchase_delay == 1 and s.purchase_stage() == -1)
	assert(s.stage_material() == 3 and s.stage_serial() == 3 and s.money == gold - 307)
	s.advance(1, false)
	assert(s.purchase_stage() == 14)


func check_golden_miss() -> void:
	s = RollSession.new()
	s.stage = "market"
	s.stage_stamps.market = 30
	s.stage_items.market = {2: 10, 3: 10}
	assert(s.unlock_stage_item(12))
	assert(buy())
	assert(s.stage_count(0) == 11 and s.coin_bonus() == 40)
	assert(s.stage_count(12) == 0 and s.stage_material() == 1)


func check_golden_threshold() -> void:
	s = RollSession.new()
	s.stage = "market"
	s.water_count = 10
	s.extra_counts[13] = 10
	assert(s.purchase_stage() == -1 and s.stage_serial() == 0 and s.stage_material() == 0)
	s.stage_stamps.market = 170
	assert(s.coin_bonus() == 0)
	assert(s.unlock_stage_item(12) and is_equal_approx(s.stage_chance(), 0.001))
	for slot in range(2, 15):
		if slot != 12:
			assert(s.unlock_stage_item(slot))
	s.stage_items.market = {2: 1, 5: 1}
	assert(s.coin_bonus() == 1 and is_equal_approx(s.stage_chance(), 0.011))
	# 피버는 1개로 강화 완료다. 마지막 펀치 상품을 받기 전까지는 황금을 보장하지 않는다.
	s.stage_items.market = {
		2: 10, 3: 10, 117: 10, 118: 5, 4: 5, 119: 10, 120: 5, 121: 10,
		122: 10, 123: 10, 124: 6, 5: 10, 126: 1,
	}
	assert(s.coin_bonus() == 90 and s.clicks_required() == 8)
	assert(s.coin_weights() == [6500, 1800, 950, 250, 500])
	assert(is_equal_approx(s.double_reward_chance(), 0.2))
	assert(is_equal_approx(s.double_click_chance(), 0.8))
	assert(s.search_fever_duration() == 20 and s.punch_fever_duration() == 15)
	assert(s.stage_material() == 0 and is_equal_approx(s.stage_chance(), 0.10))
	assert(buy())
	assert(s.stage_count(14) == 1 and s.stage_chance() == 1.0)
	assert(buy())
	assert(s.stage_complete() and s.stage_chance() == 0.0)


func run_checks() -> void:
	for place: String in SESSION.STAGES.SHELVES:
		assert(SESSION.STAGES.SHELVES[place].size() == 15, place)
	check_parking_batch()
	check_golden_miss()
	check_golden_threshold()
	play(false)
	play(true)
	quit()
