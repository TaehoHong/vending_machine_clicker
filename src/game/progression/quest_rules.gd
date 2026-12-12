extends RefCounted

const TUTORIAL: Array[String] = ["first_coin", "first_purchase", "first_unlock"]
const SECOND_PURCHASE_REWARD := 30
const BONUS_SEARCH_HINT := "자판기 밑을 수색해 오른 보상을 확인하세요"
const TITLES: Dictionary = {
	"first_coin": "동전 발견", "first_purchase": "첫 음료",
	"first_unlock": "음료 해금", "rescue_can": "해금용 빈캔 받기",
}


static func rescue_cans(state: RefCounted) -> int:
	if not state.purchasable_drinks().is_empty():
		return 0
	var facility: Dictionary = state.FACILITIES.state(state)
	if facility.auto_owned or not facility.drops.is_empty():
		return 0
	if state.FACILITIES.can_purchase(state, "auto"):
		return 0
	# 구매를 이미 마친 플레이어는 앞 단계 수령 후 튜토리얼 빈캔을 먼저 받을 수 있다.
	if not state.legacy_quests and state.tutorial_step <= 1 and state.purchase_count > 0:
		return 0
	var least := -1
	for i in range(state.DRINK_DATA.size()):
		if state.drink_unlocked(i):
			continue
		if not state.DRINKS.drawable_after_unlock(state, i):
			continue
		var cost: int = state.DRINK_DATA[i].cost
		if least < 0 or cost < least:
			least = cost
	return maxi(0, least - state.cans)


static func rescue_stamps(state: RefCounted) -> int:
	if state.stage == "alley" or state.stage_can_buy():
		return 0
	var least := -1
	for slot in state.STAGES.DRINK_ORDER.size():
		if state.stage_visible(slot) or not state.ROUTE.drawable(state, slot):
			continue
		var cost: int = state.stage_cost(slot)
		if least < 0 or cost < least:
			least = cost
	return maxi(0, least - state.stage_material())


static func ids(state: RefCounted) -> Array[String]:
	var result: Array[String] = []
	if state.stage != "alley":
		if rescue_stamps(state) > 0:
			result.append("rescue_stamp")
		return result
	if rescue_cans(state) > 0:
		result.append("rescue_can")
	result.append_array(state.QUEST_IDS if state.legacy_quests else TUTORIAL)
	return result


static func status(state: RefCounted, id: String) -> Dictionary:
	var title: String = TITLES.get(id, "")
	var kind := title
	var progress := 0
	var target := 1
	var reward := 0
	var resource := "gold"
	var claimed := false
	var available := true
	if state.stage != "alley":
		if id != "rescue_stamp":
			return {}
		reward = rescue_stamps(state)
		progress = int(reward > 0)
		title = "도장 %d개 받기"
		resource = "stamp"
	elif id == "coin" or id == "can":
		if not state.legacy_quests:
			return {}
		var is_can := id == "can"
		target = state.CAN_QUEST_TARGET if is_can else state.QUEST_TARGET
		progress = state.collected_cans() if is_can else state.quest_clicks
		claimed = state.can_quest_reward_claimed if is_can else state.quest_reward_claimed
		reward = state.CAN_QUEST_REWARD if is_can else state.QUEST_REWARD
		title = "빈캔 %d개 모으기" % target if is_can else "동전 %d번 발견하기" % target
		kind = "빈캔 수집" if is_can else "동전 수집"
	elif id == "rescue_can":
		reward = rescue_cans(state)
		progress = int(reward > 0)
		resource = "can"
	elif not state.legacy_quests and id in TUTORIAL:
		var step := TUTORIAL.find(id)
		claimed = state.tutorial_step > step
		available = state.tutorial_step == step
		match id:
			"first_coin":
				progress = int(state.stats.search_wins > 0)
				if state.purchase_count == 0:
					reward = maxi(0, state.DRAW_PRICE - state.money)
			"first_purchase":
				progress = int(state.purchase_count > 0)
				reward = 4
				resource = "can"
			"first_unlock":
				progress = int(state.ion_unlocked or not state.unlocked_drinks.is_empty())
				reward = 45
				if state.purchase_count >= 2:
					reward += SECOND_PURCHASE_REWARD
	else:
		return {}
	return {
		"id": id, "title": title, "kind": kind, "progress": mini(progress, target),
		"target": target, "reward": reward, "resource": resource, "claimed": claimed,
		"ready": available and not claimed and progress >= target,
	}


static func claim(state: RefCounted, id: String) -> bool:
	var quest := status(state, id)
	if quest.is_empty() or not quest.ready:
		return false
	match id:
		"coin":
			state.quest_reward_claimed = true
		"can":
			if not state.quest_reward_claimed:
				return false
			state.can_quest_reward_claimed = true
		"rescue_stamp":
			if state.stage == "parking":
				state.ramen_stamps += int(quest.reward)
			else:
				state.stage_stamps[state.stage] = state.stage_material() + int(quest.reward)
			return true
		"rescue_can":
			pass
		_:
			state.tutorial_step += 1
			if id == "first_unlock":
				state.second_purchase_reward_pending = state.purchase_count == 1
	if quest.resource == "can":
		state.cans += int(quest.reward)
		state.stats.quest_cans += int(quest.reward)
	else:
		_grant_gold(state, quest.reward)
	return true


static func on_drink_purchase(state: RefCounted) -> void:
	if state.second_purchase_reward_pending and state.purchase_count == 2:
		state.second_purchase_reward_pending = false
		_grant_gold(state, SECOND_PURCHASE_REWARD)


static func _grant_gold(state: RefCounted, amount: int) -> void:
	state.money += amount
	state.stats.gold_quest += amount


static func practice_hint(state: RefCounted, context: String) -> String:
	if state.stage != "alley":
		return ""
	if state.legacy_quests:
		if not (state.quest_reward_claimed and state.can_quest_reward_claimed):
			return ""
	elif state.tutorial_step < TUTORIAL.size():
		return ""
	var facility: Dictionary = state.FACILITIES.state(state)
	if context == "purchase":
		if state.FACILITIES.can_purchase(state, "auto"):
			return "자동 자판기를 설치해 첫 매출을 확인하세요"
		if facility.auto_owned and state.FACILITIES.can_purchase(state, "trash"):
			return "쓰레기통을 설치해 빈캔을 자동으로 모으세요"
		return ""
	if context == "auto_upgrade" and facility.auto_owned:
		if int(facility.production) + int(facility.cycle) + int(facility.items) > 0:
			return ""
		for key: String in state.FACILITIES.UPGRADES:
			if state.FACILITIES.UPGRADES[key] != "auto":
				continue
			if state.FACILITIES.can_upgrade(state, key):
				return "원하는 항목을 하나 강화하세요"
	if context != "world":
		return ""
	if state.punch_fever_remaining > 0 and state.stats.punch_hits == 0:
		return "피버가 끝나기 전에 자판기를 두드리세요"
	if state.search_fever_remaining > 0 and not state.fever_search_practiced:
		return "피버가 끝나기 전에 바닥 수색을 마치세요"
	if not facility.drops.is_empty() and state.stats.manual_cans == 0:
		return "바닥의 빈캔을 주우세요"
	if state.coin_bonus() > 0 and not state.bonus_search_practiced:
		return BONUS_SEARCH_HINT
	return ""
