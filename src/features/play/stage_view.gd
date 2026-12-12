extends Control

signal action_requested(action: String, item: int)

const C = preload("res://src/data/stage_catalog.gd")
const RULES = preload("res://src/game/progression/stage_rules.gd")
const MACHINE := Rect2(422, 102, 308, 436)
const OUTLET := Vector2(576, 464)

var session: RefCounted
var cabinet := TextureRect.new()
var shelf: Array[Button] = []
var selected := 0
var _controls := VBoxContainer.new()
var _selection := ColorRect.new()


func setup(state: RefCounted) -> void:
	session = state
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cabinet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabinet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cabinet.position = MACHINE.position
	cabinet.size = MACHINE.size
	add_child(cabinet)
	_selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabinet.add_child(_selection)
	add_child(_controls)
	_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls.add_theme_constant_override("separation", 4)


func enter() -> Texture2D:
	var index := C.IDS.find(session.stage) - 2
	var column: int = [14, 439, 868][index % 3]
	# 본체 원화의 위아래 행은 간판 높이에 따라 선반과 투입창 위치가 다르다.
	var shelf_top := 140 if index < 3 else 135
	cabinet.texture = _slice(preload("res://assets/stages/machines.png"),
		Rect2(column, 0 if index < 3 else 596, 425, 594))
	var products: Array = C.SHELVES[session.stage]
	if session.stage == "festival":
		products = products.slice(0, 4)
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
	for i in products.size():
		var item: int = products[i]
		var slot := Button.new()
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			slot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.size = Vector2(floorf(180.0 / columns), 54)
		var col := i if i < columns else i - columns
		slot.position = Vector2(49 + col * slot.size.x, shelf_top + (0 if i < columns else 67))
		slot.icon = C.texture(item, session.stage)
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for event: Signal in [slot.mouse_entered, slot.mouse_exited,
				slot.focus_entered, slot.focus_exited]:
			event.connect(slot.queue_redraw)
		slot.expand_icon = true
		slot.add_theme_constant_override("icon_max_width", 48)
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
		var accent := get_theme_color("accent_color", "Label")
		slot.draw_rect(Rect2(2, 1, width - 4, 52), color, false, 3)
		slot.draw_rect(Rect2(4, 3, width - 8, 48), accent, false, 2)
		slot.draw_rect(Rect2(width / 2 - 13, 48, 26, 10), color)
		slot.draw_rect(Rect2(width / 2 - 10, 50, 20, 5), accent)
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
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	button.add_theme_font_size_override("font_size", 16)
	button.custom_minimum_size = Vector2(104, 40)
	button.clip_text = true
	button.tooltip_text = caption
	button.pressed.connect(action_requested.emit.bind(action, item))
	parent.add_child(button)
	return button


func rebuild() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var restore := focus != null and _controls.is_ancestor_of(focus)
	for child in _controls.get_children():
		_controls.remove_child(child)
		child.queue_free()
	var place: String = session.stage
	var p: Dictionary = session.campaign
	var done := RULES.progress(session, place)
	var complete := done >= RULES.goal(place)
	_controls.focus_next = NodePath()
	_selection.hide()
	if place == "station":
		selected = p.topic
	for i in shelf.size():
		var item: int = C.SHELVES[place][i]
		if place == "station":
			shelf[i].tooltip_text = tr("수색 골드") if item == 0 else tr("시설 매출")
		else:
			shelf[i].tooltip_text = "%s  ×%d" % [tr(C.item_name(item)), RULES.count(session, item)]
		shelf[i].accessibility_name = shelf[i].tooltip_text
		shelf[i].disabled = place == "market" and RULES.price(session, item) == 0
		shelf[i].modulate.a = 0.8 if shelf[i].disabled else 1.0
		if item == purchase_item():
			_selection.position = shelf[i].position
			_selection.size = shelf[i].size
			if place in ["toys", "festival"]:
				_selection.size.x *= 2
			_selection.color = Color(get_theme_color("accent_color", "Label"), 0.55)
			_selection.visible = not shelf[i].disabled
		shelf[i].queue_redraw()

	_controls.position = Vector2(832, 66)
	_controls.size = Vector2(304, 0)
	match place:
		"bath":
			if RULES.can_recommend(session, selected):
				_button(_controls, tr("추천"), "recommend", selected)
		"market":
			if not complete and p.order < 0:
				for i in 2:
					var pair: Array = C.ORDERS[p.tickets][i]
					var order := _button(_controls, tr("주문 %d") % (i + 1), "order", i)
					order.alignment = HORIZONTAL_ALIGNMENT_RIGHT
					var pair_row := HBoxContainer.new()
					pair_row.position = Vector2(18, 4)
					pair_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
					order.add_child(pair_row)
					_picture(pair_row, pair[0], RULES.reuses_slice(session, i), 38)
					_picture(pair_row, pair[1], false, 38)
				# 연타가 다음 주문으로 넘어가지 않도록 Tab으로만 진입시킨다.
				_controls.focus_mode = Control.FOCUS_CLICK
				_controls.grab_focus()
				_controls.focus_next = ^"order0"
				return
		"river":
			if not complete:
				var rack := _row()
				for side: String in ["left", "right"]:
					var label := tr("왼쪽") if side == "left" else tr("오른쪽")
					var button := _button(rack, label, side, selected)
					if p[side] >= 0:
						button.icon = C.texture(p[side], place)
						button.expand_icon = true
					button.disabled = RULES.count(session, selected) == 0 or p[side] == selected
				_button(_controls, tr("영업 시작"), "serve", done).disabled = not RULES.can_serve(session, done)
		"toys", "festival":
			if place == "festival" and p.display == 15 and not p.ending:
				_picture(_row(), C.SOUVENIR, false, 68)
				_button(_controls, tr("가운데 놓기"), "finish", C.SOUVENIR)
			elif selected != C.SOUVENIR:
				var bit := 1 << ((selected - 6) >> 1)
				if not (p.display & bit) and RULES.count(session, selected) > 0:
					_button(_controls, tr("진열"), "place", selected)
	if place in ["bath", "toys", "festival"] and _controls.get_child_count() == 1:
		_controls.position = Vector2(508, 482)
		_controls.size.x = 136
	if restore:
		for slot in shelf:
			if not slot.disabled:
				slot.grab_focus()
				break


func _collection_actions(box: VBoxContainer) -> Array[Button]:
	var actions: Array[Button] = []
	if session.stage not in ["toys", "festival"]:
		return actions
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for item: int in C.SHELVES[session.stage]:
		var amount := RULES.count(session, item)
		if amount == 0:
			continue
		var button: Button
		if item == C.SOUVENIR:
			if not session.campaign.ending:
				button = _button(row, tr("가운데 놓기"), "finish", item)
		elif not (session.campaign.display & (1 << ((item - 6) >> 1))):
			button = _button(row, tr("진열"), "place", item)
		if button:
			button.icon = C.texture(item)
			button.expand_icon = true
			actions.append(button)
		if item != C.SOUVENIR and amount >= 3 and RULES.count(session, item ^ 1) == 0:
			var trade := _button(row, tr("중복 2개 교환"), "exchange", item ^ 1)
			trade.icon = C.texture(item ^ 1)
			trade.expand_icon = true
			actions.append(trade)
	return actions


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
	var actions := _collection_actions(box)
	var back := Button.new()
	back.theme_type_variation = &"SecondaryButton"
	back.text = "닫기"
	back.position = Vector2(296, 450)
	back.size = Vector2(192, 64)
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back.pressed.connect(close)
	frame.add_child(back)
	actions.append(back)
	for i in actions.size():
		var button := actions[i]
		button.focus_next = button.get_path_to(actions[(i + 1) % actions.size()])
		button.focus_previous = button.get_path_to(actions[i - 1])
		for side in [SIDE_LEFT, SIDE_TOP]:
			button.set_focus_neighbor(side, button.focus_previous)
		for side in [SIDE_RIGHT, SIDE_BOTTOM]:
			button.set_focus_neighbor(side, button.focus_next)
	back.grab_focus()
