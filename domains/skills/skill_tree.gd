extends RefCounted
# One-time skills bought with skill points. Each Sigil Coffer opened gives one point,
# and so does each level of skill study.
# Nothing here belongs to Reforge: skills and points are never reset.
# Every number here is a placeholder.
const ROOT: String = "spark"
const BRANCHES: Array[String] = ["Quarry", "Automatons", "Foundry"]
# A skill needs the one named in "needs". Parents are listed before their children.
const SKILLS: Dictionary = {
	"spark": {"title": "Spark Core", "branch": "", "tier": 0, "cost": 1, "needs": "", "effects": ["+1 pickaxe power"]},
	"quiet": {"title": "Quiet Strata", "branch": "Quarry", "tier": 1, "cost": 2, "needs": "spark", "effects": ["A cleared floor refills twice as fast", "+1 pickaxe power"]},
	"pockets": {"title": "Deep Pockets", "branch": "Quarry", "tier": 2, "cost": 3, "needs": "quiet", "effects": ["Salvage Caches hold twice as much", "+10% ore from every rock"]},
	"motherlode": {"title": "Motherlode", "branch": "Quarry", "tier": 3, "cost": 5, "needs": "pockets", "effects": ["+20% ore from every rock", "+10% pickaxe damage"]},
	"claws": {"title": "Whetted Claws", "branch": "Automatons", "tier": 1, "cost": 2, "needs": "spark", "effects": ["Automatons hit 25% harder"]},
	"springs": {"title": "Brisk Springs", "branch": "Automatons", "tier": 2, "cost": 4, "needs": "claws", "effects": ["Automatons wait 20% less between swings"]},
	"harvest": {"title": "Cog Harvest", "branch": "Automatons", "tier": 3, "cost": 6, "needs": "springs", "effects": ["Automatons bring back 50% more Cogs"]},
	"crucible": {"title": "Hot Crucible", "branch": "Foundry", "tier": 1, "cost": 2, "needs": "spark", "effects": ["Refining takes a quarter less time"]},
	"patterns": {"title": "Master Patterns", "branch": "Foundry", "tier": 2, "cost": 3, "needs": "crucible", "effects": ["Workshop level limits are 2 higher", "The top level of each stays the same"]},
	"mould": {"title": "Thrifty Mould", "branch": "Foundry", "tier": 3, "cost": 5, "needs": "patterns", "effects": ["A bar takes 4 ore instead of 5"]},
}
const SPARK_DAMAGE: int = 1
const QUIET_DAMAGE: int = 1
const QUIET_DIVISOR: int = 2
const POCKETS_FACTOR: int = 2
const POCKETS_PERCENT: int = 110 # Ore.
const MOTHERLODE_PERCENT: int = 120 # Ore.
const MOTHERLODE_DAMAGE: int = 110
const CLAWS_PERCENT: int = 125
const SPRINGS_PERCENT: int = 80 # Of the time between swings.
const HARVEST_PERCENT: int = 150
const CRUCIBLE_PERCENT: int = 75
const PATTERNS_LEVELS: int = 2
const MOULD_ORE: int = 4

# `value` when the skill is owned, otherwise `without`.
static func pick(owned: Array, id: String, value: int, without: int) -> int:
	return value if owned.has(id) else without

static func spent(owned: Array) -> int:
	var total := 0
	for id in owned:
		total += SKILLS[id].cost
	return total

static func total_cost() -> int:
	return spent(SKILLS.keys())

# Points are worked out from what has happened, so they can never disagree with it.
static func available(s) -> int:
	return earned(s) - spent(s.skills)

static func earned(s) -> int:
	return s.chests.coffers_opened + s.ventures.bonus("skill_points")

# "owned", "locked" (parent missing), "short" (not enough points) or "ready".
static func state(s, id: String) -> String:
	if s.skills.has(id):
		return "owned"
	var needs: String = SKILLS[id].needs
	if needs != "" and not s.skills.has(needs):
		return "locked"
	return "ready" if available(s) >= SKILLS[id].cost else "short"

static func buy(s, id: String) -> bool:
	if not SKILLS.has(id) or state(s, id) != "ready":
		return false
	s.skills.append(id)
	s.apply_bonuses()
	return true

# For loading: known skills, each once, with its parent, and paid for.
static func valid(owned: Variant, points: int) -> bool:
	if not owned is Array:
		return false
	var seen: Dictionary = {}
	for id in owned:
		if typeof(id) != TYPE_STRING or not SKILLS.has(id) or seen.has(id):
			return false
		seen[id] = true
	for id in seen:
		if SKILLS[id].needs != "" and not seen.has(SKILLS[id].needs):
			return false
	return spent(owned) <= points
