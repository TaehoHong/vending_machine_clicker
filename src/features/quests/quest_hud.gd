extends Control

signal claim_requested(quest_id: String)

const STAGES = preload("res://src/data/stage_catalog.gd")
const STAMP = preload("res://src/shared/ui/icons/stamp.svg")
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const GOLD = preload("res://src/shared/ui/icons/coin_gold.svg")
const CAN = preload("res://src/shared/ui/icons/can_icon.svg")
const BOTTLE = preload("res://src/shared/ui/icons/hud_buttons/icons/bottle.svg")

var session: RefCounted
var claim_button: Button
var current_id: String = ""
var _bonus_drink: String = ""
var _bonus_amount: int = 0
var _last_seconds := -1
var _target_place := ""
var _target_icon: Texture2D

@onready var icon: TextureRect = $Row/Gold
@onready var goal: Label = $Row/Goal
@onready var count: Label = $Row/Count
@onready var claim: Control = $Row/Claim
@onready var claim_text: Label = $Row/Claim/Label


func setup(game_session: RefCounted) -> void:
	session = game_session
	claim_button = DESIGN.action($Row, "Action / Claim", _request_claim)
	refresh()


func _request_claim() -> void:
	if not current_id.is_empty() and not claim_button.disabled:
		claim_requested.emit(current_id)


func set_purchase_bonus(drink_name: String, amount: int) -> void:
	_bonus_drink = drink_name
	_bonus_amount = amount


func refresh() -> void:
	var quest: Dictionary = {}
	current_id = ""
	for id: String in session.quest_ids():
		quest = session.quest_status(id)
		if not quest.claimed:
			current_id = id
			break
	_last_seconds = ceili(session.spicy_remaining)
	var has_quest := not current_id.is_empty()
	if not has_quest and session.stage != "alley":
		_stage_goal()
		return
	var ready: bool = has_quest and quest.ready
	claim.visible = ready
	claim_button.disabled = not ready
	count.visible = has_quest
	icon.visible = has_quest
	if has_quest:
		icon.texture = _goal_icon(current_id)
		goal.text = tr(quest.title)
		if quest.resource == "stamp":
			goal.text = goal.text % quest.reward
		count.text = "%d/%d" % [quest.progress, quest.target]
		_fit_row()
		if ready:
			var has_reward: bool = quest.reward > 0
			claim_text.text = tr("받기") if has_reward else tr("다음")
			claim_text.position.x = 2.0
			DESIGN.fit_text(claim_text, claim.size.x - 4, 14)
			claim_button.accessibility_name = (
				tr("%s 보상 받기") if has_reward else tr("%s 다음")
			) % goal.text
	else:
		var hint: String = session.practice_hint()
		goal.text = tr(hint) if not hint.is_empty() else ""
		if hint == session.QUESTS.BONUS_SEARCH_HINT and _bonus_amount > 0:
			goal.text = tr("%s · 발견 골드 +%d · 다시 수색") % [tr(_bonus_drink), _bonus_amount]
		goal.offset_left = 12.0
		DESIGN.fit_text(goal, 280, 16)
		_set_width(size.x)
	visible = not goal.text.is_empty()


func refresh_timer() -> void:
	if _last_seconds != ceili(session.spicy_remaining):
		refresh()


func _stage_goal() -> void:
	visible = true
	claim.hide()
	claim_button.disabled = true
	icon.show()
	count.show()
	var place: String = session.stage
	var slot: int = session.ROUTE.GOLD_SLOT
	var target: int = session.stage_cost(slot)
	icon.texture = STAMP
	count.text = "0/1"
	if not session.stage_can_buy():
		goal.text = tr("상품 해금")
	elif _last_seconds > 0:
		goal.text = tr("매운맛 피버 %d초") % _last_seconds
		count.hide()
	elif session.stage_complete() or STAGES.IDS.find(place) < session.legacy_reached:
		hide()
		return
	elif session.stage_visible(slot):
		var item := STAGES.item_at(place, slot)
		if _target_place != place:
			_target_place = place
			_target_icon = STAGES.texture(item, place)
		icon.texture = _target_icon
		goal.text = tr("%s 획득") % tr(STAGES.item_name(item))
		if place == "parking" and session.stage_chance() == 1.0:
			goal.text = tr("골드 라면 확정")
	elif (
		session.unlocked_ramen.is_empty() if place == "parking"
		else session.stage_opened.get(place, []).is_empty()
	):
		var category := tr("컵라면") if place == "parking" else tr(
			STAGES.CATEGORIES[STAGES.category(STAGES.SHELVES[place][0])]
		)
		goal.text = tr("상품 해금") if place == "river" else tr("%s 해금") % category
	else:
		goal.text = tr("황금 해금")
		count.text = "%d/%d" % [mini(session.stage_material(), target), target]
	_fit_row()


func _fit_row() -> void:
	var counter := count.get_minimum_size().x if count.visible else 0.0
	var title := goal.get_theme_font("font").get_string_size(
		goal.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20
	).x
	var width := size.x if claim.visible else clampf(72 + title + counter, 224, size.x)
	_set_width(width)
	count.size.x = counter
	count.position.x = (claim.position.x - 8 if claim.visible else width - 14) - counter
	goal.position.x = 44
	DESIGN.fit_text(goal, count.position.x - 52, 20)


func _set_width(width: float) -> void:
	$Row.position.x = size.x - width
	$Row.size.x = width
	$Row/Surface.size.x = width


func _goal_icon(id: String) -> Texture2D:
	match id:
		"rescue_stamp":
			return STAMP
		"can", "rescue_can":
			return CAN
		"first_purchase", "first_unlock":
			return BOTTLE
		_:
			return GOLD


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(claim_button):
		refresh()
