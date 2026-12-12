extends Control

const PLATE = preload("res://src/features/play/effects/coin_slot_plate.svg")
const COIN = preload("res://src/shared/ui/icons/coin_gold.svg")
const REFLECTION = preload("res://src/features/play/effects/search_glow.svg")
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const ORIGIN := Vector2(649, 226)
const PAYMENT := Rect2(648, 238, 62, 76)
const PLATE_POSITION := Vector2(4, 59)
const INSERT := ORIGIN + PLATE_POSITION + Vector2(26, 10)

var _purchase: Button
var _search: Button
var _amount: Label
var _display_face: StyleBoxFlat
var _lcd_ink: Color
var _lcd_backlight: Color
var _affordable: bool = false
var _purchase_enabled: bool = false
var _search_enabled: bool = false


func bind_controls(purchase_button: Button, search_button: Button, price: Label) -> void:
	_purchase = purchase_button
	_search = search_button
	_amount = price
	var frame: Panel = DESIGN.shape(price.get_parent(), "가격 / LCD 프레임")
	_display_face = frame.get_theme_stylebox("panel").duplicate()
	frame.add_theme_stylebox_override("panel", _display_face)
	_lcd_ink = _display_face.bg_color
	_lcd_backlight = price.get_theme_color("font_color")
	for button: Button in [_purchase, _search]:
		button.mouse_entered.connect(queue_redraw)
		button.mouse_exited.connect(queue_redraw)
		button.focus_entered.connect(queue_redraw)
		button.focus_exited.connect(queue_redraw)
		button.button_down.connect(queue_redraw)
		button.button_up.connect(queue_redraw)
	_refresh_display()


func set_availability(can_afford: bool, can_purchase: bool, can_search: bool) -> void:
	if (
		_affordable == can_afford and _purchase_enabled == can_purchase
		and _search_enabled == can_search
	):
		return
	_affordable = can_afford
	_purchase_enabled = can_purchase
	_search_enabled = can_search
	_refresh_display()


func _refresh_display() -> void:
	if is_instance_valid(_amount):
		var backlit := _affordable and _purchase_enabled
		_display_face.bg_color = _lcd_backlight if backlit else _lcd_ink
		_amount.add_theme_color_override("font_color", _lcd_ink if backlit else _lcd_backlight)
	queue_redraw()


func _draw() -> void:
	# 투입판의 무늬 없는 강철 면과 모서리를 본체 전체에 공용으로 쓴다.
	draw_rect(Rect2(0, 4, 60, 146), _lcd_ink)
	draw_rect(Rect2(4, 0, 52, 154), _lcd_ink)
	draw_texture_rect_region(PLATE, Rect2(2, 6, 56, 142), Rect2(16, 4, 2, 10))
	draw_texture_rect_region(PLATE, Rect2(5, 2, 50, 5), Rect2(4, 1, 42, 2))
	draw_texture_rect_region(PLATE, Rect2(5, 148, 50, 4), Rect2(4, 17, 42, 2))
	draw_rect(Rect2(14, 110, 32, 18), _lcd_ink)
	draw_rect(Rect2(15, 128, 30, 2), get_theme_color("secondary_color", "Label"))
	draw_texture(PLATE, PLATE_POSITION)
	if not is_instance_valid(_purchase):
		return
	var accent := get_theme_color("font_color", "AccentLabel")
	var light := get_theme_color("font_color", "Label")
	if _purchase_enabled:
		var highlighted := _purchase.is_hovered() or _purchase.has_focus()
		var pressed := _purchase.is_pressed()
		if _affordable:
			var offset_y := 1 if pressed else 0
			var coin_bounds := Rect2(PLATE_POSITION + Vector2(2, 1 + offset_y), Vector2(16, 16))
			draw_texture_rect(COIN, coin_bounds, false)
			draw_rect(Rect2(PLATE_POSITION + Vector2(39, 6), Vector2(6, 5)), accent)
			draw_rect(Rect2(PLATE_POSITION + Vector2(39, 6), Vector2(4, 2)), light)
		if highlighted or pressed:
			var reflection := accent if _affordable else light
			draw_rect(Rect2(PLATE_POSITION + Vector2(23, 4), Vector2(2, 10)), reflection)
			draw_rect(Rect2(PLATE_POSITION + Vector2(25, 4), Vector2(4, 2)), reflection)
			draw_rect(Rect2(4, 57, 52, 2), Color(reflection, 0.86))
	if _search_enabled and (_search.is_hovered() or _search.has_focus() or _search.is_pressed()):
		# 반사광은 발 사이와 그 바로 앞 바닥에만 붙인다.
		var footprint := Rect2(-145, 294, 144, 14)
		draw_texture_rect(REFLECTION, footprint, false, Color(light, 0.75))
		draw_rect(Rect2(-121, 298, 37, 2), Color(accent, 0.85))
		draw_rect(Rect2(-84, 298, 47, 2), light)
