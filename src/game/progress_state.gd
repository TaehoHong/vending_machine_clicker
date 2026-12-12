extends RefCounted

# 진행은 게임 세션 한 곳에서 소유한다. 화면은 이 객체를 복제해 원장으로 쓰지 않는다.
var money: int = 0
var click_stack: int = 0
var quest_clicks: int = 0
var quest_reward_claimed: bool = false
var can_quest_reward_claimed: bool = false
var legacy_quests: bool = false
var tutorial_step: int = 0
var second_purchase_reward_pending: bool = false
var bonus_search_practiced: bool = false
var fever_search_practiced: bool = false
var parking_acknowledged: bool = false
var stage: String = "alley"
const STAGES = preload("res://src/data/stage_catalog.gd")
const ROUTE = preload("res://src/game/progression/stage_rules.gd")
var campaign: Dictionary = ROUTE.DEFAULT.duplicate()
var stage_items: Dictionary = {}
var stage_buys: Dictionary = {}
var stage_spent: Dictionary = {}
var stage_stamps: Dictionary = {}
var stage_opened: Dictionary = {}
var stage_clicks: Dictionary = {}
var legacy_reached: int = 0
var stage_confirmed: Dictionary = {}
var ramen_stamps: int = 0
var unlocked_ramen: Array[String] = []
var ramen_counts: Dictionary = {}
var ramen_purchases: int = 0
var parking_clicks: int = 0
var parking_streak: int = 0
var parking_after_miss: bool = false
var parking_sale_remainder: int = 0
var spicy_remaining: float = 0.0
# 옛 저장에 현재 보유량만 남은 재료도 소비 후 누적 수량에서 빠지지 않게 한다.
var earlier_cans: int = 0
const INITIAL_STATS: Dictionary = {
	"partial": false, "play_seconds": 0.0,
	"gold_search": 0, "gold_punch": 0, "gold_quest": 0, "gold_facility": 0,
	"spent_products": 0, "spent_ramen": 0, "spent_upgrades": 0,
	"search_clicks": 0, "search_results": 0, "search_wins": 0, "search_best": 0,
	"punch_hits": 0, "punch_wins": 0, "punch_best": 0,
	"manual_cans": 0, "auto_cans": 0, "spent_cans": 0, "quest_cans": 0,
}
var stats: Dictionary = INITIAL_STATS.duplicate()
var drinks: int = 0
var purchase_count: int = 0
var water_count: int = 0
var green_tea_count: int = 0
var ion_count: int = 0
var ion_unlocked: bool = false
var extra_counts: Dictionary = {}
var unlocked_drinks: Array[int] = []
var last_drink: int = 0
var cans: int = 0
var machine_level: int = 0
# 결제·지급은 완료됐으며 배출 연출만 남은 결과다. 저장 원장과 구분한다.
var pending_purchases: Dictionary = {}
var inserting_coin: bool:
	get:
		return not pending_purchases.is_empty()
var search_fever_remaining: float = 0.0
var search_fever_total: float = 10.0
var queued_search_fevers: int = 0
var queued_punch_fevers: int = 0
var punch_purchase_delay: float = 0.0
var search_fever_pending: bool:
	get:
		return queued_search_fevers > 0 or pending_purchases.values().has(6)
var punch_fever_remaining: float = 0.0
var punch_fever_total: float = 5.0
var punch_fever_pending: bool:
	get:
		return queued_punch_fevers > 0 or pending_purchases.values().has(14)

var facilities: Dictionary = {
	"alley": preload("res://src/game/automation/facility_rules.gd").DEFAULT.duplicate(true),
}
