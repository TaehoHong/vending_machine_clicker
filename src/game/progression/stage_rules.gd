extends RefCounted

const C = preload("res://src/data/stage_catalog.gd")

# 첫 두 장소의 원래 구매·해금과 분리한 현지 거래 기록이다.
const DEFAULT := {
	"topic": 0, "search_notes": 0, "sale_notes": 0, "issues": 0,
	"taste": 0, "order": -1, "slices": 0, "tickets": 0,
	"left": -1, "right": -1, "river_orders": 0, "display": 0, "variants": 0, "traded": 0, "ending": 0,
}
const GOALS := [2, 3, 3, 2 * C.ORDERS_PER_GROUP, 2, 5]
const NOTES := [9500, 850]
const PRICES := {
	"station": 9200, "bath": 6800, "market": 3800,
	"river": 1800, "toys": 9300, "festival": 9800,
}


static func progress(s: RefCounted, place: String) -> int:
	var p: Dictionary = s.campaign
	match place:
		"alley": return int(s.parking_unlocked())
		"parking": return int(s.station_unlocked())
		"station": return p.issues
		"bath": return p.taste
		"market": return p.tickets
		"river": return p.river_orders
		"toys": return int(p.display & 1) + int((p.display >> 1) & 1)
		"festival":
			return progress(s, "toys") + int((p.display >> 2) & 1) + int((p.display >> 3) & 1) + p.ending
	return 0


static func goal(place: String) -> int:
	var index := C.IDS.find(place)
	return 1 if index < 2 else GOALS[index - 2]


static func unlocked(s: RefCounted, place: String) -> bool:
	if place not in C.IDS:
		return false
	for prior: String in C.IDS:
		if prior == place:
			return true
		if progress(s, prior) < goal(prior):
			return false
	return false


static func record_income(s: RefCounted, amount: int, source: int) -> void:
	var p: Dictionary = s.campaign
	if s.stage != "station" or p.topic != source or amount <= 0:
		return
	var key := "search_notes" if source == 0 else "sale_notes"
	p[key] = mini(NOTES[source], p[key] + amount)


static func count(s: RefCounted, item: int) -> int:
	var total := 0
	for record: Dictionary in s.stage_items.values():
		total += int(record.get(item, 0))
	if item >= C.RAMEN:
		total += s.ramen_count(s.RAMEN.DATA[item - C.RAMEN][0])
	elif item >= C.DRINK:
		total += s.drink_count(item - C.DRINK)
	elif 6 <= item and item < C.SOUVENIR and s.campaign.traded & (1 << (item - 6)):
		# 도감은 남은 개수, 장소별 통계는 교환 전 누적 획득량이다.
		total -= 2
	return maxi(0, total)


static func reuses_slice(s: RefCounted, choice: int) -> bool:
	var tickets: int = s.campaign.tickets
	# 주문표는 이전에 얻을 수 있는 맛이 항상 첫 칸에 온다.
	return (tickets > 0 and tickets < C.ORDERS.size()
		and count(s, C.ORDERS[tickets][choice][0]) > 0)


static func order(s: RefCounted) -> Array:
	var p: Dictionary = s.campaign
	if p.order < 0 or p.tickets >= 3:
		return []
	return C.ORDERS[p.tickets][p.order]


static func price(s: RefCounted, item: int) -> int:
	if item not in C.SHELVES.get(s.stage, []) or item == C.SOUVENIR:
		return 0
	var p: Dictionary = s.campaign
	match s.stage:
		"station":
			var notes: int = p.search_notes if item == 0 else p.sale_notes
			if item != p.topic or notes < NOTES[item]:
				return 0
		"market":
			if p.tickets < 3 and (p.order < 0 or item != order(s)[p.slices]):
				return 0
			if item >= 4:
				return 3200
		"toys", "festival":
			if item % 2 != 0:
				return 0
	return PRICES[s.stage]


static func _add(s: RefCounted, item: int) -> void:
	if not s.stage_items.has(s.stage):
		s.stage_items[s.stage] = {}
	var record: Dictionary = s.stage_items[s.stage]
	record[item] = int(record.get(item, 0)) + 1


static func purchase(s: RefCounted, item: int) -> int:
	var cost := price(s, item)
	if cost <= 0 or s.money < cost:
		return -1
	var p: Dictionary = s.campaign
	s.money -= cost
	s.stats.spent_products += cost
	s.stage_spent[s.stage] = int(s.stage_spent.get(s.stage, 0)) + cost
	s.stage_buys[s.stage] = int(s.stage_buys.get(s.stage, 0)) + 1
	match s.stage:
		"station":
			p.issues = mini(2, p.issues + 1)
			p.search_notes = 0
			p.sale_notes = 0
		"market":
			var ticket := order(s)
			if not ticket.is_empty() and item == ticket[p.slices]:
				p.slices += 1
				if p.slices == 2:
					p.tickets += 1
					p.order = -1
					p.slices = 0
		"toys", "festival":
			if randf() < 0.25:
				item += 1
	_add(s, item)
	return item


static func can_recommend(s: RefCounted, item: int) -> bool:
	var taste: int = s.campaign.taste
	return (taste < C.MATCHES.size() and item in C.SHELVES.bath
		and item - C.DRINK in C.MATCHES[taste] and count(s, item) > 0)


static func can_serve(s: RefCounted, index: int) -> bool:
	var p: Dictionary = s.campaign
	if index != p.river_orders or index >= C.RIVER_ORDERS.size():
		return false
	var pair: Array = C.RIVER_ORDERS[index]
	return pair[0] in [p.left, p.right] and pair[1] in [p.left, p.right]


static func act(s: RefCounted, action: String, item: int) -> bool:
	var p: Dictionary = s.campaign
	match s.stage:
		"station":
			if action != "topic" or item not in [0, 1] or item == p.topic:
				return false
			p.topic = item
		"bath":
			if action != "recommend" or not can_recommend(s, item):
				return false
			p.taste += 1
		"market":
			if action != "order" or item not in [0, 1] or p.tickets >= 3 or p.order >= 0:
				return false
			p.order = item
			# 주문을 받을 때만 이전 주문의 보유분을 적용한다. 같은 주문의 첫 구매는 제외한다.
			if reuses_slice(s, item):
				p.slices = 1
		"river":
			if action in ["left", "right"]:
				if item not in C.SHELVES.river or count(s, item) == 0 or p[action] == item:
					return false
				p[action] = item
			elif action == "serve" and can_serve(s, item):
				p.river_orders += 1
				s.money += 500
				s.stats.gold_facility += 500
			else:
				return false
		"toys", "festival":
			if action == "finish":
				if s.stage != "festival" or item != C.SOUVENIR or p.display != 15 or p.ending:
					return false
				p.ending = 1
				return true
			if item not in C.SHELVES[s.stage] or item == C.SOUVENIR:
				return false
			if action == "exchange":
				if count(s, item) != 0 or count(s, item ^ 1) < 3:
					return false
				p.traded |= 1 << ((item ^ 1) - 6)
				_add(s, item)
			elif action == "place":
				var bit := 1 << ((item - 6) >> 1)
				if count(s, item) == 0 or p.display & bit:
					return false
				p.display |= bit
				if item % 2:
					p.variants |= bit
				if p.display == 15:
					_add(s, C.SOUVENIR)
			else:
				return false
		_:
			return false
	return true
