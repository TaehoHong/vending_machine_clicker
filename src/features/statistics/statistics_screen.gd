extends Control

signal closed

const DESIGN = preload("res://src/shared/ui/design_view.gd")
const AMOUNTS = preload("res://src/shared/formatting/amount_format.gd")
const COIN = preload("res://src/shared/ui/icons/coin_gold.svg")
const CAN = preload("res://src/shared/ui/icons/can_icon.svg")
const C = preload("res://src/data/stage_catalog.gd")
const TAB_TITLES = ["요약", "상품", "재화·활동"]
const GOLD_SOURCES = [
	["수색", "gold_search"], ["펀치", "gold_punch"],
	["퀘스트", "gold_quest"], ["시설", "gold_facility"],
]
# 원본의 청록 밑줄은 현재 탭을 표시하고 버튼 테마의 금색 포커스는 키보드 위치를 표시한다.
const SELECTED_LINE := Color("#67DDEA")

var session: RefCounted
var tabs: Array[Button] = []
var stage_filter: int = 0
var category_filter: int = 0
@onready var body: VBoxContainer = $Canvas/Sheet/Scroll/Body
@onready var criteria_button: Button = $Canvas/Sheet/Criteria
@onready var scroll: ScrollContainer = $Canvas/Sheet/Scroll


func _ready() -> void:
	resized.connect(_layout)
	for action: Button in [criteria_button, $Canvas/Sheet/Back, $Canvas/Info/Close]:
		style_action(action)
	for i in TAB_TITLES.size():
		var tab := Button.new()
		tab.text = TAB_TITLES[i]
		tab.custom_minimum_size.x = 252
		style_action(tab)
		tab.toggle_mode = true
		tab.pressed.connect(_show_tab.bind(i))
		$Canvas/Sheet/Tabs.add_child(tab)
		var line := ColorRect.new()
		line.name = "Selected"
		line.color = SELECTED_LINE
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_left = 16
		line.offset_right = -16
		line.offset_top = 0
		line.offset_bottom = 4
		tabs.append(tab)
	criteria_button.pressed.connect(_show_criteria)
	$Canvas/Sheet/Back.pressed.connect(go_back)
	$Canvas/Info/Close.pressed.connect(go_back)
	scroll.gui_input.connect(_scroll_input)
	_layout()


# 통계의 48px 조작 영역에 맞춰 공통 Pixel A의 그림은 유지하고 글자 안쪽 여백을 맞춘다.
static func style_action(button: Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 24)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var source := DESIGN.THEME.get_stylebox(state, "PixelHudButton")
		var style := source.duplicate() as StyleBoxTexture
		style.texture_margin_top = 12
		style.texture_margin_bottom = 14
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		button.add_theme_stylebox_override(state, style)


func _layout() -> void:
	DESIGN.fit($Canvas, size)


func open(game_session: RefCounted) -> void:
	session = game_session
	stage_filter = 0
	category_filter = 0
	$Canvas/Info.hide()
	$Canvas/Sheet.show()
	show()
	_show_tab(0)
	tabs[0].grab_focus()


func _show_tab(index: int) -> void:
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == index)
		tabs[i].get_node("Selected").visible = i == index
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	match index:
		0: _summary()
		1: _products()
		2: _activity()
	if session.stats.partial:
		var notice := _label(body, tr("이전 저장의 골드·시간·활동은 집계를 시작한 시점부터 표시합니다."), &"MenuCaption")
		notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _show_criteria() -> void:
	$Canvas/Sheet.hide()
	$Canvas/Info/Text.text = tr("현재 저장에서 실제로 받은 보상과 지출을 집계합니다.")
	if session.stats.partial:
		$Canvas/Info/Text.text += "\n" + tr("이전 저장의 골드·시간·활동은 집계를 시작한 시점부터 표시합니다.")
	$Canvas/Info.show()
	$Canvas/Info/Close.grab_focus()


func go_back() -> void:
	if $Canvas/Info.visible:
		$Canvas/Info.hide()
		$Canvas/Sheet.show()
		criteria_button.grab_focus()
	else:
		closed.emit()


func _scroll_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and scroll.has_focus():
		match event.keycode:
			KEY_DOWN: scroll.scroll_vertical += 40
			KEY_UP: scroll.scroll_vertical -= 40
			KEY_PAGEDOWN: scroll.scroll_vertical += int(scroll.size.y)
			KEY_PAGEUP: scroll.scroll_vertical -= int(scroll.size.y)
			_: return
		scroll.accept_event()


func _label(parent: Control, value: String, role: StringName = &"MenuBody") -> Label:
	var label := Label.new()
	label.theme_type_variation = role
	label.text = value
	parent.add_child(label)
	return label


func _columns(parent: Control, gap: int) -> HBoxContainer:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", gap)
	parent.add_child(columns)
	return columns


func _column(parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	parent.add_child(column)
	return column


func _heading(parent: Control, title: String) -> void:
	var label := _label(parent, tr(title), &"Label")
	label.custom_minimum_size.y = 32
	label.add_theme_font_size_override("font_size", 24)


func _row(parent: Control, title: String, value: String) -> Label:
	var row := _columns(parent, 16)
	row.custom_minimum_size.y = 32
	_label(row, tr(title)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var amount := _label(row, value)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return amount


func _exact_gold(label: Label, gold: int) -> void:
	label.tooltip_text = "%s Gold" % AMOUNTS.format_amount(gold)
	label.accessibility_description = label.tooltip_text
	label.mouse_filter = Control.MOUSE_FILTER_STOP


func _gold_row(parent: Control, title: String, gold: int) -> void:
	_exact_gold(_row(parent, title, AMOUNTS.format_gold(gold)), gold)


func _summary() -> void:
	var stats: Dictionary = session.stats
	var gold: int = 0
	for source: Array in GOLD_SOURCES:
		gold += int(stats[source[1]])
	var species: int = 0
	for i in session.DRINK_DATA.size():
		if session.ROUTE.count(session, C.DRINK + i) > 0:
			species += 1
	for i in session.RAMEN.DATA.size():
		if session.ROUTE.count(session, C.RAMEN + i) > 0:
			species += 1
	for item: int in range(C.ITEMS.size()) + range(C.EXTRA, C.EXTRA + C.EXTRA_NAMES.size()):
		if session.ROUTE.count(session, item) > 0:
			species += 1
	var metrics := _columns(body, 32)
	var total := _metric(metrics, "누적 획득 골드", AMOUNTS.format_gold(gold))
	_exact_gold(total, gold)
	var purchases: int = session.purchase_count + session.ramen_purchases
	for n: int in session.stage_buys.values():
		purchases += n
	_metric(metrics, "상품 구매 횟수", AMOUNTS.format_amount(purchases))
	_metric(metrics, "획득 상품 종수", tr("%d종") % species)
	var seconds := int(stats.play_seconds)
	var elapsed := tr("%d시간 %d분") % [seconds / 3600, seconds / 60 % 60] if seconds >= 3600 else (
		tr("%d분 %d초") % [seconds / 60, seconds % 60]
	)
	_metric(metrics, "플레이 시간", elapsed)
	var details := _columns(body, 32)
	var sources := _column(details)
	_heading(sources, "출처별 골드")
	for source: Array in GOLD_SOURCES:
		var amount := int(stats[source[1]])
		_gold_row(sources, source[0], amount)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = maxi(1, gold)
		bar.value = amount
		bar.custom_minimum_size.y = 8
		sources.add_child(bar)
	var records := _column(details)
	_heading(records, "주요 기록")
	_records(records, "수색 성공률", "최고 수색 보상", stats.search_wins,
		stats.search_results, stats.search_best)
	_records(records, "펀치 성공률", "최고 펀치 보상", stats.punch_wins,
		stats.punch_hits, stats.punch_best)


func _records(
	parent: Control, rate: String, highest: String, wins: int, attempts: int, best: int
) -> void:
	var ratio := "—" if attempts == 0 else "%.1f%%" % (100.0 * wins / attempts)
	_row(parent, rate, ratio)
	if wins == 0:
		_row(parent, highest, "—")
	else:
		_gold_row(parent, highest, best)


func _metric(parent: Control, title: String, value: String) -> Label:
	var group := _column(parent)
	_label(group, tr(title), &"MenuCaption")
	var number := _label(group, value, &"AccentLabel")
	number.add_theme_font_size_override("font_size", 24)
	return number


func _products() -> void:
	var filters := _columns(body, 16)
	var stages := ["전체 스테이지"]
	var categories := ["전체 분류"]
	for place: String in C.IDS:
		if not session.ROUTE.unlocked(session, place):
			break
		stages.append(C.NAMES[C.IDS.find(place)])
		for category in C.CATEGORIES.size():
			if _has_category(place, category) and C.CATEGORIES[category] not in categories:
				categories.append(C.CATEGORIES[category])
	_filter(filters, "스테이지", stages, stage_filter, true)
	_filter(filters, "분류", categories, category_filter, false)
	for index in range(1, stages.size()):
		var place: String = C.IDS[index - 1]
		if stage_filter not in [0, index]:
			continue
		if category_filter == 0 or _has_category(place, category_filter - 1):
			_product_group(place)


func _has_category(place: String, category: int) -> bool:
	if place in ["alley", "parking"]:
		return C.IDS.find(place) == category
	for item: int in C.SHELVES[place]:
		if C.category(item) == category:
			return true
	return false


func _product_group(place: String) -> void:
	var local := place in C.SHELVES
	var ramen := place == "parking"
	var machine := _columns(body, 16)
	machine.custom_minimum_size.y = 32
	var title := tr("컵라면") if ramen else tr("음료 자판기")
	if local:
		title = tr(C.NAMES[C.IDS.find(place)])
	_label(machine, title).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(machine, tr("구매 횟수"), &"MenuCaption")
	var count: int = session.ramen_purchases if ramen else session.purchase_count
	if local:
		count = session.stage_buys.get(place, 0)
	_label(machine, AMOUNTS.format_amount(count))
	_label(machine, tr("지출 골드"), &"MenuCaption")
	var spent: int = session.stats.spent_ramen
	if local:
		spent = session.stage_spent.get(place, 0)
	elif not ramen and spent >= 0:
		spent = session.stats.spent_products - spent
		for amount: int in session.stage_spent.values():
			spent -= amount
	if spent < 0:
		_label(machine, "—")
	else:
		_exact_gold(_label(machine, AMOUNTS.format_gold(spent)), spent)
	var grid := GridContainer.new()
	grid.name = place if local else ("RamenCatalog" if ramen else "Catalog")
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	var items: Array = C.SHELVES.get(place, [])
	if not local:
		var start := C.RAMEN if ramen else C.DRINK
		for index: int in (session.RAMEN.ORDER if ramen else C.DRINK_ORDER):
			items.append(start + index)
	for item: int in items:
		if category_filter != 0 and C.category(item) != category_filter - 1:
			continue
		var row := _columns(grid, 8)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size.y = 48
		_icon(row, C.texture(item, place), Vector2(32 if C.category(item) == 0 else 48, 48))
		var name_label := _label(row, tr(C.item_name(item)))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		name_label.tooltip_text = name_label.text
		var quantity: int = session.stage_items.get(place, {}).get(item, 0)
		if ramen:
			quantity = session.ramen_count(session.RAMEN.DATA[item - C.RAMEN][0])
		elif not local:
			quantity = session.drink_count(item - C.DRINK)
		_label(row, AMOUNTS.format_amount(quantity))


func _filter(
	parent: Control, title: String, choices: Array, chosen: int, stage: bool
) -> void:
	var filter := OptionButton.new()
	style_action(filter)
	filter.custom_minimum_size = Vector2(300, 48)
	filter.accessibility_name = tr(title)
	for choice: String in choices:
		filter.add_item(tr(choice))
	filter.select(chosen)
	filter.disabled = session.purchase_count + session.ramen_purchases == 0
	filter.item_selected.connect(_filter_products.bind(stage))
	parent.add_child(filter)


func _filter_products(index: int, stage: bool) -> void:
	if stage:
		stage_filter = index
		if index and category_filter and not _has_category(C.IDS[index - 1], category_filter - 1):
			category_filter = 0
	else:
		category_filter = index
		if index and stage_filter and not _has_category(C.IDS[stage_filter - 1], index - 1):
			stage_filter = 0
	_show_tab(1)
	body.get_child(0).get_child(0 if stage else 1).grab_focus()


func _icon(parent: Control, texture: Texture2D, area: Vector2) -> void:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = area
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)


func _activity() -> void:
	var stats: Dictionary = session.stats
	var groups := _columns(body, 24)
	var gold := _column(groups)
	var gold_title := _columns(gold, 8)
	_icon(gold_title, COIN, Vector2(24, 24))
	_heading(gold_title, "골드 획득")
	for source: Array in GOLD_SOURCES:
		_gold_row(gold, source[0], stats[source[1]])
	_heading(gold, "골드 지출")
	_gold_row(gold, "상품 구매", stats.spent_products)
	_gold_row(gold, "시설 강화", stats.spent_upgrades)
	var materials := _column(groups)
	var can_title := _columns(materials, 8)
	_icon(can_title, CAN, Vector2(24, 24))
	_heading(can_title, "빈캔")
	_row(materials, "보유", AMOUNTS.format_amount(session.cans))
	_row(materials, "누적 획득", AMOUNTS.format_amount(session.collected_cans()))
	_row(materials, "누적 소비", AMOUNTS.format_amount(stats.spent_cans))
	_heading(materials, "시설 보상")
	_gold_row(materials, "골드 수령", stats.gold_facility)
	_row(materials, "빈캔 직접 수령", AMOUNTS.format_amount(stats.manual_cans))
	_row(materials, "빈캔 자동 수집", AMOUNTS.format_amount(stats.auto_cans))
	if session.parking_unlocked():
		_heading(materials, "해금 도장")
		_row(materials, C.NAMES[1], AMOUNTS.format_amount(session.ramen_stamps))
		for place: String in C.SHELVES:
			if session.ROUTE.unlocked(session, place):
				var stamps := AMOUNTS.format_amount(session.stage_stamps.get(place, 0))
				_row(materials, C.NAMES[C.IDS.find(place)], stamps)
	var actions := _column(groups)
	_heading(actions, "수색·펀치")
	_row(actions, "수색 클릭", AMOUNTS.format_amount(stats.search_clicks))
	_row(actions, "수색 완료", AMOUNTS.format_amount(stats.search_results))
	_row(actions, "수색 성공", AMOUNTS.format_amount(stats.search_wins))
	_row(actions, "수색 꽝", AMOUNTS.format_amount(stats.search_results - stats.search_wins))
	_row(actions, "펀치 타격", AMOUNTS.format_amount(stats.punch_hits))
	_row(actions, "펀치 성공", AMOUNTS.format_amount(stats.punch_wins))
	_row(actions, "펀치 꽝", AMOUNTS.format_amount(stats.punch_hits - stats.punch_wins))
