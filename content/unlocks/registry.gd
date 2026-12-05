extends RefCounted
# Every permanent unlockable in the game as one row, read from the tables that
# already define it. A point is one level that, once bought or earned, is kept
# for good: a row worth 20 levels is 20 points. Nothing here is saved and nothing
# here changes a rule; systems keep their own tables and the registry only reads
# them, so a new entry in any table shows up here on its own.
#
# A row is {id, region, family, kind, max, gate, live}:
#   id      stable, made by rule as region.family.row, never a list position
#   kind    action (a new thing to do), step (a level of a stat), item (a thing
#           found or made), tier (a new difficulty or set) or goal (a target met)
#   max     its points; always above 0
#   gate    what opens it, "kind:value" (see GATES), "start" when open from the start
#   live    false for rows whose tables exist but that nothing in play reads yet;
#           they count towards the target, not towards what can be had now
const Bastion = preload("res://content/bastion.gd")
const Upgrades = preload("res://content/mining_upgrades.gd")
const Mine = preload("res://content/mine.gd")
const Completion = preload("res://content/completion.gd")
const Drops = preload("res://content/balance/drops.gd")
const Prestige = preload("res://content/balance/prestige.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Automata = preload("res://content/automata.gd")
const Ventures = preload("res://content/ventures.gd")
const Ranks = preload("res://content/ranks.gd")
const Goals = preload("res://content/goals.gd")
const Tactics = preload("res://content/tactics.gd")
const Farm = preload("res://content/farm.gd")
const Research = preload("res://content/research.gd")
const Skills = preload("res://content/skills.gd")
const Guardians = preload("res://content/guardians.gd")
const Gates = preload("res://content/region_gates.gd")
const Effigies = preload("res://content/region_effigies.gd")

# The long-term target across the nine regions; the Hollow carries 2,000 of it.
const TARGET: int = 10000
const KINDS: Array[String] = ["action", "step", "item", "tier", "goal"]
# Gate kinds and the largest value each may name.
# A guardian gate counts guardians beaten and a seal gate Seals broken.
const GATES: Dictionary = {"floor": Gates.LAST_FLOOR, "guardian": Gates.GUARDIANS, "rank": 6, "tier": 20, "seal": 8}

static func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_workshop(out)
	_bastion(out)
	_prestige(out)
	_finds(out)
	_ranks(out)
	_automata(out)
	_goals(out)
	_tactics(out)
	_farm(out)
	_research(out)
	_guardians(out)
	_hollow(out)
	return out

static func points(list: Array[Dictionary], live_only: bool = false) -> int:
	var total := 0
	for row in list:
		if row.live or not live_only:
			total += int(row.max)
	return total

# Points held, from owned levels keyed by row id. A level past a row's max, or
# below 0, counts as the nearest end, so a stale or odd save cannot overcount.
static func owned(list: Array[Dictionary], levels: Dictionary) -> int:
	var total := 0
	for row in list:
		total += clampi(int(levels.get(row.id, 0)), 0, int(row.max))
	return total

# Points per family, for the completion filters.
static func by_family(list: Array[Dictionary]) -> Dictionary:
	var out := {}
	for row in list:
		out[row.family] = int(out.get(row.family, 0)) + int(row.max)
	return out

static func _row(out: Array[Dictionary], family: String, row: String, kind: String, most: int, gate: String = "start", live: bool = true) -> void:
	out.append({"id": "hollow.%s.%s" % [family, row], "region": "hollow", "family": family, "kind": kind, "max": most, "gate": gate, "live": live})

# Upgrades a Reforge keeps, and the Lode's.
static func _workshop(out: Array[Dictionary]) -> void:
	for id in Completion.WORKSHOP:
		# The deepest floor sets how far these go, as on the completion screen.
		_row(out, "workshop", id, "step", Upgrades.cap(id, Mine.MAX_FLOOR, Skills.PATTERNS_LEVELS))
	for id in Drops.lode_upgrades:
		_row(out, "lode", id, "step", int(Drops.lode_upgrades[id].max))

# Workshop levels up to the cap of the last built tier, and each tier past the first.
static func _bastion(out: Array[Dictionary]) -> void:
	var cap: int = Bastion.workshop_max_for(Bastion.MAX_TIER)
	for stat in Bastion.STATS:
		_row(out, "bastion_workshop", stat, "step", cap)
	for tier in range(2, Bastion.MAX_TIER + 1):
		_row(out, "bastion_tiers", str(tier), "tier", 1, _tier_gate(tier))

# Past the open tiers a tier also waits for the guardian rank that opens it.
static func _tier_gate(tier: int) -> String:
	if tier <= Bastion.OPEN_TIERS:
		return "tier:%d" % (tier - 1)
	for rank in range(1, int(GATES.rank) + 1):
		if Bastion.open_tiers_for(rank) >= tier:
			return "rank:%d" % rank
	return "rank:%d" % int(GATES.rank)

static func _prestige(out: Array[Dictionary]) -> void:
	for id in Prestige.heirlooms:
		_row(out, "heirlooms", id, "step", int(Prestige.heirlooms[id].max))
	for id in Prestige.great_heirlooms:
		var entry: Dictionary = Prestige.great_heirlooms[id]
		_row(out, "great_heirlooms", id, "step", int(entry.max), "floor:%d" % int(entry.get("unlock", 1)))
	for id in Prestige.bench:
		_row(out, "bench", id, "step", int(Prestige.bench[id].max))
	for tier in Prestige.heirloom_tiers:
		var casting: Dictionary = Prestige.heirloom_tiers[tier]
		for id in Prestige.tier_heirlooms:
			if int(Prestige.tier_heirlooms[id].tier) == int(tier):
				var kind: String = "action" if Prestige.tier_heirlooms[id].kind in ["carve", "throw"] else "step"
				_row(out, "tier_heirlooms", id, kind, int(casting.max), "rank:%d" % int(casting.gate_rank))

static func _finds(out: Array[Dictionary]) -> void:
	for group in Ventures.GROUPS:
		for item in group.items:
			# An item without a top level is one point, for finding it.
			_row(out, "finds", item.id, "item", maxi(int(item.get("max", 0)), 1))

static func _ranks(out: Array[Dictionary]) -> void:
	for entry in Ranks.RANKS:
		_row(out, "ranks", entry.id, "step", int(entry.max))

static func _automata(out: Array[Dictionary]) -> void:
	_row(out, "automata", "count", "step", Automata.MAX_COUNT)
	for id in AutomataBalance.tracks:
		_row(out, "automata", id, "step", int(AutomataBalance.tracks[id].max))
	for id in Automata.SHELLS:
		_row(out, "automata", "shell_" + id, "action", 1)

static func _goals(out: Array[Dictionary]) -> void:
	for entry in Goals.TRIALS:
		_row(out, "goals", entry.id, "goal", 1, "floor:%d" % int(entry.get("floor", 1)))
	for entry in Goals.MASTERY:
		_row(out, "goals", entry.id, "goal", entry.steps.size())
	for entry in Goals.ACHIEVEMENTS:
		_row(out, "goals", entry.id, "goal", 1)
	for entry in Goals.SEASONS:
		_row(out, "goals", entry.id, "goal", 1)

static func _tactics(out: Array[Dictionary]) -> void:
	for entry in Tactics.CARDS:
		_row(out, "tactics", "card_" + entry.id, "step", Tactics.CARD_MAX)
	for entry in Tactics.MODULES:
		_row(out, "tactics", "module_" + entry.id, "item", 1)
	for entry in Tactics.RESEARCH:
		var tier := int(entry.get("tier", 1))
		_row(out, "tactics", "research_" + entry.id, "step", 1, "start" if tier <= 1 else "tier:%d" % (tier - 1))
	for entry in Tactics.POWERS:
		_row(out, "tactics", "power_" + entry.id, "action", 1)
	for i in range(Tactics.RINGS.size()):
		_row(out, "tactics", "ring_%d" % int(Tactics.RINGS[i].tier), "action", 1)

static func _farm(out: Array[Dictionary]) -> void:
	for entry in Farm.CROPS:
		_row(out, "farm", "crop_" + entry.id, "item", 1, "floor:%d" % int(entry.get("floor", 1)))
	for entry in Farm.ITEMS:
		_row(out, "farm", entry.id, "item", 1, "floor:%d" % int(entry.get("floor", 1)))

static func _research(out: Array[Dictionary]) -> void:
	for entry in Research.PROJECTS:
		_row(out, "research", entry.id, "step", 1)
	for id in Skills.SKILLS:
		_row(out, "skills", id, "step", 1)

static func _guardians(out: Array[Dictionary]) -> void:
	for i in range(Guardians.COUNT):
		_row(out, "guardians", str(i + 1), "goal", 1, "guardian:%d" % i if i > 0 else "start")

# The region rows, kept by components/regions and read from region_gates.gd: each
# region's guardian roles (the first opens its system), Works, Seal and boon slot
# are played in every region now. Effigies and Colossi open with their region
# (the Hollow's with its last guardian, a later one's with its Seal) and count
# towards the target; nothing buys them yet, so they are not live.
static func _hollow(out: Array[Dictionary]) -> void:
	for r in range(Gates.REGIONS.size()):
		var region: Dictionary = Gates.REGIONS[r]
		var key: String = region.key
		var opened: String = "guardian:%d" % Guardians.COUNT if r == 0 else "seal:%d" % r
		for role in Gates.roles(r):
			_region_row(out, key, "roles", "%d_%s" % [int(role.slot) + 1, role.key], "action", 1, "guardian:%d" % (int(role.guardian) + 1), true)
		for work in Gates.works(r):
			_region_row(out, key, "works", work.key, "goal", 1, "guardian:1" if r == 0 else "seal:%d" % r, true)
		if r < Gates.REGIONS.size() - 1:
			_region_row(out, key, "seal", key, "goal", 1, "guardian:%d" % ((r + 1) * 10), true)
		_region_row(out, key, "boons", "slot", "step", 1, "start" if r == 0 else "floor:%d" % int(region.first), true)
		for effigy in Effigies.effigies(r):
			_region_row(out, key, "effigies", effigy.key, "tier", Gates.EFFIGY_TIERS.size(), opened, false)
		_region_row(out, key, "colossi", key, "tier", 1, opened, false)

static func _region_row(out: Array[Dictionary], region: String, family: String, row: String, kind: String, most: int, gate: String, live: bool) -> void:
	out.append({"id": "%s.%s.%s" % [region, family, row], "region": region, "family": family, "kind": kind, "max": most, "gate": gate, "live": live})
