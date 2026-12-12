extends Control

const C = preload("res://src/data/stage_catalog.gd")
const MACHINES = preload("res://assets/stages/machines.png")
const MACHINE := Rect2(422, 102, 308, 436)
const OUTLET := Vector2(576, 464)

var session: RefCounted
var cabinet := TextureRect.new()
var shelf: Array[TextureRect] = []
var _items: Array = []
var _rows: Array[TextureRect] = []


func setup(state: RefCounted) -> void:
	session = state
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cabinet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabinet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cabinet.position = MACHINE.position
	cabinet.size = MACHINE.size
	add_child(cabinet)
	# 기존 원화의 빈 선반 한 단을 반복해 기기 외곽과 투입부는 그대로 둔다.
	var row_art := _slice(MACHINES, Rect2(82, 196, 249, 89))
	for row in 3:
		var backing := _shelf_art()
		backing.texture = row_art
		_rows.append(backing)
	for slot in C.DRINK_ORDER.size():
		var product := _shelf_art()
		product.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		product.size = Vector2(32, 32)
		shelf.append(product)


func _shelf_art() -> TextureRect:
	var image := TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cabinet.add_child(image)
	return image


func _layout_shelf(bounds: Rect2, items: Array) -> void:
	_items = items
	var cell := bounds.size / Vector2(5, 3)
	for row in _rows.size():
		_rows[row].position = bounds.position + Vector2(0, row * cell.y)
		_rows[row].size = Vector2(bounds.size.x, cell.y)
	for slot in shelf.size():
		var x := (slot % 5 + 0.5) * cell.x
		var y := (floori(slot / 5.0) + 1) * cell.y - 8
		shelf[slot].position = (bounds.position + Vector2(x - 16, y - 32)).round()


func enter() -> Texture2D:
	var index := C.IDS.find(session.stage) - 2
	var column: int = [14, 439, 868][index % 3]
	cabinet.texture = _slice(MACHINES, Rect2(column, 0 if index < 3 else 596, 425, 594))
	# 원화의 아래쪽 세 기기는 간판 아래 진열창이 5px 높다.
	var top := 137 if index < 3 else 132
	_layout_shelf(Rect2(48, top, 180, 138), C.SHELVES[session.stage])
	for slot in shelf.size():
		shelf[slot].texture = C.texture(_items[slot], session.stage)
	rebuild()
	var bg_top: int = [2, 386, 769][floori(index / 2.0)]
	return _slice(preload("res://assets/stages/places.png"),
		Rect2(2 if index % 2 == 0 else 686, bg_top, 678, 378))


func _slice(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	atlas.filter_clip = true
	return atlas


# 능력창은 배출과 결제 노드 없이 같은 본체와 선반만 확대한다.
func catalog_art() -> Dictionary:
	return {
		"body": cabinet.texture, "size": cabinet.size,
		"row": _rows[0].texture, "bounds": _rows.front().get_rect().merge(_rows.back().get_rect()),
		"product": shelf[0].get_rect(),
	}


func rebuild() -> void:
	for slot in shelf.size():
		shelf[slot].visible = session.stage_visible(slot)


func configure_draw(coin: Control, item: int) -> void:
	coin.machine = cabinet
	coin.tint = get_theme_color("accent_color", "Label")
	coin.winner = item
	for slot in shelf.size():
		if shelf[slot].visible:
			var key: int = _items[slot]
			coin.slots.append(key)
			coin.shelves[key] = shelf[slot].get_rect().get_center() + Vector2(0, 17)
