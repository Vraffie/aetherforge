extends RefCounted
# The held pickaxe: how often it swings, which rocks a wide swing also reaches,
# and its critical hits. Automatons and time away are not affected. Each part
# comes from an upgrade track, and at level 0 a swing hits one rock, twice a second.
const Geodes = preload("res://domains/vault/geodes.gd")
const BASE_RATE: int = 200 # Hundredths of a swing per second while held.
const RATE_STEP: int = 25
const CRIT_STEP: int = 4 # Percent chance per level.
const FORCE_BASE: int = 150 # Percent of a normal hit.
const FORCE_STEP: int = 10
const MOST_NEAR: int = 8 # The rest of a three by three block.
# How far a wide swing reaches to each side, in rock spacings: a square.
const REACH: float = 1.5

static func rate(speed_level: int) -> int:
	return BASE_RATE + RATE_STEP * speed_level

static func hold_interval(speed_level: int) -> float:
	return 100.0 / rate(speed_level)

static func crit_chance(chance_level: int) -> int:
	return CRIT_STEP * chance_level

static func crit_force(force_level: int) -> int:
	return FORCE_BASE + FORCE_STEP * force_level

# One swing in this many is certain to be critical: twice the average wait.
static func certain_within(chance: int) -> int:
	return 0 if chance <= 0 else (200 + chance - 1) / chance

# One draw for one swing. `count` holds the swings drawn and those since the last
# critical one. Nothing is drawn without a chance.
static func draw_crit(count: Dictionary, seed_value: int, chance: int) -> bool:
	if chance <= 0:
		return false
	count.rolls += 1
	count.dry += 1
	if count.dry < certain_within(chance) and Geodes.draw(seed_value, "pickaxe.crit", count.rolls) >= chance:
		return false
	count.dry = 0
	return true

# The standing rocks a swing at `index` can also reach: those within the square,
# nearest first, at most `most`. `places` are rock positions in rock spacings, as
# the screen lays them out, so what is next to what is what the player sees.
static func around(places: Array[Vector2], health: Array[float], index: int, most: int) -> Array[int]:
	var found: Array[int] = []
	if index < 0 or index >= places.size():
		return found
	for other in range(places.size()):
		var apart: Vector2 = (places[other] - places[index]).abs()
		if other != index and health[other] > 0 and maxf(apart.x, apart.y) <= REACH:
			found.append(other)
	var from: Vector2 = places[index]
	found.sort_custom(func(a: int, b: int) -> bool:
		var first: float = from.distance_squared_to(places[a])
		var second: float = from.distance_squared_to(places[b])
		return a < b if first == second else first < second)
	return found.slice(0, maxi(0, most))
