extends Control

const GOLD = preload("res://src/shared/ui/icons/coin_gold.svg")
const CAN = preload("res://src/shared/ui/icons/can_icon.svg")
const GLOW = preload("res://src/features/play/effects/search_glow.svg")
const CASCADE = preload("res://assets/audio/quest_gold_cascade.wav")
const PICKUP = preload("res://assets/audio/can_pickup.wav")
const DESIGN = preload("res://src/shared/ui/design_view.gd")
const AMOUNTS = preload("res://src/shared/formatting/amount_format.gd")
const BOUNCE_SECONDS: float = 0.29
const SWEEP_SECONDS: float = 0.59
const SHORT_SWEEP_SECONDS: float = 0.45

var particles: Array[Dictionary] = []
var elapsed: float = 0.0
var destination: Control
var origin: Vector2
var _target: Vector2
var _reduced: bool
var _can_reward: bool
var _amount: Label
var _amount_home: Vector2
var _trails := PackedVector2Array()


func start(
	from: Vector2, target: Control, amount: int, reduce_motion: bool, resource: String = "gold"
) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1152, 648)
	DESIGN.fit(self, get_viewport_rect().size)
	destination = target
	origin = get_global_transform().affine_inverse() * from
	_reduced = reduce_motion
	_can_reward = resource == "can"

	_amount = Label.new()
	_amount.name = "RewardAmount"
	_amount.theme_type_variation = &"SecondaryLabel" if _can_reward else &"AccentLabel"
	_amount.add_theme_font_size_override("font_size", 38)
	_amount.add_theme_constant_override("outline_size", 5)
	_amount.text = "+" + AMOUNTS.format_amount(amount)
	_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_amount)
	_amount.size = _amount.get_minimum_size()
	_amount.pivot_offset = _amount.size * 0.5
	_amount_home = origin + Vector2(-128, 105) - _amount.pivot_offset

	var sound := AudioStreamPlayer.new()
	sound.stream = PICKUP if _can_reward else CASCADE
	sound.bus = &"Effects"
	add_child(sound)
	sound.play.call_deferred()
	if _reduced and not _can_reward:
		var fade := sound.create_tween()
		fade.tween_interval(0.35)
		fade.tween_property(sound, "volume_db", -38.0, 0.33)
		fade.tween_callback(sound.stop)

	_spawn_particles(amount)
	_process(0)


func _spawn_particles(amount: int) -> void:
	var rng := RandomNumberGenerator.new()
	var count := 6 if _reduced else 24
	if _can_reward:
		count = 1 if _reduced else clampi(amount, 1, 4)
	for index in range(count):
		var sprite := TextureRect.new()
		sprite.texture = CAN if _can_reward else GOLD
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.size = Vector2(21, 20)
		sprite.pivot_offset = sprite.size * 0.5
		add_child(sprite)
		var lane := float(index) / maxi(count - 1, 1)
		var landing_x := lerpf(745, 1104, lane) + rng.randf_range(-9, 9)
		particles.append({
			"node": sprite,
			"launch": origin + Vector2(rng.randf_range(-16, 8), rng.randf_range(-4, 9)),
			"delay": lane * 0.15 if _reduced else rng.randf_range(0, 0.13),
			"landing": Vector2(landing_x, rng.randf_range(482, 514)),
			"fall": rng.randf_range(0.49, 0.71),
			"height": rng.randf_range(23, 98),
			"sweep": lerpf(1.50, 1.13, lane),
			"spin": rng.randf_range(0, TAU),
		})


func _process(delta: float) -> void:
	if not is_instance_valid(destination):
		queue_free()
		return
	elapsed += delta
	DESIGN.fit(self, get_viewport_rect().size)
	_target = get_global_transform().affine_inverse() * destination.get_global_rect().get_center()
	_amount.visible = _reduced or _can_reward or elapsed >= 0.10
	_amount.modulate.a = 1.0 - smoothstep(0.92, 1.34, elapsed)
	_amount.position = (
		_target + Vector2(0, 56) - _amount.pivot_offset if _can_reward else _amount_home
	)
	if not _reduced:
		_amount.position.y -= 17.0 * smoothstep(0.10, 0.58, elapsed)
		var pop := smoothstep(0.10, 0.23, elapsed) * (1.0 - smoothstep(0.23, 0.45, elapsed))
		_amount.scale = Vector2.ONE * (1.0 + 0.22 * pop)
	_trails.clear()
	for particle: Dictionary in particles:
		_update_particle(particle)
	queue_redraw()
	if elapsed >= (1.35 if _reduced or _can_reward else 2.5):
		queue_free()


func _update_particle(particle: Dictionary) -> void:
	var coin: Control = particle.node
	var age: float = elapsed - particle.delay
	var launch: Vector2 = particle.launch
	if _reduced or _can_reward:
		var t := clampf(age / SHORT_SWEEP_SECONDS, 0.0, 1.0)
		coin.visible = age >= 0 and t < 1.0
		coin.position = launch.lerp(_target, t) - coin.pivot_offset
		coin.scale = Vector2.ONE * lerpf(1.0, 0.45, t)
		return
	coin.visible = age >= 0 and age < particle.sweep + SWEEP_SECONDS
	if age < 0:
		return
	var landing: Vector2 = particle.landing
	var floor: Vector2 = landing - Vector2(11, 0)
	var point: Vector2 = floor
	var fly: float = 0.0
	if age < particle.fall:
		var t: float = age / particle.fall
		point = Vector2(lerpf(launch.x, landing.x, t), lerpf(launch.y, landing.y, t * t))
		point.y -= sin(t * PI) * particle.height
	elif age < particle.fall + BOUNCE_SECONDS:
		var t: float = (age - particle.fall) / BOUNCE_SECONDS
		point = landing.lerp(floor, t) - Vector2(0, sin(t * PI) * 38)
	elif age >= particle.sweep:
		fly = clampf((age - particle.sweep) / SWEEP_SECONDS, 0.0, 1.0)
		var curve := Vector2(landing.x + 50, 44 + particle.spin * 10)
		point = _sweep_point(floor, curve, smoothstep(0.0, 1.0, fly))
		if fly > 0.12 and fly < 0.96:
			_trails.append(_sweep_point(floor, curve, smoothstep(0.0, 1.0, fly - 0.042)))
			_trails.append(point)
	var spin_age := minf(age, particle.fall + BOUNCE_SECONDS) if fly == 0 else age
	var width := 0.35 + 0.65 * absf(cos(spin_age * 13 + particle.spin))
	coin.position = point - coin.pivot_offset
	coin.scale = Vector2(width, 1.0) * lerpf(1.0, 0.55, fly)


func _sweep_point(from: Vector2, curve: Vector2, weight: float) -> Vector2:
	return from.lerp(curve, weight).lerp(curve.lerp(_target, weight), weight)


func _draw() -> void:
	if _reduced or _can_reward:
		return
	var gold := get_theme_color("font_color", "AccentLabel")
	if elapsed < 0.55:
		var alpha := 1.0 - smoothstep(0.0, 0.55, elapsed)
		var size := Vector2(142, 66)
		draw_texture_rect(GLOW, Rect2(origin - size * 0.5, size), false, Color(1, 1, 1, alpha))
		gold.a = alpha
		for index in range(16):
			var angle := lerpf(0.25, PI - 0.1, float(index) / 15.0)
			var speed := 94.0 + float(index * 37 % 172)
			var point := origin + Vector2.from_angle(angle) * (12.0 + speed * elapsed)
			point.y += 210.0 * elapsed * elapsed
			draw_rect(Rect2(point.snapped(Vector2(2, 2)), Vector2(3, 3)), gold)
	if not _trails.is_empty():
		gold.a = 0.58
		draw_multiline(_trails, gold, 2.0, true)
	var wallet_flash := smoothstep(1.69, 1.88, elapsed) * (1.0 - smoothstep(2.06, 2.5, elapsed))
	if wallet_flash > 0.0:
		var size := Vector2(84, 46)
		draw_texture_rect(GLOW, Rect2(_target - size * 0.5, size), false, Color(1, 1, 1, wallet_flash))
