extends Control

const IDLE_SECONDS: float = 60.0
const SWIPE_SECONDS: float = 0.19
const DUST_SECONDS: float = 0.36
const GLOW = preload("res://src/features/play/effects/search_glow.svg")
const DUST_COLORS: Array[Color] = [Color("937960"), Color("bca084"), Color("dbba94")]

var idle_seconds: float = 0.0
var blocked: bool = false
var fever_active: bool = false
var showing: bool = true
var elapsed: float = 0.0
var fade: Tween
var hand: Control
var _guide_alpha: float = 1.0
var _next_direction: float = 1.0
var _taps: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(48, 54)
	hand = preload("res://src/features/play/effects/search_guide.tscn").instantiate()
	add_child(hand)
	hand.pivot_offset = hand.size * 0.5

func _process(delta: float) -> void:
	if not blocked and not fever_active:
		elapsed += delta
		idle_seconds += delta
		if not showing and idle_seconds >= IDLE_SECONDS:
			_set_showing(true)
	if not _taps.is_empty():
		for i in range(_taps.size() - 1, -1, -1):
			_taps[i].age += delta
			if _taps[i].age >= DUST_SECONDS:
				_taps.remove_at(i)
		queue_redraw()
	visible = not blocked
	_update_hand()

func notify_search_click(point: Vector2, progress: float, found_coin: bool) -> void:
	idle_seconds = 0.0
	_set_showing(false)
	_taps.append({
		"point": get_global_transform().affine_inverse() * point,
		"age": 0.0,
		"direction": _next_direction,
		"strength": smoothstep(0.3, 1.0, progress),
		"found_coin": found_coin,
	})
	_next_direction *= -1.0
	if _taps.size() > 10:
		_taps.pop_front()
	_update_hand()
	queue_redraw()

func _set_showing(value: bool) -> void:
	if showing == value:
		return
	showing = value
	if fade and fade.is_valid():
		fade.kill()
	fade = create_tween()
	var duration := 0.65 if value else DUST_SECONDS
	fade.tween_property(self, "_guide_alpha", 1.0 if value else 0.0, duration).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_OUT)

func _update_hand() -> void:
	var reduced: bool = get_node("/root/Preferences").values.reduce_motion
	hand.position = Vector2(0, -8.0 if reduced else -8.0 + floorf(sin(elapsed * 4.0) * 3.0))
	hand.scale = Vector2.ONE
	hand.rotation = 0.0
	hand.modulate.a = 0.0 if fever_active else _guide_alpha
	if _taps.is_empty():
		return
	var tap: Dictionary = _taps.back()
	var direction: float = tap.direction
	var u := smoothstep(0.0, SWIPE_SECONDS, tap.age)
	var push := 1.0 - u
	var center: Vector2 = tap.point
	center += Vector2(12, 26) if reduced else Vector2(
		12 + direction * lerpf(18.0, -7.0, u), 27 - 29 * push
	)
	hand.position = center - hand.pivot_offset
	if not reduced:
		hand.scale = Vector2(1.0 + 0.10 * push, 1.0 - 0.13 * push)
		hand.rotation = deg_to_rad(13.0) * direction * push
	hand.modulate.a = 1.0 - smoothstep(SWIPE_SECONDS, DUST_SECONDS, tap.age)

func _draw() -> void:
	var warm: Color = get_theme_color("font_color", "AccentLabel")
	var reduced: bool = get_node("/root/Preferences").values.reduce_motion
	for tap in _taps:
		var point: Vector2 = tap.point
		var strength: float = tap.strength
		var age: float = tap.age
		var direction: float = tap.direction
		var scrape := 1.0 - clampf(age / 0.14, 0.0, 1.0)
		var glow := scrape * lerpf(0.45, 0.90, strength)
		if tap.found_coin:
			glow = 1.0 - smoothstep(0.02, DUST_SECONDS, age)
		var halo_size := Vector2(138, 30) if tap.found_coin else Vector2(106, 23)
		draw_texture_rect(GLOW, Rect2(point - halo_size * 0.5, halo_size), false,
			Color(1.0, 1.0, 1.0, glow))
		if scrape > 0.0:
			var reach := lerpf(28.0, 44.0, strength)
			warm.a = scrape * lerpf(0.55, 0.95, strength)
			for side in [-1.0, 1.0]:
				draw_line(point + Vector2(side * 9, 0), point + Vector2(side * reach, 0),
					warm, 2.0)
			if not reduced:
				var trailing := point + Vector2(direction * 22, 13)
				draw_line(trailing, trailing + Vector2(direction * 13, 4), warm, 2.0)
				draw_line(trailing + Vector2(direction * 7, 7),
					trailing + Vector2(direction * 24, 11), warm, 2.0)
		if not reduced:
			_draw_dust(point, age, direction, strength, tap.found_coin)

func _draw_dust(point: Vector2, age: float, direction: float, strength: float, found: bool) -> void:
	var alpha := 1.0 - smoothstep(0.10, DUST_SECONDS, age)
	var count := 15 if found else 7 + int(3.0 * strength)
	var warm := get_theme_color("font_color", "AccentLabel")
	for i in range(count):
		var side := (-1.0 if i % 2 == 0 else 1.0) if found else direction
		var speed := lerpf(72.0, 155.0, float(i * 5 % 11) / 10.0) * (1.0 + 0.28 * strength)
		var lift := lerpf(55.0, 138.0, float(i * 7 % 13) / 12.0)
		var offset := Vector2(side * (10 + age * speed), -lift * age + 180.0 * age * age)
		var pixel := Vector2.ONE * maxf(2.0, roundf((4 + i % 3) * alpha))
		var color := warm if found or i >= 7 else DUST_COLORS[i % DUST_COLORS.size()]
		color.a = alpha * (1.0 if found else 0.86)
		var position := (point + offset).snapped(Vector2(2, 2))
		draw_rect(Rect2(position, pixel), color)
