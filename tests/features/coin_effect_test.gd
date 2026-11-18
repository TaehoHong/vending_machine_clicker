extends SceneTree

const FIXTURE = preload("res://tests/support/game_fixture.gd")

const COIN = preload("res://src/features/play/effects/search_coin.gd")
const INSERT = preload("res://src/features/play/effects/coin_insert_fx.gd")


class RewardGame:
	extends "res://src/game/game_session.gd"

	func _search_is_empty() -> bool:
		return false

	func calculate_reward(_base_amount: int) -> int:
		return 245


func _initialize() -> void:
	call_deferred("run_checks")


func run_checks() -> void:
	var insert := INSERT.new()
	insert.target = Vector2(673, 255)
	insert.advance(0.0)
	assert(insert.coin_position.is_equal_approx(Vector2(750, 327)))
	assert(insert.coin_scale.is_equal_approx(Vector2(1, 1)))
	assert(is_equal_approx(insert.tilt, deg_to_rad(-10)))
	insert.advance(0.18)
	assert(insert.coin_position.is_equal_approx(Vector2(708, 253)))
	assert(insert.coin_scale.is_equal_approx(Vector2(16.0 / 24, 28.0 / 32)))
	assert(is_equal_approx(insert.tilt, deg_to_rad(-4)))
	insert.advance(0.65)
	assert(insert.coin_position.is_equal_approx(Vector2(673, 255)))
	assert(insert.coin_scale.is_equal_approx(Vector2(4.0 / 24, 24.0 / 32)))
	assert(is_equal_approx(insert.opacity, 0.65) and insert.get_child_count() == 0)
	insert.free()
	var cases := {
		0: [0, 0, 0, 0],
		1: [1, 0, 0, 0],
		9: [1, 0, 0, 0],
		10: [1, 0, 0, 0],
		19: [1, 0, 0, 0],
		20: [2, 0, 0, 0],
		99: [9, 0, 0, 0],
		100: [0, 1, 0, 0],
		105: [1, 1, 0, 0],
		200: [0, 2, 0, 0],
		245: [4, 2, 0, 0],
		1000: [0, 0, 1, 0],
		1245: [4, 2, 1, 0],
		12345: [4, 3, 2, 1],
	}
	for amount in cases:
		assert(COIN.breakdown(amount) == cases[amount], "Incorrect coin breakdown for %d" % amount)
	var game = FIXTURE.create_game(root, RewardGame.new())
	var preferences := root.get_node("Preferences")
	var original_reduce_motion: bool = preferences.values.reduce_motion
	preferences.values.reduce_motion = false
	game.session.click_stack = game.session.clicks_required() - 1
	game.earn_button.pressed.emit()
	assert(game.session.money == 245, "All Gold including the remainder must be granted")
	var counts := [0, 0, 0, 0]
	for coin in get_nodes_in_group("search_coin_effects"):
		counts[coin.tier] += 1
	assert(counts == [4, 2, 0, 0], "245 Gold must spawn four bronze and two silver coins")
	for coin in get_nodes_in_group("search_coin_effects"):
		assert(coin.scale == Vector2.ONE, "Normal search coin size must stay unchanged")
	var found: Control = get_first_node_in_group("search_coin_effects")
	var coin_start_y: float = found.position.y
	await create_timer(0.23).timeout
	assert(found.position.y <= coin_start_y - game.search_glow.size.x * 0.17,
		"Successful searches pop the coin well above the machine seam")
	game.pause_menu.set_open(true)
	var paused_coin_position := found.position
	await create_timer(0.10).timeout
	assert(found.position == paused_coin_position, "Pause freezes an airborne search coin")
	game.pause_menu.set_open(false)
	await create_timer(0.69).timeout
	var settled := get_nodes_in_group("search_coin_effects")
	assert(settled.size() == 6, "Normal coins must remain visible after the roll")
	var rest: Vector2 = settled[0].position
	await create_timer(0.06).timeout
	assert(settled[0].position.is_equal_approx(rest), "Normal coins stop before fading")
	assert(is_equal_approx(settled[0].modulate.a, 1.0), "Settled coins stay opaque before fading")
	await create_timer(0.30).timeout
	assert(get_nodes_in_group("search_coin_effects").is_empty(), "Normal coins clean up at 1.20s")
	game._show_search_coin(245)
	game._clear_search_popups("search_coin_effects")
	game._start_search_fever()
	game._show_search_coin(245)
	var burst := get_nodes_in_group("search_coin_effects")
	assert(burst.size() == 6)
	for coin in burst:
		assert(coin.scale == Vector2.ONE * 2.5, "Fever coins must be 2.5 times normal size")
	game._show_search_coin(245)
	assert(
		get_nodes_in_group("search_coin_effects").size() == 12,
		"Consecutive fever bursts must finish their flight"
	)
	await create_timer(0.45).timeout
	var left := INF
	var right := -INF
	for coin in burst:
		left = minf(left, coin.position.x)
		right = maxf(right, coin.position.x)
	assert(right - left > 200, "Fever coins must scatter broadly")
	await create_timer(0.85).timeout
	assert(
		get_nodes_in_group("search_coin_effects").is_empty(),
		"Fever bursts must clean themselves up"
	)
	game._show_search_coin(245)
	game._show_empty_search()
	assert(get_nodes_in_group("search_coin_effects").is_empty())
	assert(get_nodes_in_group("empty_search_popups").size() == 1)
	game.session.search_fever_remaining = 0.0
	preferences.values.reduce_motion = true
	game.session.click_stack = game.session.clicks_required() - 1
	game.earn_button.pressed.emit()
	var still_coin: Control = get_first_node_in_group("search_coin_effects")
	var still_amount: Control = get_first_node_in_group("coin_reward_popups")
	var still_coin_position := still_coin.position
	var still_amount_position := still_amount.position
	await create_timer(0.23).timeout
	preferences.values.reduce_motion = original_reduce_motion
	assert(still_coin.position == still_coin_position, "Reduced-motion coin stays in place")
	assert(still_amount.position == still_amount_position, "Reduced-motion amount stays in place")
	game.free()
	await create_timer(0.15).timeout
	print("Coin denomination, exact payout and miss cleanup checks passed.")
	quit()
