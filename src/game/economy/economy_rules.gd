extends RefCounted


static func current_draw_price(state: RefCounted, purchase_count: int = -1) -> int:
	# 원래 가격에 복리를 적용하고 결제 금액만 올림해 반올림 오차의 누적을 피한다.
	var purchases: int = state.purchase_count if purchase_count < 0 else purchase_count
	var price: float = state.DRAW_PRICE * pow(1.02, purchases)
	if not is_finite(price) or price >= 9.0e18:
		return 9000000000000000000
	return ceili(price - 0.00000001)


static func coin_bonus(state: RefCounted) -> int:
	var bonus := drink_coin_bonus(state, 0) + drink_coin_bonus(state, 1) + drink_coin_bonus(state, 9)
	if state.stage == "parking":
		bonus += 2 * state.ramen_level("egg_chicken") + 5 * state.ramen_level("miso_butter")
	return bonus


static func drink_coin_bonus(state: RefCounted, index: int) -> int:
	var per_drink: int = {0: 1, 1: 3, 9: 5}.get(index, 0)
	return state.effect_level(index) * per_drink


static func reward_multiplier(state: RefCounted) -> float:
	return 2.0 if state.search_fever_remaining > 0 else 1.0


static func double_reward_chance(state: RefCounted) -> float:
	var level: int = state.effect_level(10)
	if state.stage == "parking":
		level += state.ramen_level("tonkotsu")
	return level * 0.02


static func calculate_reward(state: RefCounted, base_amount: int) -> int:
	return (base_amount + state.coin_bonus()) * int(reward_multiplier(state))
