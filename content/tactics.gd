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
	"crit": {"text": "%d%% of shots hit for double", "low": 0, "high": 100},
	"knock": {"text": "Hits push enemies back %d", "low": 0, "high": 300},
	"thorns": {"text": "Enemies that strike take %d%% of a shot", "low": 0, "high": 500},
	"shockwave": {"text": "Shockwave", "low": 0, "high": 1},
	"laststand": {"text": "Last stand", "low": 0, "high": 1},
	"overdrive": {"text": "Overdrive", "low": 0, "high": 1},
	"deathwave": {"text": "Death wave", "low": 0, "high": 1},
	"blackhole": {"text": "Black hole", "low": 0, "high": 1},
	"goldcore": {"text": "Golden core", "low": 0, "high": 1},
	"drone_shot": {"text": "Spark drone: a shot of %d%% damage every 1.5 s", "low": 0, "high": 400},
	"orbs": {"text": "Orbs: a ring of orbs hits the nearest close enemy for %d%% damage every 0.5 s", "low": 0, "high": 400},
	"wall": {"text": "Wall: blocks the first %d strikes of every wave", "low": 0, "high": 12},
	"drone_mend": {"text": "Tender drone: repairs %d%% of the core every 2 s", "low": 0, "high": 100},
	"hound": {"text": "Ember hound, level %d", "low": 0, "high": 10},
}

# Defense drones, separate from the mining automatons: one flies with a run once
# the Drone bay is researched. Each is researched itself; tuning adds `tuned`.
const DRONES: Array = [
	{"id": "spark", "title": "Spark drone", "effects": {"drone_shot": 40}, "tuned": {"drone_shot": 20}, "text": "Shoots the weakest enemy in range."},
	{"id": "tender", "title": "Tender drone", "effects": {"drone_mend": 2}, "tuned": {"drone_mend": 1}, "text": "Repairs the core."},
	{"id": "orbs", "title": "Orbit ring", "effects": {"orbs": 25}, "tuned": {"orbs": 15}, "text": "Orbs circle the core and hit the nearest close enemy."},
	{"id": "wall", "title": "Ring wall", "effects": {"wall": 4}, "tuned": {"wall": 2}, "text": "A wall around the core blocks the first strikes of every wave."},
]
# The defense companion: earned with the first beaten boss, it levels with every
# wave cleared while it is carried, and catches a strike meant for the core.
const HOUND_WAVES: int = 50 # Waves per level.
const HOUND_MAX: int = 10

# Run-only perks: one of three is offered after every tenth wave of a run and
# lasts until the run ends.
const PERKS: Array = [
	{"id": "hot", "title": "Hot barrels", "effects": {"tempo": 15}},
	{"id": "walls", "title": "Thick walls", "effects": {"health": 20}},
	{"id": "spoils", "title": "Spoils", "effects": {"charge": 25}},
	{"id": "bounty", "title": "Bounty", "effects": {"marks": 15}},
	{"id": "sight", "title": "Keen sight", "effects": {"range": 80}},
	{"id": "shatter", "title": "Shatter", "effects": {"pierce": 30}},
	{"id": "splinters", "title": "Splinters", "effects": {"scatter": 15}},
	{"id": "repairs", "title": "Field repairs", "effects": {"mend": 3}},
	{"id": "sharp", "title": "Sharpshooter", "effects": {"crit": 10}},
	{"id": "shove", "title": "Concussion", "effects": {"knock": 15}},
	{"id": "barbs", "title": "Barbed wire", "effects": {"thorns": 30}},
	{"id": "plates", "title": "Spare plates", "effects": {"shield": 12}},
	{"id": "trickle", "title": "Trickle cells", "effects": {"regen": 1}},
	{"id": "might", "title": "Heavy loads", "effects": {"damage": 12}},
	{"id": "tailwind", "title": "Tailwind", "effects": {"tempo": 8, "charge": 10}},
	{"id": "hardened", "title": "Hardened shell", "effects": {"health": 12, "mend": 1}},
	{"id": "tally", "title": "Tally marks", "effects": {"marks": 10, "charge": 10}},
	{"id": "lancer", "title": "Lancer tips", "effects": {"pierce": 15, "range": 40}},
]

# Automatic powers: one is carried, and it goes off by itself. `unlock` says what
# earns it: the best wave on any tier, the open tier, or all waves ever cleared.
const POWERS: Array = [
	{"id": "shockwave", "title": "Shockwave", "text": "When %d enemies crowd the core, throws them back. Every 30 s at most.", "unlock": ["best", 25]},
	{"id": "laststand", "title": "Last stand", "text": "Once a wave, below 30%% core, raises a shield of a quarter of the core.", "unlock": ["tier", 3]},
	{"id": "overdrive", "title": "Overdrive", "text": "Doubles the fire rate for 3 s in every 30.", "unlock": ["cleared", 300]},
	{"id": "deathwave", "title": "Death wave", "text": "Every 30 s a wave hits every enemy for a fifth of its health (a twentieth for bosses).", "unlock": ["best", 40]},
	{"id": "blackhole", "title": "Black hole", "text": "Every 30 s drags every enemy except bosses to the middle of the field, into a tight pack.", "unlock": ["tier", 5]},
	{"id": "goldcore", "title": "Golden core", "text": "Wave Marks are half again as large. No cooldown.", "unlock": ["cleared", 600]},
]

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
	{"id": "keen", "title": "Hairline sights", "gain": {"crit": 6}, "cost": {"tempo": -8}, "counter": "elites and bosses"},
	{"id": "hammer", "title": "Hammer rounds", "gain": {"knock": 8}, "cost": {"damage": -6}, "counter": "skitter packs"},
	{"id": "barbed", "title": "Barbed plating", "gain": {"thorns": 20}, "cost": {"health": -10}, "counter": "skitter packs"},
	{"id": "patch", "title": "Patch kit", "gain": {"mend": 1}, "cost": {"damage": -8}, "counter": "long waves"},
	{"id": "wardcells", "title": "Ward cells", "gain": {"regen": 1}, "cost": {"health": -10}, "counter": "long waves"},
	{"id": "quickfire", "title": "Quickfire", "gain": {"tempo": 12}, "cost": {"damage": -8}, "counter": ""},
	{"id": "hollow", "title": "Hollow points", "gain": {"damage": 12}, "cost": {"range": -30}, "counter": ""},
	{"id": "prey", "title": "Marked prey", "gain": {"marks": 8}, "cost": {"tempo": -6}, "counter": ""},
	{"id": "bulwark", "title": "Bulwark", "gain": {"health": 15}, "cost": {"range": -25}, "counter": "Siege engines"},
	{"id": "harvest", "title": "Harvest drive", "gain": {"charge": 12, "marks": 5}, "cost": {"health": -10}, "counter": ""},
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
	{"id": "railspike", "title": "Rail spike", "socket": "weapon", "effects": {"pierce": 25, "tempo": -15}},
	{"id": "splitter", "title": "Splitter", "socket": "weapon", "effects": {"scatter": 20, "damage": -10}},
	{"id": "lens", "title": "Focus lens", "socket": "weapon", "effects": {"crit": 15, "range": -50}},
	{"id": "mantle", "title": "Thorn mantle", "socket": "core", "effects": {"thorns": 40, "health": -10}},
	{"id": "seed", "title": "Reactor seed", "socket": "core", "effects": {"charge": 25, "health": -15}},
	{"id": "rebuilder", "title": "Rebuilder", "socket": "core", "effects": {"mend": 5, "damage": -8}},
	{"id": "repulsor", "title": "Repulsor", "socket": "shield", "effects": {"knock": 25, "shield": -10}},
	{"id": "aegis", "title": "Aegis coil", "socket": "shield", "effects": {"regen": 3, "tempo": -10}},
	{"id": "prospector", "title": "Prospector", "socket": "utility", "effects": {"marks": 15, "charge": 15, "damage": -10}},
	{"id": "finder", "title": "Rangefinder", "socket": "utility", "effects": {"range": 120, "tempo": -8}},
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
	{"id": "bay", "title": "Drone bay", "marks": 300, "tier": 2},
	{"id": "spark", "title": "Spark drone", "marks": 200, "tier": 2},
	{"id": "tender", "title": "Tender drone", "marks": 200, "tier": 2},
	{"id": "orbs", "title": "Orbit ring", "marks": 400, "tier": 3},
	{"id": "wall", "title": "Ring wall", "marks": 400, "tier": 3},
	{"id": "tuning", "title": "Drone tuning", "marks": 800, "tier": 4},
]
# Lab studies: bought with Marks like research, but they take time and wait in a queue of
# LAB_QUEUE; one runs at a time, also while the app is closed. Each gives a lasting effect.
const LAB_QUEUE: int = 3
const LAB: Array = [
	{"id": "lab_hull", "title": "Hull study", "marks": 300, "tier": 2, "ticks": 2400, "effects": {"health": 10}},
	{"id": "lab_ledger", "title": "Ledger study", "marks": 500, "tier": 3, "ticks": 4800, "effects": {"marks": 10}},
	{"id": "lab_optics", "title": "Optics study", "marks": 800, "tier": 4, "ticks": 7200, "effects": {"range": 20}},
	{"id": "lab_plating", "title": "Plating study", "marks": 1500, "tier": 5, "ticks": 12000, "effects": {"health": 15, "shield": 5}},
]
const BASE_SLOTS: int = 1
# Local raids: a seal for every RAID_WAVES cleared waves, at most RAID_SEALS kept.
# One opens a raid; winning it brings a certain card, a certain module and
# RAID_MARKS Marks times the tier.
const RAID_WAVES: int = 25
const RAID_SEALS: int = 3
const RAID_MARKS: int = 50
const PRESETS: int = 3

# Example builds for the pacing probe, with every part at its top level.
const BUILDS: Dictionary = {
	"economy": {"targeting": "weakest", "power": "shockwave", "cards": ["tithe", "entrench"], "modules": {"weapon": "breech", "utility": "ledger", "shield": "capacitor"}},
	"survival": {"targeting": "closest", "power": "laststand", "cards": ["entrench", "pierce"], "modules": {"weapon": "breech", "core": "ironheart", "shield": "dynamo", "utility": "salvager"}},
	"damage": {"targeting": "toughest", "power": "overdrive", "cards": ["overcharge", "scavenger"], "modules": {"weapon": "breech", "core": "regulator", "shield": "dynamo", "utility": "salvager"}},
}

static func is_target(value: Variant) -> bool:
	return value is String and TARGETS.has(value)

static func perk(id: String) -> Dictionary:
	for entry in PERKS:
		if entry.id == id:
			return entry
	return {}

# Ultimate slots a loadout may fill.
const POWER_SLOTS: int = 3

# The known powers of a loadout, once each, within the slots: "power" is the
# first slot and the optional "powers" holds the others.
static func powers_of(loadout: Dictionary) -> Array:
	var wanted: Array = []
	if loadout.get("power") is String:
		wanted.append(loadout.power)
	if loadout.get("powers") is Array:
		wanted.append_array(loadout.powers)
	var out: Array = []
	for id in wanted:
		if id is String and not power(id).is_empty() and not out.has(id) and out.size() < POWER_SLOTS:
			out.append(id)
	return out

# Writes carried powers back as "power" plus, only when needed, "powers".
static func set_powers(loadout: Dictionary, list: Array) -> void:
	loadout.power = list[0] if not list.is_empty() else ""
	if list.size() > 1:
		loadout.powers = list.slice(1)
	else:
		loadout.erase("powers")

static func power(id: String) -> Dictionary:
	for entry in POWERS:
		if entry.id == id:
			return entry
	return {}

static func drone(id: String) -> Dictionary:
	for entry in DRONES:
		if entry.id == id:
			return entry
	return {}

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
	for entry in LAB:
		if entry.id == id:
			return entry
	return {}

static func is_lab(id: String) -> bool:
	return id.begins_with("lab_") and not research(id).is_empty()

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
	for id in loadout.get("lab", []):
		if is_lab(id):
			_add(effects, research(id).effects)
	for id in powers_of(loadout):
		effects[id] = 1
	var helper := drone(loadout.get("drone", ""))
	if not helper.is_empty():
		_add(effects, helper.effects)
		if loadout.get("tuned", false):
			_add(effects, helper.tuned)
	if loadout.get("hound", 0) > 0:
		effects["hound"] = loadout.hound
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
			var shown := clampi(effects[effect], EFFECTS[effect].low, EFFECTS[effect].high)
			parts.append(EFFECTS[effect].text % shown if EFFECTS[effect].text.contains("%") else EFFECTS[effect].text)
	return ", ".join(parts) if not parts.is_empty() else "No effect"

# Existing ownership, presentation and save helpers.
const LIMIT: int = 9223372036854775807
const LOG_SIZE: int = 12
const PRESETS_KEPT: int = 100 # Saved loadouts a save may hold, shown or not.
const THREAT_TEXT: Dictionary = {
	"skitter": "Fast and frail, in numbers. Counter: Scatter shot, fire rate, weakest-first targeting.",
	"carapace": "Its shell stops half of every hit. Counter: Piercing rounds, heavy single shots.",
	"brood": "Breaks into two skitters when it falls. Counter: Scatter shot, farthest-first targeting.",
	"vampire": "Heals a fifth of its health with every strike on the core. Counter: heavy single shots, Barbs, Piercing rounds.",
	"ray": "Stops at 400 and burns the core with a small hit every few ticks. Counter: Plating (every hit is reduced), shield, range.",
	"gunner": "Stops beyond your starting range and shoots from there. Counter: Range, farthest-first targeting.",
	"marksman": "From tier 11. Stops at 600 and fires a heavy shot every two seconds. Counter: Range, knockback (Concussion, Hammer rounds, Repulsor).",
	"veiler": "Hangs back through its wave; while it lives the others take 15% less damage. Counter: farthest-first targeting, range.",
}

static func blank() -> Dictionary:
	return {"targeting": TARGETS[0], "cards": [], "modules": {}, "power": "", "drone": "", "hound": 0}


static func ring_of(socket: String) -> Dictionary:
	for ring in RINGS:
		if ring.sockets.has(socket):
			return ring
	return {}


static func power_goal(entry: Dictionary) -> String:
	match entry.unlock[0]:
		"best": return "Reach wave %d on any tier" % entry.unlock[1]
		"tier": return "Open tier %d" % entry.unlock[1]
	return "Clear %d waves in all" % entry.unlock[1]

# The part of a wanted loadout that can be used now: found items, open sockets,
# no more cards than the slots.

static func _button(text: String, enabled: bool, op: String, id: String) -> Dictionary:
	return {"text": text, "enabled": enabled, "selected": false, "action": "tactics", "args": {"op": op, "id": id}}


static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)


static func _counter(value: Variant) -> bool:
	return value is String and value.length() <= 19 and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value

# Keeps whatever reads soundly; anything else is left at its start.

static func _loadout(saved: Variant) -> Dictionary:
	var out := blank()
	if not saved is Dictionary:
		return out
	if is_target(saved.get("targeting")):
		out.targeting = saved.targeting
	var list: Variant = saved.get("cards")
	if list is Array:
		for id in list:
			if id is String and not card(id).is_empty() and not out.cards.has(id) and out.cards.size() < BASE_SLOTS + 2:
				out.cards.append(id)
	var sockets: Variant = saved.get("modules")
	if sockets is Dictionary:
		for socket in sockets:
			var id: Variant = sockets[socket]
			if id is String and module(id).get("socket") == socket:
				out.modules[socket] = id
	set_powers(out, powers_of(saved))
	if saved.get("drone") is String and not drone(saved.drone).is_empty():
		out.drone = saved.drone
	if saved.get("hound") is int or saved.get("hound") is float:
		out.hound = 1 if saved.hound > 0 else 0
	return out
