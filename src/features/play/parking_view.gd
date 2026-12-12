extends Control

signal unlock_requested(index: int)

const RAMEN = preload("res://src/data/ramen_catalog.gd")
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const LOCK = preload("res://src/features/drinks/drink_lock.gd")
const CHECK = preload("res://assets/penpot/ad12891b9e1487b16f47.svg")
const COIN = preload("res://src/shared/ui/icons/coin_gold.svg")
const BACKGROUND = preload("res://assets/parking/background.png")
const MACHINE = preload("res://assets/parking/machine.png")
const MACHINE_RECT := Rect2(447, 164, 254, 338.67)
const PURCHASE_RECT := Rect2(641, 247, 37, 70)

var session: RefCounted
var purchase: Button
var cabinet: TextureRect
var status := Label.new()
var status_panel := PanelContainer.new()
var price := Label.new()
var slots: Array[Button] = []
var unlock := Button.new()
var selected := 0
var _cups: Array[TextureRect] = []
var _last_seconds := -1
var _balance := Label.new()
var _title := Label.new()
var _art: TextureRect
var _count := Label.new()
var _effect := Label.new()
var _chance := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabinet = _texture(self, MACHINE, MACHINE_RECT)
	for i in RAMEN.DATA.size():
		@warning_ignore("integer_division")
		var rect := Rect2(42 + i % 3 * 45, 74 + i / 3 * 46, 42, 42)
		_cups.append(_texture(cabinet, RAMEN.texture(i), rect))
	price.position = PURCHASE_RECT.position - MACHINE_RECT.position + Vector2(3, 6)
	price.size = Vector2(32, 17)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabinet.add_child(price)
	price.draw.connect(_draw_slot)
	for event: Signal in [purchase.mouse_entered, purchase.mouse_exited, purchase.focus_entered,
			purchase.focus_exited, purchase.button_down, purchase.button_up]:
		event.connect(price.queue_redraw)
	status_panel.custom_minimum_size = Vector2(184, 44)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 18)
	status_panel.add_child(status)
	add_child(status_panel)


func _draw_slot() -> void:
	if purchase.disabled:
		return
	var accent := get_theme_color("accent_color", "Label")
	var pressed := purchase.is_pressed()
	if session.money >= session.ramen_price():
		price.draw_texture_rect(COIN, Rect2(-1, 24 + int(pressed) * 2, 16, 16), false)
		price.draw_rect(Rect2(12, 54, 8, 3), accent)
	if pressed or purchase.has_focus() or purchase.is_hovered():
		price.draw_rect(Rect2(-3, -6, 37, 70), accent, false, 2)


func _texture(parent: Control, image: Texture2D, rect: Rect2) -> TextureRect:
	var view := TextureRect.new()
	view.texture = image
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.position = rect.position
	view.size = rect.size
	parent.add_child(view)
	return view


func refresh(price_text: String) -> void:
	price.text = price_text
	price.visible = not price_text.is_empty()
	price.theme_type_variation = &"AccentLabel" if session.money >= session.ramen_price() else &"Label"
	DESIGN.fit_text(price, 32, 14, 9)
	price.clip_text = false
	price.queue_redraw()
	for i in _cups.size():
		_cups[i].visible = session.ramen_visible(RAMEN.DATA[i])
	_update_status()


func refresh_timer() -> void:
	if _last_seconds != ceili(session.spicy_remaining):
		_update_status()


func _update_status() -> void:
	_last_seconds = ceili(session.spicy_remaining)
	var progress := tr("주문 도장 %d") % session.ramen_stamps
	if session.station_unlocked():
		progress += " · " + tr("역 앞 가판대 해금")
	elif session.gold_ramen_chance() == 1.0:
		progress += " · " + tr("골드 라면 확정")
	if _last_seconds > 0:
		progress += "\n" + tr("매운맛 피버 %d초") % _last_seconds
	status.text = progress
	status_panel.size = Vector2(status.get_minimum_size().x + 32, 44 if _last_seconds <= 0 else 64)
	status_panel.position = Vector2(1136 - status_panel.size.x, 16)


func configure_draw(coin: Control, index: int) -> void:
	coin.target = PURCHASE_RECT.position + Vector2(18, 42)
	coin.machine = cabinet
	coin.tint = get_theme_color("accent_color", "Label")
	coin.winner = index
	for i in _cups.size():
		if _cups[i].visible:
			coin.slots.append(i)
			coin.shelves[i] = _cups[i].get_rect().get_center() + Vector2(0, 17)


func create_catalog(close_action: Callable) -> Control:
	var canvas := Control.new()
	canvas.size = Vector2(1152, 648)
	var machine := _texture(canvas, MACHINE, Rect2(134, 4, 480, 640))
	for i in _cups.size():
		var slot := Button.new()
		slot.position = (_cups[i].position * 480 / MACHINE_RECT.size.x).round()
		slot.size = Vector2(80, 80)
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.accessibility_name = RAMEN.DATA[i][1]
		for state in ["normal", "hover", "pressed", "focus"]:
			slot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		slot.pressed.connect(_select.bind(i))
		slot.draw.connect(_draw_selection.bind(slot, i))
		machine.add_child(slot)
		slots.append(slot)
		_texture(slot, _cups[i].texture, Rect2(2, 2, 76, 76)).name = "Cup"
		var lock := LOCK.new()
		lock.name = "Lock"
		lock.position = Vector2(58, 54)
		slot.add_child(lock)
		_texture(slot, CHECK, Rect2(56, 56, 20, 16)).name = "Check"
	var detail := Panel.new()
	detail.theme_type_variation = &"InfoPanel"
	detail.position = Vector2(626, 90)
	detail.size = Vector2(364, 468)
	canvas.add_child(detail)
	_label(detail, _balance, 20)
	_art = _texture(detail, null, Rect2(106, 54, 152, 152))
	_label(detail, _title, 210)
	_label(detail, _count, 250)
	_label(detail, _effect, 298)
	_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(detail, _chance, 378)
	unlock.theme_type_variation = &"PrimaryButton"
	unlock.position = Vector2(32, 376)
	unlock.size = Vector2(300, 64)
	unlock.add_theme_font_size_override("font_size", 21)
	unlock.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	unlock.pressed.connect(func() -> void: unlock_requested.emit(selected))
	detail.add_child(unlock)
	var close := Button.new()
	close.theme_type_variation = &"SecondaryButton"
	close.position = Vector2(712, 570)
	close.size = Vector2(192, 64)
	close.text = "닫기"
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.pressed.connect(close_action)
	canvas.add_child(close)
	return canvas


func _label(panel: Panel, label: Label, top: int) -> void:
	label.theme_type_variation = &"InfoTitle" if label == _title else &"InfoBody"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(20, top)
	label.size = Vector2(panel.size.x - 40, 32)
	panel.add_child(label)


func _draw_selection(slot: Button, index: int) -> void:
	var color := get_theme_color("accent_color", "Label")
	if selected == index:
		slot.draw_rect(Rect2(Vector2.ZERO, slot.size), get_theme_color("font_color", "InfoTitle"),
			false, 6)
		slot.draw_rect(Rect2(2, 2, 76, 76), color, false, 3)
	if slot.is_hovered() or slot.has_focus():
		slot.draw_rect(Rect2(4, 4, 72, 72), get_theme_color("font_color", "Label"), false, 2)
	if slot.is_pressed():
		slot.draw_rect(Rect2(Vector2.ZERO, slot.size), Color(color, 0.4))


func _select(index: int) -> void:
	selected = index
	refresh_catalog()


func refresh_catalog() -> void:
	for i in slots.size():
		var open: bool = session.ramen_visible(RAMEN.DATA[i])
		var slot := slots[i]
		slot.get_node("Cup").modulate.a = 1.0 if open or selected == i else 0.4
		var lock: LOCK = slot.get_node("Lock")
		lock.visible = not open
		lock.available = session.ramen_stamps >= RAMEN.DATA[i][4]
		lock.queue_redraw()
		slot.get_node("Check").visible = session.ramen_count(RAMEN.DATA[i][0]) > 0
		slot.queue_redraw()
	var item: Array = RAMEN.DATA[selected]
	_balance.text = tr("주문 도장 %d") % session.ramen_stamps
	_title.text = tr(item[1])
	DESIGN.fit_text(_title, 324, 28)
	_art.texture = _cups[selected].texture
	_count.text = tr("획득 %d개 · 강화 %d/%d") % [
		session.ramen_count(item[0]), session.ramen_level(item[0]), item[3]
	]
	DESIGN.fit_text(_count, 324, 18)
	_effect.text = tr(item[2])
	unlock.visible = not session.ramen_visible(item)
	unlock.text = tr("도장 %d개로 해금") % item[4]
	unlock.disabled = session.ramen_stamps < item[4]
	_chance.visible = not unlock.visible and item[0] == RAMEN.GOLD and not session.station_unlocked()
	_chance.text = tr("추첨 확률 %s") % ("%.1f%%" % (100 * session.gold_ramen_chance()))
