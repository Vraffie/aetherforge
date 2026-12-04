extends RefCounted
## Existing permanent research tables, durations and effect text.
const QUEUE_MAX: int = 3
const TICKS_PER_MINUTE: int = 1200
# In an order where every project comes after the ones it needs.
const PROJECTS: Array[Dictionary] = [
	{"id": "survey", "title": "Rock survey", "needs": [], "bars": {0: 20}, "marks": 0, "minutes": 5, "effect": "ore", "amount": 10},
	{"id": "flues", "title": "Furnace notes", "needs": [], "bars": {1: 20}, "marks": 0, "minutes": 10, "effect": "refine", "amount": 10},
	{"id": "shift", "title": "Night shift", "needs": ["survey"], "bars": {1: 30}, "marks": 10, "minutes": 20, "effect": "offline", "amount": 2},
	{"id": "tips", "title": "Hardened tips", "needs": ["survey"], "bars": {2: 30}, "marks": 0, "minutes": 30, "effect": "damage", "amount": 10},
	{"id": "lodes", "title": "Lode reading", "needs": ["survey"], "bars": {2: 30}, "marks": 0, "minutes": 30, "effect": "lodes", "amount": 8},
	{"id": "tallies", "title": "Tally boards", "needs": ["flues"], "bars": {2: 40}, "marks": 0, "minutes": 30, "effect": "xp", "amount": 10},
	{"id": "gears", "title": "Gear charts", "needs": ["flues"], "bars": {3: 30}, "marks": 20, "minutes": 45, "effect": "cogs", "amount": 15},
	{"id": "lamps", "title": "Lamp relays", "needs": ["shift"], "bars": {4: 40}, "marks": 30, "minutes": 60, "effect": "offline", "amount": 2},
	{"id": "strata", "title": "Strata maps", "needs": ["tips", "tallies"], "bars": {5: 40}, "marks": 0, "minutes": 90, "effect": "ore", "amount": 15},
	{"id": "draught", "title": "Forge draught", "needs": ["tallies"], "bars": {10: 20}, "marks": 0, "minutes": 90, "effect": "refine", "amount": 10},
	{"id": "bits", "title": "Bit geometry", "needs": ["tips", "gears"], "bars": {6: 40}, "marks": 40, "minutes": 120, "effect": "damage", "amount": 15},
	{"id": "watch", "title": "Long watch", "needs": ["lamps", "strata"], "bars": {11: 20}, "marks": 60, "minutes": 180, "effect": "offline", "amount": 3},
	{"id": "atlas", "title": "Hollow atlas", "needs": ["strata", "draught", "bits"], "bars": {13: 15}, "marks": 100, "minutes": 240, "effect": "ore", "amount": 20},
]
const EFFECT_TEXT: Dictionary = {
	"ore": "+%d%% ore from every rock", "damage": "+%d%% pickaxe damage", "xp": "+%d%% XP",
	"cogs": "+%d%% Cogs", "refine": "Refining takes %d%% less time", "offline": "+%d h of time away counted",
	"lodes": "%d%% of rocks hold Lode",
}
const LIMIT: int = 9223372036854775807

const ID: String="research"
const SAVE_KEY: String="research"

static func find(id: String) -> Dictionary:
	for project in PROJECTS:
		if project.id == id:
			return project
	return {}


static var _by_effect: Dictionary={}

static func _giving(effect: String) -> Array:
	if not _by_effect.has(effect):
		_by_effect[effect] = PROJECTS.filter(func(project: Dictionary) -> bool: return project.effect == effect)
	return _by_effect[effect]

static func ticks_for(id: String) -> int:
	return find(id).minutes * TICKS_PER_MINUTE

static func effect_text(id: String) -> String:
	var project := find(id)
	return EFFECT_TEXT[project.effect] % project.amount

# The sum of one effect over the finished projects.
