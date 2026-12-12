extends ColorRect

signal selected(place: String)
signal closed

const DESIGN = preload("res://src/shared/ui/design_view.gd")
const STAGES = preload("res://src/data/stage_catalog.gd")
const DAY = preload("res://assets/stages/travel_map.png")
const PIN = preload("res://src/shared/ui/icons/hud_buttons/icons/pin.svg")
const LOCK = preload("res://src/shared/ui/icons/hud_buttons/icons/lock.svg")
# 낮 거리 원화에서 위쪽은 왼쪽부터, 아래쪽은 오른쪽부터 순서대로 배치된다.
const CENTERS := [153, 414, 696, 980, 999, 695, 417, 149]
const WINDOWS := [
	Rect2(275, 260, 55, 50), Rect2(696, 252, 54, 39),
	Rect2(926, 267, 71, 40), Rect2(1518, 258, 67, 49),
	Rect2(1536, 713, 80, 55), Rect2(1090, 712, 64, 56),
	Rect2(503, 712, 75, 53), Rect2(312, 712, 70, 55),
]

var canvas := TextureRect.new()
var close_button := Button.new()
var destinations: Dictionary[String, Button] = {}


func _ready() -> void:
	hide()
	# 퀘스트 보상 연출(110)이 남아 있어도 지도 위에 겹치지 않는다.
	z_index = 120
	focus_behavior_recursive = FOCUS_BEHAVIOR_ENABLED
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = get_theme_color("font_color", "InfoTitle")
	canvas.texture = DAY
	canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	canvas.texture_filter = TEXTURE_FILTER_LINEAR
	canvas.size = Vector2(1152, 648)
	add_child(canvas)
	resized.connect(func() -> void: DESIGN.fit(canvas, size))
	close_button.theme_type_variation = &"PlayHudButton"
	close_button.icon = preload("res://src/shared/ui/icons/hud_buttons/icons/close.svg")
	close_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.expand_icon = true
	close_button.accessibility_name = "닫기"
	close_button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	close_button.position = Vector2(1088, 16)
	close_button.size = Vector2(48, 48)
	close_button.pressed.connect(closed.emit)
	canvas.add_child(close_button)


func open(session: RefCounted) -> void:
	for old: Button in destinations.values():
		canvas.remove_child(old)
		old.queue_free()
	destinations.clear()
	for i in STAGES.IDS.size():
		_add_place(session, i)
	DESIGN.fit(canvas, size)
	show()
	close_button.grab_focus()


func _add_place(session: RefCounted, i: int) -> void:
	var place: String = STAGES.IDS[i]
	var here: bool = session.stage == place
	var locked: bool = not session.ROUTE.unlocked(session, place)
	var button := Button.new()
	var clear := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, clear)
	button.disabled = here
	button.position = Vector2(CENTERS[i] - 127, 54 if i < 4 else 370)
	button.size = Vector2(254, 248)
	button.accessibility_name = tr(STAGES.NAMES[i])
	canvas.add_child(button)
	destinations[place] = button
	var found := _shelf(session, i, button)
	var plate := Panel.new()
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	button.add_child(plate)
	var title := _label(plate, button.accessibility_name, &"HudTitle", Rect2(37, 2, 0, 32))
	var width := clampf(title.get_minimum_size().x + 58, 116, 228)
	plate.position = Vector2((button.size.x - width) / 2, 188)
	plate.size = Vector2(width, 37)
	DESIGN.fit_text(title, width - 48, 20)
	var tag: Label
	var normal := "normal"
	if locked:
		normal = "disabled"
		var prior: String = STAGES.IDS[i - 1]
		var item := STAGES.item_at(prior, session.ROUTE.GOLD_SLOT)
		var hint := tr("%s 획득") % tr(STAGES.item_name(item))
		tag = _label(button, hint, &"MapHint", Rect2(9, 223, 236, 26))
		var hint_width := clampf(tag.get_minimum_size().x + 24, width, 236)
		DESIGN.fit_text(tag, hint_width, 17)
		tag.position.x = (button.size.x - hint_width) / 2
		tag.hide()
		button.accessibility_name += " · " + tr("잠김") + " · " + hint
		title.add_theme_color_override("font_color", get_theme_color("font_color", "Label"))
		_icon(plate, LOCK, Rect2(13, 8, 16, 19))
	else:
		_label(plate, "%02d" % (i + 1), &"HudProgress", Rect2(8, 2, 26, 32))
		tag = _label(button, "%d / 15" % found, &"MapCount", Rect2(87, 223, 80, 25))
		if here:
			normal = "hover"
			_icon(button, PIN, Rect2(110, -36, 34, 45))
			button.accessibility_name += " · " + tr("현재 위치")
		else:
			button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			button.pressed.connect(selected.emit.bind(place))
		button.accessibility_name += " · " + tag.text
	plate.add_theme_stylebox_override("panel", get_theme_stylebox(normal, "PlayHudButton"))
	if here:
		return
	var refresh := func() -> void:
		var active := button.is_hovered() or button.has_focus()
		var state := normal
		if locked:
			tag.visible = active
		elif active:
			state = "pressed" if button.button_pressed else "hover"
		plate.add_theme_stylebox_override("panel", get_theme_stylebox(state, "PlayHudButton"))
		plate.position.y = 184 if active and not button.button_pressed else 188
		tag.position.y = plate.position.y + 35
	for event in [button.mouse_entered, button.mouse_exited, button.focus_entered,
			button.focus_exited, button.button_down, button.button_up]:
		event.connect(refresh)


func _label(parent: Control, caption: String, style: StringName, rect: Rect2) -> Label:
	var label := Label.new()
	label.theme_type_variation = style
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.text = caption
	label.position = rect.position
	label.size = rect.size
	parent.add_child(label)
	return label


func _icon(parent: Control, texture: Texture2D, rect: Rect2) -> void:
	var icon := TextureRect.new()
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = texture
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	icon.position = rect.position
	icon.size = rect.size
	parent.add_child(icon)


func _shelf(session: RefCounted, i: int, button: Button) -> int:
	var place: String = STAGES.IDS[i]
	var window: Rect2 = WINDOWS[i]
	var factor := canvas.size / DAY.get_size()
	var start := window.position * factor - button.position
	var cell := window.size * factor / Vector2(5, 3)
	var products: Array[Texture2D] = []
	var found := 0
	var collected: Array[bool] = []
	for slot in STAGES.DRINK_ORDER.size():
		products.append(STAGES.texture(STAGES.item_at(place, slot), place))
		collected.append(session.stage_count(slot, place) > 0)
		if collected[slot]:
			found += 1
	button.draw.connect(func() -> void:
		button.draw_rect(Rect2(start, window.size * factor), get_theme_color("font_color", "Label"))
		for slot in products.size():
			var pos := start + Vector2(slot % 5, floori(slot / 5.0)) * cell
			var tint := Color.WHITE if collected[slot] else Color(0.72, 0.74, 0.79, 0.65)
			button.draw_texture_rect(products[slot], Rect2(pos, cell), false, tint)
	)
	return found
