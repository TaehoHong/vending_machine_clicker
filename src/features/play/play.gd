extends Control

signal save_requested
signal quit_requested

const SESSION = preload("res://src/game/game_session.gd")
const AMOUNTS = preload("res://src/shared/formatting/amount_format.gd")
const DRINK_DATA = preload("res://src/data/drink_catalog.gd").DATA
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const COIN_INSERT_FX = preload("res://src/features/play/effects/coin_insert_fx.gd")
const DRINK_DISPENSE_FX = preload("res://src/features/play/effects/drink_dispense_fx.gd")
const PARKING_VIEW = preload("res://src/features/play/parking_view.gd")
const STAGE_VIEW = preload("res://src/features/play/stage_view.gd")
const CONTROLS = preload("res://src/features/play/effects/machine_controls_art.gd")
const MACHINE_HOME := Vector2(417, 133)
const STAGES = preload("res://src/data/stage_catalog.gd")
const PURCHASE_COMPLETION: float = 2.34
const FEVER_COIN_SCALE: float = 2.5
const BACKPACK_CLOSED = preload("res://src/shared/ui/icons/backpack_closed.png")
const BACKPACK_OPEN = preload("res://src/shared/ui/icons/backpack_open.png")
const FACILITIES_MACHINE = preload("res://src/shared/ui/icons/facilities_machine.png")
const BACKPACK_CLOSED_REGION := Rect2(229, 88, 866, 1004)
const BACKPACK_OPEN_REGION := Rect2(121, 19, 1046, 1242)
const FACILITIES_MACHINE_REGION := Rect2(128, 108, 872, 1174)
const NAVIGATION_ICON_SIZE := Vector2(72, 72)
const BACKPACK_POSITION := Vector2(24, 560)
const FACILITIES_POSITION := Vector2(112, 560)

var session: SESSION = SESSION.new()
var last_save_error: Error = OK

var _purchase_effects: Dictionary = {}
var _last_purchase_receipt: DRINK_DISPENSE_FX
var display_products: Dictionary[int, Control] = {}
var display_shadows: Dictionary[int, Control] = {}
var facilities_screen: Control
var facility_world: Control
var ability_toast: Control
var wallet_tooltip: Control
var ability_receipt_tween: Tween
var backpack_icon: TextureRect
var backpack_closed_art: AtlasTexture
var backpack_open_art: AtlasTexture
var search_glow_tween: Tween
var search_hint: Control
var search_fever_fx: Control
var punch_fever_fx: Control
var punch_button: Button
var machine_home := Vector2.ZERO
var machine_hit_tween: Tween
var last_punch_point := Vector2.ZERO
var punch_coin_phase: float = 0.0
var parking_view: PARKING_VIEW
var parking_catalog: Control
var stage_button: Button
var next_button: Button
var local_view: STAGE_VIEW
var collection := Control.new()
var alley_background: Texture2D

@onready var controls: CONTROLS = $VendingMachine/ControlsArt
@onready var world_background: TextureRect = $Design/Shape2/Shape3/Shape4

@onready var money_label: Label = DESIGN.shape($Design, "Amount / 골드 / 숫자")
@onready var price_label: Label = DESIGN.shape($Design, "Amount")
@onready var earn_button: Button = $EarnButton
@onready var search_glow: TextureRect = $SearchGlow
@onready var can_count_label: Label = DESIGN.shape($Design, "Amount / 빈캔 / 숫자")
@onready var info_overlay: ColorRect = $InfoOverlay
@onready var shop_button: Button = $CoinSlotButton
@onready var result_overlay: ColorRect = $ResultOverlay
@onready var result_title: Label = $ResultOverlay/Card/Margin/Contents/DrinkName
@onready var result_art: TextureRect = $ResultOverlay/Card/Margin/Contents/DrinkArt
@onready var result_effect: RichTextLabel = $ResultOverlay/Card/Margin/Contents/Effect
@onready var close_button: Button = $ResultOverlay/Card/Margin/Contents/CloseButton
@onready var feedback_label: Label = $FeedbackLabel
@onready var pause_menu: CanvasLayer = $PauseMenu


func _ready() -> void:
	pause_menu.session = session
	_setup_design()
	$ResultOverlay/Card.add_theme_stylebox_override("panel", get_theme_stylebox("panel", "MenuPanel"))
	_setup_drink_catalog()
	pause_menu.escape_requested.connect(_on_escape_requested)
	$InfoOverlay/Card/SkillTree.close_requested.connect(_on_info_close_pressed)
	ability_toast = preload("res://src/features/play/effects/ability_toast.gd").new()
	ability_toast.name = "AbilityToast"
	add_child(ability_toast)
	move_child(ability_toast, result_overlay.get_index())
	search_hint = preload("res://src/features/play/effects/search_hint.gd").new()
	search_hint.name = "SearchHint"
	add_child(search_hint)
	move_child(search_hint, result_overlay.get_index())
	search_fever_fx = preload("res://src/features/play/effects/search_fever.gd").new()
	search_fever_fx.name = "SearchFeverFX"
	add_child(search_fever_fx)
	move_child(search_fever_fx, result_overlay.get_index())
	punch_fever_fx = preload("res://src/features/play/effects/punch_fever.gd").new()
	punch_fever_fx.name = "PunchFeverFX"
	add_child(punch_fever_fx)
	move_child(punch_fever_fx, result_overlay.get_index())
	punch_button = Button.new()
	punch_button.name = "PunchButton"
	punch_button.accessibility_name = tr("자판기 두드리기")
	punch_button.mouse_default_cursor_shape = Control.CURSOR_CROSS
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		punch_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(punch_button)
	move_child(punch_button, result_overlay.get_index())
	punch_button.pressed.connect(_on_punch_button_pressed)
	punch_button.gui_input.connect(
		func(event: InputEvent) -> void:
			if (
				event is InputEventMouseButton
				and event.pressed
				and event.button_index == MOUSE_BUTTON_LEFT
			):
				last_punch_point = punch_button.position + event.position
	)
	punch_button.hide()
	_setup_coin_slot()
	_setup_search_area()
	resized.connect(_position_coin_slot)
	_setup_facility_world()
	_setup_quests()
	controls.bind_controls(shop_button, earn_button, price_label)
	_setup_parking()
	if session.collect_facility_gold() > 0:
		_save_progress()
	_refresh_ui()


func _process(delta: float) -> void:
	facility_world.advance(delta)
	var blocked: bool = (
		result_overlay.visible or info_overlay.visible or is_instance_valid(facilities_screen)
	)
	search_hint.set("blocked", blocked or session.punch_fever_remaining > 0)
	search_hint.set("fever_active", session.search_fever_remaining > 0)
	var search_was_active: bool = session.search_fever_remaining > 0
	var punch_was_active: bool = session.punch_fever_remaining > 0
	var purchase_was_delayed: bool = session.punch_purchase_delay > 0
	session.advance(delta, blocked)
	if session.stage == "parking":
		$QuestHud.refresh_timer()
	if search_was_active and session.search_fever_remaining == 0:
		_refresh_ui()
	if punch_was_active and session.punch_fever_remaining == 0:
		_restore_machine_position()
		_refresh_ui()
	if purchase_was_delayed and session.punch_purchase_delay == 0:
		_refresh_ui()
	search_fever_fx.set("simultaneous", session.punch_fever_remaining > 0)
	search_fever_fx.call(
		"update_state",
		session.search_fever_remaining,
		session.search_fever_total,
		blocked
	)
	punch_fever_fx.call(
		"update_state", session.punch_fever_remaining, session.punch_fever_total, blocked
	)
	punch_button.visible = session.punch_fever_remaining > 0 and not blocked
	get_node("/root/CursorTheme").call(
		"set_punch_mode", session.punch_fever_remaining > 0 and not blocked
	)


func _start_punch_fever() -> void:
	session.start_punch_fever()
	_process(0)
	_refresh_ui()


func _restore_machine_position() -> void:
	if is_instance_valid(machine_hit_tween):
		machine_hit_tween.kill()
	$VendingMachine.position = machine_home
	$VendingMachine.modulate = Color.WHITE


func _on_punch_button_pressed() -> void:
	if (
		get_tree().paused
		or result_overlay.visible
		or info_overlay.visible or is_instance_valid(facilities_screen)
		or session.punch_fever_remaining <= 0
	):
		return
	if not punch_button.get_rect().has_point(last_punch_point):
		last_punch_point = get_local_mouse_position()
		if not punch_button.get_rect().has_point(last_punch_point):
			last_punch_point = punch_button.get_rect().get_center()
	$PunchHit.play()
	punch_fever_fx.call("add_hit", last_punch_point)
	_restore_machine_position()
	machine_hit_tween = $VendingMachine.create_tween()
	machine_hit_tween.tween_property(
		$VendingMachine, "position", machine_home + (
			Vector2.ZERO if get_node("/root/Preferences").values.reduce_motion
			else Vector2(randf_range(-7, 7), -4)
		), 0.035
	)
	machine_hit_tween.parallel().tween_property(
		$VendingMachine, "modulate", Color(1.45, 1.3, 1.2), 0.035
	)
	machine_hit_tween.tween_property(
		$VendingMachine, "position", machine_home + Vector2(randf_range(-4, 4), 2), 0.045
	)
	machine_hit_tween.tween_property($VendingMachine, "position", machine_home, 0.08)
	machine_hit_tween.parallel().tween_property($VendingMachine, "modulate", Color.WHITE, 0.08)
	var earned: int = session.punch()
	if earned == 0:
		$MissResult.play()
		_show_empty_search()
	else:
		_show_coin_reward(earned)
	_finish_action("")


func _start_search_fever() -> void:
	session.start_search_fever()
	_refresh_ui()


func _on_earn_button_pressed() -> void:
	if session.punch_fever_remaining > 0:
		_on_punch_button_pressed()
		return
	if (
		get_tree().paused
		or result_overlay.visible
		or info_overlay.visible or is_instance_valid(facilities_screen)
	):
		return
	$SearchClick.play()
	var earned: int = session.search()
	var point := _search_feedback_point()
	var progress := _search_progress() if earned < 0 else 1.0
	search_hint.call("notify_search_click", get_global_transform() * point, progress, earned > 0)
	if earned < 0:
		_refresh_ui()
		return
	if earned == 0:
		$MissResult.play()
		_show_empty_search()
	else:
		$SearchCoin.play()
		_show_coin_reward(earned, point)
	_finish_action("")


func _search_feedback_point() -> Vector2:
	var point := get_local_mouse_position()
	if not earn_button.get_rect().has_point(point):
		point = earn_button.get_rect().get_center()
	var x := clampf(
		point.x,
		search_glow.position.x + search_glow.size.x * 0.23,
		search_glow.position.x + search_glow.size.x * 0.77
	)
	return Vector2(x, search_glow.position.y)


func _show_coin_reward(amount: int, search_point: Vector2 = Vector2.INF) -> void:
	_clear_search_popups("empty_search_popups")
	_show_search_coin(amount, search_point)
	var popup := Label.new()
	popup.name = "CoinRewardPopup"
	popup.text = "+%d" % amount
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.add_theme_font_override("font", preload("res://assets/fonts/Cafe24PROUP.ttf"))
	popup.add_theme_font_size_override("font_size", 28)
	popup.add_theme_color_override("font_color", get_theme_color("font_color", "AccentLabel"))
	popup.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 0.95))
	popup.add_theme_constant_override("outline_size", 6)
	_animate_search_popup(popup, "coin_reward_popups", search_point)


func _show_empty_search() -> void:
	_clear_search_popups("coin_reward_popups")
	_clear_search_popups("search_coin_effects")
	var popup := TextureRect.new()
	popup.name = "EmptySearchPopup"
	popup.texture = preload("res://src/features/play/effects/crying_icon.svg")
	popup.custom_minimum_size = Vector2(42, 42)
	popup.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	popup.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_animate_search_popup(popup, "empty_search_popups")


func _show_search_coin(amount: int, search_point: Vector2 = Vector2.INF) -> void:
	if session.search_fever_remaining <= 0 and session.punch_fever_remaining <= 0:
		_clear_search_popups("search_coin_effects")
	punch_coin_phase = randf()
	var counts: Array[int] = preload("res://src/features/play/effects/search_coin.gd").breakdown(
		amount
	)
	var total: int = counts[0] + counts[1] + counts[2] + counts[3]
	var index: int = 0
	for tier in range(counts.size() - 1, -1, -1):
		for _i in range(counts[tier]):
			_spawn_search_coin(tier, index, total, search_point)
			index += 1


func _spawn_search_coin(tier: int, index: int, total: int, search_point: Vector2) -> void:
	var coin: Control = preload("res://src/features/play/effects/search_coin.gd").new()
	coin.set("tier", tier)
	coin.name = "FoundCoin"
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.size = Vector2(26, 26)
	coin.pivot_offset = coin.size * 0.5
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(coin)
	move_child(coin, result_overlay.get_index())
	coin.add_to_group("search_coin_effects")
	if session.punch_fever_remaining > 0:
		move_child(coin, punch_fever_fx.get_index())
	var lane := float(index) / maxf(1.0, total - 1.0)
	var start := (
		search_glow.position
		+ Vector2(search_glow.size.x * lerpf(0.25, 0.75, lane), 0)
		- coin.size * 0.5
	)
	if session.punch_fever_remaining > 0:
		start = _punch_coin_origin(index, total) - coin.size * 0.5
	elif session.search_fever_remaining <= 0:
		var origin := _search_feedback_point() if search_point == Vector2.INF else search_point
		var offset := lerpf(-23.0, 23.0, lane) if total > 1 else 0.0
		start = origin + Vector2(offset - 8, -4) * search_hint.scale.x - coin.size * 0.5
	coin.position = start
	if session.punch_fever_remaining > 0:
		_animate_punch_coin(coin, start)
		return
	if get_node("/root/Preferences").values.reduce_motion:
		if session.search_fever_remaining > 0:
			coin.scale = Vector2.ONE * FEVER_COIN_SCALE
		coin.position.y -= 44.0 * search_hint.scale.x
		var fade := coin.create_tween()
		fade.tween_interval(0.88)
		fade.tween_property(coin, "modulate:a", 0.0, 0.32)
		fade.tween_callback(coin.queue_free)
		return
	if session.search_fever_remaining > 0:
		_animate_fever_coin(coin, start, index, total)
		return
	var direction := -1.0 if index % 2 == 0 else 1.0
	var distance := 38.0 if total == 1 else randf_range(34.0, 66.0)
	var motion := coin.create_tween()
	motion.tween_method(
		_set_search_coin_pose.bind(coin, start, direction, distance), 0.0, 1.20, 1.20
	)
	motion.tween_callback(coin.queue_free)


func _set_search_coin_pose(
	time: float, coin: Control, start: Vector2, direction: float, distance: float
) -> void:
	var flight := clampf(time / 0.67, 0.0, 1.0)
	var hop := pow(maxf(0.0, sin(PI * flight)), 0.76)
	var offset := Vector2(direction * distance * flight, 8 * flight - 70 * hop)
	coin.position = start + offset * search_hint.scale.x
	coin.scale.x = 0.34 + 0.66 * absf(cos(TAU * flight))
	coin.modulate.a = 1.0 - clampf((time - 1.08) / 0.12, 0.0, 1.0)


func _animate_fever_coin(coin: Control, start: Vector2, index: int, total: int) -> void:
	coin.scale = Vector2.ONE * FEVER_COIN_SCALE
	# 여러 동전은 부채꼴로 분산하고, 한 개일 때도 매번 다른 방향으로 튀긴다.
	var lane := float(index) / float(total - 1) if total > 1 else randf()
	var spread := lerpf(-310.0, 310.0, lane) + randf_range(-35, 35)
	var landing := start + Vector2(spread, randf_range(-90, 45))
	landing.x = clampf(landing.x, 70, maxf(70, size.x - 96))
	landing.y = clampf(landing.y, 100, maxf(100, size.y - 100))
	var height := randf_range(135, 230)
	var lifetime := randf_range(0.95, 1.15)
	var direction := -1.0 if spread < 0 else 1.0
	var motion := coin.create_tween()
	motion.tween_method(
		func(t: float) -> void:
			coin.position = start.lerp(landing, t) + Vector2(0, -4.0 * height * t * (1.0 - t)),
		0.0,
		1.0,
		lifetime
	)
	motion.tween_callback(coin.queue_free)
	var spin := coin.create_tween()
	spin.tween_property(coin, "rotation", direction * TAU * randf_range(1.0, 1.5), lifetime)
	var fade := coin.create_tween()
	fade.tween_interval(lifetime * 0.65)
	fade.tween_property(coin, "modulate:a", 0.0, lifetime * 0.35)


func _punch_coin_origin(index: int, total: int) -> Vector2:
	var rect := punch_button.get_rect().grow(-8)
	var edge := fposmod(punch_coin_phase + float(index) / maxi(1, total), 1.0) * 4
	if edge < 1:
		return rect.position + Vector2(rect.size.x * edge, 0)
	if edge < 2:
		return rect.position + Vector2(rect.size.x, rect.size.y * (edge - 1))
	if edge < 3:
		return rect.end - Vector2(rect.size.x * (edge - 2), 0)
	return rect.position + Vector2(0, rect.size.y * (4 - edge))


func _animate_punch_coin(coin: Control, start: Vector2) -> void:
	coin.scale = Vector2.ONE * FEVER_COIN_SCALE
	var direction := (
		(start + coin.size * 0.5 - punch_button.get_rect().get_center())
		. normalized()
		. rotated(randf_range(-0.25, 0.25))
	)
	var end := start + direction * randf_range(160, 290) + Vector2(0, 55)
	end.x = clampf(end.x, 35, maxf(35, size.x - 61))
	end.y = clampf(end.y, 110, maxf(110, size.y - 55))
	var lifetime := randf_range(0.75, 1.0)
	var arc := randf_range(25, 65)
	var motion := coin.create_tween()
	motion.tween_method(
		func(t: float) -> void: coin.position = start.lerp(end, t) + Vector2(0, -sin(t * PI) * arc),
		0.0,
		1.0,
		lifetime
	)
	motion.tween_callback(coin.queue_free)
	var spin := coin.create_tween()
	spin.tween_property(coin, "rotation", randf_range(-TAU * 2, TAU * 2), lifetime)
	var fade := coin.create_tween()
	fade.tween_interval(lifetime * 0.6)
	fade.tween_property(coin, "modulate:a", 0.0, lifetime * 0.4)


func _clear_search_popups(popup_group: String) -> void:
	for popup in get_tree().get_nodes_in_group(popup_group):
		popup.hide()
		popup.remove_from_group(popup_group)
		popup.queue_free()


func _animate_search_popup(
	popup: Control, popup_group: String, search_point: Vector2 = Vector2.INF
) -> void:
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(popup)
	# 획득 창 뒤에 배치하고 클릭을 가리지 않는다.
	move_child(popup, result_overlay.get_index())
	popup.add_to_group(popup_group)
	popup.size = popup.get_minimum_size()
	popup.pivot_offset = popup.size * 0.5
	var close_to_seam := search_point != Vector2.INF and session.search_fever_remaining <= 0
	var origin := get_local_mouse_position()
	if session.punch_fever_remaining > 0:
		origin = last_punch_point
	elif not earn_button.get_rect().has_point(origin):
		origin = earn_button.get_rect().get_center()
	if close_to_seam:
		popup.position = search_point + Vector2(30, -37) * search_hint.scale.x - popup.size * 0.5
	else:
		var offset := Vector2(randf_range(-36, 36), -randf_range(28, 48))
		popup.position = origin + offset - popup.size * 0.5
	popup.position.x = clampf(popup.position.x, 8, maxf(8, size.x - popup.size.x - 8))
	var fade := popup.create_tween()
	fade.tween_interval(0.3)
	fade.tween_property(popup, "modulate:a", 0.0, 0.65)
	fade.tween_callback(popup.queue_free)
	if get_node("/root/Preferences").values.reduce_motion:
		return
	if close_to_seam:
		_animate_found_amount(popup)
		return
	popup.scale = Vector2(0.55, 0.55)
	var start: Vector2 = popup.position
	var drift: float = randf_range(-24, 24)
	var motion := popup.create_tween()
	(
		motion
		. tween_property(popup, "position", start + Vector2(drift * 0.4, -48), 0.22)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	(
		motion
		. tween_property(popup, "position", start + Vector2(drift, -92), 0.73)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	var bounce := popup.create_tween()
	(
		bounce
		. tween_property(popup, "scale", Vector2(1.2, 1.2), 0.14)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	bounce.tween_property(popup, "scale", Vector2.ONE, 0.12)


func _animate_found_amount(popup: Control) -> void:
	var motion := popup.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var rise := 28.0 * search_hint.scale.x
	motion.tween_property(popup, "position:y", popup.position.y - rise, 0.16)
	motion.parallel().tween_property(popup, "scale", Vector2.ONE * 1.32, 0.10)
	motion.tween_property(popup, "scale", Vector2.ONE, 0.14)
	motion.parallel().tween_property(popup, "position:y", popup.position.y - 1.5 * rise, 0.67)


func _setup_search_area() -> void:
	# 본체와 다리가 빛을 가려, 자판기 안쪽 틈에서 새어 나오도록 배치한다.
	move_child(search_glow, $VendingMachine.get_index())
	# 모든 버튼 상태를 투명하게 두어 배경 위에 클릭 영역만 남긴다.
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		earn_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	search_glow.modulate.a = clampf(
		float(session.click_stack) / session.clicks_required(), 0.0, 1.0
	)
	search_glow.call("set_progress", search_glow.modulate.a)


func _refresh_search_glow() -> void:
	if search_glow_tween and search_glow_tween.is_valid():
		search_glow_tween.kill()
	var brightness := _search_progress()
	if session.search_fever_remaining > 0:
		brightness = maxf(0.35, brightness)
	search_glow.call("set_progress", brightness)
	search_glow_tween = create_tween()
	search_glow_tween.tween_property(search_glow, "modulate:a", brightness, 0.18)


func _search_progress() -> float:
	if session.stage == "parking":
		return clampf(float(session.parking_clicks) / session.parking_clicks_required(), 0, 1)
	return clampf(float(session.click_stack) / session.clicks_required(), 0, 1)


func _claim_quest(quest_id: String) -> void:
	if (
		get_tree().paused or result_overlay.visible or info_overlay.visible
		or is_instance_valid(facilities_screen)
		or quest_id != $QuestHud.current_id
	):
		return
	var quest: Dictionary = session.quest_status(quest_id)
	if not session.claim_quest(quest_id):
		return
	var claim_button: Button = $QuestHud.claim_button
	var origin := claim_button.get_global_rect().get_center()
	_finish_action("")
	if (
		quest_id == "first_purchase" and $QuestHud.current_id == "first_unlock"
		and not session.quest_status("first_unlock").ready and session.cans >= DRINK_DATA[2].cost
	):
		$Navigation/AbilityButton.grab_focus()
	if quest.reward <= 0 or quest.resource == "stamp":
		return
	var effect := preload("res://src/features/quests/reward_fx.gd").new()
	effect.name = "QuestRewardFX"
	effect.z_index = 110
	add_child(effect)
	var icon := "Icon / 빈캔 / 원본 연결" if quest.resource == "can" else "Icon / 골드 / 원본 연결"
	var wallet_icon := DESIGN.shape($Design, icon)
	effect.start(
		origin, wallet_icon, quest.reward,
		get_node("/root/Preferences").values.reduce_motion, quest.resource
	)


func _setup_coin_slot() -> void:
	# 비활성화 상태에도 기본 테마의 사각형이 나타나지 않도록 모두 투명 처리.
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		shop_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _position_coin_slot() -> void:
	var factor := minf(size.x / 1152.0, size.y / 648.0)
	var origin := (size - Vector2(1152, 648) * factor) * 0.5
	DESIGN.fit($Design, size)
	var machine: Control = $VendingMachine
	machine.position = origin + MACHINE_HOME * factor
	machine.scale = Vector2.ONE * factor
	machine_home = machine.position
	punch_button.position = origin + Vector2(449, 175) * factor
	punch_button.size = Vector2(254, 356) * factor
	# 가격창과 투입판을 함께 누를 수 있고 결제 반동 중에도 입력 위치는 고정한다.
	shop_button.position = origin + CONTROLS.PAYMENT.position * factor
	shop_button.size = CONTROLS.PAYMENT.size * factor
	if is_instance_valid(parking_view):
		DESIGN.fit(parking_catalog, size)
		DESIGN.fit(collection, size)
		DESIGN.fit(local_view, size)
		parking_view.position = origin
		parking_view.scale = Vector2.ONE * factor
		var back_x := 754 if session.stage == "alley" else 214
		stage_button.position = origin + Vector2(back_x, 576) * factor
		next_button.position = origin + Vector2(754, 576) * factor
		next_button.scale = Vector2.ONE * factor
		stage_button.scale = Vector2.ONE * factor
	# 투명 여백을 제외한 자판기 높이의 하단 2%부터 수색할 수 있다.
	earn_button.position = origin + Vector2(458.5, 523.54) * factor
	earn_button.size = Vector2(276.48, 82.54) * factor
	search_glow.position = origin + Vector2(458.5, 528) * factor
	search_glow.size = Vector2(276.48, 78) * factor
	search_hint.position = origin + Vector2(575.74, 543) * factor
	search_hint.scale = Vector2.ONE * factor
	search_fever_fx.size = size
	punch_fever_fx.size = size
	ability_toast.position = origin + Vector2(319, 100) * factor
	ability_toast.scale = Vector2.ONE * factor
	if session.stage != "alley":
		ability_toast.position.y -= 22 * factor
	$Navigation.position = Vector2.ZERO
	$Navigation.scale = Vector2.ONE
	$Navigation/AbilityButton.position = origin + BACKPACK_POSITION * factor
	$Navigation/AbilityButton.scale = Vector2.ONE * factor
	$MenuButton.position = origin + Vector2(1086.4, 582.4) * factor
	$MenuButton.scale = Vector2.ONE * factor
	_layout_quests()
	for entry: Dictionary in _purchase_effects.values():
		entry.coin.position = origin
		entry.coin.scale = Vector2.ONE * factor
	_update_purchase_machine()


func _update_purchase_machine() -> void:
	if session.punch_fever_remaining > 0:
		return
	var pose := Vector3(1.0, 1.0, 0.0)
	if not _purchase_effects.is_empty():
		var coin: COIN_INSERT_FX = _purchase_effects[_purchase_effects.keys().back()].coin
		pose = coin.recoil()
		coin.show_shelf = true
		coin.queue_redraw()
	var machine: Control = $VendingMachine
	var relative_scale := Vector2(pose.x, pose.y)
	if session.stage != "alley":
		var cabinet := parking_view.cabinet if session.stage == "parking" else local_view.cabinet
		cabinet.pivot_offset = cabinet.size * Vector2(0.5, 1.0)
		cabinet.scale = relative_scale
		cabinet.rotation = pose.z
		return
	var feet := Vector2(137.6, 398.0)
	var foot_offset := feet - (relative_scale * feet).rotated(pose.z)
	machine.position = machine_home + foot_offset * $Design.scale
	machine.scale = relative_scale * $Design.scale
	machine.rotation = pose.z


func ability_receipt_position() -> Vector2:
	# 열린 백팩의 안쪽 입구가 수납 위치다. 화면 크기에 맞춰 함께 이동한다.
	var mouth := backpack_icon.size * Vector2(0.44, 0.45)
	return (
		get_global_transform().affine_inverse()
		* (backpack_icon.get_global_transform() * mouth)
	)


func _setup_navigation_icon(artwork: Control, texture: Texture2D) -> TextureRect:
	# 원본의 조작 위치와 동작 연결을 재사용하고 평상시에는 아이콘만 보여 준다.
	for child: Control in artwork.get_children():
		child.hide()
	artwork.size = NAVIGATION_ICON_SIZE
	var icon := TextureRect.new()
	icon.name = "NavigationIcon"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = NAVIGATION_ICON_SIZE
	icon.texture = texture
	artwork.add_child(icon)
	return icon



func _fit_navigation_action(button: Button, caption: String) -> void:
	button.position = Vector2.ZERO
	button.size = NAVIGATION_ICON_SIZE
	button.accessibility_name = caption
	button.tooltip_text = caption
	button.add_theme_stylebox_override("focus", button.get_theme_stylebox("focus", "ActionButton"))


func _icon_atlas(image: Texture2D, bounds: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = image
	atlas.region = bounds
	atlas.filter_clip = true
	return atlas


func _set_backpack_open(open: bool) -> void:
	backpack_icon.texture = backpack_open_art if open else backpack_closed_art


func _close_backpack_after_receipt() -> void:
	if _purchase_effects.is_empty():
		_set_backpack_open(false)


func _show_acquired_ability(reduced: bool = false) -> void:
	var button: Button = $Navigation/AbilityButton
	if is_instance_valid(ability_receipt_tween):
		ability_receipt_tween.kill()
	_apply_ability_pulse(1.0, button, reduced)
	ability_receipt_tween = button.create_tween()
	ability_receipt_tween.tween_method(_apply_ability_pulse.bind(button, reduced), 1.0, 0.0, 0.35)
	ability_receipt_tween.tween_callback(_close_backpack_after_receipt)


func _apply_ability_pulse(weight: float, button: Button, reduced: bool) -> void:
	button.modulate = Color.WHITE.lerp(Color(1.5, 1.5, 1.5), weight)
	var bounce := sin(PI * pow(weight, 2.0)) * 0.24 if not reduced else 0.0
	# 기존 프레임과 아이콘만 움직여 버튼의 입력 영역을 고정한다.
	for visual: Control in button.get_children():
		visual.pivot_offset = button.size * 0.5 - visual.position
		visual.scale = Vector2.ONE * (1.0 + bounce)


func _on_shop_button_pressed() -> void:
	if session.punch_fever_remaining > 0:
		_on_punch_button_pressed()
		return
	if session.punch_purchase_delay > 0:
		return
	if (
		get_tree().paused
		or result_overlay.visible
		or info_overlay.visible or is_instance_valid(facilities_screen)
	):
		return
	if local_view.visible:
		_buy_local()
		return
	if session.stage == "parking":
		_buy_parking_ramen()
		return
	var price: int = session.current_draw_price()
	if session.money < price:
		ability_toast.call("present_shortage", price, price - session.money)
		return
	var prior_bonus: int = session.coin_bonus()
	if not session.purchase():
		return
	var gained_bonus: int = session.coin_bonus() - prior_bonus
	$QuestHud.set_purchase_bonus(DRINK_DATA[session.last_drink].name, gained_bonus)
	# 차감과 획득을 함께 즉시 저장해 애니메이션 중 종료해도 음료를 잃지 않는다.
	_finish_action("")
	var bonus := _purchase_bonus_label(session.last_drink, gained_bonus)
	_start_purchase_effect(session.purchase_count, session.last_drink, bonus)


func _buy_parking_ramen() -> void:
	var price := session.ramen_price()
	if session.money < price:
		ability_toast.call("present_shortage", price, price - session.money)
		return
	var key := session.buy_ramen()
	if key.is_empty():
		return
	_finish_action("")
	for i in session.RAMEN.DATA.size():
		if session.RAMEN.DATA[i][0] == key:
			var bonus := tr("역 앞 가판대 해금") if key == session.RAMEN.GOLD else ""
			_start_purchase_effect(session.ramen_purchases, i, bonus)
			break


func _purchase_bonus_label(drink_index: int, coin_bonus: int) -> String:
	if coin_bonus > 0:
		return tr("발견 골드 +%d") % coin_bonus
	if drink_index in [0, 1, 6, 9, 14]:
		return ""
	var enhancements: int = session.enhancement_count(drink_index)
	if session.drink_count(drink_index) > enhancements:
		return ""
	if drink_index == 7:
		return tr("주차장 해금")
	var data: Dictionary = DRINK_DATA[drink_index]
	return tr("%s 강화 %d/%d") % [tr(data.name), enhancements, data.max_enhancements]


func _start_purchase_effect(purchase_id: int, drink_index: int, bonus: String) -> void:
	var coin := COIN_INSERT_FX.new()
	var drink := DRINK_DISPENSE_FX.new()
	for effect: Control in [coin, drink]:
		effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(effect)
		move_child(effect, ability_toast.get_index())
	var reduced: bool = get_node("/root/Preferences").values.reduce_motion
	var texture: Texture2D
	var design: Control = $Design
	var machine_offset := (machine_home - design.position) / design.scale
	coin.position = design.position
	coin.scale = design.scale
	coin.reduced = reduced
	coin.target = CONTROLS.INSERT
	if local_view.visible:
		local_view.configure_draw(coin, drink_index)
		texture = STAGES.texture(drink_index, session.stage)
		drink.art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		drink.outlet = STAGE_VIEW.OUTLET
		drink.is_cup = true
		stage_button.disabled = true
		next_button.disabled = true
	elif session.stage == "parking":
		parking_view.configure_draw(coin, drink_index)
		texture = session.RAMEN.texture(drink_index)
		drink.outlet = Vector2(561, 443)
		drink.is_cup = true
		drink.is_gold = session.RAMEN.DATA[drink_index][0] == session.RAMEN.GOLD
		stage_button.disabled = true
		next_button.disabled = true
	else:
		var data: Dictionary = DRINK_DATA[drink_index]
		texture = load(data.asset)
		coin.machine = $VendingMachine
		coin.tint = Color(data.color)
		coin.winner = data.display_slot
		for index in DRINK_DATA.size():
			if session.drink_unlocked(index):
				var slot: int = DRINK_DATA[index].display_slot
				coin.slots.append(slot)
				coin.shelves[slot] = display_shadows[slot].get_rect().get_center()
		coin.slots.sort()
		drink.outlet = machine_offset + Vector2(136.0, 333.0)
	drink.destination = (ability_receipt_position() - design.position) / design.scale
	drink.reduced = reduced
	drink.configure(texture, coin.tint, bonus)
	drink.fit(design)
	resized.connect(drink.fit.bind(design))
	for entry: Dictionary in _purchase_effects.values():
		entry.coin.show_shelf = false
		entry.coin.queue_redraw()
	var arrival := DRINK_DISPENSE_FX.REDUCED_ARRIVAL if reduced else DRINK_DISPENSE_FX.ARRIVAL
	var animation := create_tween()
	_purchase_effects[purchase_id] = {"coin": coin, "drink": drink, "animation": animation}
	_advance_purchase_effect(0.0, purchase_id)
	var audio: AudioStreamPlayer = $VendingInsert if reduced else $VendingDraw
	audio.play.call_deferred()
	animation.tween_method(_advance_purchase_effect.bind(purchase_id), 0.0, arrival, arrival)
	animation.tween_callback(_show_purchase_receipt.bind(drink))
	# 모션 감소에서도 피버가 시작되는 시간은 동일하다.
	animation.tween_interval(PURCHASE_COMPLETION - arrival)
	animation.tween_callback(_finish_purchase_effect.bind(purchase_id))


func _advance_purchase_effect(elapsed: float, purchase_id: int) -> void:
	var entry: Dictionary = _purchase_effects[purchase_id]
	entry.coin.advance(elapsed)
	entry.drink.advance(elapsed)
	if not entry.drink.reduced and elapsed >= DRINK_DISPENSE_FX.SEND - 0.10:
		_set_backpack_open(true)
	if _purchase_effects.keys().back() == purchase_id:
		_update_purchase_machine()


func _show_purchase_receipt(drink: DRINK_DISPENSE_FX) -> void:
	if is_instance_valid(_last_purchase_receipt):
		_last_purchase_receipt.clear_bonus()
	_last_purchase_receipt = drink
	_set_backpack_open(true)
	_show_acquired_ability(drink.reduced)
	var arrival := drink.elapsed
	var tail := DRINK_DISPENSE_FX.RECEIPT_TAIL
	var animation := drink.create_tween()
	animation.tween_method(drink.advance, arrival, arrival + tail, tail)
	animation.tween_callback(drink.queue_free)


func _finish_purchase_effect(purchase_id: int) -> void:
	if not _purchase_effects.has(purchase_id):
		return
	var entry: Dictionary = _purchase_effects[purchase_id]
	_purchase_effects.erase(purchase_id)
	if entry.coin.reduced:
		_close_backpack_after_receipt()
	entry.coin.hide()
	entry.coin.queue_free()
	_update_purchase_machine()
	if session.stage == "alley":
		session.finish_purchase(purchase_id)
	_process(0)
	_refresh_ui()


func _refresh_vending_display() -> void:
	for index in DRINK_DATA.size():
		var slot: int = DRINK_DATA[index].display_slot
		display_products[slot].visible = session.drink_unlocked(index)
		display_shadows[slot].visible = session.drink_unlocked(index)


func _setup_drink_catalog() -> void:
	var rows: VBoxContainer = $InfoOverlay/Card/Catalog/Rows
	var template: Panel = rows.get_node("Water")
	for data in DRINK_DATA:
		var row: Panel = rows.get_node_or_null(data.key)
		if row == null:
			row = template.duplicate()
			row.name = data.key
			rows.add_child(row)
		row.get_node("Art").texture = load(data.asset)
		row.get_node("Name").text = data.name
		row.get_node("Name").add_theme_color_override("font_color", Color(data.color))
		row.get_node("Rule").text = data.effect


func _update_result(index: int = -1) -> void:
	if index < 0:
		index = session.last_drink
	var data: Dictionary = DRINK_DATA[index]
	result_title.text = tr("주차장 해금") if index == 7 else tr("%s 획득!") % tr(data.name)
	result_art.texture = load(data.asset)
	$ResultOverlay/Card/Margin/Contents/Halo.modulate = Color(data.color)
	if index == 7:
		result_effect.text = "[center]%s[/center]" % tr("황금 음료수를 찾았습니다.")
		return
	var headline: String = _drink_cumulative_text(index, session.purchasable_drinks())
	result_effect.text = (
		("[center][font_size=21][color=%s]%s[/color][/font_size]\n"
		+ "[color=#A6B3BF]%s\n%s[/color][/center]")
		% [data.color, headline, tr(data.effect), tr("빈캔 +1")]
	)


func _on_result_close_pressed() -> void:
	if not result_overlay.visible:
		return
	result_overlay.hide()
	if session.acknowledge_parking():
		_save_progress()
	_refresh_ui()
	if shop_button.disabled:
		earn_button.grab_focus()
	else:
		shop_button.grab_focus()


func _refresh_ui() -> void:
	if (session.stage == "alley" and session.parking_unlocked() and not session.parking_acknowledged
		and not session.inserting_coin and not result_overlay.visible
		and not info_overlay.visible and not is_instance_valid(facilities_screen)
		and not get_tree().paused):
		_update_result(7)
		result_overlay.show()
		close_button.grab_focus()
	_refresh_vending_display()
	money_label.text = AMOUNTS.format_gold(session.money)
	money_label.tooltip_text = ""
	DESIGN.fit_text(money_label, 80)
	var price: int = session.current_draw_price()
	var in_parking := session.stage == "parking"
	var empty := (
		session.purchasable_ramen().is_empty() if in_parking
		else session.purchasable_drinks().is_empty()
	)
	if local_view.visible:
		price = session.ROUTE.price(session, local_view.purchase_item())
		empty = price == 0
	elif in_parking:
		price = session.ramen_price()
	price_label.visible = not empty
	price_label.text = AMOUNTS.format_gold(price)
	DESIGN.fit_text(price_label, 52, 19)
	price_label.tooltip_text = "%s Gold" % AMOUNTS.format_amount(price)

	earn_button.text = ""
	_refresh_search_glow()
	can_count_label.text = AMOUNTS.format_gold(session.cans)
	can_count_label.tooltip_text = ""
	DESIGN.fit_text(can_count_label, 36)
	if wallet_tooltip.visible:
		_show_wallet_tooltip()
	_refresh_quests()
	shop_button.disabled = (
		result_overlay.visible or info_overlay.visible or is_instance_valid(facilities_screen)
		or empty
		or session.punch_purchase_delay > 0
	)
	# 주문 완료 후 비활성 투입구를 다시 눌러도 주문표의 키보드 초점을 뺏지 않는다.
	shop_button.focus_mode = (
		Control.FOCUS_NONE if session.stage == "market" and empty else Control.FOCUS_ALL
	)
	earn_button.disabled = (
		result_overlay.visible or info_overlay.visible or is_instance_valid(facilities_screen)
		or session.punch_fever_remaining > 0
	)
	$Navigation/AbilityButton.disabled = result_overlay.visible
	shop_button.tooltip_text = ""
	shop_button.accessibility_name = tr("구매") + " " + price_label.text if not empty else tr("구매")
	controls.set_availability(
		session.money >= price, not shop_button.disabled and session.punch_fever_remaining <= 0,
		not earn_button.disabled and session.punch_fever_remaining <= 0
	)
	if is_instance_valid(parking_view):
		stage_button.visible = session.parking_unlocked() and session.parking_acknowledged
		stage_button.disabled = (
			result_overlay.visible or info_overlay.visible or is_instance_valid(facilities_screen)
			or not _purchase_effects.is_empty() or session.inserting_coin
			or session.search_fever_remaining > 0
			or session.punch_fever_remaining > 0 or session.punch_purchase_delay > 0
		)
		next_button.disabled = stage_button.disabled
		_refresh_travel()
		if in_parking:
			parking_view.refresh()


func _on_menu_button_pressed() -> void:
	if not result_overlay.visible and not info_overlay.visible:
		pause_menu.set_open(true)


func _setup_quests() -> void:
	$QuestHud.setup(session)
	$QuestHud.claim_requested.connect(_claim_quest)
	_layout_quests()


func _layout_quests() -> void:
	var factor := minf(size.x / 1152.0, size.y / 648.0)
	var origin := (size - Vector2(1152, 648) * factor) * 0.5
	$QuestHud.position = origin + Vector2(832, 16) * factor
	$QuestHud.scale = Vector2.ONE * factor


func _refresh_quests() -> void:
	$QuestHud.refresh()
	_layout_quests()


func _on_ability_button_pressed() -> void:
	if local_view.visible:
		if get_tree().paused or is_instance_valid(facilities_screen) or result_overlay.visible:
			return
		info_overlay.show()
		local_view.show_collection(collection, _on_info_close_pressed)
		_refresh_ui()
	elif session.stage == "parking":
		_open_parking_catalog()
	else:
		_on_skill_button_pressed()


func _on_skill_button_pressed() -> void:
	if get_tree().paused or result_overlay.visible:
		return
	_set_info_layout(true)
	$InfoOverlay/Card/Title.text = "음료수 추가"
	$InfoOverlay/Card/Catalog.hide()
	$InfoOverlay/Card/Summary.hide()
	$InfoOverlay/Card/SkillTree.show()
	$InfoOverlay/Card/SkillTree.reset_selection()
	_refresh_skill_tree()
	_open_info()


func _refresh_skill_tree() -> void:
	var active: Array[int] = []
	var candidates := session.purchasable_drinks()
	var collected: Dictionary = {}
	var effects: Dictionary = {}
	var enhancements: Dictionary = {}
	for i in range(DRINK_DATA.size()):
		collected[i] = session.drink_count(i)
		effects[i] = _drink_cumulative_text(i, candidates)
		enhancements[i] = session.enhancement_count(i)
	for i in range(2, DRINK_DATA.size()):
		if session.drink_unlocked(i):
			active.append(i)
	var summary := "\n".join([
		tr("발견 보너스 +%d Gold") % session.coin_bonus(),
		tr("수색 %d회 · 더블 클릭 %.0f%%") % [
			session.clicks_required(), session.double_click_chance() * 100
		],
		tr("꽝 %.0f%% · 골드 2배 %.0f%%") % [
			session.miss_chance() * 100, session.double_reward_chance() * 100
		],
		tr("수색 피버 %.0f초 / 펀치 %.0f초") % [
			session.search_fever_duration(), session.punch_fever_duration()
		],
		tr("황금 %.1f%% · 주차장 %s") % [
			session.golden_chance() * 100, tr("해금") if session.parking_unlocked() else tr("잠김")
		],
	])
	$InfoOverlay/Card/SkillTree.update_state(
		session.cans, active, collected, summary, effects, enhancements, candidates
	)


func _drink_cumulative_text(index: int, candidates: Array[int]) -> String:
	var text: String = ""
	match index:
		0, 1, 9:
			text = tr("누적 발견 골드 +%d Gold") % session.drink_coin_bonus(index)
		2, 4:
			text = tr("상위 골드 확률 강화 %d/5") % session.enhancement_count(index)
		3:
			text = tr("현재 수색 %d회 · 비타민 최대 −2회") % session.clicks_required()
		5:
			text = tr("펀치 피버 %.0f초") % session.punch_fever_duration()
		6:
			text = tr("획득 시 수색 피버 %.0f초 · 반복 등장") % session.search_fever_duration()
		7:
			return tr("주차장 해금 완료 · 추첨 제외") if session.parking_unlocked() else tr("획득 시 주차장 해금")
		8:
			text = tr("클릭 2회 인정 확률 %.0f%%") % (session.double_click_chance() * 100)
		10:
			text = tr("골드 2배 확률 %.0f%%") % (session.double_reward_chance() * 100)
		11:
			text = tr("현재 꽝 확률 %.0f%%") % (session.miss_chance() * 100)
		12:
			text = tr("수색 피버 %.0f초") % session.search_fever_duration()
		13:
			text = tr("황금 등장 확률 %.1f%%") % (session.golden_chance() * 100)
		14:
			text = tr("획득 시 펀치 피버 %.0f초 · 반복 등장") % session.punch_fever_duration()
	if index not in candidates and session.enhancement_complete(index):
		text += "\n" + tr("최대 강화 · 추첨 제외")
	return text

func _set_info_layout(skill_mode: bool) -> void:
	var card: Panel = $InfoOverlay/Card
	info_overlay.color = (
		Color(16.0 / 255, 27.0 / 255, 41.0 / 255, 0.53)
		if skill_mode
		else Color(0.043, 0.067, 0.094, 0.84)
	)
	$InfoOverlay/Card/Title.visible = not skill_mode
	$InfoOverlay/Card/CloseButton.visible = not skill_mode
	if skill_mode:
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		$InfoOverlay/Card/SkillTree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		card.position = (info_overlay.size - Vector2(560, 560)) * 0.5
		card.size = Vector2(560, 560)
		card.remove_theme_stylebox_override("panel")


func _on_unlock_ion_pressed() -> void:
	_on_unlock_drink_requested(2)


func _on_unlock_drink_requested(index: int) -> void:
	if get_tree().paused or not info_overlay.visible or not $InfoOverlay/Card/SkillTree.visible:
		return
	if not session.unlock(index):
		return
	_refresh_ui()
	_refresh_skill_tree()
	_save_progress()


func _open_info() -> void:
	info_overlay.show()
	_refresh_ui()
	if $InfoOverlay/Card/SkillTree.visible:
		$InfoOverlay/Card/SkillTree.products[0].grab_focus()
	else:
		$InfoOverlay/Card/CloseButton.grab_focus()


func _on_info_close_pressed() -> void:
	info_overlay.hide()
	_refresh_ui()
	if not result_overlay.visible:
		$Navigation/AbilityButton.grab_focus()


func _finish_action(message: String) -> void:
	feedback_label.text = message
	_refresh_ui()
	_save_progress()


func _save_progress() -> void:
	last_save_error = ERR_UNCONFIGURED
	save_requested.emit()
	if last_save_error != OK:
		feedback_label.text += " " + tr("(저장 실패)")


func _on_pause_save_requested() -> void:
	_save_progress()
	pause_menu.show_save_status(
		"저장했습니다." if last_save_error == OK else "저장하지 못했습니다. 다시 시도해주세요.",
		last_save_error != OK
	)


func request_quit() -> void:
	_save_progress()
	if last_save_error != OK:
		pause_menu.show_quit_failure()
		return
	get_tree().paused = false
	quit_requested.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_ui()
		if local_view.visible:
			local_view.rebuild()
		if info_overlay.visible:
			if local_view.visible:
				local_view.show_collection(collection, _on_info_close_pressed)
			elif session.stage == "parking":
				parking_view.refresh_catalog()
			else:
				_refresh_skill_tree()
		if result_overlay.visible:
			if local_view.visible:
				_show_ending()
			else:
				_update_result(7)
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_progress()


func _exit_tree() -> void:
	for entry: Dictionary in _purchase_effects.values():
		entry.animation.kill()
	_purchase_effects.clear()
	var cursor := get_node_or_null("/root/CursorTheme")
	if cursor != null:
		cursor.call("set_punch_mode", false)


func _on_escape_requested() -> void:
	if result_overlay.visible and not get_tree().paused:
		_on_result_close_pressed()
		return
	if is_instance_valid(facilities_screen):
		facilities_screen.go_back()
		return
	if not pause_menu.overlay.visible and info_overlay.visible:
		_on_info_close_pressed()
	else:
		pause_menu.set_open(not pause_menu.overlay.visible)


func _setup_design() -> void:
	for child: Control in $VendingMachine.get_children():
		var source_name: String = child.get_meta("penpot_name", "")
		if source_name.begins_with("진열 슬롯 /"):
			var place: String = source_name.get_slice(" / ", 1)
			var slot: int = (int(place.left(1)) - 1) * 5 + int(place.substr(3, 1)) - 1
			display_products[slot] = child
		elif source_name.begins_with("접지 /"):
			display_shadows[int(source_name.get_slice(" / ", 1)) - 1] = child
	for entry in [
		[$MenuButton, "HUD / 메뉴 / normal", _on_menu_button_pressed],
		[$Navigation/AbilityButton, "HUD / 능력 / normal", _on_ability_button_pressed],
	]:
		var previous: Button = entry[0]
		var artwork := DESIGN.shape($Design, entry[1])
		var is_backpack := previous.name == &"AbilityButton"
		if is_backpack:
			backpack_closed_art = _icon_atlas(BACKPACK_CLOSED, BACKPACK_CLOSED_REGION)
			backpack_open_art = _icon_atlas(BACKPACK_OPEN, BACKPACK_OPEN_REGION)
			backpack_icon = _setup_navigation_icon(artwork, backpack_closed_art)
		var button := DESIGN.action($Design, entry[1], entry[2])
		if is_backpack:
			_fit_navigation_action(button, tr("가방"))
		button.reparent(previous.get_parent(), false)
		var button_name: String = previous.name
		previous.get_parent().remove_child(previous)
		previous.queue_free()
		button.name = button_name
		artwork.reparent(button, false)
		artwork.position = Vector2.ZERO
		artwork.scale = Vector2.ONE
	var price_panel := DESIGN.shape($Design, "HUD / 가격 / 기본")
	price_panel.reparent(controls, false)
	price_panel.position = Vector2(2, 14)
	price_label.position.x = 2
	$MenuButton.set_anchors_preset(Control.PRESET_TOP_LEFT)
	$Navigation.set_anchors_preset(Control.PRESET_TOP_LEFT)
	$Navigation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var facilities_name := "UI / 버튼 / 시설"
	var facilities_art := DESIGN.shape($Design, facilities_name)
	_setup_navigation_icon(facilities_art, _icon_atlas(FACILITIES_MACHINE, FACILITIES_MACHINE_REGION))
	facilities_art.scale = Vector2.ONE
	facilities_art.position = FACILITIES_POSITION
	var facilities_button := DESIGN.action($Design, facilities_name, _open_facilities)
	_fit_navigation_action(facilities_button, tr("시설"))
	$MenuButton.accessibility_name = "일시정지"
	$MenuButton.tooltip_text = "일시정지"
	wallet_tooltip = preload("res://src/features/play/wallet_tooltip_design.tscn").instantiate()
	wallet_tooltip.name = "WalletTooltip"
	wallet_tooltip.position = Vector2(16, 68)
	$Design.add_child(wallet_tooltip)
	wallet_tooltip.hide()
	money_label.mouse_filter = Control.MOUSE_FILTER_PASS
	money_label.mouse_entered.connect(_show_wallet_tooltip)
	money_label.mouse_exited.connect(wallet_tooltip.hide)


func _show_wallet_tooltip() -> void:
	var caption: Label = DESIGN.shape(wallet_tooltip, "Text / Caption")
	var amount: Label = DESIGN.shape(wallet_tooltip, "Text / Amount")
	caption.text = "보유 골드"
	amount.text = tr("%s 골드") % AMOUNTS.format_amount(session.money)
	wallet_tooltip.show()


func _open_facilities() -> void:
	if (
		get_tree().paused or result_overlay.visible or info_overlay.visible
		or is_instance_valid(facilities_screen)
	):
		return
	facilities_screen = preload("res://src/features/facilities/facilities_screen.tscn").instantiate()
	add_child(facilities_screen)
	facilities_screen.changed.connect(_on_facilities_changed)
	facilities_screen.closed.connect(
		func() -> void:
			facilities_screen = null
			_refresh_ui()
	)
	facilities_screen.open(session)
	_refresh_ui()


func _on_facilities_changed() -> void:
	facility_world.refresh()
	_refresh_ui()
	_save_progress()


func _setup_facility_world() -> void:
	facility_world = preload("res://src/features/facilities/world_design.tscn").instantiate()
	facility_world.session = session
	facility_world.name = "FacilityWorld"
	add_child(facility_world)
	move_child(facility_world, $VendingMachine.get_index())
	facility_world.changed.connect(_on_facilities_changed)


func _setup_parking() -> void:
	alley_background = world_background.texture
	parking_view = PARKING_VIEW.new()
	parking_view.session = session
	parking_view.unlock_requested.connect(_unlock_ramen)
	add_child(parking_view)
	move_child(parking_view, $VendingMachine.get_index())
	parking_catalog = parking_view.create_catalog(_on_info_close_pressed)
	info_overlay.add_child(parking_catalog)
	local_view = STAGE_VIEW.new()
	local_view.size = Vector2(1152, 648)
	local_view.setup(session)
	local_view.action_requested.connect(_local_action)
	add_child(local_view)
	move_child(local_view, facility_world.get_index() + 1)
	collection.size = Vector2(1152, 648)
	info_overlay.add_child(collection)
	stage_button = _parking_button(_change_stage.bind(-1))
	next_button = _parking_button(_change_stage.bind(1))
	next_button.theme_type_variation = &"PrimaryButton"
	_refresh_stage_art()


func _parking_button(action: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(224, 64)
	button.add_theme_font_size_override("font_size", 20)
	button.clip_text = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	add_child(button)
	move_child(button, result_overlay.get_index())
	return button


func _refresh_stage_art() -> void:
	var in_parking := session.stage == "parking"
	local_view.visible = session.stage in STAGES.SHELVES
	collection.visible = local_view.visible
	world_background.texture = PARKING_VIEW.BACKGROUND if in_parking else alley_background
	if local_view.visible:
		world_background.texture = local_view.enter()
	var body: Control = $VendingMachine
	var home := MACHINE_HOME
	if local_view.visible:
		body = local_view.cabinet
		home = STAGE_VIEW.MACHINE.position
	elif in_parking:
		body = parking_view.cabinet
		home = PARKING_VIEW.MACHINE_RECT.position
	if controls.get_parent() != body:
		controls.reparent(body, false)
	controls.position = CONTROLS.ORIGIN - home
	$VendingMachine.visible = session.stage == "alley"
	var backpack: Button = $Navigation/AbilityButton
	backpack.tooltip_text = tr("컵라면") if in_parking else tr("가방")
	if local_view.visible:
		backpack.tooltip_text = tr("도감")
	backpack.accessibility_name = backpack.tooltip_text
	$InfoOverlay/Card.visible = session.stage == "alley"
	parking_view.visible = in_parking
	parking_catalog.visible = in_parking
	_refresh_travel()
	_position_coin_slot()


func _refresh_travel() -> void:
	var index := STAGES.IDS.find(session.stage)
	var destination := 1 if index == 0 else index - 1
	stage_button.text = ("<  " + tr(STAGES.NAMES[destination]) if index else tr("주차장") + "  >")
	stage_button.theme_type_variation = &"SecondaryButton" if index else &"PrimaryButton"
	var following := index + 1
	var show_next: bool = index > 0 and following < STAGES.IDS.size() and (
		session.ROUTE.unlocked(session, STAGES.IDS[following])
	)
	if show_next:
		next_button.text = tr(STAGES.NAMES[following]) + "  >"
	if next_button.visible != show_next:
		next_button.visible = show_next
		_position_coin_slot()


func _change_stage(direction: int = -1) -> void:
	if get_tree().paused or stage_button.disabled:
		return
	var index := STAGES.IDS.find(session.stage)
	var destination := 1 if index == 0 else index + direction
	if destination < 0 or destination >= STAGES.IDS.size():
		return
	if session.change_stage(STAGES.IDS[destination]):
		for group in ["coin_reward_popups", "empty_search_popups", "search_coin_effects"]:
			_clear_search_popups(group)
		_refresh_stage_art()
		facility_world.refresh()
		_finish_action("")


func _local_action(action: String, item: int) -> void:
	if (get_tree().paused or result_overlay.visible
			or is_instance_valid(facilities_screen) or not local_view.visible):
		return
	if info_overlay.visible and action not in ["exchange", "place", "finish"]:
		return
	if action == "select":
		local_view.selected = item
		local_view.rebuild()
		_refresh_ui()
		return
	var before := session.money
	if not session.stage_action(action, item):
		return
	if info_overlay.visible:
		_on_info_close_pressed()
	if action == "serve":
		_show_coin_reward(session.money - before, local_view.get_transform() * STAGE_VIEW.OUTLET)
	if action == "order":
		local_view.selected = session.ROUTE.order(session)[session.campaign.slices]
	if action == "exchange":
		local_view.selected = item
	if action == "place" and session.campaign.display == 15:
		local_view.selected = STAGES.SOUVENIR
	if action == "finish":
		local_view.selected = STAGES.SHELVES.festival[0]
		_show_ending()
	$VendingInsert.play()
	local_view.rebuild()
	_finish_action("")


func _buy_local() -> void:
	var price := session.ROUTE.price(session, local_view.purchase_item())
	if price > session.money:
		ability_toast.call("present_shortage", price, price - session.money)
		return
	var item := session.buy_local(local_view.purchase_item())
	if item < 0:
		return
	if session.stage in ["toys", "festival"]:
		local_view.selected = item
	if session.stage == "market" and session.campaign.order >= 0:
		local_view.selected = session.ROUTE.order(session)[session.campaign.slices]
	local_view.rebuild()
	_finish_action("")
	_start_purchase_effect(session.stage_buys[session.stage], item, "")


func _show_ending() -> void:
	$ResultOverlay/Card/Margin/Contents/Heading.text = "8 / 8"
	result_title.text = tr("축제의 밤")
	result_art.texture = STAGES.texture(STAGES.SOUVENIR)
	$ResultOverlay/Card/Margin/Contents/Halo.modulate = get_theme_color("accent_color", "Label")
	var minutes := int(session.stats.play_seconds / 60.0)
	result_effect.text = "[center]%s[/center]" % (tr("%d시간 %d분") % [minutes / 60, minutes % 60])
	close_button.text = tr("계속하기")
	result_overlay.show()
	close_button.grab_focus()


func _open_parking_catalog() -> void:
	if get_tree().paused or is_instance_valid(facilities_screen):
		return
	parking_view.refresh_catalog()
	info_overlay.show()
	parking_view.slots[parking_view.selected].grab_focus()
	_refresh_ui()


func _unlock_ramen(index: int) -> void:
	if get_tree().paused or not info_overlay.visible or not session.unlock_ramen(index):
		return
	parking_view.refresh_catalog()
	parking_view.slots[index].grab_focus()
	_finish_action("")
