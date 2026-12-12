extends SceneTree

const SESSION = preload("res://src/game/game_session.gd")
const STORE = preload("res://src/integrations/saves/progress_store.gd")

var failures: int = 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	var path: String = "res://.godot/progress_store_%d.cfg" % Time.get_ticks_usec()
	var store: RefCounted = STORE.new(path)
	var source: RefCounted = SESSION.new()
	source.money = 734
	source.water_count = 6
	source.green_tea_count = 2
	source.ion_count = 1
	source.extra_counts = {3: 2, 14: 1}
	source.drinks = 12
	source.cans = 4
	source.purchase_count = 13
	source.ion_unlocked = true
	source.unlocked_drinks.assign([3, 14])
	source.quest_reward_claimed = true
	source.can_quest_reward_claimed = false
	check(store.write(source) == OK, "Progress writes successfully")
	var restored: RefCounted = SESSION.new()
	store.load_into(restored)
	check(
		restored.money == 734 and restored.cans == 4,
		"Spent balance is distinct from lifetime collection"
	)
	check(
		restored.extra_counts[3] == 2 and restored.extra_counts[14] == 1,
		"Integer-keyed drink counts survive serialization"
	)
	check(
		restored.drinks == 12 and restored.purchase_count == 13,
		"Purchase and collection totals remain independent"
	)
	check(
		restored.ion_unlocked and restored.unlocked_drinks == [3, 14],
		"Special and additional unlocks both survive"
	)
	check(
		restored.quest_reward_claimed and not restored.can_quest_reward_claimed,
		"Quest flags remain independent"
	)
	_check_gold_round_trip(store, source, 1000000001)
	_check_gold_round_trip(store, source, 9007199254740993)

	var legacy := ConfigFile.new()
	legacy.set_value("progress", "money", "invalid")
	legacy.set_value("progress", "drinks", 6)
	legacy.set_value("progress", "green_tea_count", "invalid")
	legacy.set_value("progress", "ion_count", -2)
	legacy.set_value("progress", "extra_counts", {3: -5, 4: "invalid", 14: 7, 999: 9})
	legacy.set_value("progress", "unlocked_drinks", [2, 3, 3, "4", 14, 999])
	check(legacy.save(path) == OK, "Legacy fixture writes successfully")
	var migrated: RefCounted = SESSION.new()
	store.load_into(migrated)
	check(
		migrated.money == 0 and migrated.green_tea_count == 0 and migrated.ion_count == 0,
		"Malformed and negative fields keep existing normalization"
	)
	check(migrated.water_count == 6, "Old total becomes water when the water field is absent")
	check(
		(
			migrated.drink_count(3) == 0
			and migrated.drink_count(4) == 0
			and migrated.drink_count(14) == 7
		),
		"Invalid extra counts are ignored or clamped"
	)
	check(
		not migrated.extra_counts.has(999) and migrated.unlocked_drinks == [3, 14],
		"Out-of-range and duplicate unlocks do not enter progress"
	)
	check(
		migrated.drinks == 13 and migrated.cans == 13 and migrated.purchase_count == 13,
		"Missing cans and purchase count inherit reconstructed lifetime total"
	)
	legacy.set_value("progress", "extra_counts", {7: 1})
	legacy.set_value("progress", "stage", "parking")
	legacy.set_value("progress", "ramen_purchases", 2)
	legacy.set_value("progress", "stats", {"spent_products": 302})
	legacy.save(path)
	store.load_into(migrated)
	check(migrated.ramen_stamps == 2 and migrated.unlocked_ramen == ["hot_kimchi", "tempura_udon"]
			and migrated.stats.spent_ramen == 202, "Legacy shelves, stamps and known spend migrate")
	legacy.set_value("progress", "ramen_purchases", 11)
	legacy.set_value("progress", "ramen_counts", {"gold_ramen": 1})
	legacy.save(path)
	store.load_into(migrated)
	check(migrated.station_unlocked() and migrated.unlocked_ramen.size() == 7
			and migrated.stats.spent_ramen == -1, "Keep completed stages and unknown split")
	store.write(migrated)
	store.load_into(migrated)
	check(migrated.stats.spent_ramen == -1, "Unknown split stays unknown on reload")
	_check_campaign_migration(store, path)
	_check_quest_recovery(store, path)
	_check_tutorial_and_stats(store)
	_check_early_progress_and_ending(store, path)
	_check_practice_opportunities(store)
	_check_legacy_practices(store, path)
	DirAccess.remove_absolute(path)
	print("Progress store checks: %d failures" % failures)
	quit(1 if failures else 0)


func _check_campaign_migration(store: RefCounted, path: String) -> void:
	var save := ConfigFile.new()
	var progress := {
		"money": 900, "stage": "festival", "click_stack": 4, "extra_counts": {7: 1},
		"ramen_counts": {"gold_ramen": 1}, "ramen_stamps": 8,
		"campaign": {"issues": 2, "taste": 3, "tickets": 3, "served": 2,
			"display": 15, "traded": 1, "ending": 0},
		"stage_items": {"market": {2: 2, 4: 1}, "river": {2: 1},
			"toys": {6: 3, 7: 1, 8: 2}, "festival": {10: 1, 12: 1, 14: 1}},
		"stage_buys": {"market": 3, "river": 1, "toys": 5, "festival": 2},
		"stage_spent": {"festival": 19600},
	}
	for key: String in progress:
		save.set_value("progress", key, progress[key])
	save.save(path)
	var state: RefCounted = SESSION.new()
	store.load_into(state)
	check(state.stage == "festival" and state.click_stack == 0 and state.stage_clicks.festival == 4,
		"The active stage keeps the old search without duplicating it in the alley")
	check(state.stage_stamps.festival == 2 and state.stage_stamps.toys == 5
			and state.ramen_stamps == 8 and state.stage_spent.festival == 19600,
		"Only paid purchases grant stamps, excluding trades and the free souvenir")
	check(state.stage_confirmed.get("toys", false) and not state.stage_confirmed.get("festival", false)
			and not state.campaign.ending and state.stage_items.festival[14] == 1,
		"The earned souvenir still has its unread ending")
	check(4 in state.stage_opened.market and 2 in state.stage_opened.river
			and 4 not in state.stage_opened.river, "Acquired menus unlock only where earned")
	check(state.confirm_stage() and state.change_stage("toys") and state.unlock_stage_item(3)
			and state.change_stage("festival"), "Old access allows travel and a new unlock")
	check(store.write(state) == OK, "Migrated progress saves")
	state = SESSION.new()
	store.load_into(state)
	check(state.stage == "festival" and state.campaign.ending and not state.confirm_stage()
			and state.stage_stamps.toys == 0 and state.money == 900,
		"Reload does not replay the ending or replenish spent stamps")
	check(state.change_stage("toys") and state.stage_visible(3) and state.stage_count(3) == 0,
		"An opened but uncollected product remains on the shelf")
	check(state.stage_items.toys[6] == 3 and state.stage_count(0) == 1,
		"An old exchange deducts two once without changing lifetime acquisitions")
	progress.campaign.ending = 1
	save.set_value("progress", "campaign", progress.campaign)
	save.save(path)
	store.load_into(state)
	check(state.stage == "festival" and state.campaign.ending and not state.confirm_stage(),
		"An ending already seen in the previous release does not play again")
	save.set_value("progress", "stage", "bath")
	save.set_value("progress", "campaign", {"issues": 2, "taste": 3, "tickets": 1,
		"order": 0, "slices": 1})
	save.set_value("progress", "stage_items", {"market": {2: 1, 3: 1}})
	save.set_value("progress", "stage_buys", {"market": 2})
	save.save(path)
	store.load_into(state)
	check(state.stage == "bath" and state.change_stage("market") and not state.change_stage("river"),
		"Returning to a prior stage preserves access but a partial order does not finish market")
	check(state.stage_stamps.market == 2 and state.campaign.slices == 1,
		"The free slice in an unfinished order grants no extra stamp")


func _check_gold_round_trip(store: RefCounted, source: RefCounted, amount: int) -> void:
	source.money = amount
	source.facilities.alley.gold = amount
	check(store.write(source) == OK, "Large Gold balance saves successfully")
	var restored: RefCounted = SESSION.new()
	store.load_into(restored)
	check(restored.money == amount, "Wallet Gold survives loading without truncation")
	check(restored.facilities.alley.gold == amount, "Unclaimed facility Gold survives loading")


func _check_quest_recovery(store: RefCounted, path: String) -> void:
	var save := ConfigFile.new()
	for pair in [
		["money", 1904], ["water_count", 10], ["green_tea_count", 10], ["ion_count", 5],
		["ion_unlocked", true], ["cans", 5], ["quest_reward_claimed", true],
		["can_quest_reward_claimed", true], ["facilities", {"alley": {"trash_owned": true}}],
	]:
		save.set_value("progress", pair[0], pair[1])
	save.save(path)
	var state: RefCounted = SESSION.new()
	store.load_into(state)
	check(state.purchasable_drinks().is_empty(), "The real, previously stuck draw pool is empty")
	check(state.legacy_quests and state.stats.partial, "Old saves keep legacy quests and history")
	check(state.stats.spent_cans == 20, "Old known material expenditures are preserved")
	check(state.quest_ids().has("rescue_can") and state.quest_status("rescue_can").reward == 3,
		"Only the exact shortfall to the least expensive productive unlock is offered")
	state.facilities.alley.auto_owned = true
	check(not state.claim_quest("rescue_can"), "Active production can replenish cans")
	state.facilities.alley.auto_owned = false
	state.facilities.alley.drops = [{"id": 1, "amount": 3, "remaining": 5.0}]
	check(not state.claim_quest("rescue_can"), "Existing collectible cans take priority")
	state.facilities.alley.drops.clear()
	state.legacy_quests = false
	state.tutorial_step = 1
	check(not state.claim_quest("rescue_can"), "The pending tutorial reward takes priority")
	state.tutorial_step = 3
	check(state.quest_status("rescue_can").ready, "New saves can also recover after the tutorial")
	state.legacy_quests = true
	check(state.claim_quest("rescue_can") and state.cans == 8, "A stuck player can recover")
	check(not state.claim_quest("rescue_can"), "Recovery cannot duplicate the payout")
	store.write(state)
	store.load_into(state)
	check(not state.claim_quest("rescue_can") and state.unlock(4) and state.purchase(),
		"Recovered save can pay for a new drink and resume purchasing")


func _check_tutorial_and_stats(store: RefCounted) -> void:
	var state: RefCounted = SESSION.new()
	while state.money == 0:
		state.search()
	var earned: int = state.money
	check(not state.claim_quest("first_purchase"), "Unavailable steps cannot pay out early")
	check(state.claim_quest("first_coin") and state.money == 100, "Top-up stops at entry price")
	check(state.stats.gold_search == earned and state.stats.gold_quest == 100 - earned,
		"Search and the actual quest top-up have separate sources")
	check(state.purchase() and state.claim_quest("first_purchase") and state.cans == 5,
		"The paid purchase and material reward grant enough for the first unlock")
	check(state.unlock(2) and state.claim_quest("first_unlock"), "Unlock completes the tutorial")
	check(state.cans == 0 and state.collected_cans() == 5 and state.stats.spent_cans == 5,
		"Spent materials remain in the acquisition total")
	check(state.stats.spent_products == 100 and not state.claim_quest("first_unlock"),
		"Only successful payments and claims count")
	check(state.money == 45 and state.stats.gold_quest == 145 - earned,
		"The first unlock pays only its immediate share")
	state.advance(2.0, false)
	state.facilities.alley.gold = 20
	state.collect_facility_gold(10)
	store.write(state)
	state = SESSION.new()
	store.load_into(state)
	check(state.stats.play_seconds == 2.0 and not state.stats.partial,
		"A new run keeps its complete history through reload")
	check(state.stats.gold_facility == 10 and state.collect_facility_gold() == 10
			and state.stats.gold_facility == 20,
		"A restored pending payout enters statistics once at collection")
	check(not state.purchase() and state.money == 65, "A failed purchase earns no bonus")
	state.money = 102
	check(state.purchase() and state.money == 30 and state.stats.gold_quest == 175 - earned,
		"The second paid drink collects the remaining quest gold after a reload")
	store.write(state)
	state = SESSION.new()
	store.load_into(state)
	state.money = 105
	check(state.purchase() and state.money == 0 and state.stats.gold_quest == 175 - earned,
		"Later purchases do not repeat the bonus")


func _check_early_progress_and_ending(store: RefCounted, path: String) -> void:
	var state: RefCounted = SESSION.new()
	state.money = 202
	state.cans = 5
	check(state.unlock(2) and state.purchase() and state.purchase(),
		"Actions can precede their tutorial steps")
	while state.stats.search_wins == 0:
		state.search()
	var wallet: int = state.money
	check(state.claim_quest("first_coin") and state.money == wallet and state.stats.gold_quest == 0,
		"A purchase completed before claiming the tutorial bypasses the top-up")
	check(state.claim_quest("first_purchase") and state.claim_quest("first_unlock"),
		"Earlier purchases and unlocks satisfy their own steps")
	check(state.money == wallet + 75 and state.stats.gold_quest == 75,
		"Claiming after two purchases grants both shares together")
	check(not state.acknowledge_parking(), "Announcement cannot be consumed before collection")
	state._apply_drink(7)
	store.write(state)
	store.load_into(state)
	check(state.parking_unlocked() and state.acknowledge_parking(),
		"Saving before acknowledging the ending preserves the pending announcement")
	store.write(state)
	store.load_into(state)
	check(not state.acknowledge_parking(), "Acknowledgement survives loading")
	var previous := ConfigFile.new()
	previous.load(path)
	previous.erase_section_key("progress", "parking_acknowledged")
	previous.save(path)
	store.load_into(state)
	check(state.parking_acknowledged, "Old completed saves do not replay the ending")
	var old := ConfigFile.new()
	old.set_value("progress", "legacy_quests", false)
	old.set_value("progress", "tutorial_step", 3)
	old.set_value("progress", "purchase_count", 1)
	old.set_value("progress", "money", 102)
	old.save(path)
	store.load_into(state)
	check(state.purchase() and state.money == 0,
		"A save that already received all 75 gold has no deferred bonus")


func _check_practice_opportunities(store: RefCounted) -> void:
	var state: RefCounted = SESSION.new()
	state.tutorial_step = 3
	state.start_search_fever()
	var instruction: String = state.practice_hint()
	check(not instruction.is_empty(), "Search fever offers practice while it is possible")
	state.advance(state.search_fever_remaining, false)
	check(state.practice_hint().is_empty(), "Expired fever hides its practice")
	state.start_search_fever()
	check(state.practice_hint() == instruction, "A missed practice returns in the next fever")
	for i in state.clicks_required():
		state.search()
	check(state.practice_hint().is_empty(), "One completed search is enough for fever practice")
	state.advance(state.search_fever_remaining, false)
	state.start_punch_fever()
	check(not state.practice_hint().is_empty(), "Punch practice appears with the right target")
	state.punch()
	check(state.practice_hint().is_empty() and state.stats.punch_hits == 1,
		"One real hit, including a miss, completes the punch practice")
	store.write(state)
	store.load_into(state)
	state.start_search_fever()
	state.start_punch_fever()
	check(state.practice_hint().is_empty(), "Completed practices stay complete after a reload")


func _check_legacy_practices(store: RefCounted, path: String) -> void:
	var old := ConfigFile.new()
	old.set_value("progress", "quest_reward_claimed", true)
	old.set_value("progress", "water_count", 1)
	old.set_value("progress", "money", 300)
	old.set_value("progress", "cans", 20)
	old.set_value("progress", "facilities", {"alley": {
		"auto_owned": true, "production": 1, "collected_cans": 3,
		"drops": [{"id": 4, "amount": 1, "remaining": 8.0}], "next_drop_id": 4,
	}})
	old.save(path)
	var state: RefCounted = SESSION.new()
	store.load_into(state)
	state.start_search_fever()
	check(state.practice_hint().is_empty(), "Legacy tutorial rewards retain precedence")
	check(state.claim_quest("can"), "The old material quest can still be claimed")
	check(not state.practice_hint().is_empty(), "Unrecorded fever practice returns at a real fever")
	state.advance(state.search_fever_remaining, false)
	check(state.practice_hint().is_empty(), "Established upgrades and pickups are not replayed")
	check(state.stats.manual_cans == 3, "Collection without a trash bin proves manual pickup")
	check(state.practice_hint("auto_upgrade").is_empty(), "Owned upgrade levels are proof")
	check(not state.practice_hint("purchase").is_empty(), "Only the unowned bin is taught")
	check(state.purchase_facility("trash"), "The legacy player can install the bin")
	check(state.practice_hint("purchase").is_empty(), "Installed facilities are never requested")
	store.write(state)
	store.load_into(state)
	check(state.practice_hint().is_empty(), "Prior knowledge survives buying the second facility")
	state.start_punch_fever()
	check(not state.practice_hint().is_empty(), "An old save can practice its first unrecorded hit")
	state.punch()
	check(state.practice_hint().is_empty(), "A real punch completes the legacy opportunity")
	var facility: Dictionary = old.get_value("progress", "facilities").alley
	facility.trash_owned = true
	old.set_value("progress", "can_quest_reward_claimed", true)
	old.set_value("progress", "facilities", {"alley": facility})
	old.save(path)
	state = SESSION.new()
	store.load_into(state)
	check(state.stats.manual_cans == 0 and state.stats.auto_cans == 0 and
			state.practice_hint() == "바닥의 빈캔을 주우세요",
		"Ambiguous old collection is not attributed and a real drop offers pickup practice")
	facility.drops = []
	facility.next_drop_id = 0
	old.set_value("progress", "facilities", {"alley": facility})
	old.save(path)
	store.load_into(state)
	check(state.stats.auto_cans == 3 and state.practice_hint().is_empty(),
		"An explicit zero spawned drops identifies prior auto-collection")
