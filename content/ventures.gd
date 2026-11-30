extends RefCounted
# Tables for the smaller systems, which all run on domains/ventures/ventures.gd.
# These are first working versions: every name and number is a placeholder.

# Text under the title of each screen the engine draws.
const SCREENS: Dictionary = {
	"collections": "Rare finds that last through a Reforge",
}

# What one level of an item gives. "%d" is the total of all levels.
const EFFECTS: Dictionary = {
	"damage": "+%d%% pickaxe damage",
	"sharp": "+%d pickaxe damage",
	"armour": "Guardian armour is %d lower",
	"ore": "+%d%% ore",
	"xp": "+%d%% XP from rocks",
	"cogs": "+%d%% Cogs from automatons",
	"refine": "Refining %d%% faster",
}

# One event of each kind, as the chance line names it.
const SOURCES: Dictionary = {
	"rock": "broken rock",
	"guardian": "beaten guardian",
	"coffer": "opened Sigil Coffer",
	"geode": "opened geode",
	"wave": "Bastion wave cleared",
}

# A group rolls once for each event of its sources: `percent` is the chance of a
# find, and the roll after `limit` - 1 empty ones is certain. A find is a missing
# item while one is left, then any item; one already at its top level pays
# shards. A group with slots only works through the items equipped. `max` 0 has
# no top level.
const GROUPS: Array = [
	{"id": "cards", "screen": "collections", "title": "Mining cards", "sources": ["rock"], "percent": 2, "limit": 120, "slots": 2, "items": [
		{"id": "card_pickman", "title": "Pickman card", "effect": "damage", "step": 5, "max": 3},
		{"id": "card_hauler", "title": "Hauler card", "effect": "ore", "step": 5, "max": 3},
		{"id": "card_scholar", "title": "Scholar card", "effect": "xp", "step": 8, "max": 3},
		{"id": "card_tinker", "title": "Tinker card", "effect": "cogs", "step": 8, "max": 3},
		{"id": "card_stoker", "title": "Stoker card", "effect": "refine", "step": 4, "max": 3},
	]},
	{"id": "relics", "screen": "collections", "title": "Relics", "sources": ["guardian"], "percent": 100, "limit": 1, "slots": 0, "items": [
		{"id": "relic_whetheart", "title": "Whetted Heart", "effect": "sharp", "step": 1, "max": 0},
		{"id": "relic_seal", "title": "Cracked Seal", "effect": "armour", "step": 1, "max": 3},
		{"id": "relic_lantern", "title": "Deep Lantern", "effect": "ore", "step": 4, "max": 5},
	]},
	{"id": "artifacts", "screen": "collections", "title": "Artifacts", "sources": ["geode"], "percent": 25, "limit": 8, "slots": 0, "items": [
		{"id": "artifact_ember", "title": "Banked Ember", "effect": "refine", "step": 5, "max": 3},
		{"id": "artifact_tally", "title": "Tally Stone", "effect": "cogs", "step": 6, "max": 5},
		{"id": "artifact_primer", "title": "Foreman's Primer", "effect": "xp", "step": 5, "max": 5},
	]},
	{"id": "etchings", "screen": "collections", "title": "Sigil etchings", "sources": ["coffer"], "percent": 50, "limit": 3, "slots": 0, "items": [
		{"id": "etching_edge", "title": "Edge etching", "effect": "damage", "step": 3, "max": 5},
		{"id": "etching_ash", "title": "Ash etching", "effect": "refine", "step": 3, "max": 5},
		{"id": "etching_seam", "title": "Seam etching", "effect": "ore", "step": 3, "max": 5},
	]},
	{"id": "equipment", "screen": "collections", "title": "Rare equipment", "sources": ["wave"], "percent": 4, "limit": 40, "slots": 1, "items": [
		{"id": "gear_gauntlet", "title": "Warden's Gauntlet", "effect": "damage", "step": 10, "max": 3},
		{"id": "gear_satchel", "title": "Deepwell Satchel", "effect": "ore", "step": 10, "max": 3},
		{"id": "gear_monocle", "title": "Brass Monocle", "effect": "xp", "step": 12, "max": 3},
	]},
]
