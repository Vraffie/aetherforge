extends RefCounted
# The guardian ladder: each guardian has a name and opens something the first time
# it is beaten. What is open follows from how many are beaten, which a Reforge
# keeps. Saves from before the ladder also keep a list of what they could already
# use. Names are placeholders.
const Guardians = preload("res://domains/mining/guardians.gd")

# Each guardian has room for a second reward. None gives anything yet.
const SECOND_REWARD := "Second reward: not built yet"

# From the first guardian down. `opens` holds ids that are saved, so keep them.
const RUNGS: Array[Dictionary] = [
	{"name": "Rubble Warden", "opens": ["research"], "gives": "The Research screen"},
	{"name": "Ledger Golem", "opens": ["market"], "gives": "The Market"},
	{"name": "Seam Stalker", "opens": ["veins"], "gives": "Veins to survey and carve"},
	{"name": "Lodestone Brute", "opens": ["research.lodes"], "gives": "Lode reading research, for Lode and blast kegs"},
	{"name": "Gearjaw", "opens": ["research.gears"], "gives": "Gear charts research, for more Cogs"},
	{"name": "Lamp Eater", "opens": ["research.lamps", "research.watch"], "gives": "Lamp relays and Long watch research, for more time away"},
	{"name": "Clockwork Sentinel", "opens": ["bench.clockwork"], "gives": "The Clockwork Hammer on the Bench, for automatic Reforge"},
	{"name": "Deep Colossus", "opens": ["research.bits", "heirlooms.great"], "gives": "Bit geometry research, for pickaxe damage, and Great Heirlooms on the Reforge screen"},
	{"name": "Cinder Matriarch", "opens": ["research.draught"], "gives": "Forge draught research, for faster refining"},
	{"name": "Heart of the Hollow", "opens": ["research.atlas"], "gives": "Hollow atlas research, for more ore"},
]

# The number of guardians to beat for this id, or 0 when no guardian holds it.
static func rung_of(id: String) -> int:
	for i in range(RUNGS.size()):
		if RUNGS[i].opens.has(id):
			return i + 1
	return 0

static func has(s, id: String) -> bool:
	return s.guardians.beaten >= rung_of(id) or s.access.has(id)

# The screen where this id shows up.
static func screen_of(id: String) -> String:
	var area := id.get_slice(".", 0)
	return "reforge" if area in ["bench", "heirlooms"] else area

static func title(index: int) -> String:
	return RUNGS[index].name

# What the player has to do for a closed id, or "" for an open one.
static func goal(s, id: String) -> String:
	if has(s, id):
		return ""
	var index := rung_of(id) - 1
	return "Beat the %s on floor %d" % [title(index), Guardians.floor_of(index)]

# What a save from before the ladder could already use, by the rules it was played
# under: Research and Veins from floor 4, the Market from floor 5, every research
# project once Research was open, and the whole Bench after a Reforge. Only what
# its beaten guardians do not already give is listed.
static func earned_before(s) -> Array[String]:
	var ids: Array[String] = []
	var reforged: bool = s.reforges > 0
	var researching: bool = reforged or s.best_floor() >= 4
	for rung in RUNGS:
		for id in rung.opens:
			var earned := researching
			if id == "market":
				earned = reforged or s.best_floor() >= 5
			elif id == "bench.clockwork":
				earned = reforged
			elif id == "heirlooms.great":
				earned = false # Newer than the ladder, so no older save had it.
			if earned and s.guardians.beaten < rung_of(id):
				ids.append(id)
	return ids

# A saved list with unknown and repeated ids left out.
static func restore(saved: Variant) -> Array[String]:
	var ids: Array[String] = []
	if saved is Array:
		for id in saved:
			if typeof(id) == TYPE_STRING and rung_of(id) > 0 and not ids.has(id):
				ids.append(id)
	return ids
