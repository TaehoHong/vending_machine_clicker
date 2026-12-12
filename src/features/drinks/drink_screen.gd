extends Control

signal unlock_requested(drink_index: int)
signal close_requested
const DATA = preload("res://src/data/drink_catalog.gd").DATA
const STAGES = preload("res://src/data/stage_catalog.gd")
const RAMEN = preload("res://src/data/ramen_catalog.gd")
const CAN = preload("res://src/shared/ui/icons/can_icon.svg")
const STAMP = preload("res://src/shared/ui/icons/stamp.svg")
const ORDER: Array[int] = [2,9,4,10,11,8,12,5,3,13,6,14,7]
const CABINET_ORIGIN := Vector2(274, 40)
const CABINET_HEIGHT := 573.0
const DESIGN_SIZE = Vector2(1152,648)
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const FONT = preload("res://assets/fonts/Cafe24PROUP.ttf")
const PLAY_PANEL = preload("res://src/shared/ui/themes/quest_style.tres")
var canvas: Control
var balance: Label
var close_button: Button
var detail_close_button: Button
var summary_button: Button
var detail_panel: Panel
var summary_panel: Panel
var summary_label: Label
var detail_title: Label
var detail_art: TextureRect
var detail_effect: Label
var detail_rules: Label
var detail_rule_rows: Array[Label] = []
var detail_status: Label
var detail_count: Label
var buttons: Dictionary = {}
var products: Dictionary = {}
var product_artwork: Dictionary[int, Control] = {}
var locked_opacity: Dictionary[int, float] = {}
var slot_states: Dictionary = {}
var unlock_labels: Dictionary = {}
var has_selected_drink: bool = false
var selected_index: int = -1
var current_cans: int = 0
var unlocked_indices: Array[int] = []
var counts: Dictionary = {}
var cumulative_effects: Dictionary = {}
var applied_counts: Dictionary = {}
var _draw_candidates: Array[int] = []
var recently_unlocked_index: int = -1
var _session: RefCounted
var _place: String = "alley"
var _catalog: Array[Dictionary] = DATA
var _drink_art: Dictionary[int, Rect2] = {}
var _cabinet := TextureRect.new()
var _alley_position: Vector2
var _grid: Rect2

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	canvas = preload("res://src/features/drinks/drink_design.tscn").instantiate()
	add_child(canvas)
	var design := preload("res://src/shared/ui/design_view.gd")
	var foreground := get_theme_color("font_color", "Label")
	var secondary := get_theme_color("secondary_color", "Label")
	balance = design.shape(canvas, "Label")
	summary_button = design.action(canvas, "능력 요약 / normal", _toggle_summary)
	close_button = design.action(canvas, "음료 화면 닫기 / normal", close_requested.emit)
	for button in [summary_button, close_button]:
		for label in button.get_parent().find_children("*", "Label", true, false):
			label.theme_type_variation = &"MenuBody"
			label.remove_theme_font_override("font")
			label.remove_theme_font_size_override("font_size")
			label.remove_theme_constant_override("outline_size")
	var machine: Control = design.shape(
		canvas, "Clicker / World / Vending / 조작부 확대 · 진열 15종"
	)
	machine.name = "Machine"
	_alley_position = machine.position
	_cabinet.name = "StageCabinet"
	_cabinet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cabinet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cabinet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cabinet.hide()
	for row in 3:
		var image := TextureRect.new()
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cabinet.add_child(image)
	machine.add_sibling(_cabinet)
	machine.get_parent().move_child(_cabinet, machine.get_index())
	for i in DATA.size():
		var slot: int = DATA[i].display_slot
		slot_states[i] = DESIGN.shape(machine, "진열 상태 / %02d" % (slot + 1))
		# 체크와 잠금을 같은 모서리에 놓아 작은 상품의 중심 그림을 가리지 않는다.
		var lock := DESIGN.shape(slot_states[i], "State / 미해금")
		var check := DESIGN.shape(slot_states[i], "State / 해금됨")
		lock.scale = Vector2.ONE * (check.size.y / lock.size.y)
		lock.position = check.position
		var selected: Control = DESIGN.shape(slot_states[i], "State / 선택")
		selected.z_index = 2
		for corner in selected.get_children():
			if corner is Panel:
				var style: StyleBoxFlat = corner.get_theme_stylebox("panel").duplicate()
				style.bg_color = get_theme_color("font_color", "InfoTitle")
				corner.add_theme_stylebox_override("panel", style)
		var prefix := "진열 슬롯 / %d행 %d열" % [slot / 5 + 1, slot % 5 + 1]
		for child: Control in machine.get_children():
			if str(child.get_meta("penpot_name", "")).begins_with(prefix):
				var product := Button.new()
				product.name = DATA[i].key + "Product"
				product.position = child.position
				product.size = child.size
				product.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				product.theme_type_variation = &"ActionButton"
				for state in ["normal", "hover", "pressed", "disabled"]:
					product.add_theme_stylebox_override(state, StyleBoxEmpty.new())
				product.accessibility_name = DATA[i].name
				product.pressed.connect(func() -> void: select_drink(_index(i)))
				machine.add_child(product)
				products[i] = product
				product_artwork[i] = child
				_drink_art[i] = child.get_child(0).get_rect()
				locked_opacity[i] = child.modulate.a
				break
	_grid = products[0].get_rect().merge(products[STAGES.DRINK_ORDER.back()].get_rect())
	detail_panel = _panel(Rect2(680, 160, 400, 430), "DrinkDetail", &"InfoPanel")
	detail_art = TextureRect.new()
	detail_art.name = "DrinkArt"
	detail_art.position = Vector2(24, 20)
	detail_art.size = Vector2(40, 60)
	detail_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	detail_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_panel.add_child(detail_art)
	detail_title = _label(
		detail_panel, Rect2(76, 22, 246, 36), "", 24, foreground, &"InfoTitle"
	)
	detail_count = _label(
		detail_panel, Rect2(76, 62, 300, 26), "", 16, secondary, &"InfoBody"
	)
	detail_count.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_effect = _label(
		detail_panel, Rect2(24, 110, 352, 60), "", 18, foreground, &"InfoBody"
	)
	detail_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_rules = _label(
		detail_panel, Rect2(24, 174, 352, 130), "", 18, foreground, &"InfoBody"
	)
	detail_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for row in 4:
		for column in 2:
			var label := _label(
				detail_panel, Rect2(24 + 172 * column, 204 + 26 * row, 180, 26),
				"", 18, foreground, &"InfoBody"
			)
			if column == 1:
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			detail_rule_rows.append(label)
	detail_status = _label(
		detail_panel, Rect2(24, 320, 352, 76), "", 16, secondary, &"InfoBody"
	)
	detail_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var dismiss_art: Control = preload("res://src/features/drinks/detail_close.tscn").instantiate()
	dismiss_art.position = Vector2(330, 4)
	detail_panel.add_child(dismiss_art)
	detail_close_button = DESIGN.action(dismiss_art, "음료 상세 닫기 / normal", dismiss_details)
	for i in ORDER:
		var artwork: Control = preload("res://src/features/drinks/unlock_button.tscn").instantiate()
		artwork.position = Vector2(98, 348)
		detail_panel.add_child(artwork)
		var unlock := DESIGN.action(
			artwork, "음료 추가 / normal", func() -> void: unlock_requested.emit(_index(i))
		)
		buttons[i] = unlock
		unlock_labels[i] = DESIGN.shape(artwork, "Label")
	summary_panel = _panel(Rect2(680, 160, 400, 430), "AbilitySummary", &"InfoPanel")
	_label(
		summary_panel, Rect2(24, 22, 352, 36), "현재 적용된 능력", 24,
		foreground, &"InfoTitle"
	)
	summary_label = _label(
		summary_panel, Rect2(24, 78, 352, 328), "", 18, secondary, &"InfoBody"
	)
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resized.connect(_layout)
	_layout()
	update_state(0, [])
	reset_selection()


func _index(drink: int) -> int:
	return drink if _place == "alley" else DATA[drink].display_slot


func _layout_cabinet(art: Dictionary) -> void:
	var machine := products[0].get_parent() as Control
	var alley := art.is_empty()
	_cabinet.visible = not alley
	DESIGN.shape(machine, "본체 / 조작부 확대 / 원본 연결").visible = alley
	for child in machine.get_children():
		if str(child.get_meta("penpot_name", "")).begins_with("접지 / "):
			child.visible = alley
	if alley:
		machine.scale = Vector2.ONE
		machine.position = _alley_position
		return
	var factor: float = CABINET_HEIGHT / art.size.y
	_cabinet.texture = art.body
	_cabinet.size = art.size
	_cabinet.scale = Vector2.ONE * factor
	_cabinet.position = CABINET_ORIGIN
	var bounds: Rect2 = art.bounds
	for i in _cabinet.get_child_count():
		var row := _cabinet.get_child(i) as TextureRect
		row.texture = art.row
		row.size = Vector2(bounds.size.x, bounds.size.y / 3)
		row.position = bounds.position + Vector2(0, row.size.y * i)
	# 기존 15칸과 입력·선택 테두리를 한 좌표계로 옮긴다.
	machine.scale = bounds.size * factor / _grid.size
	machine.position = _cabinet.position + bounds.position * factor - _grid.position * machine.scale


func set_stage(session: RefCounted, background: Texture2D, cabinet: Dictionary) -> void:
	_session = session
	if _place == session.stage:
		return
	var alley: bool = session.stage == "alley"
	# 첫 골목의 기존 버튼 번호만 음료 ID이며, 나머지 장소에서는 진열 순서로 접근한다.
	if alley or _place == "alley":
		for controls: Dictionary in [
			products, product_artwork, slot_states, locked_opacity, buttons, unlock_labels,
		]:
			var old := controls.duplicate()
			for i: int in old:
				var key: int = STAGES.DRINK_ORDER[i] if alley else DATA[i].display_slot
				controls[key] = old[i]
	_place = session.stage
	_layout_cabinet(cabinet)
	# 3단 높이가 달라도 체크와 자물쇠의 원래 비율은 유지한다.
	var grid_scale: Vector2 = products[0].get_parent().scale
	for badge: Control in slot_states.values():
		var check := DESIGN.shape(badge, "State / 해금됨")
		var lock := DESIGN.shape(badge, "State / 미해금")
		var bottom := check.position.y + check.size.y * check.scale.y
		check.scale.y = grid_scale.x / grid_scale.y
		lock.scale.y = lock.scale.x * check.scale.y
		check.position.y = bottom - check.size.y * check.scale.y
		lock.position = check.position
	var page := DESIGN.shape(canvas, "음료와 능력")
	DESIGN.shape(page, "일본풍 골목길 / image").texture = background
	DESIGN.shape(page, "제목 / 음료와 능력").text = "음료와 능력" if alley else "상품과 능력"
	var material := CAN if alley else STAMP
	DESIGN.shape(DESIGN.shape(page, "HUD / 빈캔 / 연결"), "Icon").texture = material
	for button: Button in buttons.values():
		DESIGN.shape(button.get_parent(), "Icon").texture = material
	_catalog = []
	for i in DATA.size():
		var art: TextureRect = product_artwork[i].get_child(0)
		var data := _slot_data(i, art)
		if alley:
			art.position = _drink_art[i].position
			art.size = _drink_art[i].size
		else:
			var box: Rect2 = cabinet.product
			var source := art.texture.get_size()
			var fit := minf(box.size.x / source.x, box.size.y / source.y)
			var ratio: Vector2 = _grid.size / cabinet.bounds.size
			art.size = source * fit * ratio
			var y: float = box.get_center().y - cabinet.bounds.position.y
			art.position = Vector2(product_artwork[i].size.x / 2, y * ratio.y) - art.size / 2
		_catalog.append(data)
		products[i].accessibility_name = data.name
	reset_selection()


func _slot_data(index: int, art: TextureRect) -> Dictionary:
	if _place == "alley":
		art.texture = load(DATA[index].asset)
		return DATA[index]
	if _place == "parking":
		var cup: Array = RAMEN.DATA[RAMEN.ORDER[index]]
		art.texture = RAMEN.texture(RAMEN.ORDER[index])
		return {
			"name": cup[1], "description": "", "effect": cup[2],
			"cost": cup[4], "max_enhancements": cup[3], "display_slot": index,
		}
	var item: int = STAGES.SHELVES[_place][index]
	art.texture = STAGES.texture(item, _place)
	var data: Dictionary = DATA[STAGES.DRINK_ORDER[index]].duplicate()
	data.name = STAGES.item_name(item)
	match index:
		10:
			data.effect = "3개마다 수색 클릭 −1 · 최대 −2회"
		11:
			data.description = ""
			data.effect = "황금 확률 +1%p · 최대 10%"
		12:
			data.description = ""
			data.effect = "획득 시 엔딩" if _place == "festival" else "황금 획득 시 다음 장소 해금"
	return data


func summary_text() -> String:
	var parking := _place == "parking"
	var clicks: int = _session.parking_clicks_required() if parking else _session.clicks_required()
	var fever := tr("매운맛 피버 %.0f초 / 펀치 %.0f초") if parking else tr("수색 피버 %.0f초 / 펀치 %.0f초")
	var chance := tr("황금 확률 %.1f%%") % (_session.stage_chance() * 100)
	if _place == "alley":
		chance = tr("황금 %.1f%% · 주차장 %s") % [
			_session.stage_chance() * 100, tr("해금") if _session.parking_unlocked() else tr("잠김"),
		]
	return "\n".join([
		tr("발견 보너스 +%d Gold") % _session.coin_bonus(),
		tr("수색 %d회 · 더블 클릭 %.0f%%") % [clicks, _session.double_click_chance() * 100],
		tr("꽝 %.0f%% · 골드 2배 %.0f%%") % [
			_session.miss_chance() * 100, _session.double_reward_chance() * 100,
		],
		fever % [_session.search_fever_duration(), _session.punch_fever_duration()],
		chance,
	])


func refresh_stage() -> void:
	var active: Array[int] = []
	var collected := {}
	var levels := {}
	for slot in _catalog.size():
		if _session.stage_visible(slot):
			active.append(slot)
		collected[slot] = _session.stage_count(slot)
		levels[slot] = mini(collected[slot], _session.stage_max(slot))
	update_state(
		_session.stage_material(), active, collected, summary_text(), {}, levels,
		_session.ROUTE.candidates(_session)
	)

func _panel(bounds: Rect2, title: String, style: StringName = &"") -> Panel:
	var panel := Panel.new()
	panel.name = title
	panel.position = bounds.position
	panel.size = bounds.size
	panel.theme_type_variation = style
	if style.is_empty():
		panel.add_theme_stylebox_override("panel", PLAY_PANEL)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.add_child(panel)
	return panel

func _label(
	parent: Node, bounds: Rect2, value: String, font_size: int, color: Color,
	style: StringName = &""
) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = style
	label.add_theme_font_size_override("font_size",font_size)
	if style.is_empty():
		label.add_theme_font_override("font", FONT)
		label.add_theme_color_override("font_color", color)
		label.add_theme_color_override(
			"font_outline_color", get_theme_color("font_outline_color", "Label")
		)
		label.add_theme_constant_override("outline_size", 2)
	parent.add_child(label)
	return label

func _layout() -> void:
	if not is_instance_valid(canvas): return
	var factor := minf(size.x / DESIGN_SIZE.x,size.y / DESIGN_SIZE.y)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - DESIGN_SIZE * factor) * 0.5

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		reset_selection()

func reset_selection() -> void:
	selected_index = -1
	recently_unlocked_index = -1
	if is_instance_valid(summary_panel): summary_panel.hide()
	_refresh_selection()

func dismiss_details() -> void:
	if selected_index >= 0 and detail_close_button.has_focus():
		products[selected_index].grab_focus()
	selected_index = -1
	_refresh_selection()

func _toggle_summary() -> void:
	dismiss_details()
	summary_panel.visible = not summary_panel.visible

func select_drink(index: int) -> void:
	if index < 0 or index >= DATA.size(): return
	if index != selected_index:
		recently_unlocked_index = -1
	has_selected_drink = true
	selected_index = index
	summary_panel.hide()
	_refresh_selection()

func update_state(
	cans: int, unlocked: Array[int], collected: Dictionary = {}, summary: String = "",
	effects: Dictionary = {}, enhancements: Dictionary = {}, candidates: Array[int] = []
) -> void:
	if (
		selected_index >= 0 and unlocked.has(selected_index)
		and not unlocked_indices.has(selected_index)
	):
		recently_unlocked_index = selected_index
	current_cans = cans
	unlocked_indices = unlocked.duplicate()
	counts = collected.duplicate()
	cumulative_effects = effects.duplicate()
	applied_counts = enhancements.duplicate()
	_draw_candidates = candidates.duplicate()
	balance.text = (tr("빈캔 %d") if _place == "alley" else tr("도장 %d")) % cans
	DESIGN.fit_text(balance, 126)
	summary_label.text = summary
	_refresh_selection()

func _refresh_selection() -> void:
	var guide := DESIGN.shape(canvas, "수색 / 픽셀 장갑 / 최초 안내")
	if guide != null:
		guide.visible = _place == "alley" and not has_selected_drink
	for i in products:
		var acquired: bool = i < 2 or unlocked_indices.has(i)
		product_artwork[i].modulate.a = (
			1.0 if acquired or selected_index == i else locked_opacity[i]
		)
		var badge: Control = slot_states.get(i)
		if badge != null:
			var locked := DESIGN.shape(badge, "State / 미해금")
			var unlocked := DESIGN.shape(badge, "State / 해금됨")
			locked.visible = not acquired
			locked.modulate = (
				get_theme_color("accent_color", "Label")
				if current_cans >= _catalog[i].cost else Color.WHITE
			)
			unlocked.visible = int(counts.get(i, 0)) > 0
			DESIGN.shape(badge, "State / 선택").visible = selected_index == i
	for i in buttons:
		var acquired: bool = unlocked_indices.has(i)
		if acquired and buttons[i].has_focus():
			products[i].grab_focus()
		buttons[i].get_parent().visible = selected_index == i and not acquired
		buttons[i].disabled = acquired or current_cans < _catalog[i].cost
		var label: Label = unlock_labels[i]
		label.text = tr("%d개로 해금") % _catalog[i].cost
		DESIGN.fit_text(label, 148, 22)
		buttons[i].accessibility_name = label.text
		buttons[i].get_parent().modulate.a = 0.55 if buttons[i].disabled else 1.0
	detail_panel.visible = selected_index >= 0
	_link_focus_order()
	if selected_index < 0: return
	var data: Dictionary = _catalog[selected_index]
	var acquired: bool = selected_index < 2 or unlocked_indices.has(selected_index)
	detail_title.text = tr(data.name)
	detail_art.texture = product_artwork[selected_index].get_child(0).texture
	DESIGN.fit_text(detail_title, 246, 24, 16)
	detail_count.text = "미해금"
	if acquired:
		detail_count.text = tr("획득 %d개 · 강화 %d/%d") % [
			int(counts.get(selected_index, 0)), int(applied_counts.get(selected_index, 0)),
			int(data.max_enhancements),
		]
	detail_count.tooltip_text = detail_count.text
	detail_effect.text = tr(data.description) if not data.description.is_empty() else ""
	var probability_rows: PackedStringArray = (
		str(data.effect).split("\n") if data.has("effect_heading") else PackedStringArray()
	)
	detail_rules.text = tr(data.get("effect_heading", data.effect)).replace(" · ", "\n")
	detail_rules.size.y = 26 if data.has("effect_heading") else 130
	detail_rules.add_theme_font_size_override("font_size", 16 if data.has("effect_heading") else 18)
	for index in detail_rule_rows.size():
		var label := detail_rule_rows[index]
		label.visible = index / 2 < probability_rows.size()
		if label.visible:
			label.text = probability_rows[index / 2].rsplit(" ", true, 1)[index % 2]
	if acquired:
		detail_status.size.y = 76
		detail_status.text = str(cumulative_effects.get(selected_index, ""))
	else:
		detail_status.size.y = 26
		detail_status.text = "해금 후 자판기에서 등장"
		if current_cans < int(data.cost):
			var shortage := tr("빈캔이 %d개 부족합니다") if _place == "alley" else tr("도장이 %d개 부족합니다")
			detail_status.text = shortage % (int(data.cost) - current_cans)
	if (
		acquired and int(data.max_enhancements) > 1
		and int(applied_counts.get(selected_index, 0)) >= int(data.max_enhancements)
	):
		detail_status.text = detail_count.text
		detail_count.text = "MAX · 최대 강화"
		detail_effect.text = ""
		if _place == "alley":
			detail_rules.text = str(cumulative_effects.get(selected_index, "")).replace(
				"\n" + tr("최대 강화 · 추첨 제외"), ""
			)
		else:
			detail_rules.text = tr(data.effect)
			detail_rules.size.y = 130
		for label in detail_rule_rows:
			label.hide()
		if selected_index not in _draw_candidates:
			detail_status.text = tr("획득 %d개 · 강화 %d/%d\n능력 유지 · 추첨 제외") % [
				int(counts.get(selected_index, 0)), int(applied_counts.get(selected_index, 0)),
				int(data.max_enhancements),
			]
	elif selected_index == recently_unlocked_index:
		detail_count.text = "해금 완료 · 등장 대상"
		detail_status.text = "이제 구매 결과로 등장합니다"
	_show_gold_chance()


func _show_gold_chance() -> void:
	if _session == null:
		return
	var slot: int = _catalog[selected_index].display_slot
	if slot == 12:
		var source := tr(_catalog[_index(13)].name)
		if _place == "parking":
			source = tr("첫 골목") + " · " + tr(DATA[13].name)
		detail_effect.text = "%s\n%s" % [
			source, tr("추첨 확률 %s") % ("%.1f%%" % (_session.stage_chance() * 100)),
		]
		if _session.stage_complete():
			detail_rules.text = tr("획득 완료 · 추첨 제외")
			detail_status.text = ""
	elif slot == 11 and _place != "parking":
		var chance: float = _session.DRINKS.melon_chance(_session)
		if _session.stage_visible(12):
			chance = _session.stage_chance()
		var text := tr("황금 확률 %.1f%%") if _session.stage_visible(12) else tr("황금 해금 후 %.1f%%")
		detail_effect.text = text % (chance * 100)
		if _session.stage_complete():
			detail_effect.text = tr("획득 완료 · 추첨 제외")
		elif _session.stage_count(slot) < _session.stage_max(slot):
			detail_effect.text += " → %.1f%%" % (_session.DRINKS.melon_chance(_session, 1) * 100)

func _link_focus_order() -> void:
	var slots: Array[Button] = []
	slots.resize(DATA.size())
	for i: int in products:
		slots[_catalog[i].display_slot] = products[i]
	var order: Array[Button] = []
	for product: Button in slots:
		order.append(product)
		if selected_index >= 0 and product == products[selected_index]:
			if buttons.has(selected_index) and not buttons[selected_index].disabled:
				order.append(buttons[selected_index])
			order.append(detail_close_button)
	order.append(summary_button)
	order.append(close_button)
	for i in order.size():
		order[i].focus_previous = order[i].get_path_to(order[i - 1])
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])

func get_unlock_button(index: int) -> Button:
	return buttons[index]
