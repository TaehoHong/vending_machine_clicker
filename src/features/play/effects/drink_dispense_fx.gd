extends Control

const LAUNCH: float = 1.055
const SEND: float = 2.01
const ARRIVAL: float = 2.32
const RECEIPT_TAIL: float = 1.24
const REDUCED_ARRIVAL: float = 0.7

var outlet := Vector2.ZERO
var destination := Vector2.ZERO
var art: TextureRect
var elapsed: float = 0.0
var center := Vector2.ZERO
var is_cup := false
var is_gold := false
var reduced: bool = false
var tint: Color = Color.WHITE
var _gold: Color
var _bonus: Label


func _ready() -> void:
	art = TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(art)
	_bonus = Label.new()
	_bonus.name = "Bonus"
	_bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bonus.add_theme_font_size_override("font_size", 23)
	_bonus.add_theme_constant_override("outline_size", 5)
	add_child(_bonus)
	_gold = get_theme_color("accent_color", "Label")


func configure(texture: Texture2D, color: Color, label: String) -> void:
	art.texture = texture
	art.size = Vector2(122, 122)
	art.pivot_offset = art.size * 0.5
	tint = color
	_bonus.add_theme_color_override("font_color", tint.lightened(0.28))
	_bonus.text = label


func fit(design: Control) -> void:
	position = design.position
	scale = design.scale
	queue_redraw()


func clear_bonus() -> void:
	_bonus.hide()
	_bonus.text = ""


func advance(time: float) -> void:
	elapsed = time
	var launch_time: float = 0.2 if reduced else LAUNCH
	var last_visible := REDUCED_ARRIVAL + 0.22 if reduced else ARRIVAL
	art.visible = elapsed >= launch_time and elapsed < last_visible
	var age := elapsed - launch_time
	if art.visible:
		_pose_bottle(age, reduced)
	var receipt_age := elapsed - (REDUCED_ARRIVAL if reduced else ARRIVAL)
	_bonus.visible = receipt_age >= 0.0 and not _bonus.text.is_empty()
	if _bonus.visible:
		var lift := 0.0 if reduced else 8.0 * smoothstep(0.0, 0.23, receipt_age)
		_bonus.position = destination + Vector2(24.0, -54.0 - lift)
		_bonus.modulate.a = 1.0 - smoothstep(0.85, RECEIPT_TAIL, receipt_age)
	queue_redraw()


func _pose_bottle(age: float, stationary: bool) -> void:
	var apex := outlet + Vector2(12, -101)
	var resting := outlet + Vector2(3, 3)
	var art_scale: float = 0.55
	var angle: float = -1.36
	if stationary:
		center = outlet + Vector2(0, -32)
		art_scale = 0.68
		angle = 0.0
	elif age < 0.32:
		var step := 1.0 - pow(1.0 - age / 0.32, 2.55)
		center = outlet.lerp(apex, step)
		art_scale = lerpf(0.52, 1.0, step)
		angle = lerpf(-1.36, 0.21, step)
	elif age < 0.41:
		center = apex
		art_scale = 1.0
		angle = 0.21
	elif age < 0.75:
		var step := pow((age - 0.41) / 0.34, 2.0)
		center = apex.lerp(outlet, step)
		art_scale = lerpf(1.0, 0.65, step)
		angle = lerpf(0.21, -1.36, step)
	elif elapsed < SEND:
		var step := clampf((age - 0.75) / 0.23, 0.0, 1.0)
		center = outlet.lerp(resting, step) - Vector2(0, 19.0 * sin(PI * step))
		art_scale = lerpf(0.65, 0.55, step)
		angle = lerpf(-1.36, -1.61, step)
	else:
		var flight := inverse_lerp(SEND, ARRIVAL, elapsed)
		center = _streak_point(flight, 0)
		art_scale = lerpf(0.55, 0.12, smoothstep(0.1, 1.0, flight))
		angle = lerpf(-1.61, 0.27, flight)
	art.position = center - art.size * 0.5
	art.rotation = angle * 0.12 if is_cup else angle
	if is_gold:
		art_scale *= 1.4
	art.scale = Vector2.ONE * art_scale
	art.modulate.a = (
		1.0 - smoothstep(REDUCED_ARRIVAL, REDUCED_ARRIVAL + 0.22, elapsed)
		if stationary else 1.0 - smoothstep(ARRIVAL - 0.07, ARRIVAL, elapsed)
	)


func _draw() -> void:
	var age := elapsed - LAUNCH
	if not reduced and age >= 0.0 and age < 1.08:
		_glow(outlet, Vector2(88, 29), _gold, 1.0 - smoothstep(0.0, 0.32, age))
		_burst(outlet, age, 26, 245.0, 0.58, _gold)
		_burst(outlet, age - 0.75, 12, 139.0, 0.31, _gold)
		_burst(outlet + Vector2(12, -91), age - 0.31, 16, 144.0, 0.50, tint)
		if age < 0.20:
			_draw_outlet_rays(age)
		_draw_rays(age)
	if not reduced and elapsed >= SEND - 0.14 and elapsed < ARRIVAL + 0.18:
		_draw_streak()
	var receipt_age := elapsed - (REDUCED_ARRIVAL if reduced else ARRIVAL)
	if receipt_age >= 0.0 and receipt_age < 0.56:
		_glow(destination, Vector2(72, 61), tint, 1.0 - smoothstep(0.0, 0.42, receipt_age))
		if not reduced:
			_burst(destination, receipt_age, 19, 135.0, 0.52, tint)


func _glow(origin: Vector2, radius: Vector2, color: Color, power: float) -> void:
	if power <= 0.0:
		return
	draw_set_transform(origin, 0.0, Vector2(1, radius.y / radius.x))
	for i in range(7, 0, -1):
		draw_circle(Vector2.ZERO, radius.x * i / 7.0, Color(color, power * 0.055))
	draw_set_transform(Vector2.ZERO)


func _draw_outlet_rays(age: float) -> void:
	var progress := age / 0.20
	var color := Color(_gold.lightened(0.4), 1.0 - smoothstep(0.0, 1.0, progress))
	for i in 9:
		var direction := Vector2.UP.rotated(lerpf(-1.45, 1.45, i / 8.0))
		var length := (33.0 + (i % 3) * 13.0) * (1.0 + 1.2 * progress)
		var start := outlet + direction * Vector2(18.0, 11.0)
		var end := outlet + direction * Vector2(1.0, 0.78) * length
		draw_line(start.snappedf(2.0), end.snappedf(2.0), color, 3.0)


func _draw_rays(age: float) -> void:
	var power := sin(PI * clampf((age - 0.13) / 0.66, 0.0, 1.0))
	if power < 0.1:
		return
	for i in 13:
		var direction := Vector2.RIGHT.rotated(TAU * i / 13.0 + 0.17) * Vector2(1, 0.82)
		var near := center + direction * 37.0
		var far := near + direction * (36.0 + (i % 3) * 9.0) * pow(power, 0.65)
		var side := direction.orthogonal() * (2.0 + (2.0 + i % 3) * power)
		var triangle := PackedVector2Array(
			[(near - side).snappedf(2.0), far.snappedf(2.0), (near + side).snappedf(2.0)]
		)
		var ray := tint.lightened(0.58) if i % 3 else _gold.lightened(0.26)
		draw_colored_polygon(triangle, Color(ray, 0.92 * power))


func _burst(
	origin: Vector2, age: float, count: int, speed: float, duration: float, color: Color
) -> void:
	if age < 0.0 or age >= duration:
		return
	for i in count:
		var phase := fposmod(i * 0.61803398875, 1.0)
		var velocity := (
			Vector2.UP.rotated(lerpf(-1.63, 1.63, phase))
			* speed * (0.45 + fposmod(i * 0.37, 0.65))
		)
		var progress := clampf(age / (duration * (0.66 + 0.34 * phase)), 0.0, 1.0)
		var alpha := 1.0 - smoothstep(0.46, 1.0, progress)
		var point := (origin + velocity * age + Vector2(0, 215.0 * age * age)).snappedf(2.0)
		var glint := Color(color.lightened(0.38), alpha)
		if i % 5 == 0 and alpha > 0.0:
			_star(point, 4.0 * (1.0 - progress) + 2.0, glint)
		else:
			draw_line(point, point - velocity * 0.024, Color(color, alpha * 0.85), 2.0)
			draw_rect(Rect2(point, Vector2(2, 2)), glint)


func _star(point: Vector2, radius: float, color: Color) -> void:
	draw_line(point - Vector2(radius, 0), point + Vector2(radius, 0), color, 2.0)
	draw_line(point - Vector2(0, radius), point + Vector2(0, radius), color, 2.0)


func _draw_streak() -> void:
	if elapsed < SEND:
		_glow(outlet, Vector2(36, 27), tint, smoothstep(SEND - 0.14, SEND, elapsed))
		return
	for lane in 3:
		var progress := (elapsed - SEND - lane * 0.018) / (ARRIVAL - SEND)
		for i in range(14, 0, -1):
			var head := progress - (i - 1) * 0.015
			var tail := head - 0.015
			if head <= 0.0 or tail >= 1.0:
				continue
			var strength := 1.0 - i / 15.0
			var color := tint.lightened(0.67 - lane * 0.28)
			draw_line(
				_streak_point(tail, lane), _streak_point(head, lane),
				Color(color, strength), maxf(2.0, strength * (7.0 - lane))
			)
		if lane == 0 and progress < 1.0:
			_star(_streak_point(progress, lane), 7.0, tint.lightened(0.82))


func _streak_point(progress: float, lane: int) -> Vector2:
	var step := pow(clampf(progress, 0.0, 1.0), 1.16)
	var resting := outlet + Vector2(3, 3)
	var bend := resting.lerp(destination, 0.46) + Vector2(0, -96)
	var point := resting.lerp(bend, step).lerp(bend.lerp(destination, step), step)
	return (point + Vector2(0, lane * 4.8 * sin(PI * step))).snappedf(2.0)
