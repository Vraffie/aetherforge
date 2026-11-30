extends RefCounted
# Reforge, the first prestige layer: restart the dig for Temper, which buys
# Heirlooms. Temper itself gives no bonus.
# Every number here is a placeholder.
const Grid = preload("res://domains/mining/grid.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Market = preload("res://domains/market/market.gd")
const GATE_FLOOR: int = 15
const TEMPER_MAX: int = 1000000 # Most unspent Temper.
const COUNT_MAX: int = 1000000000

# Every session field is named in exactly one list, and tests/reforge.gd fails
# when a new field is in none, so nothing is reset or kept by accident.
const RESET: Dictionary = {
	"session": ["mining", "refinery", "damage", "respawn_ticks", "auto_ticks", "xp", "market"],
	"levels": ["drill", "prospect", "study", "grease", "salvage"],
}
const KEPT: Dictionary = {
	"session": ["guide", "levels", "auto_enabled", "automation_unlocked", "chests", "geodes", "research", "bastion", "temper", "heirlooms", "heirloom_seed", "reforges", "skills", "automata", "guardians", "lodes", "kegs", "veins", "bench", "access", "fresh", "sim_ticks", "offline_ticks", "pins", "stats", "ventures"],
	"levels": ["edge", "seams", "bellows"],
}
const RESET_TEXT: Array[String] = ["Floor and deepest floor", "All ore, bars and alloys, and the running batch", "Player level and XP", "All Upgrades and Field kit levels", "Gold, market gear and filled contracts", "Repeat floor, which is switched off"]
const KEPT_TEXT: Array[String] = ["Temper and your Heirlooms", "Workshop levels", "Sigils, chests, skills and research", "Geodes and their bad-luck counts", "Automatons, Cogs, their upgrades and shells", "Automatic mining", "Bastion progress and Marks", "Beaten guardians and damage on the next", "Lode, its upgrades and stored blast kegs", "Veins, their surveys and carvings", "Bench upgrades and automatic Reforge settings", "Collections, shards and bad-luck counts", "Trial, mastery and goal rewards, tasks, events and records", "Statistics"]

# One Temper at the gate and one more for every floor past it.
static func base_gain(deepest: int) -> int:
	return maxi(0, deepest - GATE_FLOOR + 1)

# With the Quench Stone, rounded up so every level of it pays something.
static func temper_for(deepest: int, heirlooms: Dictionary) -> int:
	return (base_gain(deepest) * (100 + Heirlooms.bonus(heirlooms, "quench")) + 99) / 100

# The most one Reforge can ever pay.
static func most_per_reforge() -> int:
	return temper_for(Grid.MAX_FLOOR, {"quench": Heirlooms.ITEMS.quench.max})

static func defense_ready(s) -> bool:
	return s.reforges > 0 or s.bastion.best[0] >= 1

# Changes whenever what a Reforge would pay changes. Held amounts are left out:
# mining keeps adding to them while the player reads the preview.
static func revision(s) -> String:
	return "%d:%d:%d:%d:%d" % [int(defense_ready(s)), s.reforges, s.mining.deepest, temper_for(s.mining.deepest, s.heirlooms), s.temper]

# Reads the session and changes nothing.
static func preview(s) -> Dictionary:
	var gain := mini(temper_for(s.mining.deepest, s.heirlooms), TEMPER_MAX - s.temper)
	return {
		"revision": revision(s),
		"available": defense_ready(s) and gain > 0 and s.reforges < COUNT_MAX,
		"temper_gain": gain,
		"temper_after": s.temper + gain,
		"reset": RESET_TEXT.duplicate(),
		"kept": KEPT_TEXT.duplicate(),
	}

# Whether automatic Reforge, if the player switched it on, should happen now.
static func due(s) -> bool:
	return s.bench.due(s.sim_ticks, s.mining.deepest) and preview(s).available

# All or nothing, and only for the preview the player saw.
static func apply(s, seen: String) -> bool:
	var offer := preview(s)
	if not offer.available or offer.revision != seen:
		return false
	s.temper = offer.temper_after
	s.reforges += 1
	s.stats.best_floor = s.best_floor()
	s.stats.best_level = s.best_level()
	s.ventures.goals.record_reforge(s, offer.temper_gain)
	s.mining = Grid.new()
	s.refinery = Refinery.new()
	s.market = Market.new()
	s.damage = 1 + s.bench.bonus("edge")
	s.bench.since = s.sim_ticks
	s.guardians.stop()
	s.xp = 0
	s.respawn_ticks = 0
	s.automata.targets.clear() # The rocks they pointed at are gone.
	s.auto_ticks = 0
	for id in RESET.levels:
		s.levels[id] = 0
	s.apply_bonuses() # Rebuilds the values derived from what was kept.
	return true
