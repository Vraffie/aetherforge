extends RefCounted
# Crops, meals, tonics and flasks for the Farm component. These are first
# working versions: every name and number is a placeholder.
#
# Times are in game ticks: twenty a second while playing, ten a second of time
# away. A bar cost "barN" is bars of material N.

const PLOTS: int = 1 # Before any more are bought.
const CROP_LIMIT: int = 999 # Of one crop held.
const ITEM_LIMIT: int = 20 # Of one item held, counting those on the bench.
const TEMPORARY_ORE_CAP: int = 60 # Spells and meals together.
const PERMANENT_CAP: int = 20 # Percent ore that eaten pies can leave behind.
const CRIT_PERCENT: int = 200 # What a critical strike does.

const CROPS: Array = [
	{"id": "embercap", "title": "Embercap", "floor": 7, "ticks": 3600, "yields": 2, "ore": 20},
	{"id": "ironroot", "title": "Ironroot", "floor": 10, "ticks": 9600, "yields": 1, "ore": 40},
	{"id": "lampmoss", "title": "Lampmoss", "floor": 10, "ticks": 7200, "yields": 1, "ore": 30},
	{"id": "rimecap", "title": "Rimecap", "floor": 16, "ticks": 14400, "yields": 1, "ore": 60},
	{"id": "sunthread", "title": "Sunthread", "floor": 22, "ticks": 21600, "yields": 1, "ore": 80},
]

# A meal and a tonic can work at once. A flask acts the moment it is used.
const SLOTS: Array = [
	{"id": "meal", "title": "Meals", "one": "Meal"},
	{"id": "tonic", "title": "Tonics", "one": "Tonic"},
	{"id": "flask", "title": "Flasks", "one": "Flask"},
]

# What uses up a working item's time.
const CLOCKS: Dictionary = {
	"play": "time at work",
	"fight": "guardian fights",
	"combat": "Bastion combat",
}

const ITEMS: Array = [
	{"id": "embercap_ration", "title": "Embercap ration", "slot": "meal", "floor": 7, "craft": 1200, "crops": {"embercap": 4}, "cost": {"ore": 50}, "ticks": 6000, "clock": "play", "effects": {"ore": 30}},
	{"id": "cave_loaf", "title": "Cave loaf", "slot": "meal", "floor": 7, "craft": 1800, "crops": {"embercap": 6}, "cost": {"ore": 80}, "ticks": 4800, "clock": "play", "effects": {"reach": 1}},
	{"id": "deepbrew", "title": "Deepbrew", "slot": "meal", "floor": 10, "craft": 2400, "crops": {"lampmoss": 2, "embercap": 2}, "cost": {"ore": 100}, "ticks": 4800, "clock": "play", "effects": {"speed": 35}},
	{"id": "moss_pottage", "title": "Moss pottage", "slot": "meal", "floor": 13, "craft": 2400, "crops": {"lampmoss": 3, "ironroot": 1}, "cost": {"ore": 150}, "ticks": 4800, "clock": "play", "effects": {"rich": 40}},
	{"id": "scholar_stew", "title": "Scholar stew", "slot": "meal", "floor": 13, "craft": 2400, "crops": {"lampmoss": 2, "embercap": 4}, "cost": {"ore": 150}, "ticks": 3600, "clock": "play", "effects": {"xp": 100}},
	{"id": "glimmer_cake", "title": "Glimmer cake", "slot": "meal", "floor": 19, "craft": 3600, "crops": {"rimecap": 2, "lampmoss": 2}, "cost": {"bar2": 5}, "ticks": 6000, "clock": "play", "effects": {"vein": 50, "gleam": 20}},
	{"id": "hearth_pie", "title": "Hearth pie", "slot": "meal", "floor": 22, "craft": 4800, "crops": {"sunthread": 2, "embercap": 6}, "cost": {"bar3": 5}, "ticks": 6000, "clock": "play", "effects": {"ore": 30}, "permanent": 1},

	{"id": "keen_drops", "title": "Keen drops", "slot": "tonic", "floor": 7, "craft": 1800, "crops": {"embercap": 3}, "cost": {"bar0": 3}, "ticks": 3600, "clock": "play", "effects": {"crit": 15}},
	{"id": "gatebreaker", "title": "Gatebreaker tonic", "slot": "tonic", "floor": 10, "craft": 2400, "crops": {"ironroot": 2, "embercap": 1}, "cost": {"bar1": 5}, "ticks": 1200, "clock": "fight", "effects": {"guardian": 40}},
	{"id": "bulwark", "title": "Bulwark draught", "slot": "tonic", "floor": 10, "craft": 2400, "crops": {"lampmoss": 2, "embercap": 1}, "cost": {"bar0": 5}, "ticks": 3600, "clock": "combat", "effects": {"ward": 25}},
	{"id": "ironsap", "title": "Ironsap", "slot": "tonic", "floor": 10, "craft": 2400, "crops": {"ironroot": 2}, "cost": {"bar1": 3}, "ticks": 3600, "clock": "play", "effects": {"damage": 30}},
	{"id": "blast_salts", "title": "Blast salts", "slot": "tonic", "floor": 13, "craft": 2400, "crops": {"ironroot": 1, "lampmoss": 2}, "cost": {"bar2": 3}, "ticks": 3600, "clock": "play", "effects": {"keg": 100}},
	{"id": "deepsteel", "title": "Deepsteel tonic", "slot": "tonic", "floor": 19, "craft": 4800, "crops": {"rimecap": 2, "ironroot": 3}, "cost": {"bar3": 5}, "ticks": 3600, "clock": "play", "effects": {"damage": 100, "crit": 10}},
	{"id": "quickening", "title": "Quickening", "slot": "tonic", "floor": 25, "craft": 6000, "crops": {"sunthread": 3, "rimecap": 2}, "cost": {"bar4": 5}, "ticks": 2400, "clock": "play", "effects": {"haste": 1}},

	{"id": "bellows_flask", "title": "Bellows flask", "slot": "flask", "floor": 10, "craft": 1800, "crops": {"ironroot": 1, "embercap": 2}, "cost": {"bar0": 3}, "instant": "forge", "amount": 3600},
	{"id": "keg_charge", "title": "Keg charge", "slot": "flask", "floor": 13, "craft": 2400, "crops": {"ironroot": 1, "lampmoss": 1}, "cost": {"bar1": 5}, "instant": "kegs"},
	{"id": "waylight", "title": "Waylight", "slot": "flask", "floor": 16, "craft": 3600, "crops": {"rimecap": 1, "lampmoss": 3}, "cost": {"bar2": 5}, "instant": "work", "amount": 6000},
	{"id": "arcane_curd", "title": "Arcane curd", "slot": "flask", "floor": 16, "craft": 3600, "crops": {"rimecap": 1, "embercap": 4}, "cost": {"ore": 200}, "instant": "arcane"},
]

# What each effect of a working item does. "%d" is its amount.
const EFFECTS: Dictionary = {
	"ore": "+%d%% ore from rocks",
	"damage": "+%d%% pickaxe damage",
	"speed": "Mining %d%% faster",
	"reach": "The pickaxe also hits %d more rock at half strength, and automatons one more",
	"crit": "%d%% chance of a strike that does double",
	"rich": "%d%% chance a broken rock gives triple ore",
	"xp": "+%d%% XP from rocks",
	"vein": "+%d%% vein chance",
	"gleam": "%d%% chance a new floor gleams and gives double ore",
	"keg": "+%d%% keg damage, and kegs refill that much faster",
	"haste": "Mining, kegs, the Forge and research run twice as fast",
	"guardian": "+%d%% damage to guardians",
	"ward": "Bastion enemies hit %d%% softer",
}

const FLASKS: Dictionary = {
	"forge": "Finishes up to 3 minutes of the running Forge batch",
	"kegs": "Fills the keg rack",
	"work": "Takes 5 minutes off all running timed work",
	"arcane": "Rests every spell at once",
}

# Stocked intermediates: made on the bench, never used up on their own. Every one needs
# the chain gate (a Reforge, Great Heirlooms and an owned crew) as well as its floor.
# `yields` is how many one run makes. They take `inputs` for the shared resource ledger.
static func materials() -> Array:
	return [
		{"id": "mossbinder", "title": "Mossbinder", "slot": "material", "floor": 10, "chain": true, "craft": Chains.binder_ticks, "yields": Chains.binder_yield,
			"inputs": [{"id": "crop:lampmoss", "amount": Chains.binder_lampmoss}, {"id": "ore:0", "amount": Chains.binder_cinderite}],
			"note": "A binder for refined fuel and later services."},
	]

const ID: String="farm"
const SAVE_KEY: String="ventures.farm"
const TimeText=preload("res://content/jobs.gd")
const Chains=preload("res://content/balance/chains.gd")
const LIMIT: int = 9223372036854775807
const PLOT_MAX: int = 4
const BURNER_MAX: int = 2
const QUEUE_KEPT: int = 100 # Paid work a save may hold, whatever today's room is.
const GROWTH: int = 100 # Hundredths of a tick a plot grows in one tick, before lamps.
const LAMP_PERCENT: int = 10
static var _crops: Dictionary={}
static var _items: Dictionary={}

static func crop(id: String) -> Dictionary:
	if _crops.is_empty():
		for entry in CROPS:
			_crops[entry.id] = entry
	return _crops.get(id, {})

static func item(id: String) -> Dictionary:
	if _items.is_empty():
		for entry in ITEMS + materials():
			_items[entry.id] = entry
	return _items.get(id, {})

static func effect_text(entry: Dictionary) -> String:
	if entry.slot == "material":
		return entry.note
	if entry.slot == "flask":
		return FLASKS[entry.instant]
	var parts: Array = []
	for key in entry.effects:
		var words: String = EFFECTS[key]
		parts.append(words % entry.effects[key] if words.contains("%d") else words)
	if entry.has("permanent"):
		parts.append("and +%d%% ore for good, up to %d%%" % [entry.permanent, PERMANENT_CAP])
	return ", ".join(parts)

static func _time_left(entry: Dictionary, ticks: int) -> String:
	var words := TimeText.time_text(ticks)
	match entry.clock:
		"fight": return "%s of guardian fighting" % words
		"combat": return "%s of Bastion combat" % words
	return words

# Lines about what is working that matters on a screen, or "".
