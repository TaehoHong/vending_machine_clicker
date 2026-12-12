extends RefCounted

const FACILITIES = preload("res://src/game/automation/facility_rules.gd")
const AUTO_SHELF_PURCHASES := {
	"hot_kimchi": 1, "tempura_udon": 2, "yakisoba": 3, "curry": 4,
	"cheese": 5, "extra_hot": 6, "gold_ramen": 10,
}

var path: String


func _init(save_path: String = "user://progress.cfg") -> void:
	path = save_path


func has_file() -> bool:
	return FileAccess.file_exists(path)


func exists() -> bool:
	var save := ConfigFile.new()
	return save.load(path) == OK and save.get_value("progress", "money", null) is int


func summary() -> String:
	var save := ConfigFile.new()
	save.load(path)
	return (
		"마지막 저장 · %s Gold / 음료 %d개"
		% [
			preload("res://src/shared/formatting/amount_format.gd").format_gold(
				int(save.get_value("progress", "money", 0))
			),
			int(save.get_value("progress", "drinks", 0)),
		]
	)


func backup() -> String:
	if not FileAccess.file_exists(path):
		return ""
	var folder: String = path.get_base_dir().path_join("backups")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ""
	var target: String = folder.path_join(
		"progress_%d_%d.cfg" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	)
	return target if DirAccess.copy_absolute(path, target) == OK else ""


func write(state: RefCounted) -> Error:
	var save := ConfigFile.new()
	for key in [
		"money",
		"purchase_count",
		"click_stack",
		"quest_clicks",
		"quest_reward_claimed",
		"can_quest_reward_claimed",
		"legacy_quests",
		"tutorial_step",
		"second_purchase_reward_pending",
		"bonus_search_practiced",
		"fever_search_practiced",
		"parking_acknowledged",
		"stage",
		"campaign",
		"stage_items",
		"stage_buys",
		"stage_spent",
		"stage_stamps",
		"stage_opened",
		"stage_clicks",
		"stage_confirmed",
		"legacy_reached",
		"ramen_counts",
		"ramen_stamps",
		"unlocked_ramen",
		"ramen_purchases",
		"parking_clicks",
		"parking_streak",
		"parking_after_miss",
		"parking_sale_remainder",
		"earlier_cans",
		"stats",
		"drinks",
		"cans",
		"machine_level",
		"water_count",
		"green_tea_count",
		"ion_count",
		"ion_unlocked",
		"extra_counts",
		"unlocked_drinks",
	]:
		save.set_value("progress", key, state.get(key))
	var facilities: Dictionary = state.facilities.duplicate(true)
	facilities[FACILITIES.STAGE].erase("remaining")
	save.set_value("progress", "facilities", facilities)
	# 새 원장과 이관 표식을 함께 기록한 뒤에만 이전 저장을 교체한다.
	var temporary := path + ".tmp"
	var error := save.save(temporary)
	if error != OK:
		return error
	error = DirAccess.rename_absolute(temporary, path)
	if error != OK:
		DirAccess.remove_absolute(temporary)
	return error


func load_into(state: RefCounted) -> void:
	var save := ConfigFile.new()
	if save.load(path) != OK:
		return
	state.stage = "alley"
	for key in ["money", "click_stack", "quest_clicks", "drinks", "cans", "machine_level"]:
		var value: Variant = save.get_value("progress", key, 0)
		if value is int:
			state.set(key, maxi(value, 0) if key == "money" else clampi(value, 0, 1000000000))
	# 이전 버전에서 마신 음료는 물 수집으로 이어받는다.
	var saved_tea: Variant = save.get_value("progress", "green_tea_count", 0)
	state.green_tea_count = clampi(saved_tea, 0, 1000000000) if saved_tea is int else 0
	var saved_ion: Variant = save.get_value("progress", "ion_count", 0)
	state.ion_count = clampi(saved_ion, 0, 1000000000) if saved_ion is int else 0
	state.ion_unlocked = save.get_value("progress", "ion_unlocked", false) == true
	var saved_water: Variant = save.get_value(
		"progress", "water_count", maxi(0, state.drinks - state.green_tea_count - state.ion_count)
	)
	state.water_count = clampi(saved_water, 0, 1000000000) if saved_water is int else 0
	state.extra_counts.clear()
	var saved_counts: Variant = save.get_value("progress", "extra_counts", {})
	if saved_counts is Dictionary:
		for i in range(3, state.DRINK_DATA.size()):
			var count: Variant = saved_counts.get(i, 0)
			if count is int:
				state.extra_counts[i] = clampi(count, 0, 1000000000)
	state.unlocked_drinks.clear()
	var saved_unlocks: Variant = save.get_value("progress", "unlocked_drinks", [])
	if saved_unlocks is Array:
		for i in saved_unlocks:
			if (
				i is int
				and i >= 3
				and i < state.DRINK_DATA.size()
				and not state.unlocked_drinks.has(i)
			):
				state.unlocked_drinks.append(i)
	state.drinks = state.water_count + state.green_tea_count + state.ion_count
	for count in state.extra_counts.values():
		state.drinks += int(count)
	# 이전 저장은 누적 음료 획득 수를 구매 횟수로 이어받는다.
	var saved_purchases: Variant = save.get_value("progress", "purchase_count", state.drinks)
	state.purchase_count = (
		clampi(saved_purchases, 0, 1000000000) if saved_purchases is int else state.drinks
	)
	state.machine_level = mini(state.machine_level, state.MAX_MACHINE_LEVEL)
	state.quest_clicks = mini(state.quest_clicks, state.QUEST_TARGET)
	state.click_stack = mini(state.click_stack, state.clicks_required())
	state.quest_reward_claimed = save.get_value("progress", "quest_reward_claimed", false) == true
	state.can_quest_reward_claimed = (
		save.get_value("progress", "can_quest_reward_claimed", false) == true
	)
	if not save.has_section_key("progress", "cans"):
		state.cans = state.drinks

	var saved_facilities: Variant = save.get_value("progress", "facilities", {})
	state.facilities = FACILITIES.normalize(saved_facilities)
	state.legacy_quests = save.get_value("progress", "legacy_quests", true) == true
	var step: Variant = save.get_value("progress", "tutorial_step", 0)
	state.tutorial_step = clampi(step, 0, state.QUESTS.TUTORIAL.size()) if step is int else 0
	state.second_purchase_reward_pending = (
		not state.legacy_quests and state.tutorial_step == state.QUESTS.TUTORIAL.size()
		and state.purchase_count == 1
		and save.get_value("progress", "second_purchase_reward_pending", false) == true
	)
	state.bonus_search_practiced = (
		save.get_value("progress", "bonus_search_practiced",
			state.legacy_quests and state.coin_bonus() > 0) == true
	)
	state.fever_search_practiced = (
		save.get_value("progress", "fever_search_practiced", false) == true
	)
	state.parking_acknowledged = state.parking_unlocked() and save.get_value(
		"progress", "parking_acknowledged", true
	) == true
	_load_parking(save, state)
	_load_campaign(save, state)
	var history: Variant = save.get_value("progress", "stats", false)
	state.stats = state.INITIAL_STATS.duplicate()
	state.stats.partial = not history is Dictionary
	if history is Dictionary:
		for key: String in state.INITIAL_STATS:
			var value: Variant = history.get(key, state.INITIAL_STATS[key])
			match key:
				"partial":
					state.stats.partial = value == true
				"play_seconds":
					if (value is float or value is int) and is_finite(float(value)):
						state.stats.play_seconds = maxf(0.0, float(value))
				_:
					if value is int:
						state.stats[key] = maxi(value, 0)
	if state.ramen_purchases > 0:
		if not history is Dictionary or not history.has("spent_ramen"):
			# 이전 합산 지출에서 구매 순번별 확정 가격만 분리한다.
			for i in range(state.ramen_purchases):
				var price: int = state.ECONOMY.current_draw_price(state, i)
				if price > state.stats.spent_products - state.stats.spent_ramen:
					state.stats.spent_ramen = -1
					break
				state.stats.spent_ramen += price
		elif history.spent_ramen == -1 or state.stats.spent_ramen > state.stats.spent_products:
			state.stats.spent_ramen = -1
	var known: int = state.drinks + int(FACILITIES.state(state).collected_cans)
	known += int(state.stats.quest_cans)
	var prior: Variant = save.get_value("progress", "earlier_cans", maxi(0, state.cans - known))
	state.earlier_cans = maxi(0, prior) if prior is int else 0
	if not history is Dictionary and save.has_section_key("progress", "cans"):
		state.stats.spent_cans = maxi(0, known - state.cans)
	# 쓰레기통을 아직 설치하지 않았다면 이전 시설 수집량은 전부 직접 주운 기록이다.
	var facility: Dictionary = FACILITIES.state(state)
	if state.stats.partial and not facility.trash_owned:
		state.stats.manual_cans = maxi(state.stats.manual_cans, facility.collected_cans)
	elif state.stats.partial and saved_facilities is Dictionary:
		# 직접 수령 가능한 드롭 자체가 없었다는 명시적 기록이 남은 경우만 자동으로 분류한다.
		var original: Variant = saved_facilities.get(FACILITIES.STAGE, {})
		if (original is Dictionary and original.get("next_drop_id", -1) == 0
				and facility.drops.is_empty()):
			state.stats.auto_cans = maxi(state.stats.auto_cans, facility.collected_cans)


func _load_parking(save: ConfigFile, state: RefCounted) -> void:
	state.ramen_counts.clear()
	state.unlocked_ramen.clear()
	state.ramen_stamps = 0
	state.ramen_purchases = 0
	if not state.parking_unlocked():
		return
	if save.get_value("progress", "stage", "alley") == "parking":
		state.stage = "parking"
	var counts: Variant = save.get_value("progress", "ramen_counts", {})
	if counts is Dictionary:
		for item: Array in state.RAMEN.DATA:
			var count: Variant = counts.get(item[0], 0)
			if count is int and count > 0:
				state.ramen_counts[item[0]] = mini(count, 1000000000)
	for key: String in ["ramen_purchases", "parking_clicks", "parking_streak",
			"parking_sale_remainder"]:
		var value: Variant = save.get_value("progress", key, 0)
		if value is int:
			state.set(key, clampi(value, 0, 1000000000))
	var stamps: Variant = save.get_value("progress", "ramen_stamps", state.ramen_purchases)
	if stamps is int:
		state.ramen_stamps = clampi(stamps, 0, 1000000000)
	var legacy := not save.has_section_key("progress", "unlocked_ramen")
	var opened: Variant = save.get_value("progress", "unlocked_ramen", [])
	for i in range(2, state.RAMEN.DATA.size()):
		var key: String = state.RAMEN.DATA[i][0]
		var auto_shelf: bool = (legacy and key in AUTO_SHELF_PURCHASES
			and state.ramen_purchases >= AUTO_SHELF_PURCHASES[key])
		if auto_shelf or state.ramen_count(key) > 0 or (opened is Array and key in opened):
			state.unlocked_ramen.append(key)
	state.parking_streak = mini(state.parking_streak, 2)
	state.parking_sale_remainder = mini(state.parking_sale_remainder, 4)
	state.parking_after_miss = save.get_value("progress", "parking_after_miss", false) == true
	state.parking_clicks = mini(state.parking_clicks, state.parking_clicks_required())


func _load_campaign(save: ConfigFile, state: RefCounted) -> void:
	state.campaign = state.ROUTE.DEFAULT.duplicate()
	state.stage_items.clear()
	state.stage_buys.clear()
	state.stage_spent.clear()
	state.stage_stamps.clear()
	state.stage_opened.clear()
	state.stage_clicks.clear()
	state.stage_confirmed.clear()
	var legacy := not save.has_section_key("progress", "legacy_reached")
	var reached: Variant = save.get_value("progress", "legacy_reached", int(state.parking_unlocked()))
	state.legacy_reached = clampi(reached, 0, state.STAGES.IDS.size() - 1) if reached is int else 0
	if not state.station_unlocked():
		state.legacy_reached = mini(state.legacy_reached, int(state.parking_unlocked()))
		return
	# 아래 상한은 구 캠페인 저장 형식의 값이다.
	var data: Variant = save.get_value("progress", "campaign", {})
	var p: Dictionary = state.campaign
	var limits := {
		"topic": 1, "search_notes": 9500, "sale_notes": 850,
		"issues": 2, "taste": 3, "order": 1, "slices": 1, "tickets": 3, "left": 41,
		"right": 41, "river_orders": 6, "display": 15, "variants": 15,
		"traded": 255, "ending": 1,
	}
	if data is Dictionary:
		for key: String in p:
			var value: Variant = data.get(key)
			if value is int and value >= p[key] and value <= limits[key]:
				p[key] = value
		# 기존 저장은 완료한 손님 무리 수만 기록했다. 보상은 다시 지급하지 않는다.
		var groups: Variant = data.get("served")
		if not data.has("river_orders") and groups is int and groups in [1, 2]:
			p.river_orders = groups * 3
	if p.order < 0 or p.tickets == 3:
		p.order = -1
		p.slices = 0
	_load_stage_ledger(save, state)
	if legacy:
		_migrate_route(state)
	else:
		var confirmed: Variant = save.get_value("progress", "stage_confirmed", {})
		if confirmed is Dictionary:
			for id: String in state.STAGES.IDS:
				if id != "alley" and confirmed.get(id) == true:
					state.stage_confirmed[id] = true
	var place: Variant = save.get_value("progress", "stage", "alley")
	if place is String and state.ROUTE.unlocked(state, place):
		state.stage = place
		if legacy and place in state.STAGES.SHELVES:
			state.stage_clicks[place] = state.click_stack
			state.click_stack = 0


func _load_stage_ledger(save: ConfigFile, state: RefCounted) -> void:
	var inventory: Variant = save.get_value("progress", "stage_items", {})
	var opened: Variant = save.get_value("progress", "stage_opened", {})
	for place: String in state.STAGES.SHELVES:
		for key: String in ["stage_buys", "stage_spent", "stage_clicks", "stage_stamps"]:
			var ledger: Variant = save.get_value("progress", key, {})
			if ledger is Dictionary and ledger.get(place) is int:
				state.get(key)[place] = maxi(0, ledger[place])
		var record := {}
		var unlocked: Array[int] = []
		var shelf: Array = state.STAGES.SHELVES[place]
		if inventory is Dictionary and inventory.get(place) is Dictionary:
			for item: int in shelf:
				var count: Variant = inventory[place].get(item)
				if count is int and count > 0:
					record[item] = count
			state.stage_items[place] = record
		var keys: Variant = opened.get(place) if opened is Dictionary else null
		for item: int in shelf.slice(2):
			if item in record or (keys is Array and item in keys):
				unlocked.append(item)
		if not unlocked.is_empty():
			state.stage_opened[place] = unlocked


func _migrate_route(state: RefCounted) -> void:
	var p: Dictionary = state.campaign
	state.stage_stamps = state.stage_buys.duplicate()
	for i in 4:
		var chosen: int = 6 + i * 2 + ((p.variants >> i) & 1)
		var place := "toys" if i < 2 else "festival"
		if chosen not in state.stage_items.get(place, {}):
			p.display &= ~(1 << i)
	p.variants &= p.display
	if p.display != 15:
		p.ending = 0
	# 옛 목표를 연속해서 마친 지점까지만 열고 새 황금 상품은 지급하지 않는다.
	state.legacy_reached = 2
	state.stage_confirmed.parking = true
	for complete: bool in [p.issues == 2, p.taste == 3, p.tickets == 3,
			p.river_orders == 6, (p.display & 3) == 3]:
		if not complete:
			break
		state.stage_confirmed[state.STAGES.IDS[state.legacy_reached]] = true
		state.legacy_reached += 1
	if p.ending:
		state.stage_confirmed.festival = true
