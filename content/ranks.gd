extends RefCounted
# Levels bought once and kept, for components/ranks/component.gd. These are first
# working versions: every name and number is a placeholder.
#
# The next level costs `cost` times its number. `need` holds a rank back:
# "rank" [id, level], "section" [section, levels added up], "group" [find group,
# levels of finds for each level of this rank] or "shell" id.

const SECTIONS: Array = [
	{"id": "statues", "screen": "collections", "title": "Statues", "note": "Stone is paid with ore. Gilding opens once a statue stands at level 5."},
	{"id": "monuments", "screen": "collections", "title": "Monuments", "note": "Each is built once, when enough statue levels stand around it."},
	{"id": "shells", "screen": "supplies", "title": "Shell tuning", "note": "Paid with fuel, for shells you own."},
	{"id": "telescope", "screen": "exploration", "title": "Telescope", "note": ""},
	{"id": "tributes", "screen": "exploration", "title": "Fish tributes", "note": "The fish you have found earn each tribute."},
	{"id": "study", "screen": "exploration", "title": "Skill study", "note": "Fragments come from the old gallery and long descents."},
	{"id": "arcanist", "screen": "arcanum", "title": "Arcanist", "note": ""},
	{"id": "runes", "screen": "arcanum", "title": "Runes", "note": "They work all the time."},
	{"id": "paths", "screen": "arcanum", "title": "Specialization", "note": "Three paths of two steps. Shards pay for them."},
	{"id": "beds", "screen": "cultivation", "title": "Beds and lamps", "note": "Paid with bars."},
	{"id": "burners", "screen": "provisions", "title": "Bench upgrades", "note": "Paid with bars."},
]

const RANKS: Array = [
	{"id": "statue_miner", "section": "statues", "title": "Miner statue", "effect": "damage", "step": 2, "max": 10, "cost": {"ore": 150}},
	{"id": "statue_porter", "section": "statues", "title": "Porter statue", "effect": "ore", "step": 3, "max": 10, "cost": {"ore": 150}},
	{"id": "statue_reader", "section": "statues", "title": "Reader statue", "effect": "xp", "step": 3, "max": 10, "cost": {"ore": 150}},
	{"id": "gild_miner", "section": "statues", "title": "Gilded miner", "effect": "damage", "step": 4, "max": 5, "cost": {"shards": 2}, "need": {"rank": ["statue_miner", 5]}},
	{"id": "gild_porter", "section": "statues", "title": "Gilded porter", "effect": "ore", "step": 5, "max": 5, "cost": {"shards": 2}, "need": {"rank": ["statue_porter", 5]}},
	{"id": "gild_reader", "section": "statues", "title": "Gilded reader", "effect": "xp", "step": 5, "max": 5, "cost": {"shards": 2}, "need": {"rank": ["statue_reader", 5]}},
	{"id": "monument_gate", "section": "monuments", "title": "Gate arch", "effect": "armour", "step": 3, "max": 1, "cost": {"ore": 2000, "scrip": 10}, "need": {"section": ["statues", 10]}},
	{"id": "monument_chimney", "section": "monuments", "title": "Great chimney", "effect": "refine", "step": 20, "max": 1, "cost": {"ore": 3000, "scrip": 15}, "need": {"section": ["statues", 20]}},
	{"id": "tune_breaker", "section": "shells", "title": "Breaker plating", "effect": "breaker", "step": 10, "max": 5, "cost": {"fuel": 3}, "need": {"shell": "breaker"}},
	{"id": "tune_hauler", "section": "shells", "title": "Hauler harness", "effect": "hauler", "step": 10, "max": 5, "cost": {"fuel": 3}, "need": {"shell": "hauler"}},
	{"id": "tune_scholar", "section": "shells", "title": "Scholar lens", "effect": "scholar", "step": 10, "max": 5, "cost": {"fuel": 3}, "need": {"shell": "scholar"}},
	{"id": "tune_tinker", "section": "shells", "title": "Tinker tools", "effect": "tinker", "step": 10, "max": 5, "cost": {"fuel": 3}, "need": {"shell": "tinker"}},
	{"id": "scope_mirror", "section": "telescope", "title": "Wide mirror", "effect": "star_store", "step": 1, "max": 4, "cost": {"ore": 200, "reagent": 1}},
	{"id": "scope_clock", "section": "telescope", "title": "Tracking clock", "effect": "auto_star", "step": 1, "max": 1, "cost": {"ore": 800, "reagent": 4}, "need": {"rank": ["scope_mirror", 2]}},
	{"id": "tribute_tide", "section": "tributes", "title": "Tide tribute", "effect": "ore", "step": 2, "max": 10, "cost": {"ore": 100}, "need": {"group": ["fish", 1]}},
	{"id": "tribute_deep", "section": "tributes", "title": "Deep tribute", "effect": "damage", "step": 1, "max": 5, "cost": {"scrip": 2}, "need": {"group": ["fish", 2]}},
	{"id": "study_skill", "section": "study", "title": "Skill study", "effect": "skill_points", "step": 1, "max": 5, "cost": {"fragments": 4}},
	{"id": "arcanist", "section": "arcanist", "title": "Arcanist training", "effect": "arcane", "step": 10, "max": 5, "cost": {"reagent": 2}},
	{"id": "rune_force", "section": "runes", "title": "Rune of force", "effect": "damage", "step": 2, "max": 10, "cost": {"reagent": 2}},
	{"id": "rune_lore", "section": "runes", "title": "Rune of lore", "effect": "xp", "step": 3, "max": 10, "cost": {"reagent": 2}},
	{"id": "rune_haste", "section": "runes", "title": "Rune of haste", "effect": "refine", "step": 3, "max": 10, "cost": {"reagent": 2}},
	{"id": "path_delver", "section": "paths", "title": "Delver", "effect": "damage", "step": 3, "max": 5, "cost": {"shards": 1}},
	{"id": "path_breacher", "section": "paths", "title": "Breacher", "effect": "armour", "step": 1, "max": 3, "cost": {"shards": 3}, "need": {"rank": ["path_delver", 3]}},
	{"id": "path_smith", "section": "paths", "title": "Smith", "effect": "refine", "step": 4, "max": 5, "cost": {"shards": 1}},
	{"id": "path_blaster", "section": "paths", "title": "Blaster", "effect": "keg_ore", "step": 10, "max": 3, "cost": {"shards": 3}, "need": {"rank": ["path_smith", 3]}},
	{"id": "path_overseer", "section": "paths", "title": "Overseer", "effect": "cogs", "step": 4, "max": 5, "cost": {"shards": 1}},
	{"id": "path_marshal", "section": "paths", "title": "Marshal", "effect": "swarm", "step": 5, "max": 3, "cost": {"shards": 3}, "need": {"rank": ["path_overseer", 3]}},
	{"id": "farm_plots", "section": "beds", "title": "Another plot", "effect": "plots", "step": 1, "max": 3, "cost": {"bar0": 15}},
	{"id": "farm_lamps", "section": "beds", "title": "Grow lamps", "effect": "grow", "step": 10, "max": 5, "cost": {"bar1": 8}},
	{"id": "farm_burner", "section": "burners", "title": "Second burner", "effect": "burner", "step": 1, "max": 2, "cost": {"bar1": 15}},
]

const ID: String="ranks"
const SAVE_KEY: String="ventures.ranks"
const EffectText=preload("res://content/ventures.gd")
static func effect_text(effect: String, amount: int) -> String:
	return EffectText.effect_text(effect,amount)

static func rank(id: String) -> Dictionary:
	for entry in RANKS:
		if entry.id == id:
			return entry.duplicate(true)
	return {}

static func screen_of(entry: Dictionary) -> String:
	for section in SECTIONS:
		if section.id == entry.section:
			return section.screen
	return ""
