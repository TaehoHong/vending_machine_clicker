extends "res://src/game/progress_state.gd"

# 기존 플레이 테스트용 밸런스다. 확정 기획 수치로 승격하지 않는다.
const CLICKS_PER_REWARD: int = 10
const QUEST_TARGET: int = 10
const QUEST_REWARD: int = 5000
const CAN_QUEST_TARGET: int = 5
const CAN_QUEST_REWARD: int = 100
const QUEST_IDS: Array[String] = ["coin", "can"]
const DRAW_PRICE: int = 100
const ION_UNLOCK_COST: int = 5
const MAX_MACHINE_LEVEL: int = 4
const COINS: Array[int] = [1, 5, 10, 50, 100, 500, 1000, 5000]
const DRINK_DATA = preload("res://src/data/drink_catalog.gd").DATA
const RAMEN = preload("res://src/data/ramen_catalog.gd")
const ECONOMY = preload("res://src/game/economy/economy_rules.gd")
const DRINKS = preload("res://src/game/progression/drink_rules.gd")
const FACILITIES = preload("res://src/game/automation/facility_rules.gd")
const QUESTS = preload("res://src/game/progression/quest_rules.gd")
const SEARCH = preload("res://src/game/search/search_rules.gd")


func current_draw_price() -> int:
	return ECONOMY.current_draw_price(self)


func coin_bonus() -> int:
	return ECONOMY.coin_bonus(self)


func drink_coin_bonus(index: int) -> int:
	return ECONOMY.drink_coin_bonus(self, index)


func reward_multiplier() -> float:
	return ECONOMY.reward_multiplier(self)


func double_reward_chance() -> float:
	return ECONOMY.double_reward_chance(self)


func double_click_chance() -> float:
	return SEARCH.double_click_chance(self)


func coin_weights() -> Array[int]:
	return SEARCH.coin_weights(self)


func enhancement_count(index: int) -> int:
	return DRINKS.enhancement_count(self, index)


func enhancement_complete(index: int) -> bool:
	return DRINKS.enhancement_complete(self, index)


func golden_chance() -> float:
	return DRINKS.golden_chance(self)


func parking_unlocked() -> bool:
	# 황금 획득 기록 자체가 저장되므로 별도 해금 원장을 중복 저장하지 않는다.
	return drink_count(7) > 0


func change_stage(destination: String) -> bool:
	if destination == stage or not ROUTE.unlocked(self, destination):
		return false
	if not parking_unlocked() or inserting_coin:
		return false
	if search_fever_remaining > 0 or punch_fever_remaining > 0 or punch_purchase_delay > 0:
		return false
	stage = destination
	spicy_remaining = 0.0
	return true


func stage_action(action: String, item: int) -> bool:
	return ROUTE.act(self, action, item)


func buy_local(item: int) -> int:
	return ROUTE.purchase(self, item)


func station_unlocked() -> bool:
	return ramen_count(RAMEN.GOLD) > 0


func ramen_count(key: String) -> int:
	return int(ramen_counts.get(key, 0))


func ramen_level(key: String) -> int:
	for item: Array in RAMEN.DATA:
		if item[0] == key:
			return mini(ramen_count(key), item[3])
	return 0


func ramen_visible(item: Array) -> bool:
	return item[4] == 0 or item[0] in unlocked_ramen


func unlock_ramen(index: int) -> bool:
	if stage != "parking" or index < 0 or index >= RAMEN.DATA.size():
		return false
	var item: Array = RAMEN.DATA[index]
	if ramen_visible(item) or ramen_stamps < item[4]:
		return false
	ramen_stamps -= item[4]
	unlocked_ramen.append(item[0])
	return true


func gold_ramen_chance() -> float:
	if RAMEN.GOLD not in unlocked_ramen or station_unlocked():
		return 0.0
	for item: Array in RAMEN.DATA:
		if item[0] != RAMEN.GOLD and ramen_count(item[0]) < item[3]:
			return DRINKS.melon_chance(self)
	return 1.0


func purchasable_ramen() -> Array[String]:
	var pool: Array[String] = []
	for item: Array in RAMEN.DATA:
		if ramen_visible(item) and (item[0] == "extra_hot" or ramen_count(item[0]) < item[3]):
			pool.append(item[0])
	return pool


func ramen_price() -> int:
	return ECONOMY.current_draw_price(self, ramen_purchases)


func buy_ramen() -> String:
	if stage != "parking" or money < ramen_price():
		return ""
	var candidates := purchasable_ramen()
	if candidates.is_empty():
		return ""
	var chance := gold_ramen_chance()
	var key := RAMEN.GOLD
	if chance < 1.0 and randf() >= chance:
		candidates.erase(RAMEN.GOLD)
		key = "egg_chicken" if candidates.is_empty() else candidates.pick_random()
	var price := ramen_price()
	money -= price
	stats.spent_products += price
	if stats.spent_ramen >= 0:
		stats.spent_ramen += price
	ramen_stamps += 1
	ramen_purchases += 1
	ramen_counts[key] = ramen_count(key) + 1
	if key == "extra_hot":
		spicy_remaining += RAMEN.SPICY_SECONDS
	return key


func parking_clicks_required() -> int:
	var required := clicks_required()
	if parking_after_miss:
		required -= ramen_level("seafood")
	if spicy_remaining > 0:
		required = ceili(required / 2.0)
	return maxi(1, required)


func acknowledge_parking() -> bool:
	if parking_acknowledged or not parking_unlocked():
		return false
	parking_acknowledged = true
	return true


func calculate_reward(base_amount: int) -> int:
	return ECONOMY.calculate_reward(self, base_amount)


func purchasable_drinks() -> Array[int]:
	return DRINKS.purchasable_drinks(self)


func collected_cans() -> int:
	var lifetime: int = drinks + int(FACILITIES.state(self).collected_cans)
	lifetime += earlier_cans + int(stats.quest_cans)
	return maxi(DRINKS.collected_cans(self), lifetime)


func drink_count(index: int) -> int:
	return DRINKS.drink_count(self, index)


func drink_unlocked(index: int) -> bool:
	return DRINKS.drink_unlocked(self, index)


func miss_chance() -> float:
	return DRINKS.miss_chance(self)


func punch_fever_duration() -> float:
	return SEARCH.punch_fever_duration(self)


func search_fever_duration() -> float:
	return SEARCH.search_fever_duration(self)


func clicks_required() -> int:
	return SEARCH.clicks_required(self)


func _roll_drink() -> int:
	return DRINKS.draw_for_roll(self, randf())


func _roll_double_reward() -> bool:
	return randf() < double_reward_chance()


func _roll_double_click() -> bool:
	return randf() < double_click_chance()


func _search_is_empty() -> bool:
	return randf() < miss_chance()


func _apply_drink(drink_index: int) -> void:
	drinks += 1
	cans += 1
	if drink_index == 0:
		water_count += 1
	elif drink_index == 1:
		green_tea_count += 1
	elif drink_index == 2:
		ion_count += 1
	else:
		extra_counts[drink_index] = drink_count(drink_index) + 1


func purchase() -> bool:
	if stage != "alley" or punch_fever_remaining > 0 or punch_purchase_delay > 0:
		return false
	var price: int = current_draw_price()
	if money < price or purchasable_drinks().is_empty():
		return false
	var selected: int = _roll_drink()
	if selected < 0 or selected >= DRINK_DATA.size():
		return false
	money -= price
	stats.spent_products += price
	purchase_count += 1
	QUESTS.on_drink_purchase(self)
	last_drink = selected
	_apply_drink(last_drink)
	pending_purchases[purchase_count] = last_drink
	return true


func search() -> int:
	stats.search_clicks += 1
	if stage == "parking":
		return _search_parking()
	click_stack = mini(click_stack + (2 if _roll_double_click() else 1), clicks_required())
	if click_stack < clicks_required():
		return -1
	click_stack = 0
	stats.search_results += 1
	if search_fever_remaining > 0:
		fever_search_practiced = true
	var earned := _discover_coin(1)
	ROUTE.record_income(self, earned, 0)
	if earned > 0:
		stats.gold_search += earned
		stats.search_wins += 1
		stats.search_best = maxi(stats.search_best, earned)
		if coin_bonus() > 0:
			bonus_search_practiced = true
	return earned


func _search_parking() -> int:
	parking_clicks += 2 if _roll_double_click() else 1
	if parking_clicks < parking_clicks_required():
		return -1
	parking_clicks = 0
	stats.search_results += 1
	parking_after_miss = _search_is_empty()
	if parking_after_miss:
		parking_streak = 0
		return 0
	var base: int = SEARCH.coin_for_roll(self, randf())
	var earned := calculate_reward(base) + 2 * ramen_level("egg_chicken")
	if _roll_double_reward():
		earned *= 2
	parking_streak += 1
	if parking_streak == 3:
		earned = roundi(earned * (1.0 + 0.2 * ramen_level("hot_kimchi")))
		parking_streak = 0
	money += earned
	stats.gold_search += earned
	stats.search_wins += 1
	stats.search_best = maxi(stats.search_best, earned)
	return earned


func punch() -> int:
	if punch_fever_remaining <= 0:
		return -1
	stats.punch_hits += 1
	var earned := _discover_coin(3)
	if earned > 0:
		stats.gold_punch += earned
		stats.punch_wins += 1
		stats.punch_best = maxi(stats.punch_best, earned)
	return earned


func _discover_coin(multiplier: int) -> int:
	if _search_is_empty():
		return 0
	var base_amount: int = SEARCH.coin_for_roll(self, randf())
	var doubled: int = 2 if _roll_double_reward() else 1
	var earned: int = calculate_reward(base_amount) * doubled * multiplier
	money += earned
	quest_clicks = mini(quest_clicks + 1, QUEST_TARGET)
	return earned


func unlock(index: int) -> bool:
	if index < 2 or index >= DRINK_DATA.size() or drink_unlocked(index):
		return false
	var data: Dictionary = DRINK_DATA[index]
	if cans < data.cost:
		return false
	cans -= data.cost
	stats.spent_cans += int(data.cost)
	if index == 2:
		ion_unlocked = true
	else:
		unlocked_drinks.append(index)
	return true


func quest_ids() -> Array[String]:
	return QUESTS.ids(self)


func quest_status(quest_id: String) -> Dictionary:
	return QUESTS.status(self, quest_id)


func claim_quest(quest_id: String) -> bool:
	return QUESTS.claim(self, quest_id)


func practice_hint(context: String = "world") -> String:
	return QUESTS.practice_hint(self, context)


func start_search_fever(count: int = 1) -> void:
	var duration: float = search_fever_duration() * count
	search_fever_total = (search_fever_total if search_fever_remaining > 0 else 0.0) + duration
	search_fever_remaining += duration


func start_punch_fever(count: int = 1) -> void:
	var duration: float = punch_fever_duration() * count
	punch_fever_total = (punch_fever_total if punch_fever_remaining > 0 else 0.0) + duration
	punch_fever_remaining += duration


func finish_purchase(purchase_id: int) -> bool:
	if not pending_purchases.has(purchase_id):
		return false
	var completed: int = pending_purchases[purchase_id]
	pending_purchases.erase(purchase_id)
	if completed == 6:
		queued_search_fevers += 1
	if completed == 14:
		queued_punch_fevers += 1
	_flush_fever_queue()
	return true


func _flush_fever_queue() -> void:
	if not pending_purchases.is_empty():
		return
	if punch_fever_remaining > 0:
		if queued_punch_fevers > 0:
			start_punch_fever(queued_punch_fevers)
			queued_punch_fevers = 0
		return
	if queued_search_fevers > 0:
		start_search_fever(queued_search_fevers)
		queued_search_fevers = 0
	if search_fever_remaining <= 0 and queued_punch_fevers > 0:
		start_punch_fever(queued_punch_fevers)
		queued_punch_fevers = 0


func advance(delta: float, blocked: bool) -> void:
	# Play 정지 시에는 이 메서드를 호출하지 않는다. 시설이 작동하는 정보창 시간은 포함한다.
	stats.play_seconds += maxf(0.0, delta)
	if blocked:
		return
	spicy_remaining = maxf(0.0, spicy_remaining - maxf(0.0, delta))
	_flush_fever_queue()
	var remaining_delta: float = maxf(delta, 0.0)
	while remaining_delta > 0:
		var step: float = remaining_delta
		for timer: float in [
			search_fever_remaining, punch_fever_remaining, punch_purchase_delay
		]:
			if timer > 0:
				step = minf(step, timer)
		var punch_was_active: bool = punch_fever_remaining > 0
		search_fever_remaining = maxf(0, search_fever_remaining - step)
		punch_fever_remaining = maxf(0, punch_fever_remaining - step)
		punch_purchase_delay = maxf(0, punch_purchase_delay - step)
		if punch_was_active and punch_fever_remaining == 0:
			punch_purchase_delay = 1.0
		remaining_delta = maxf(0, remaining_delta - step)
		_flush_fever_queue()


func facility_roll() -> float:
	return randf()


func purchase_facility(kind: String) -> bool:
	return FACILITIES.purchase(self, kind)


func upgrade_facility(key: String) -> bool:
	return FACILITIES.upgrade(self, key)


func collect_facility_gold(amount: int = -1) -> int:
	var deposit: int = FACILITIES.collect_gold(self, amount)
	ROUTE.record_income(self, deposit, 1)
	return deposit


func collect_facility_item(id: int) -> int:
	return FACILITIES.collect_item(self, id)


func advance_facilities(delta: float) -> Dictionary:
	return FACILITIES.advance(self, delta)
