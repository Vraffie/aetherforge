extends RefCounted
# Tables for Bastion tactics: tactic cards, modules for the sockets of the rings,
# research and the example builds. First working versions: every name and number
# is a placeholder. Separate from mining cards, which live in content/ventures.gd.

# How a run picks its target among the enemies in range.
const TARGETS: Array[String] = ["closest", "farthest", "weakest", "toughest"]
const TARGET_TEXT: Dictionary = {
	"closest": "Closest first. Steady against anything that walks in.",
	"farthest": "Farthest first. Reaches Veilers that hang back.",
	"weakest": "Weakest first. More kills, so more Charge, sooner.",
	"toughest": "Toughest first. Wears elites and bosses down early.",
}

# Every effect a run can carry, what it means, and the range a saved run may hold.
# Percent effects add to 100; flat ones add to the base.
const EFFECTS: Dictionary = {
	"damage": {"text": "%+d%% damage", "low": -90, "high": 1000},
	"tempo": {"text": "%+d%% fire rate", "low": -90, "high": 1000},
	"health": {"text": "%+d%% core health", "low": -90, "high": 1000},
	"shield": {"text": "%+d shield each wave", "low": -20, "high": 1000},
	"regen": {"text": "%+d shield a second", "low": 0, "high": 1000},
	"mend": {"text": "%+d repair a second", "low": 0, "high": 1000},
	"charge": {"text": "%+d%% Charge from kills", "low": -90, "high": 1000},
	"marks": {"text": "%+d%% wave Marks", "low": -90, "high": 1000},
	"range": {"text": "%+d range", "low": -300, "high": 1000},
	"pierce": {"text": "%d%% of carapace ignored", "low": 0, "high": 100},
	"scatter": {"text": "%d%% of each shot hits a second enemy", "low": 0, "high": 100},
}

# Tactic cards. A level adds `gain` once more; `cost` is paid once, whatever the level.
const CARD_MAX: int = 3
const CARDS: Array = [
	{"id": "pierce", "title": "Piercing rounds", "gain": {"pierce": 35}, "cost": {"damage": -5}, "counter": "carapaces"},
	{"id": "scatter", "title": "Scatter shot", "gain": {"scatter": 20}, "cost": {"damage": -10}, "counter": "skitter packs"},
	{"id": "overcharge", "title": "Overcharge", "gain": {"damage": 15}, "cost": {"health": -20}, "counter": "elites and bosses"},
	{"id": "entrench", "title": "Entrench", "gain": {"health": 20, "shield": 10}, "cost": {"damage": -10}, "counter": "long waves"},
	{"id": "scavenger", "title": "Scavenger", "gain": {"charge": 20}, "cost": {"damage": -10}, "counter": ""},
	{"id": "tithe", "title": "Tithe", "gain": {"marks": 12}, "cost": {"charge": -25}, "counter": ""},
	{"id": "longwatch", "title": "Long watch", "gain": {"range": 60}, "cost": {"charge": -10}, "counter": "Veilers"},
]

# Rings open around the core as tiers open; each holds sockets of its own.
# `tier` is the highest open tier that opens it.
const RINGS: Array = [
	{"title": "Inner ring", "tier": 1, "sockets": ["weapon"]},
	{"title": "Middle ring", "tier": 2, "sockets": ["core", "shield"]},
	{"title": "Outer ring", "tier": 4, "sockets": ["utility"]},
]
const SOCKETS: Array[String] = ["weapon", "core", "shield", "utility"]
const MODULES: Array = [
	{"id": "breech", "title": "Heavy breech", "socket": "weapon", "effects": {"damage": 30, "tempo": -10}},
	{"id": "barrel", "title": "Long barrel", "socket": "weapon", "effects": {"range": 150, "damage": -5}},
	{"id": "ironheart", "title": "Ironheart", "socket": "core", "effects": {"health": 40, "mend": 2, "charge": -10}},
	{"id": "regulator", "title": "Regulator", "socket": "core", "effects": {"mend": 4, "shield": -10}},
	{"id": "capacitor", "title": "Capacitor", "socket": "shield", "effects": {"shield": 25, "charge": -10}},
	{"id": "dynamo", "title": "Dynamo", "socket": "shield", "effects": {"regen": 2, "shield": -10}},
	{"id": "salvager", "title": "Salvager", "socket": "utility", "effects": {"charge": 40, "marks": -25}},
	{"id": "ledger", "title": "War ledger", "socket": "utility", "effects": {"marks": 25, "charge": -20}},
]

# Finds from cleared waves: `percent` a roll, certain once `limit` - 1 rolls came up
# empty. Modules roll only on waves with an elite or a boss. A copy past the top
# level pays `marks` instead.
const DROPS: Dictionary = {
	"cards": {"percent": 6, "limit": 20, "marks": 10, "text": "Each cleared wave"},
	"modules": {"percent": 35, "limit": 4, "marks": 25, "text": "Each cleared elite or boss wave"},
}

# Research bought with Marks. `tier` is the open tier it needs.
const RESEARCH: Array = [
	{"id": "slot2", "title": "Second tactic slot", "marks": 150, "tier": 1},
	{"id": "slot3", "title": "Third tactic slot", "marks": 900, "tier": 3},
]
const BASE_SLOTS: int = 1
const PRESETS: int = 3

# Example builds for the pacing probe, with every part at its top level.
const BUILDS: Dictionary = {
	"economy": {"targeting": "weakest", "cards": ["tithe", "entrench"], "modules": {"weapon": "breech", "utility": "ledger", "shield": "capacitor"}},
	"survival": {"targeting": "closest", "cards": ["entrench", "pierce"], "modules": {"weapon": "breech", "core": "ironheart", "shield": "dynamo", "utility": "salvager"}},
	"damage": {"targeting": "toughest", "cards": ["overcharge", "scavenger"], "modules": {"weapon": "breech", "core": "regulator", "shield": "dynamo", "utility": "salvager"}},
}

static func is_target(value: Variant) -> bool:
	return value is String and TARGETS.has(value)

static func card(id: String) -> Dictionary:
	for entry in CARDS:
		if entry.id == id:
			return entry
	return {}

static func module(id: String) -> Dictionary:
	for entry in MODULES:
		if entry.id == id:
			return entry
	return {}

static func research(id: String) -> Dictionary:
	for entry in RESEARCH:
		if entry.id == id:
			return entry
	return {}

# What one card gives at a level, as effects.
static func card_effects(id: String, level: int) -> Dictionary:
	var entry := card(id)
	var out := {}
	if entry.is_empty() or level < 1:
		return out
	for effect in entry.gain:
		out[effect] = out.get(effect, 0) + entry.gain[effect] * level
	for effect in entry.cost:
		out[effect] = out.get(effect, 0) + entry.cost[effect]
	return out

# The run snapshot of a loadout: its targeting and the sum of its effects, each
# kept within what a saved run may hold. `levels` gives each card's level.
static func kit_for(loadout: Dictionary, levels: Dictionary) -> Dictionary:
	var effects := {}
	for id in loadout.get("cards", []):
		_add(effects, card_effects(id, levels.get(id, 0)))
	var sockets: Dictionary = loadout.get("modules", {})
	for socket in sockets:
		_add(effects, module(sockets[socket]).get("effects", {}))
	for effect in effects.keys():
		effects[effect] = clampi(effects[effect], EFFECTS[effect].low, EFFECTS[effect].high)
		if effects[effect] == 0:
			effects.erase(effect)
	return {"targeting": loadout.targeting if is_target(loadout.get("targeting")) else TARGETS[0], "effects": effects}

static func _add(into: Dictionary, effects: Dictionary) -> void:
	for effect in effects:
		into[effect] = into.get(effect, 0) + effects[effect]

static func effects_text(effects: Dictionary) -> String:
	var parts: Array[String] = []
	for effect in EFFECTS:
		if effects.get(effect, 0) != 0:
			parts.append(EFFECTS[effect].text % effects[effect])
	return ", ".join(parts) if not parts.is_empty() else "No effect"
