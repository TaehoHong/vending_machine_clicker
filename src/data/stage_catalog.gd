extends RefCounted

const IDS := ["alley", "parking", "station", "bath", "market", "river", "toys", "festival"]
const NAMES := ["첫 골목", "주차장", "역 앞 가판대", "동네 목욕탕", "야시장", "강변 휴게소", "완구점", "축제장"]
const CATEGORIES := ["음료", "컵라면", "잡지", "피자", "피규어"]
const TASTES := ["달지 않은 음료", "시원한 탄산", "과일 음료"]
const MATCHES := [[0, 1, 9], [6, 8, 10, 13], [4, 5, 11, 12]]
const VISITORS := ["등산객", "자전거 손님"]
const RIVER_ORDERS := [[40, 3], [40, 41], [41, 2], [2, 4], [4, 5], [5, 3]]
const ORDERS_PER_GROUP := 3
const THEMES := ["음료병", "라면 그릇", "잡지", "피자 조각"]
const ORDERS := [[[2, 3], [3, 3]], [[2, 2], [3, 4]], [[3, 3], [4, 5]]]
const ITEMS := [
	"동전 명소", "자판기 상권", "마르게리타", "페퍼로니", "콘치즈", "바질",
	"물", "녹차", "계란 치킨", "해물", "동전 명소", "자판기 상권", "마르게리타", "페퍼로니",
	"축제 기념 피규어"
]
# 저장용 상품 번호. 기존 음료·컵라면은 원래 카탈로그 순서를 따른다.
const DRINK := 20
const RAMEN := 40
const SOUVENIR := 14
const SHELVES := {
	"station": [0, 1],
	"bath": [20, 21, 26, 28, 24, 25, 29, 30, 31, 32, 33],
	"market": [2, 3, 4, 5],
	"river": [40, 41, 2, 3, 4, 5],
	"toys": [6, 7, 8, 9],
	"festival": [10, 11, 12, 13, 14],
}


static func category(item: int) -> int:
	if item >= RAMEN:
		return 1
	if item >= DRINK:
		return 0
	if item < 2:
		return 2
	return 3 if item < 6 else 4


static func item_name(item: int) -> String:
	if item >= RAMEN:
		return preload("res://src/data/ramen_catalog.gd").DATA[item - RAMEN][1]
	if item >= DRINK:
		return preload("res://src/data/drink_catalog.gd").DATA[item - DRINK].name
	return ITEMS[item]


static func texture(item: int, place: String = "") -> Texture2D:
	var slot: int = SHELVES[place].find(item) if place in ["bath", "river"] else -1
	if slot < 0 and item >= RAMEN:
		return preload("res://src/data/ramen_catalog.gd").texture(item - RAMEN)
	if slot < 0 and item >= DRINK:
		return load(preload("res://src/data/drink_catalog.gd").DATA[item - DRINK].asset)
	var atlas := AtlasTexture.new()
	if slot >= 0:
		# 지역 포장은 진열 순서대로 음료 두 줄, 강변 메뉴 한 줄이다.
		atlas.atlas = preload("res://assets/stages/local_goods.png")
		var x := 176 + 284 * (slot % 6)
		if place == "river":
			atlas.region = Rect2(x - 130, 594, 260, 280)
		else:
			atlas.region = Rect2(x - 90, 10 if slot < 6 else 300, 180, 280)
	else:
		atlas.atlas = preload("res://assets/stages/items.png")
		var cell := atlas.atlas.get_size() / 4
		atlas.region = Rect2(Vector2(item % 4, item >> 2) * cell, cell)
	atlas.filter_clip = true
	return atlas
