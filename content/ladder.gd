extends RefCounted
# The guardian ladder: each guardian has a name and opens something the first time
# it is beaten. What is open follows from how many are beaten, which a Reforge
# keeps. Saves from before the ladder also keep a list of what they could already
# use. Names are placeholders.

# Each guardian has room for a second reward. None gives anything yet.

# From the first guardian down. `opens` holds ids that are saved, so keep them.
const Roster = preload("res://content/guardian_roster.gd")
const Gates = preload("res://content/region_gates.gd")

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

# The screen where this id shows up.
static func screen_of(id: String) -> String:
	var area := id.get_slice(".", 0)
	return "reforge" if area in ["bench", "heirlooms"] else area

static func title(index: int) -> String:
	return RUNGS[index].name if index < RUNGS.size() else Roster.entry(index).name

# What beating this guardian the first time gives, in words. Past the Hollow's
# ten, the guardian's role in its region.
static func gives(index: int) -> String:
	if index < RUNGS.size():
		return RUNGS[index].gives
	var reward := Gates.reward(index)
	if reward.is_empty():
		return "The way deeper"
	# Screens write "Opens:" before this, so that role does not name itself.
	return reward.gives if reward.role == "opens" else "%s: %s" % [String(reward.role).capitalize(), reward.gives]

# Saved ids this guardian opens. Only the Hollow's ten open screens.
static func opens(index: int) -> Array:
	return RUNGS[index].opens if index < RUNGS.size() else []

# The name with its rank, from the second rank on.
static func ranked_title(index: int, rank: int) -> String:
	return title(index) if rank <= 1 else "%s, rank %d" % [title(index), rank]

# A saved list with unknown and repeated ids left out.
static func restore(saved: Variant) -> Array[String]:
	var ids: Array[String] = []
	if saved is Array:
		for id in saved:
			if typeof(id) == TYPE_STRING and rung_of(id) > 0 and not ids.has(id):
				ids.append(id)
	return ids
