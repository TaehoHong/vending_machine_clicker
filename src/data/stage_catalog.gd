extends RefCounted

const IDS := ["alley", "parking", "station", "bath", "market", "river", "toys", "festival"]
const NAMES := ["첫 골목", "주차장", "역 앞 가판대", "동네 목욕탕", "야시장", "강변 휴게소", "완구점", "축제장"]
const CATEGORIES := ["음료", "컵라면", "잡지", "피자", "피규어"]
const DRINK_ORDER: Array[int] = [0, 1, 9, 2, 4, 10, 11, 8, 12, 5, 3, 13, 7, 6, 14]
const ITEMS := [
	"동전 명소", "자판기 상권", "마르게리타", "페퍼로니", "콘치즈", "바질",
	"물병 목각", "녹차병 목각", "계란 치킨 모형", "해물 컵 모형",
	"동전 명소 미니북", "상권 미니북", "마르게리타 장식", "페퍼로니 장식", "축제 기념 피규어",
]
# 저장용 상품 번호. 기존 음료·컵라면은 원래 카탈로그 순서를 따른다.
const DRINK := 20
const RAMEN := 40
const SOUVENIR := 14
const EXTRA := 100
# 추가 상품은 저장 ID 순서대로 extra_goods.svg에 배치한다.
const EXTRA_NAMES := [
	"지하철 산책", "강변 시장", "공원 지도", "빨간 버스", "골목 서점", "축구 주간",
	"빗속의 런던", "록 클럽", "심야 열차", "시계탑 특집", "황금 창간호", "거리 공연", "더비 특집",
	"식혜", "바나나 우유", "황금 유자차", "커피 우유",
	"마리나라", "버섯", "올리브", "멸치", "프로슈토", "가지", "네 가지 치즈", "루콜라",
	"황금 화덕 피자", "디아볼라", "살시차",
	"감자 수프면", "버섯 크림면", "라클렛 피자", "뢰스티 피자", "치즈 수프면", "허브 버터면",
	"황금 퐁뒤 피자", "칠리 피자", "후추 수프면",
	"목마", "꼬마 기차", "태엽 오리", "나무 곰", "회전목마", "굴뚝 청소부",
	"호두까기 인형", "시계 장인", "황금 기관차", "팽이", "북 치는 인형",
	"꽃 수레", "기타 연주자", "종이 등불", "당나귀", "색종이 깃발", "골목 악사",
	"계단집", "종탑", "꽃 장식 모자", "춤추는 인형",
]
const SHELVES := {
	"station": [0, 1, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112],
	"bath": [20, 21, 29, 113, 24, 30, 31, 28, 32, 25, 114, 33, 115, 26, 116],
	"market": [2, 3, 117, 118, 4, 119, 120, 121, 122, 123, 124, 5, 125, 126, 127],
	"river": [40, 41, 128, 129, 2, 3, 4, 5, 130, 131, 132, 133, 134, 135, 136],
	"toys": [6, 7, 137, 138, 8, 9, 139, 140, 141, 142, 143, 144, 145, 146, 147],
	"festival": [10, 11, 148, 149, 12, 13, 150, 151, 152, 153, 154, 155, 14, 156, 157],
}
# local_goods.png의 기존 포장 위치는 진열 순서와 무관하다.
const LOCAL_ART := {
	"bath": [20, 21, 26, 28, 24, 25, 29, 30, 31, 32, 33],
	"river": [40, 41, 2, 3, 4, 5],
}


static func item_at(place: String, slot: int) -> int:
	match place:
		"alley": return DRINK + DRINK_ORDER[slot]
		"parking": return RAMEN + preload("res://src/data/ramen_catalog.gd").ORDER[slot]
	return SHELVES[place][slot]


static func category(item: int) -> int:
	if item >= EXTRA:
		if item in SHELVES.station:
			return 2
		if item in SHELVES.bath:
			return 0
		if item in SHELVES.river:
			return 1 if item in [128, 129, 132, 133, 136] else 3
		return 3 if item in SHELVES.market else 4
	if item >= RAMEN:
		return 1
	if item >= DRINK:
		return 0
	if item < 2:
		return 2
	return 3 if item < 6 else 4


static func item_name(item: int) -> String:
	if item >= EXTRA:
		return EXTRA_NAMES[item - EXTRA]
	if item >= RAMEN:
		return preload("res://src/data/ramen_catalog.gd").DATA[item - RAMEN][1]
	if item >= DRINK:
		return preload("res://src/data/drink_catalog.gd").DATA[item - DRINK].name
	return ITEMS[item]


static func texture(item: int, place: String = "") -> Texture2D:
	if item >= EXTRA:
		var cell_id := item - EXTRA
		var extra := AtlasTexture.new()
		extra.atlas = load("res://assets/stages/extra_goods.svg")
		extra.region = Rect2((cell_id % 10) * 96, floori(cell_id / 10.0) * 96, 96, 96)
		extra.filter_clip = true
		return extra
	var slot: int = LOCAL_ART[place].find(item) if place in LOCAL_ART else -1
	if slot < 0 and item >= RAMEN:
		return preload("res://src/data/ramen_catalog.gd").texture(item - RAMEN)
	if slot < 0 and item >= DRINK:
		return load(preload("res://src/data/drink_catalog.gd").DATA[item - DRINK].asset)
	var atlas := AtlasTexture.new()
	if slot >= 0:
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
