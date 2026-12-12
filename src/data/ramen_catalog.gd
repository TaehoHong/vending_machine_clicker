extends RefCounted

const GOLD := "gold_ramen"
const SPICY_SECONDS := 8.0

# 과거 자동 해금과 시트의 인덱스를 바꾸지 않고 진열 순서만 분리한다.
const ORDER: Array[int] = [0, 1, 9, 2, 3, 4, 5, 6, 10, 11, 12, 13, 8, 7, 14]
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
	["miso_butter", "된장 버터", "수색 성공 골드 +5 · 최대 +50", 10, 8],
	["tofu_soba", "유부 소바", "매운맛 피버 +1초 · 최대 18초", 10, 12],
	["tantan", "탄탄면", "펀치 피버 +1초 · 최대 15초", 10, 15],
	["salt", "소금 라면", "3개마다 수색 클릭 −1 · 최대 −2회", 6, 15],
	["tonkotsu", "돈코츠", "골드 2배 확률 +2%p · 최대 +20%p", 10, 20],
	["garlic_soy", "마늘 간장", "획득 시 펀치 피버 발동", 1, 15],
]


const SHEET_X := [0, 405, 870, 1265]
const SHEET_Y := [0, 410, 795, 1243]


static func texture(index: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.filter_clip = true
	if index >= 9:
		atlas.atlas = load("res://assets/parking/extra_cups.svg")
		atlas.region = Rect2((index - 9) * 96, 0, 96, 96)
		return atlas
	var column := index % 3
	@warning_ignore("integer_division")
	var row := index / 3
	atlas.atlas = load("res://assets/parking/cups.png")
	atlas.region = Rect2(
		SHEET_X[column], SHEET_Y[row], SHEET_X[column + 1] - SHEET_X[column],
		SHEET_Y[row + 1] - SHEET_Y[row]
	)
	return atlas
