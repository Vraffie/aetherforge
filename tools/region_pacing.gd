extends RefCounted
## A paper model of how long floors 1 to 250 take, from the tables in content/region_gates.gd.
## It is a guess, not a measurement: every rate below is a placeholder, and the aim is only to
## keep the whole run inside a planned band (PLAN_LOW to PLAN_HIGH active hours) while tuning.
## Shapes follow common idle-game practice: costs grow geometrically where income is open-ended,
## time-gated goals stay roughly flat, and each region starts with a larger step than the last.

const Gates = preload("res://content/region_gates.gd")

const PLAN_LOW: float = 160.0
const PLAN_HIGH: float = 260.0
const HOLLOW_HOURS: float = 8.0
## Ore the player hauls per hour, as a multiple of the region's ore scale (income tracks scale).
const INCOME: float = 3.0
## Going back to an earlier region pays this share of the current rate per ore.
const RETURN_RATE: float = 0.2
const CLEARS_PER_HOUR: float = 4000.0
const WAVES_PER_HOUR: float = 15.0
const WAVE_SLOWDOWN: float = 0.15  # higher tiers take longer per wave, per region
const GUARDIAN_BASE: float = 0.15
const GUARDIAN_STEP: float = 0.10
const QUICK_WORK: float = 0.5
const DEEP_WORK: float = 1.0
const REFORGE_HOURS: float = 1.5
const WALL_HOURS: Dictionary = {2: 8.0, 4: 14.0, 8: 24.0}
## Share of the Works that the fixed (non-ore) goals take, scaled down because they overlap play.
const FIXED_OVERLAP: float = 0.5

## The average share of the haul left over the ten guardians of a region: Pressure is relieved in
## quarters after guardians 3, 5, 9 and 10, so early fights run under more of it.
static func mean_haul(region_index: int) -> float:
	var full: float = Gates.REGIONS[region_index].pressure / 100.0
	var total := 0.0
	for g in range(10):
		var left := 1.0
		for entry in range(g):
			if Gates.ROLES[entry].main == "relief" or Gates.ROLES[entry].main == "keystone":
				left -= 0.25
		total += 1.0 - full * maxf(left, 0.0)
	return total / 10.0

## Active hours for one region (1 to 8) split by what they are spent on.
static func region_hours(region_index: int) -> Dictionary:
	var r := region_index
	var mean := mean_haul(r)
	var g := Gates.ORE_GROWTH
	var ore := 7.0 / (INCOME * mean) + 3.0 / (g * INCOME * RETURN_RATE) + 7.0 / (g * g * INCOME * RETURN_RATE)
	var share := 1.0 / 3.0 if r == Gates.REGIONS.size() - 1 else 1.0
	var clears := 30.0 * 5.0 * (30.0 * r - 15.0) / (CLEARS_PER_HOUR * (1.0 + 0.1 * r) * mean) * share
	var fixed := (QUICK_WORK / mean + DEEP_WORK + 2.0 * (REFORGE_HOURS + 0.1 * r)) * FIXED_OVERLAP
	var bastion: float = Gates.REGIONS[r].wave / (WAVES_PER_HOUR / (1.0 + WAVE_SLOWDOWN * r))
	var guardians := 10.0 * (GUARDIAN_BASE + GUARDIAN_STEP * r) / mean * (0.3 if r == Gates.REGIONS.size() - 1 else 1.0)
	var wall: float = WALL_HOURS.get(r, 0.0)
	return {"ore": ore, "clears": clears, "works": fixed, "bastion": bastion, "guardians": guardians, "wall": wall,
		"total": ore + clears + fixed + bastion + guardians + wall}

## Active hours to reach each region's Seal, Hollow first.
static func hours_by_region() -> Array[float]:
	var out: Array[float] = [HOLLOW_HOURS]
	for r in range(1, Gates.REGIONS.size()):
		out.append(region_hours(r).total)
	return out

static func total_hours() -> float:
	var sum := 0.0
	for h in hours_by_region():
		sum += h
	return sum
