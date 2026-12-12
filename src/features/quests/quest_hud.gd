extends Control

signal claim_requested(quest_id: String)

const STAGES = preload("res://src/data/stage_catalog.gd")
const AMOUNTS = preload("res://src/shared/formatting/amount_format.gd")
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
var _items: Array[TextureRect] = []

@onready var icon: TextureRect = $Row/Gold
@onready var goal: Label = $Row/Goal
@onready var count: Label = $Row/Count
@onready var claim: Control = $Row/Claim
@onready var claim_text: Label = $Row/Claim/Label


func setup(game_session: RefCounted) -> void:
	session = game_session
	$Row/Surface.draw.connect(_draw_empty_slots)
	for i in 5:
		var item := TextureRect.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		$Row.add_child(item)
		_items.append(item)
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
	for item in _items:
		item.hide()
	$Row/Surface.queue_redraw()
	var has_quest := not current_id.is_empty()
	if not has_quest and session.stage != "alley":
		_stage_goal()
		return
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
		$Row/Surface.size.x = $Row.size.x
		$Row.position = Vector2.ZERO
	visible = not goal.text.is_empty()


func refresh_timer() -> void:
	if _last_seconds != ceili(session.spicy_remaining):
		refresh()


func _stage_goal() -> void:
	visible = true
	claim.hide()
	claim_button.disabled = true
	$Row.position = Vector2.ZERO
	$Row/Surface.size.x = $Row.size.x
	icon.show()
	goal.theme_type_variation = &"InfoTitle"
	goal.offset_left = 40
	count.show()
	var place: String = session.stage
	var p: Dictionary = session.campaign
	var done: int = session.ROUTE.progress(session, place)
	var target: int = session.ROUTE.goal(place)
	count.text = "%d/%d" % [done, target]
	var width := 208
	var products: Array = []
	match place:
		"parking":
			icon.texture = session.RAMEN.texture(0)
			goal.text = tr("주문 도장 %d").replace("%d", "").strip_edges()
			count.text = str(session.ramen_stamps)
			if not session.station_unlocked() and session.gold_ramen_chance() == 1.0:
				goal.text = tr("골드 라면 확정")
			if _last_seconds > 0:
				goal.text += " · " + tr("매운맛 피버 %d초") % _last_seconds
		"station":
			icon.texture = STAGES.texture(p.topic)
			goal.text = tr("잡지 발행")
			var notes: int = p.search_notes if p.topic == 0 else p.sale_notes
			count.text = "%s/%s    %d/%d" % [
				AMOUNTS.format_amount(notes), AMOUNTS.format_amount(session.ROUTE.NOTES[p.topic]),
				done, target
			]
		"bath":
			icon.texture = BOTTLE
			goal.text = tr(STAGES.TASTES[done]) if done < target else tr("목표 달성")
		"market", "river":
			icon.texture = preload("res://src/shared/ui/icons/hud_buttons/icons/map.svg")
			goal.text = tr("주문 완성")
			if done < target:
				if place == "market":
					products = session.ROUTE.order(session)
					if products.is_empty():
						goal.text = tr("주문표")
				else:
					products = STAGES.RIVER_ORDERS[done]
					goal.text = tr(STAGES.VISITORS[floori(float(done) / STAGES.ORDERS_PER_GROUP)])
		"toys", "festival":
			icon.texture = STAGES.texture(6 if place == "toys" else 10)
			goal.text = tr("피규어 진열")
			for i in mini(target, 4):
				if p.display & (1 << i):
					products.append(6 + 2 * i + ((p.variants >> i) & 1))
			if p.ending and place == "festival":
				products.append(STAGES.SOUVENIR)
			while products.size() < target:
				products.append(-1)
	count.size.x = count.get_minimum_size().x
	count.position.x = 292 - count.size.x
	var step := 23 if products.size() > 2 else 34
	for i in products.size():
		var image := _items[i]
		var item: int = products[i]
		image.position = Vector2(249 - (products.size() - i) * step, 22 - step * 0.5)
		image.size = Vector2(step, step)
		image.texture = STAGES.texture(item, place) if item >= 0 else null
		image.modulate.a = 0.4 if (place == "market" and i < p.slices
			or place == "river" and item in [p.left, p.right]) else 1.0
		image.show()
	if not products.is_empty():
		width = int(_items[0].position.x) - 44
	DESIGN.fit_text(goal, minf(width, count.position.x - 44), 16)


func _draw_empty_slots() -> void:
	for image in _items:
		if image.visible and not image.texture:
			var bounds := Rect2(image.position + Vector2(3, image.size.y * 0.5 + 4), Vector2(17, 4))
			$Row/Surface.draw_rect(bounds, Color(goal.get_theme_color("font_color"), 0.45))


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
