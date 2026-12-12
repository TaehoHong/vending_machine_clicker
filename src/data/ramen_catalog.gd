extends RefCounted

const GOLD := "gold_ramen"
const SPICY_SECONDS := 8.0

# 순서는 진열 순서다. 저장에서는 아래 문자열 키를 사용한다.
const DATA := [
	["egg_chicken", "계란 치킨", "수색 성공 골드 +2 · 최대 +10", 5, 0],
	["seafood", "해물", "꽝 다음 수색 필요 클릭 −1 · 최대 −3", 3, 0],
	["hot_kimchi", "매운 김치", "3연속 성공 보너스 +20% · 최대 +60%", 3, 5],
	["tempura_udon", "튀김우동", "손님 방문 간격 −2%p · 최대 −10%", 5, 8],
	["yakisoba", "야키소바", "손님 2개 구매 확률 +3%p · 최대 15%", 5, 10],
	["curry", "카레", "상품 1개 매출 +4%p · 최대 +20%", 5, 12],
	["cheese", "치즈볶음면", "5개 판매마다 개당 매출의 50% · 최대 150%", 3, 15],
	["extra_hot", "초매운 대컵", "획득 시 8초간 수색 필요 클릭 절반", 1, 10],
	[GOLD, "골드 라면", "최초 획득 시 역 앞 가판대 해금", 1, 30],
]


const SHEET_X := [0, 405, 870, 1265]
const SHEET_Y := [0, 410, 795, 1243]


static func texture(index: int) -> AtlasTexture:
	var column := index % 3
	@warning_ignore("integer_division")
	var row := index / 3
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/parking/cups.png")
	atlas.filter_clip = true
	atlas.region = Rect2(
		SHEET_X[column], SHEET_Y[row], SHEET_X[column + 1] - SHEET_X[column],
		SHEET_Y[row + 1] - SHEET_Y[row]
	)
	return atlas
