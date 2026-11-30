extends RefCounted
# Tables for the smaller systems, which all run on domains/ventures/ventures.gd.
# These are first working versions: every name and number is a placeholder.

# Text under the title of each screen the engine draws.
const SCREENS: Dictionary = {
	"collections": "Rare finds that last through a Reforge",
	"supplies": "Parcels, machines and kegs",
	"companions": "Helpers that grow and travel",
	"exploration": "Digs, visitors, stars and deep water",
	"arcanum": "Spells, runes and specialization",
	"challenges": "Trials, tasks and events",
	"mastery": "Long goals for the Hollow",
	"records": "History, milestones and completion",
	"cultivation": "Plots under lamps",
	"provisions": "Meals, tonics and flasks",
}

# The deepest floor, in any cycle, that opens a screen. Companions opens with the
# first companion, Collections with its first find.
const SCREEN_FLOORS: Dictionary = {"supplies": 4, "exploration": 7, "arcanum": 10, "cultivation": 7, "provisions": 7}

# Drawn by domains/ventures/farm.gd.
const FARM_SCREENS: Array[String] = ["cultivation", "provisions"]

# The currencies each screen names at its top.
const SCREEN_WALLET: Dictionary = {
	"collections": ["shards"],
	"supplies": ["scrip", "fuel"],
	"companions": ["scrip", "fuel", "shards", "reagent"],
	"exploration": ["scrip", "reagent", "fragments"],
	"arcanum": ["reagent", "shards"],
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
	"swarm": "+%d%% automaton damage",
	"keg_damage": "+%d%% keg damage",
	"keg_ore": "Rocks broken by a keg give %d%% more ore",
	"keg_bars": "Each keg thrown gives %d bars",
	"keg_scrip": "Each keg thrown gives %d scrip",
	"keg_store": "Carry %d more kegs",
	"star_store": "Room for %d more shooting stars",
	"auto_star": "Shooting stars are collected by themselves",
	"arcane": "Spells last %d%% longer",
	"skill_points": "%d more to spend on skills",
	"plots": "+%d plots",
	"grow": "Crops grow %d%% faster",
	"burner": "+%d places on the bench",
	"breaker": "The Breaker shell hits %d%% harder still",
	"hauler": "The Hauler shell brings %d%% more ore",
	"scholar": "The Scholar shell brings %d%% more XP",
	"tinker": "The Tinker shell brings %d%% more Cogs",
}

# The wording for exactly one, where the usual one would read wrong.
const SINGLE: Dictionary = {
	"keg_bars": "Each keg thrown gives %d bar",
	"keg_store": "Carry %d more keg",
	"star_store": "Room for %d more shooting star",
	"plots": "+%d plot",
	"burner": "+%d place on the bench",
}

static func effect_text(effect: String, amount: int) -> String:
	var words: String = SINGLE[effect] if amount == 1 and SINGLE.has(effect) else EFFECTS[effect]
	return words % amount if words.contains("%") else words

# One event of each kind, as the chance line names it.
const SOURCES: Dictionary = {
	"rock": "broken rock",
	"guardian": "beaten guardian",
	"coffer": "opened Sigil Coffer",
	"geode": "opened geode",
	"wave": "Bastion wave cleared",
	"keg": "keg thrown",
	"expedition": "collected expedition",
	"dig": "collected dig",
	"visit": "visitor",
	"star": "caught star",
	"catch": "cast collected",
}

# A group rolls once for each event of its sources: `percent` is the chance of a
# find, and the roll after `limit` - 1 empty ones is certain. A find is a missing
# item while one is left, then any item; one already at its top level pays
# shards. A group with slots only works through the items equipped. `max` 0 has
# no top level. A group with `grows` also raises an equipped item a level after
# `per` events for each level it has.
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
	{"id": "fillings", "screen": "supplies", "title": "Keg fillings", "sources": ["keg"], "percent": 20, "limit": 6, "slots": 1, "items": [
		{"id": "filling_grit", "title": "Grit filling", "effect": "keg_ore", "step": 20, "max": 5},
		{"id": "filling_slag", "title": "Slag filling", "effect": "keg_bars", "step": 1, "max": 5},
		{"id": "filling_coin", "title": "Coin filling", "effect": "keg_scrip", "step": 1, "max": 3},
		{"id": "filling_shot", "title": "Heavy shot", "effect": "keg_damage", "step": 25, "max": 5},
		{"id": "filling_rack", "title": "Spare rack", "effect": "keg_store", "step": 1, "max": 3},
	]},
	{"id": "companions", "screen": "companions", "title": "Companions", "sources": ["rock"], "percent": 1, "limit": 200, "slots": 1, "grows": {"event": "rock", "per": 150}, "items": [
		{"id": "pet_moth", "title": "Cave moth", "effect": "xp", "step": 4, "max": 10},
		{"id": "pet_mole", "title": "Ore mole", "effect": "ore", "step": 4, "max": 10},
		{"id": "pet_newt", "title": "Lantern newt", "effect": "damage", "step": 3, "max": 10},
		{"id": "pet_rat", "title": "Tinker rat", "effect": "cogs", "step": 5, "max": 10},
	]},
	{"id": "idols", "screen": "exploration", "title": "Idols", "sources": ["dig"], "percent": 40, "limit": 4, "slots": 0, "items": [
		{"id": "idol_stone", "title": "Stone idol", "effect": "damage", "step": 2, "max": 10},
		{"id": "idol_root", "title": "Root idol", "effect": "ore", "step": 2, "max": 10},
		{"id": "idol_eye", "title": "Glass idol", "effect": "xp", "step": 3, "max": 10},
	]},
	{"id": "creatures", "screen": "exploration", "title": "Rare creatures", "sources": ["visit"], "percent": 50, "limit": 3, "slots": 0, "items": [
		{"id": "creature_snail", "title": "Silver snail", "effect": "refine", "step": 2, "max": 5},
		{"id": "creature_bat", "title": "Bell bat", "effect": "cogs", "step": 3, "max": 5},
		{"id": "creature_toad", "title": "Coal toad", "effect": "swarm", "step": 3, "max": 5},
	]},
	{"id": "constellations", "screen": "exploration", "title": "Constellations", "sources": ["star"], "percent": 35, "limit": 5, "slots": 0, "items": [
		{"id": "stars_pick", "title": "The Pick", "effect": "sharp", "step": 1, "max": 5},
		{"id": "stars_lamp", "title": "The Lamp", "effect": "xp", "step": 2, "max": 5},
		{"id": "stars_cart", "title": "The Cart", "effect": "ore", "step": 2, "max": 5},
	]},
	{"id": "fish", "screen": "exploration", "title": "Fish cards", "sources": ["catch"], "percent": 40, "limit": 4, "slots": 0, "items": [
		{"id": "fish_eel", "title": "Blind eel", "effect": "cogs", "step": 2, "max": 5},
		{"id": "fish_carp", "title": "Slate carp", "effect": "ore", "step": 1, "max": 5},
		{"id": "fish_gar", "title": "Iron gar", "effect": "damage", "step": 1, "max": 5},
	]},
	{"id": "anomalies", "screen": "exploration", "title": "Anomalies", "sources": ["dig", "star", "catch"], "percent": 4, "limit": 40, "slots": 0, "items": [
		{"id": "anomaly_hum", "title": "The humming stone", "effect": "refine", "step": 4, "max": 3},
		{"id": "anomaly_door", "title": "A door with no wall", "effect": "armour", "step": 1, "max": 2},
		{"id": "anomaly_echo", "title": "An early echo", "effect": "xp", "step": 5, "max": 3},
	]},
]
