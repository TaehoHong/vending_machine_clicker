extends SceneTree

const SESSION = preload("res://src/game/game_session.gd")
const STORE = preload("res://src/integrations/saves/progress_store.gd")
const STEP := 0.4
var s: SESSION
var times: Array[int]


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


func travel(place: String) -> void:
	while s.punch_fever_remaining + s.search_fever_remaining + s.punch_purchase_delay > 0:
		earn()
	assert(s.change_stage(place))
	times.append(roundi(s.stats.play_seconds))


func buy(item: int) -> int:
	assert(s.ROUTE.price(s, item) > 0)
	while s.money < s.ROUTE.price(s, item):
		assert(s.buy_local(item) == -1)
		earn()
	var received := s.buy_local(item)
	assert(received >= 0)
	return received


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
	travel("parking")
	for index: int in [2, 3, 4, 7, 8]:
		while not s.unlock_ramen(index):
			if s.purchasable_ramen().is_empty():
				assert(s.claim_quest("rescue_stamp"))
				continue
			while s.money < s.ramen_price():
				earn()
			assert(not s.buy_ramen().is_empty())
	while not s.station_unlocked():
		while s.money < s.ramen_price():
			earn()
		assert(not s.buy_ramen().is_empty())
	travel("station")
	if auto:
		assert(s.stage_action("topic", 1))
	for i in 2:
		while not s.ROUTE.price(s, s.campaign.topic):
			assert(s.stats.play_seconds < 36000, s.stage)
			earn()
		buy(s.campaign.topic)
		if auto and i == 0:
			assert(s.stage_action("topic", 0))
	travel("bath")
	for item: int in [20, 26, 24]:
		if not s.ROUTE.count(s, item):
			buy(item)
		assert(s.stage_action("recommend", item))
	travel("market")
	for i in 3:
		assert(s.stage_action("order", int(auto)))
		for slice: int in s.ROUTE.order(s).slice(s.campaign.slices):
			buy(slice)
	travel("river")
	for i in s.STAGES.RIVER_ORDERS.size():
		var pair: Array = s.STAGES.RIVER_ORDERS[i]
		for item: int in pair:
			if not s.ROUTE.count(s, item):
				buy(item)
		if pair[0] != s.campaign.left:
			assert(s.stage_action("left", pair[0]))
		if pair[1] != s.campaign.right:
			assert(s.stage_action("right", pair[1]))
		assert(s.stage_action("serve", i))
	travel("toys")
	for theme: int in [6, 8]:
		assert(s.stage_action("place", buy(theme)))
	var store := STORE.new("res://.godot/playthrough_%d.cfg" % Time.get_ticks_usec())
	assert(store.write(s) == OK)
	s = SESSION.new()
	store.load_into(s)
	DirAccess.remove_absolute(store.path)
	assert(s.stage == "toys")
	travel("festival")
	for theme: int in [10, 12]:
		assert(s.stage_action("place", buy(theme)))
	assert(s.stage_action("finish", 14))
	times.append(roundi(s.stats.play_seconds))
	print("auto=", auto, " cumulative seconds=", times, " purchases=",
		s.purchase_count, "/", s.ramen_purchases, "/", s.stage_buys)
	buy(10)
	assert(s.campaign.ending == 1 and s.ROUTE.count(s, 14) == 1)


func run_checks() -> void:
	play(false)
	play(true)
	quit()
