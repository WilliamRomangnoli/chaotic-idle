extends RefCounted
const DB = preload("res://combat/rules/attack_database.gd")
## Shared client/training parameters. Preserve existing mode-specific rules.
const SLOT_COOLDOWNS = [4.0, 4.0, 4.0, 0.35]
const COOLDOWN_BASE: float = 4.0
const COOLDOWN_PER_BP: float = 2.0

static func cooldown_for_card(card: int) -> float:
	if card == -1: return SLOT_COOLDOWNS[3]
	if execution(card).has("cooldown"): return float(execution(card)["cooldown"])
	return COOLDOWN_BASE + COOLDOWN_PER_BP * float(DB.COSTS.get(card, 0))

const HOMING_RANGE: float = 420.0
const HOMING_SPEED: float = 240.0
const FLASHWARP_RANGE: float = 350.0
const FLASHWARP_SPEED: float = 525.0
const PROJECTILE_DELAY: float = 0.25
const MELEE_RADIUS: float = 100.0
const VINE_RANGE: float = 250.0
const VINE_RADIUS: float = 50.0
const VINE_START: float = 0.35
const VINE_END: float = 2.35
const RIP_CURVE: float = 65.0
const RIP_REFERENCE_RANGE: float = 220.0
const GROUND_RANGES = {5:250.0,47:240.0,49:250.0,50:220.0,51:240.0}
const AREA_RADII = {5:90.0,47:48.0,49:65.0,51:85.0}
const CONE_RANGES = {46:220.0,48:200.0}
const QUICK_EXIT_RADIUS: float = 120.0
const QUICK_EXIT_RETREAT: float = 90.0

static func execution(card: int) -> Dictionary:
	return {"kind":"basic"} if card == -1 else DB.CARDS.get(card, {}).get("execution", {})

static func kind(card: int) -> String:
	return str(execution(card).get("kind", ""))

static func ground_range(card: int, training: bool = false) -> float:
	if kind(card) == "barrier": return VINE_RANGE
	if kind(card) == "sweep": return 0.0
	return float(execution(card).get("reach", 0.0))

static func area_radius(card: int) -> float:
	return float(execution(card).get("radius", 65.0))

static func cone_range(card: int) -> float:
	return float(execution(card).get("reach", 0.0))

static func projectile_range(card: int) -> float:
	return float(execution(card).get("projectile_range", FLASHWARP_RANGE)) if kind(card) == "projectile" else HOMING_RANGE

static func projectile_speed(card: int) -> float:
	return float(execution(card).get("speed", FLASHWARP_SPEED)) if kind(card) == "projectile" else HOMING_SPEED

# Shared geometry for deck attacks (legacy fixed-slot solo remains independent).
const ROCK_PULSE_COUNT: int = 5
const ROCK_FIRST_PULSE: float = 0.20
const ROCK_PULSE_INTERVAL: float = 0.1125
const ROCK_PULSE_SPACING: float = 70.0
const ROCK_HIT_RADIUS: float = 32.5 # legacy compatibility
const ROCK_RANGE: float = 350.0
const ROCK_LINE_HALF_WIDTH := 18.0

static func rock_contains(offset: Vector2, heading: Vector2, pulse: int) -> bool:
	var forward := offset.dot(heading)
	return forward >= pulse * ROCK_PULSE_SPACING and forward <= (pulse + 1) * ROCK_PULSE_SPACING and absf(offset.dot(heading.orthogonal())) <= ROCK_LINE_HALF_WIDTH

static func rock_band(heading: Vector2, pulse: int) -> PackedVector2Array:
	var a := heading * (pulse * ROCK_PULSE_SPACING)
	var b := a + heading * ROCK_PULSE_SPACING
	var side := heading.orthogonal() * ROCK_LINE_HALF_WIDTH
	return PackedVector2Array([a-side,b-side,b+side,a+side])
const POWER_PULSE_RANGE: float = 240.0
const POWER_PULSE_SPEED: float = 330.0
const POWER_PULSE_RAYS: int = 7
const POWER_PULSE_HIT_RADIUS: float = 42.0
const PROJECTILE_OFFSET: float = 30.0
const PROJECTILE_HIT_RADIUS: float = 35.0
const INTERCEPT_RADIUS: float = 50.0
const RIP_START: float = 0.15
const RIP_TRAVEL: float = 0.65
const RIP_END: float = 0.80
const RIP_HIT_RADIUS: float = 32.0
const RIP_END_RADIUS: float = 55.0
const ALLMAGEDDON_RADIUS: float = 85.0
const ALLMAGEDDON_IMPACT: float = 0.90
const TORRENT_START: float = 0.60
const TORRENT_END: float = 2.60
const TORRENT_TICK_INTERVAL: float = 0.50
const TORRENT_TICK_COUNT: int = 4
const TORRENT_DAMAGE_FRACTION: float = 0.25
const HOMING_CARDS = []

static func is_homing(card: int) -> bool:
	return kind(card) == "homing"

static func projectile_delay(card: int) -> float:
	return float(execution(card).get("projectile_delay", PROJECTILE_DELAY))
