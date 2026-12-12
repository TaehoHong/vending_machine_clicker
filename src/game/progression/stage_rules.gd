extends RefCounted

const C = preload("res://src/data/stage_catalog.gd")
const GOLD_SLOT := 12
const SEARCH_SLOT := 13
const PUNCH_SLOT := 14

# 옛 진척과 교환 이력은 저장 호환용이다. 새 진행은 현지 황금 상품 보유로 판정한다.
const DEFAULT := {
	"topic": 0, "search_notes": 0, "sale_notes": 0, "issues": 0,
	"taste": 0, "order": -1, "slices": 0, "tickets": 0,
	"left": -1, "right": -1, "river_orders": 0, "display": 0, "variants": 0, "traded": 0, "ending": 0,
}


static func complete(s: RefCounted, place: String) -> bool:
	match place:
		"alley": return s.parking_unlocked()
		"parking": return s.station_unlocked()
	return local_count(s, place, C.SHELVES[place][GOLD_SLOT]) > 0


static func unlocked(s: RefCounted, place: String) -> bool:
	var destination := C.IDS.find(place)
	if destination < 0:
		return false
	for prior in range(s.legacy_reached, destination):
		if not complete(s, C.IDS[prior]):
			return false
	return true


# 통계의 전역 누적 획득량에는 교환으로 소비한 상품도 남긴다.
static func count(s: RefCounted, item: int) -> int:
	var total := 0
	for record: Dictionary in s.stage_items.values():
		total += int(record.get(item, 0))
	if item >= C.RAMEN and item < C.RAMEN + s.RAMEN.DATA.size():
		total += s.ramen_count(s.RAMEN.DATA[item - C.RAMEN][0])
	elif item >= C.DRINK and item < C.DRINK + s.DRINK_DATA.size():
		total += s.drink_count(item - C.DRINK)
	return total


static func local_count(s: RefCounted, place: String, item: int) -> int:
	var owned: int = s.stage_items.get(place, {}).get(item, 0)
	if 6 <= item and item < C.SOUVENIR and s.campaign.traded & (1 << (item - 6)):
		owned -= 2
	return maxi(0, owned)


static func candidates(s: RefCounted) -> Array[int]:
	var pool: Array[int] = []
	for slot in C.DRINK_ORDER.size():
		if s.stage_visible(slot) and drawable(s, slot):
			pool.append(slot)
	return pool


static func drawable(s: RefCounted, slot: int) -> bool:
	return slot in [SEARCH_SLOT, PUNCH_SLOT] or s.stage_count(slot) < s.stage_max(slot)


static func golden_chance(s: RefCounted) -> float:
	if not s.stage_visible(GOLD_SLOT) or s.stage_complete():
		return 0.0
	for slot in C.DRINK_ORDER.size():
		if slot != GOLD_SLOT and s.stage_count(slot) < s.stage_max(slot):
			return s.DRINKS.melon_chance(s)
	return 1.0


static func purchase(s: RefCounted) -> int:
	if s.punch_fever_remaining > 0 or s.punch_purchase_delay > 0:
		return -1
	var price: int = s.stage_price()
	if s.money < price:
		return -1
	var pool := candidates(s)
	if pool.is_empty():
		return -1
	var slot: int = s.DRINKS.pick(pool, GOLD_SLOT, golden_chance(s), s._stage_roll())
	s.money -= price
	s.stats.spent_products += price
	if s.stage == "parking":
		var key: String = s.RAMEN.DATA[s.RAMEN.ORDER[slot]][0]
		s.ramen_counts[key] = s.ramen_count(key) + 1
		s.ramen_purchases += 1
		s.ramen_stamps += 1
		if s.stats.spent_ramen >= 0:
			s.stats.spent_ramen += price
	else:
		var item: int = C.SHELVES[s.stage][slot]
		var record: Dictionary = s.stage_items.get_or_add(s.stage, {})
		record[item] = int(record.get(item, 0)) + 1
		s.stage_buys[s.stage] = s.stage_serial() + 1
		s.stage_spent[s.stage] = int(s.stage_spent.get(s.stage, 0)) + price
		s.stage_stamps[s.stage] = s.stage_material() + 1
	# 배출 완료 큐는 상품 저장 번호가 아닌 첫 골목의 같은 칸 효과 번호를 받는다.
	s.pending_purchases[s.stage_serial()] = C.DRINK_ORDER[slot]
	return slot
