extends Control

signal action_requested(action: String, item: int)
signal purchase_requested

const C = preload("res://src/data/stage_catalog.gd")
const RULES = preload("res://src/game/progression/stage_rules.gd")
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const AMOUNTS = preload("res://src/shared/formatting/amount_format.gd")
const GOLD = preload("res://src/shared/ui/icons/coin_gold.svg")
const MACHINE := Rect2(422, 102, 308, 436)
const SLOT := Rect2(659, 232, 44, 136)
const OUTLET := Vector2(576, 464)

var session: RefCounted
var cabinet := TextureRect.new()
var board := Panel.new()
var price := Label.new()
var shelf: Array[Button] = []
var selected := 0
var _controls := VBoxContainer.new()
var _lamp := TextureRect.new()
var _lamp_y: int
var _notes: Label
var _meter: ProgressBar
var _shop: Button


func setup(state: RefCounted, shop: Button) -> void:
	session = state
	_shop = shop
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cabinet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabinet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cabinet.position = MACHINE.position
	cabinet.size = MACHINE.size
	cabinet.pivot_offset = Vector2(154, 436)
	add_child(cabinet)
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price.size = Vector2(206, 36)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price.theme_type_variation = &"AccentLabel"
	price.add_theme_constant_override("outline_size", 5)
	cabinet.add_child(price)
	_lamp.texture = GOLD
	_lamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lamp.size = Vector2(24, 24)
	_lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabinet.add_child(_lamp)
	shop.draw.connect(_draw_focus)
	for event: Signal in [shop.button_down, shop.button_up, shop.mouse_entered, shop.mouse_exited,
			shop.focus_entered, shop.focus_exited]:
		event.connect(shop.queue_redraw)
	board.theme_type_variation = &"MenuPanel"
	board.size.x = 328
	add_child(board)
	_controls.position = Vector2(18, 20)
	_controls.size.x = 292
	_controls.add_theme_constant_override("separation", 10)
	board.add_child(_controls)
	_controls.minimum_size_changed.connect(_fit_board)


func _draw_focus() -> void:
	if not visible or _shop.disabled:
		return
	if _shop.has_focus() or _shop.is_hovered() or _shop.is_pressed():
		_shop.draw_rect(Rect2(Vector2.ZERO, _shop.size), get_theme_color("accent_color", "Label"),
			false, 4 if _shop.is_pressed() else 2)
	_lamp.position = Vector2(247, _lamp_y + (3 if _shop.is_pressed() else 0))


func _fit_board() -> void:
	_controls.size.y = _controls.get_combined_minimum_size().y
	board.size.y = _controls.size.y + 40
	# 연속 뽑기 중 아래에 진열·교환 버튼이 나타나도 결제 위치는 고정한다.
	var top := roundf(306 - board.size.y / 2)
	if session.stage in ["toys", "festival"]:
		top = 88
	elif (session.stage == "market" and session.campaign.order < 0
			and session.campaign.tickets < RULES.goal("market")):
		# 완료 직후에도 구매를 누르던 자리는 비워 둔다.
		top = 382 - board.size.y
	board.position = Vector2(40, top)


func enter() -> Texture2D:
	var index := C.IDS.find(session.stage) - 2
	var column: int = [14, 439, 868][index % 3]
	# 본체 원화의 위아래 행은 간판 높이에 따라 선반과 투입창 위치가 다르다.
	var shelf_top := 140 if index < 3 else 135
	price.position = Vector2(50, 293 if index < 3 else 289)
	_lamp_y = 231 if index < 3 else 223
	cabinet.texture = _slice(preload("res://assets/stages/machines.png"),
		Rect2(column, 0 if index < 3 else 596, 425, 594))
	var products: Array = C.SHELVES[session.stage]
	selected = session.campaign.topic if session.stage == "station" else products[0]
	if session.stage == "market" and not RULES.order(session).is_empty():
		selected = RULES.order(session)[session.campaign.slices]
	if session.stage == "festival" and session.campaign.display == 15 and not session.campaign.ending:
		selected = C.SOUVENIR
	for slot in shelf:
		cabinet.remove_child(slot)
		slot.queue_free()
	shelf.clear()
	var columns := ceili(products.size() / 2.0)
	# 축제장도 한 테마의 두 후보를 같은 선반에 놓고 기념품은 아래 끝에 둔다.
	var first_row := 2 if session.stage == "festival" else columns
	for i in products.size():
		var item: int = products[i]
		var slot := Button.new()
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			slot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var row_size := first_row if i < first_row else columns
		slot.size = Vector2(floorf(180.0 / row_size), 54)
		var col := i if i < first_row else i - first_row
		slot.position = Vector2(49 + col * slot.size.x, shelf_top + (0 if i < first_row else 67))
		slot.icon = C.texture(item, session.stage)
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for event: Signal in [slot.mouse_entered, slot.mouse_exited,
				slot.focus_entered, slot.focus_exited]:
			event.connect(slot.queue_redraw)
		slot.expand_icon = true
		slot.add_theme_constant_override("icon_max_width", 48)
		slot.tooltip_text = C.item_name(item)
		slot.accessibility_name = slot.tooltip_text
		slot.pressed.connect(select.bind(item))
		slot.draw.connect(_highlight.bind(slot, item))
		cabinet.add_child(slot)
		shelf.append(slot)
	rebuild()
	var top: int = [2, 386, 769][floori(index / 2.0)]
	return _slice(preload("res://assets/stages/places.png"),
		Rect2(2 if index % 2 == 0 else 686, top, 678, 378))


func _slice(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	atlas.filter_clip = true
	return atlas


func _highlight(slot: Button, item: int) -> void:
	if slot.disabled:
		return
	var pair: bool = session.stage in ["toys", "festival"] and selected != C.SOUVENIR
	var active := item == purchase_item()
	var color := get_theme_color("font_color", "InfoTitle")
	if active:
		var width := slot.size.x * (2 if pair else 1)
		slot.draw_rect(Rect2(2, 1, width - 4, 52), color, false, 4)
		slot.draw_rect(Rect2(4, 45, width - 8, 6), get_theme_color("accent_color", "Label"))
	if (not active or pair) and (slot.has_focus() or slot.is_hovered()):
		slot.draw_rect(Rect2(4, 3, slot.size.x - 8, 48), color, false, 2)


func select(item: int) -> void:
	if session.stage == "station" and item != session.campaign.topic:
		action_requested.emit("topic", item)
		return
	action_requested.emit("select", item)


func purchase_item() -> int:
	return selected - selected % 2 if session.stage in ["toys", "festival"] else selected


func configure_draw(coin: Control, item: int) -> void:
	coin.target = SLOT.position + SLOT.size / 2
	coin.machine = cabinet
	coin.tint = get_theme_color("accent_color", "Label")
	coin.winner = item
	for i in shelf.size():
		var key: int = C.SHELVES[session.stage][i]
		if session.stage in ["festival", "toys"] and key >> 1 != item >> 1:
			continue
		if key == item or not shelf[i].disabled:
			coin.slots.append(key)
			coin.shelves[key] = shelf[i].get_rect().get_center() + Vector2(0, 17)


func refresh() -> void:
	var cost := RULES.price(session, purchase_item())
	price.text = AMOUNTS.format_gold(cost) if cost else ""
	price.theme_type_variation = &"AccentLabel" if session.money >= cost else &"Label"
	_lamp.visible = cost > 0 and session.money >= cost
	_shop.queue_redraw()
	if session.stage == "station":
		var p: Dictionary = session.campaign
		var notes: int = p.search_notes if p.topic == 0 else p.sale_notes
		_meter.value = notes
		_notes.text = "%s   %s / %s" % [
			tr("수색 골드") if p.topic == 0 else tr("시설 매출"),
			AMOUNTS.format_amount(notes), AMOUNTS.format_amount(RULES.NOTES[p.topic])
		]
		DESIGN.fit_text(_notes, 292, 15)
		_controls.get_node("Buy").disabled = cost == 0


func _label(value: String, role: StringName = &"MenuBody") -> Label:
	var label := Label.new()
	label.text = value
	label.theme_type_variation = role
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls.add_child(label)
	return label


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Row" + str(_controls.get_child_count())
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	_controls.add_child(row)
	return row


func _picture(
	row: Control, item: int, dim: bool = false, width: int = 58, place: String = ""
) -> void:
	var icon := TextureRect.new()
	icon.texture = C.texture(item, place)
	icon.custom_minimum_size = Vector2(width, width)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate.a = 0.32 if dim else 1.0
	row.add_child(icon)


func _button(parent: Control, caption: String, action: String, item: int) -> Button:
	var button := Button.new()
	button.text = caption
	button.name = action + str(item)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15 if action == "select" else 18)
	button.theme_type_variation = &"PrimaryButton" if action == "buy" else &"ActionButton"
	button.custom_minimum_size.y = 56
	button.clip_text = true
	if action == "buy":
		button.name = "Buy"
		button.pressed.connect(purchase_requested.emit)
	elif action == "select":
		button.pressed.connect(select.bind(item))
	else:
		button.pressed.connect(action_requested.emit.bind(action, item))
	parent.add_child(button)
	return button


func _buy(label: String) -> void:
	var cost := RULES.price(session, purchase_item())
	var button := _button(_controls, label, "buy", selected)
	button.icon = GOLD
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 22)
	button.text += "   " + AMOUNTS.format_amount(cost if cost else RULES.PRICES[session.stage])
	button.disabled = cost == 0


func rebuild() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var previous := ""
	if focus and _controls.is_ancestor_of(focus):
		previous = str(_controls.get_path_to(focus))
	for child in _controls.get_children():
		_controls.remove_child(child)
		child.queue_free()
	var place: String = session.stage
	var p: Dictionary = session.campaign
	var done := RULES.progress(session, place)
	var target := RULES.goal(place)
	var title := _label(tr(C.NAMES[C.IDS.find(place)]), &"AccentLabel")
	title.add_theme_font_size_override("font_size", 24)
	var objective: String = ["잡지 발행", "음료 추천", "주문 완성", "주문 완성", "피규어 진열", "진열장"][
		C.IDS.find(place) - 2
	]
	_label("%s   %d / %d" % [tr(objective), done, target])
	for i in shelf.size():
		var item: int = C.SHELVES[place][i]
		shelf[i].disabled = (place == "market" and RULES.price(session, item) == 0
			or item == C.SOUVENIR and p.display != 15)
		shelf[i].modulate.a = 0.28 if shelf[i].disabled else 1.0
		shelf[i].queue_redraw()
	match place:
		"station":
			selected = p.topic
			var topics := _row()
			for i in 2:
				var topic := _button(topics, tr(C.ITEMS[i]), "select", i)
				topic.toggle_mode = true
				topic.set_pressed_no_signal(i == selected)
			_notes = _label("", &"MenuCaption")
			_meter = ProgressBar.new()
			_meter.max_value = RULES.NOTES[p.topic]
			_meter.show_percentage = false
			_meter.custom_minimum_size.y = 10
			_controls.add_child(_meter)
			_buy(tr("발행"))
		"bath":
			if done < target:
				_label(tr(C.TASTES[p.taste]), &"AccentLabel")
			_product()
			if done < target:
				_button(_controls, tr("추천"), "recommend", selected).disabled = (
					not RULES.can_recommend(session, selected)
				)
		"market":
			if done < target and p.order < 0:
				_label(tr("주문표"), &"AccentLabel")
				for i in 2:
					var pair: Array = C.ORDERS[p.tickets][i]
					var row := _row()
					_picture(row, pair[0], RULES.reuses_slice(session, i))
					_picture(row, pair[1])
					_button(row, tr("주문 %d") % (i + 1), "order", i)
			else:
				if done < target:
					var ticket := _row()
					for i in 2:
						_picture(ticket, RULES.order(session)[i], i < p.slices)
				_product()
		"river":
			if done < target:
				_label(tr(C.VISITORS[floori(float(done) / C.ORDERS_PER_GROUP)]), &"AccentLabel")
				var request := _row()
				for item: int in C.RIVER_ORDERS[done]:
					_picture(request, item, item in [p.left, p.right], 48, place)
			var rack := _row()
			for slot: String in ["left", "right"]:
				var button := _button(rack, tr("왼쪽" if slot == "left" else "오른쪽"), slot, selected)
				if p[slot] >= 0:
					button.icon = C.texture(p[slot], session.stage)
					button.expand_icon = true
				button.disabled = RULES.count(session, selected) == 0 or p[slot] == selected
			_product()
			if done < target:
				_button(_controls, tr("영업 시작"), "serve", done).disabled = (
					not RULES.can_serve(session, done)
				)
		"toys", "festival":
			_figures()
	if done == target:
		_label(tr("목표 달성"), &"AccentLabel")
	refresh()
	_fit_board()
	if not previous.is_empty():
		var next := _controls.get_node_or_null(previous) as Button
		if place == "market" and p.order < 0:
			# 다음 주문은 Tab이나 방향키로 옮긴 뒤 고른다. Enter 연타는 무시한다.
			_controls.focus_mode = Control.FOCUS_CLICK
			_controls.grab_focus()
		elif next and not next.disabled:
			next.grab_focus()
		elif place == "market":
			_controls.get_node("Buy").grab_focus()
		else:
			shelf[0].grab_focus()


func _product() -> void:
	var row := _row()
	_picture(row, selected, false, 58, session.stage)
	var name_label := Label.new()
	name_label.theme_type_variation = &"MenuBody"
	name_label.text = tr(C.item_name(selected)) + "  ×%d" % RULES.count(session, selected)
	row.add_child(name_label)
	DESIGN.fit_text(name_label, 222, 18)
	name_label.custom_minimum_size.x = 210
	_buy(tr("구매"))


func _figures() -> void:
	var p: Dictionary = session.campaign
	var theme_index := (selected - 6) >> 1
	if selected == C.SOUVENIR:
		_picture(_row(), selected, false, 96)
		_label(tr(C.ITEMS[selected]))
		if not p.ending:
			_button(_controls, tr("가운데 놓기"), "finish", selected)
		return
	_label(tr(C.THEMES[theme_index]), &"AccentLabel")
	var row := _row()
	var owned := -1
	var missing := -1
	for i in range(purchase_item(), purchase_item() + 2):
		var count := RULES.count(session, i)
		_picture(row, i, count == 0)
		if count:
			if owned < 0 or i == selected:
				owned = i
		else:
			missing = i
	_buy(tr("뽑기"))
	if owned >= 0 and not (p.display & (1 << theme_index)):
		_button(_controls, tr("진열"), "place", owned)
	if owned >= 0 and missing >= 0:
		var duplicates := RULES.count(session, owned) - 1
		if duplicates >= 2:
			_button(_controls, tr("중복 2개 교환"), "exchange", missing)
		else:
			_label(tr("중복 %d/2") % duplicates)


func show_collection(canvas: Control, close: Callable) -> void:
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()
	var frame := Panel.new()
	frame.theme_type_variation = &"MenuPanel"
	frame.position = Vector2(184, 54)
	frame.size = Vector2(784, 540)
	canvas.add_child(frame)
	var box := VBoxContainer.new()
	box.position = Vector2(30, 26)
	box.size.x = 724
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	frame.add_child(box)
	var heading := Label.new()
	heading.text = tr("진열장")
	heading.theme_type_variation = &"AccentLabel"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var rack := HBoxContainer.new()
	rack.alignment = BoxContainer.ALIGNMENT_CENTER
	rack.add_theme_constant_override("separation", 30)
	box.add_child(rack)
	for theme_index: int in [0, 1, -1, 2, 3]:
		if theme_index == -1:
			_picture(rack, 14, not session.campaign.ending, 104)
		else:
			var first := 6 + theme_index * 2
			var item: int = first + ((session.campaign.variants >> theme_index) & 1)
			_picture(rack, item, not (session.campaign.display & (1 << theme_index)), 84)
	box.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for i in C.ITEMS.size():
		var cell := HBoxContainer.new()
		cell.custom_minimum_size.x = 140
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		grid.add_child(cell)
		var count := RULES.count(session, i)
		_picture(cell, i, count == 0, 54)
		var amount := Label.new()
		amount.text = "×%d" % count
		amount.theme_type_variation = &"MenuBody"
		cell.add_child(amount)
	var back := Button.new()
	back.theme_type_variation = &"SecondaryButton"
	back.text = "닫기"
	back.position = Vector2(296, 450)
	back.size = Vector2(192, 64)
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back.pressed.connect(close)
	frame.add_child(back)
	back.focus_next = ^"."
	back.focus_previous = ^"."
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		back.set_focus_neighbor(side, ^".")
	back.grab_focus()
