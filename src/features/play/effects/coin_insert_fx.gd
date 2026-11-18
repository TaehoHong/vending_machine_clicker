extends Control

const COIN_TEXTURE = preload("res://src/shared/ui/icons/coin_gold.svg")
const TICKS: Array[float] = [0.27, 0.34, 0.42, 0.51, 0.62, 0.76, 0.94]

var elapsed: float = 0.0
var target := Vector2.ZERO
var coin_position := Vector2.ZERO
var coin_scale := Vector2.ONE
var tilt: float = 0.0
var opacity: float = 0.0
var lamp_slot: int = -1
var slots: Array[int] = []
var shelves: Dictionary[int, Vector2] = {}
var winner: int = -1
var tint: Color = Color.WHITE
var machine: Control
var reduced: bool = false
var show_shelf: bool = true


func advance(time: float) -> void:
	elapsed = time
	var progress := smoothstep(0.0, 0.28, elapsed)
	var start := target + Vector2(57, 48)
	var arc := target + Vector2(31, -31)
	coin_position = start.lerp(arc, progress).lerp(arc.lerp(target, progress), progress)
	var spin := 0.38 + 0.62 * absf(cos(progress * 1.4 * PI))
	coin_scale = Vector2(lerpf(1.0, 0.22, progress) * spin, lerpf(1.0, 0.45, progress))
	tilt = lerpf(-0.48, 0.0, progress)
	opacity = 1.0 - smoothstep(0.22, 0.28, elapsed)
	if reduced:
		coin_position = target
		coin_scale = Vector2(0.48, 0.7)
		tilt = 0.0
		opacity = 1.0 - smoothstep(0.02, 0.22, elapsed)
	lamp_slot = -1
	if not slots.is_empty():
		if reduced and elapsed < 0.7:
			lamp_slot = winner
		elif not reduced and elapsed >= TICKS[-1] and elapsed < 2.0:
			lamp_slot = winner
		elif not reduced and elapsed >= TICKS[0] and elapsed < TICKS[-1]:
			var tick := TICKS.bsearch(elapsed, false) - 1
			var index := posmod(slots.find(winner) - (TICKS.size() - 1 - tick), slots.size())
			lamp_slot = slots[index]
	queue_redraw()


func recoil() -> Vector3:
	if reduced:
		return Vector3(1.0, 1.0, 0.0)
	var preload_weight := _beat(0.73, 0.31)
	var release := _beat(1.04, 0.10)
	var bounce := _beat(1.14, 0.24)
	var land := _beat(1.79, 0.15)
	var rattle := sin(elapsed * 29.0) * exp(-3.9 * (elapsed - 0.24)) if (
		elapsed > 0.24 and elapsed < 0.9
	) else 0.0
	return Vector3(
		1.0 + 0.019 * preload_weight - 0.015 * release + 0.014 * land,
		1.0 - 0.031 * preload_weight + 0.028 * release - 0.017 * bounce - 0.012 * land,
		deg_to_rad(0.85 * rattle - 1.25 * preload_weight + 2.8 * release - bounce + 0.4 * land)
	)


func _beat(start: float, duration: float) -> float:
	return sin(clampf((elapsed - start) / duration, 0.0, 1.0) * PI)


func _draw() -> void:
	var gold := get_theme_color("accent_color", "Label")
	if is_instance_valid(machine) and show_shelf and shelves.has(lamp_slot):
		_draw_shelf(gold)
	var spark_age := elapsed - 0.25
	if not reduced and spark_age >= 0.0 and spark_age < 0.28:
		for i in 8:
			var direction := Vector2.RIGHT.rotated(i * TAU / 8.0 + 0.17)
			var point := (target + direction * (5.0 + spark_age * (53.0 + i * 4.0))).snappedf(2.0)
			var alpha := 1.0 - spark_age / 0.28
			draw_line(point, point + direction * 4.0, Color(gold, alpha), 2.0)
	if opacity > 0.0:
		draw_set_transform(coin_position, tilt, coin_scale)
		draw_texture_rect(COIN_TEXTURE, Rect2(-14, -14, 28, 28), false, Color(1, 1, 1, opacity))
		draw_set_transform(Vector2.ZERO)


func _draw_shelf(gold: Color) -> void:
	var position_on_shelf: Vector2 = shelves[lamp_slot]
	var settled: bool = reduced or elapsed >= TICKS[-1]
	var color: Color = tint.lightened(0.25) if settled else gold
	var alpha: float = 1.0 - smoothstep(1.42, 2.0, elapsed) if settled else 0.8
	var center := position_on_shelf - Vector2(0, 17)
	draw_set_transform_matrix(
		get_global_transform().affine_inverse() * machine.get_global_transform()
		* Transform2D(0.0, Vector2(1.0, 1.3), 0.0, center)
	)
	for i in range(5, 0, -1):
		draw_circle(Vector2.ZERO, 5.0 * i, Color(color, alpha * 0.07))
	draw_rect(Rect2(-8, 13, 16, 3), Color(color.lightened(0.35), alpha))
	if settled and (reduced or elapsed < 1.43):
		draw_polyline(
			PackedVector2Array([Vector2(-14, -11), Vector2(-14, -19), Vector2(8, -19)]),
			Color(color.lightened(0.4), alpha * 0.85), 2.0
		)
	draw_set_transform(Vector2.ZERO)
