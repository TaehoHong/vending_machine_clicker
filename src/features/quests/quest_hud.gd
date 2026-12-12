extends Control

signal claim_requested(quest_id: String)

const DESIGN = preload("res://src/shared/ui/design_view.gd")
const GOLD = preload("res://src/shared/ui/icons/coin_gold.svg")
const CAN = preload("res://src/shared/ui/icons/can_icon.svg")
const BOTTLE = preload("res://src/shared/ui/icons/hud_buttons/icons/bottle.svg")

var session: RefCounted
var claim_button: Button
var current_id: String = ""
var _bonus_drink: String = ""
var _bonus_amount: int = 0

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
	var has_quest := not current_id.is_empty()
	var ready: bool = has_quest and quest.ready
	claim.visible = ready
	claim_button.disabled = not ready
	count.visible = has_quest
	icon.visible = has_quest
	goal.theme_type_variation = &"InfoTitle" if has_quest else &"InfoBody"
	if has_quest:
		$Row.position = Vector2.ZERO
		$Row/Surface.size.x = $Row.size.x
		icon.texture = _goal_icon(current_id)
		goal.text = tr(quest.title)
		if quest.resource == "stamp":
			goal.text = goal.text % quest.reward
		count.text = "%d/%d" % [quest.progress, quest.target]
		count.size.x = count.get_minimum_size().x
		count.position.x = (220.0 if ready else 296.0) - count.size.x
		goal.offset_left = 40.0
		DESIGN.fit_text(goal, count.offset_left - goal.offset_left - 4, 16)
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
		var text_width := goal.get_theme_font("font").get_string_size(
			goal.text, HORIZONTAL_ALIGNMENT_LEFT, -1, goal.get_theme_font_size("font_size")
		).x
		var width := minf(goal.size.x, ceilf(text_width)) + 2 * goal.offset_left
		$Row/Surface.size.x = width
		# 바닥의 수색 영역과 시설 빈캔 사이에 안내만 붙이고 실제 입력은 통과시킨다.
		$Row.position = Vector2(-96 - roundf(width / 2), 532)
	visible = not goal.text.is_empty()


func _goal_icon(id: String) -> Texture2D:
	match id:
		"rescue_stamp":
			return session.RAMEN.texture(0)
		"can", "rescue_can":
			return CAN
		"first_purchase", "first_unlock":
			return BOTTLE
		_:
			return GOLD


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(claim_button):
		refresh()
