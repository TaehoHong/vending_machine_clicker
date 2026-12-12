extends Control

signal changed

const COIN = preload("res://src/features/play/effects/search_coin.gd")
const AMOUNTS = preload("res://src/shared/formatting/amount_format.gd")
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const CAN = preload("res://src/shared/ui/icons/can_icon.svg")
const HALO = preload("res://src/features/play/effects/reward_halo.svg")
const GOLD_SOUND = preload("res://assets/audio/facility_gold.wav")
const LANDING_SOUND = preload("res://assets/audio/can_drop.wav")
const PICKUP_SOUND = preload("res://assets/audio/can_pickup.wav")
const GOLD_DEPOSIT_SECONDS: float = 2.0
const CAN_FALL_SECONDS: float = 0.58
const CAN_BOUNCE_END: float = 0.84
const CAN_SETTLE_SECONDS: float = 1.10
# 첫 골목 원본 기준. 주차 표지 오른쪽에 설치하고 화분·화덕·자전거는 비워 둔다.
const BIN_SHIFT := {
	"alley": -269, "parking": 84, "bath": 86, "market": 84, "river": -272, "festival": -272,
}

var session: RefCounted
var customer_flow: Node2D
var drops: Dictionary = {}
var _gold_effects: Dictionary[Control, int] = {}
var _can_elapsed: float = 0.0
var _collection_until: float = 0.0
var _local_stage := false

@onready var _light: ColorRect = $Bin/Body/CollectionLight


func _ready() -> void:
	$Machine/Body/Artwork.self_modulate = Color.WHITE.lerp(
		get_theme_color("secondary_color", "Label"), 0.65)
	$Machine/Body/TerminalShade.color = Color(get_theme_color("font_outline_color", "Label"), 0.32)
	_light.color = get_theme_color("font_color", "AccentLabel")
	customer_flow = preload("res://src/features/facilities/effects/customer_flow.gd").new()
	customer_flow.session = session
	add_child(customer_flow)
	move_child(customer_flow, $Drops.get_index())
	refresh()


func advance(delta: float) -> void:
	_can_elapsed += delta
	var event: Dictionary = session.advance_facilities(delta)
	refresh()
	if event.collected > 0:
		_collection_until = _can_elapsed + 0.5
	_light.visible = _can_elapsed < _collection_until
	if event.produced > 0:
		_start_gold_effect(event.produced)
		customer_flow.produced()
	if event.produced > 0 or event.collected > 0 or event.expired > 0:
		changed.emit()


func _gold_origin() -> Vector2:
	var body: Control = $Machine/Body
	return $Machine.position + body.position + body.size * Vector2(0.5, 0.57)


func _start_gold_effect(amount: int) -> void:
	var origin := _gold_origin()
	var receipt := _effect(&"FacilityGoldEffect", origin)
	receipt.hide()
	_gold_effects[receipt] = amount
	_burst(origin, get_theme_color("font_color", "AccentLabel"), 6, 62.0, 0.26)
	var deposit := receipt.create_tween()
	deposit.tween_interval(GOLD_DEPOSIT_SECONDS)
	deposit.tween_callback(_finish_gold_effect.bind(receipt))


func _finish_gold_effect(receipt: Control) -> void:
	if not _gold_effects.has(receipt):
		return
	var requested_amount: int = _gold_effects[receipt]
	_gold_effects.erase(receipt)
	var amount: int = session.collect_facility_gold(requested_amount)
	if amount <= 0:
		receipt.queue_free()
		return
	var label := _add_amount(receipt, amount, &"AccentLabel", 30, Vector2(13, 0))
	var coin: Control = COIN.new()
	var counts: Array[int] = COIN.breakdown(amount)
	for tier in range(counts.size()):
		if counts[tier] > 0:
			coin.tier = tier
	coin.size = Vector2(24, 24)
	coin.position = Vector2(label.position.x - 26, -12)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	receipt.add_child(coin)
	receipt.position = _gold_origin()
	receipt.show()
	_animate_receipt(receipt, 22.0, 0.84, 0.34)
	_burst(receipt.position, label.get_theme_color("font_color"), 10, 100.0, 0.39)
	_play_effect_sound(GOLD_SOUND)
	changed.emit()


func _collect_can(id: int, item: Button) -> void:
	var amount: int = session.collect_facility_item(id)
	if amount <= 0:
		return
	var point: Vector2 = $Drops.position + item.position + item.pivot_offset
	var receipt := _effect(&"FacilityCanReceipt", point + Vector2(6, -29))
	var label := _add_amount(receipt, amount, &"SecondaryLabel", 23, Vector2.ZERO)
	_animate_receipt(receipt, 20.0, 0.40, 0.23)
	_burst(point, label.get_theme_color("font_color"), 14, 172.0, 0.43)
	_play_effect_sound(PICKUP_SOUND)
	changed.emit()


func _effect(node_name: StringName, origin: Vector2) -> Control:
	var effect := Control.new()
	effect.name = node_name
	effect.position = origin
	effect.z_index = 20
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(effect)
	return effect


func _add_amount(
	receipt: Control, amount: int, variant: StringName, font_size: int, offset: Vector2
) -> Label:
	var label := Label.new()
	label.name = "Amount"
	label.text = "+" + AMOUNTS.format_amount(amount)
	label.theme_type_variation = variant
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	receipt.add_child(label)
	label.size = label.get_minimum_size()
	label.position = offset - label.size * 0.5
	return label


func _animate_receipt(receipt: Control, rise: float, hold: float, fade: float) -> void:
	if not get_node("/root/Preferences").values.reduce_motion:
		var motion := receipt.create_tween().set_parallel(true)
		receipt.scale = Vector2.ONE * 1.14
		motion.tween_property(receipt, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_QUAD)
		motion.tween_property(receipt, "position:y", receipt.position.y - rise, 0.31).set_trans(
			Tween.TRANS_QUAD
		).set_ease(Tween.EASE_OUT)
	var lifetime := receipt.create_tween()
	lifetime.tween_interval(hold)
	lifetime.tween_property(receipt, "modulate:a", 0.0, fade)
	lifetime.tween_callback(receipt.queue_free)


func _burst(origin: Vector2, color: Color, count: int, speed: float, duration: float) -> void:
	if get_node("/root/Preferences").values.reduce_motion:
		return
	var effect := _effect(&"FacilitySparks", origin)
	var motion := effect.create_tween()
	effect.draw.connect(_draw_burst.bind(effect, motion, color, count, speed, duration))
	motion.tween_method(func(_time: float) -> void: effect.queue_redraw(), 0.0, duration, duration)
	motion.tween_callback(effect.queue_free)


func _draw_burst(
	effect: Control, motion: Tween, color: Color, count: int, speed: float, duration: float
) -> void:
	var elapsed := motion.get_total_elapsed_time()
	var alpha := 1.0 - smoothstep(0.0, duration, elapsed)
	var size := Vector2(64, 38)
	color.a = alpha
	effect.draw_texture_rect(HALO, Rect2(-size * 0.5, size), false, color)
	for index in range(count):
		var angle := lerpf(-PI, 0.0, float(index) / (count - 1))
		var velocity := speed * (0.45 + float(index * 11 % 17) / 17.0)
		var point := Vector2.from_angle(angle) * (6.0 + velocity * elapsed)
		point.y += 150.0 * elapsed * elapsed
		var tint := color.lerp(Color.WHITE, float(index % 3) * 0.22)
		tint.a = alpha
		var fragment_size := Vector2.ONE * (2.0 + index % 3)
		effect.draw_rect(Rect2(point.snapped(Vector2(2, 2)), fragment_size), tint)


func _play_effect_sound(stream: AudioStream) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = stream
	sound.bus = &"Effects"
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play.call_deferred()


func refresh() -> void:
	var rules := preload("res://src/game/automation/facility_rules.gd")
	var data: Dictionary = rules.state(session)
	DESIGN.fit(self, get_viewport().get_visible_rect().size)
	# 골목의 그림자 중심은 465, 주차장 노면은 500, 현지 보도는 530이다.
	var local_stage: bool = session.stage in session.STAGES.SHELVES
	if local_stage:
		position.y += 21.0 * scale.y
	if local_stage != _local_stage:
		customer_flow.set_local_stage(local_stage)
	_local_stage = local_stage
	var offset_y := 44.0 if local_stage else 0.0
	var offset_x := 0.0
	if session.stage == "parking":
		offset_y = 35.0
		offset_x = 96.0
	$Machine.position = Vector2(offset_x, offset_y)
	$Bin.position = Vector2(BIN_SHIFT.get(session.stage, 0), offset_y)
	$Machine.visible = data.auto_owned
	$Bin.visible = data.trash_owned
	customer_flow.position.x = offset_x
	# 주차장은 오른쪽 끝의 휴지통 앞까지 클릭 영역이 뻗지 않도록 배출구 중앙에서 굴린다.
	$Drops.position.x = 72.0 if session.stage == "parking" else 0.0
	var live: Array[int] = []
	for drop: Dictionary in data.drops:
		var id: int = drop.id
		live.append(id)
		if not drops.has(id):
			var item := Button.new()
			item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			item.accessibility_name = tr("빈캔 줍기")
			item.position.x = 859 + (id % 3) * 10
			item.size = Vector2(28, 44)
			item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			item.set_meta("born_at", _can_elapsed)
			for state in ["normal", "hover", "pressed", "focus"]:
				item.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			$Drops.add_child(item)
			item.draw.connect(_draw_can.bind(item))
			item.pressed.connect(_collect_can.bind(id, item))
			_animate_can_drop(item)
			drops[id] = item
		var item: Button = drops[id]
		item.modulate.a = 0.45 if drop.remaining < 3 and fmod(drop.remaining, 0.5) < 0.25 else 1.0
		item.queue_redraw()
	for id: int in drops.keys():
		if not live.has(id):
			drops[id].queue_free()
			drops.erase(id)


func _can_art_size() -> Vector2:
	return CAN.get_size() * (39.0 / CAN.get_height())


func _draw_can(item: Button) -> void:
	var landed: bool = item.get_meta("landed", false)
	var highlighted: bool = landed and (item.is_hovered() or item.has_focus())
	var reduced: bool = get_node("/root/Preferences").values.reduce_motion
	var feedback_scale := 1.0
	if landed and not reduced:
		feedback_scale = 0.94 if item.is_pressed() else (1.08 if highlighted else 1.0)
	var art_size := _can_art_size()
	# 부유는 그림에만 적용하여 클릭 영역을 고정한다.
	var idle_time := _can_elapsed - float(item.get_meta("born_at")) - CAN_SETTLE_SECONDS
	var float_offset := Vector2.ZERO
	if landed and not reduced:
		var lift := 2.0 * (1.0 - cos(idle_time * TAU / 2.4))
		float_offset = Vector2(0, -lift).rotated(-item.rotation) / item.scale
	var center := item.pivot_offset + Vector2((feedback_scale - 1.0) * art_size.x * 0.5, 0)
	center += float_offset
	var tint := Color(1.18, 1.18, 1.12) if highlighted else Color.WHITE
	if landed and item.is_pressed():
		tint = Color(0.82, 0.87, 0.90)
	item.draw_texture_rect(
		CAN, Rect2(center - art_size * feedback_scale * 0.5, art_size * feedback_scale),
		false, tint
	)
	if not landed or reduced:
		return
	var phase := fmod(idle_time, 2.8)
	if phase < 0.0 or phase > 0.5:
		return
	var sparkle := item.get_theme_color("font_color", "AccentLabel")
	sparkle.a = sin(phase / 0.5 * PI)
	for point: Vector2 in [Vector2(28, 8), Vector2(20, 35)]:
		point += float_offset
		item.draw_rect(Rect2(point - Vector2(1, 3), Vector2(2, 6)), sparkle)
		item.draw_rect(Rect2(point - Vector2(3, 1), Vector2(6, 2)), sparkle)


func _animate_can_drop(item: Button) -> void:
	item.pivot_offset = item.size * 0.5
	var floor_y: float = customer_flow.reward_origin().y
	var start := item.position
	start.y = floor_y - 59.0 - item.pivot_offset.y
	if get_node("/root/Preferences").values.reduce_motion:
		_set_can_drop_pose(CAN_SETTLE_SECONDS, item, start, floor_y)
		return
	var fall: Tween = item.create_tween()
	_set_can_drop_pose(0.0, item, start, floor_y)
	var pose := _set_can_drop_pose.bind(item, start, floor_y)
	fall.tween_method(pose, 0.0, CAN_FALL_SECONDS, CAN_FALL_SECONDS)
	fall.tween_callback(_on_can_land.bind(Vector2(start.x + item.pivot_offset.x + 31.0, floor_y)))
	fall.tween_method(
		pose, CAN_FALL_SECONDS, CAN_SETTLE_SECONDS, CAN_SETTLE_SECONDS - CAN_FALL_SECONDS
	)


func _on_can_land(point: Vector2) -> void:
	var dust := get_theme_color("font_color", "AccentLabel").darkened(0.26)
	_burst($Drops.position + point, dust, 8, 90.0, 0.24)
	_play_effect_sound(LANDING_SOUND)


func _set_can_drop_pose(time: float, item: Button, start: Vector2, floor_y: float) -> void:
	var x: float
	var angle: float
	var lift: float = 0.0
	if time < CAN_FALL_SECONDS:
		var t := time / CAN_FALL_SECONDS
		x = 31.0 * t
		angle = lerpf(12.0, -72.0, t)
		lift = 38.0 * sin(t * PI)
	elif time < CAN_BOUNCE_END:
		var t := inverse_lerp(CAN_FALL_SECONDS, CAN_BOUNCE_END, time)
		x = lerpf(31.0, 44.0, t)
		angle = lerpf(-72.0, -100.0, t)
		lift = 18.0 * sin(t * PI)
	else:
		var t := smoothstep(CAN_BOUNCE_END, CAN_SETTLE_SECONDS, time)
		x = lerpf(44.0, 51.0, t)
		angle = lerpf(-100.0, -90.0, t)
	item.rotation = deg_to_rad(angle)
	var settle := smoothstep(CAN_BOUNCE_END, CAN_SETTLE_SECONDS, time)
	item.scale = Vector2.ONE * lerpf(1.0, 2.0, settle)
	item.set_meta("landed", time >= CAN_SETTLE_SECONDS)
	# 버튼 여백 대신 실제 아이콘의 회전된 외곽으로 바닥 높이를 맞춘다.
	var art_size := _can_art_size() * item.scale
	var half_extent := (
		absf(cos(item.rotation)) * art_size.y + absf(sin(item.rotation)) * art_size.x
	) * 0.5
	var center_y := floor_y - half_extent
	if time < CAN_FALL_SECONDS:
		center_y = lerpf(start.y + item.pivot_offset.y, center_y, pow(time / CAN_FALL_SECONDS, 2))
	item.position = Vector2(start.x + x, center_y - lift - item.pivot_offset.y)
