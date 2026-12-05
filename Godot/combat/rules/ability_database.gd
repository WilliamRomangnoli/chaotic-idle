extends RefCounted

const HEAL := 10.0
const COST := 1

static func can_activate(frafdo: bool, count: int, energy: float) -> bool:
	return not frafdo and count >= COST and energy > 0.0

static func support_courage(adjacent_overworld_allies: int) -> int:
	return 5 * maxi(0, adjacent_overworld_allies)
