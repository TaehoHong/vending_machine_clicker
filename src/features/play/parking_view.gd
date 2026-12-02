extends Control

const RAMEN = preload("res://src/data/ramen_catalog.gd")
const BACKGROUND = preload("res://assets/parking/background.png")
const MACHINE = preload("res://assets/parking/machine.png")
const CUPS = preload("res://assets/parking/cups.png")
const MACHINE_RECT := Rect2(447, 164, 254, 338.67)
const PURCHASE_RECT := Rect2(641, 247, 37, 70)
const SHEET_X := [0, 405, 870, 1265]
const SHEET_Y := [0, 410, 795, 1243]

var session: RefCounted
var status := Label.new()
var price := Label.new()
var catalog: RichTextLabel
var _cups: Array[TextureRect] = []
var _last_seconds := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cabinet := _texture(MACHINE, MACHINE_RECT)
	for i in RAMEN.DATA.size():
		var column := i % 3
		@warning_ignore("integer_division")
		var row := i / 3
		var atlas := AtlasTexture.new()
		atlas.atlas = CUPS
		atlas.filter_clip = true
		atlas.region = Rect2(
			SHEET_X[column], SHEET_Y[row], SHEET_X[column + 1] - SHEET_X[column],
			SHEET_Y[row + 1] - SHEET_Y[row]
		)
		var icon := _texture(atlas, Rect2(42 + column * 45, 74 + row * 46, 42, 42))
		icon.reparent(cabinet, false)
		_cups.append(icon)
	price.position = PURCHASE_RECT.position + Vector2(3, 6)
	price.size = Vector2(32, 17)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price.add_theme_font_size_override("font_size", 11)
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(price)
	var panel := PanelContainer.new()
	panel.position = Vector2(827, 16)
	panel.custom_minimum_size = Vector2(305, 60)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 16)
	panel.add_child(status)
	add_child(panel)


func _texture(image: Texture2D, rect: Rect2) -> TextureRect:
	var view := TextureRect.new()
	view.texture = image
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.position = rect.position
	view.size = rect.size
	add_child(view)
	return view


func refresh(price_text: String) -> void:
	price.text = price_text
	for i in _cups.size():
		var item: Array = RAMEN.DATA[i]
		_cups[i].visible = session.ramen_visible(item)
	_update_status()


func refresh_timer() -> void:
	if _last_seconds != ceili(session.spicy_remaining):
		_update_status()


func _update_status() -> void:
	_last_seconds = ceili(session.spicy_remaining)
	var progress := tr("주문 도장 %d / %d") % [
		mini(session.ramen_purchases, RAMEN.STAMP_TARGET), RAMEN.STAMP_TARGET
	]
	if session.station_unlocked():
		progress = tr("역 앞 가판대 해금")
	elif session.ramen_purchases >= RAMEN.STAMP_TARGET:
		progress = tr("다음 구매 · 골드 라면 확정")
	if _last_seconds > 0:
		progress += tr("\n매운맛 피버 %d초") % _last_seconds
	status.text = tr("주차장") + "\n" + progress


func create_catalog(close_action: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = tr("컵라면과 능력")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	catalog = RichTextLabel.new()
	catalog.bbcode_enabled = false
	catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog.add_theme_font_size_override("normal_font_size", 18)
	box.add_child(catalog)
	var close := Button.new()
	close.text = tr("닫기")
	close.pressed.connect(close_action)
	box.add_child(close)
	return panel


func refresh_catalog() -> void:
	var lines: PackedStringArray = []
	for item: Array in RAMEN.DATA:
		var count: int = session.ramen_count(item[0])
		var state := tr("획득 %d개") % count
		if not session.ramen_visible(item):
			state = tr("유료 구매 %d회 후 진열") % item[4]
		lines.append("%s · %s\n%s" % [tr(item[1]), state, tr(item[2])])
	catalog.text = "\n\n".join(lines)
