extends RefCounted
# Timed work for the Jobs component and its legacy presentation adapter.
# Times are in ticks, twenty a second
# while playing and ten a second of time away.
# These are first working versions: every name and number is a placeholder.
#
# A "stock" job fills on its own, up to `store`, and is collected. A "work" job is
# started: it takes `cost`, runs, and waits to be collected. `queue` more starts
# may wait behind a running one, and after REPEAT_AFTER finished runs a job with
# `repeat` may restart itself while it can be paid. Jobs sharing a `pool` run one
# at a time. `while` effects work only while the job runs. `events` count for the
# finds of content/ventures.gd. `trade` is a second way to collect one stock.

const REPEAT_AFTER: int = 3
const WORK_STORE: int = 99 # Finished runs that can wait to be collected.
const TEAM_PERCENT: int = 5 # Extra expedition pay for each companion level.

const SECTIONS: Array = [
	{"id": "spells", "screen": "arcanum", "title": "Spells", "note": "One spell at a time, and each needs a rest."},
	{"id": "parcels", "screen": "supplies", "title": "Parcels", "note": "Free, and they fill while you are away."},
	{"id": "machines", "screen": "supplies", "title": "Workshop machines", "note": "Starts can queue. Repeat opens after 3 finished runs."},
	{"id": "fuel", "screen": "supplies", "title": "Fuel", "note": ""},
	{"id": "expeditions", "screen": "companions", "title": "Expeditions", "note": "One team at a time. Each companion level adds 5% to what it brings."},
	{"id": "digs", "screen": "exploration", "title": "Dig sites", "note": "One dig at a time."},
	{"id": "visitors", "screen": "exploration", "title": "Passing visitors", "note": "Take the gift, or trade for more."},
	{"id": "stars", "screen": "exploration", "title": "Shooting stars", "note": ""},
	{"id": "water", "screen": "exploration", "title": "Deep water", "note": ""},
]

const JOBS: Array = [
	# `cool` makes a spell rest after it ends and `rank` [id, level] holds it back.
	{"id": "spell_edge", "section": "spells", "title": "Keen word", "kind": "work", "ticks": 6000, "cost": {"reagent": 1}, "reward": {}, "pool": "spell", "cool": 18000, "rank": ["arcanist", 1], "while": {"damage": 30}},
	{"id": "spell_seam", "section": "spells", "title": "Rich seam", "kind": "work", "ticks": 9000, "cost": {"reagent": 2}, "reward": {}, "pool": "spell", "cool": 36000, "rank": ["arcanist", 2], "while": {"ore": 50}},
	{"id": "spell_sunder", "section": "spells", "title": "Sunder", "kind": "work", "ticks": 3000, "cost": {"reagent": 3}, "reward": {}, "pool": "spell", "cool": 36000, "rank": ["arcanist", 3], "while": {"armour": 5}},
	{"id": "parcel", "section": "parcels", "title": "Supply parcel", "kind": "stock", "ticks": 18000, "store": 16, "reward": {"ore": 60, "scrip": 1}},
	{"id": "crate", "section": "parcels", "title": "Heavy crate", "kind": "stock", "ticks": 144000, "store": 2, "reward": {"bars": 8, "cogs": 40, "fuel": 3}},
	{"id": "kiln", "section": "machines", "title": "Ash kiln", "kind": "work", "ticks": 3000, "cost": {"ore": 80}, "reward": {"fuel": 1}, "queue": 3, "repeat": true},
	{"id": "press", "section": "machines", "title": "Cog press", "kind": "work", "ticks": 6000, "cost": {"ore": 120}, "reward": {"cogs": 50}, "queue": 3, "repeat": true},
	{"id": "assembler", "section": "machines", "title": "Keg bench", "kind": "work", "ticks": 9000, "cost": {"ore": 100, "scrip": 1}, "reward": {"kegs": 1}, "queue": 3, "repeat": true},
	{"id": "foundry", "section": "machines", "title": "Long foundry", "kind": "work", "ticks": 72000, "cost": {"ore": 600}, "reward": {"bars": 60}, "queue": 1},
	{"id": "stoke", "section": "fuel", "title": "Stoke the automatons", "kind": "work", "ticks": 6000, "cost": {"fuel": 3}, "reward": {}, "queue": 3, "while": {"swarm": 50}},
	{"id": "forage", "section": "expeditions", "title": "Short forage", "kind": "work", "ticks": 18000, "reward": {"ore": 150, "scrip": 1}, "events": {"expedition": 1}, "pool": "team", "companions": 1},
	{"id": "survey", "section": "expeditions", "title": "Gallery survey", "kind": "work", "ticks": 72000, "cost": {"scrip": 2}, "reward": {"bars": 12, "fuel": 3, "scrip": 4}, "events": {"expedition": 1}, "pool": "team", "companions": 2},
	{"id": "descent", "section": "expeditions", "title": "Long descent", "kind": "work", "ticks": 216000, "cost": {"scrip": 6}, "reward": {"scrip": 12, "reagent": 6, "shards": 2, "fragments": 3}, "events": {"expedition": 1}, "pool": "team", "companions": 3},
	{"id": "dig_shallow", "section": "digs", "title": "Shallow dig", "kind": "work", "ticks": 9000, "cost": {"ore": 80}, "reward": {"reagent": 1}, "events": {"dig": 1}, "pool": "dig"},
	{"id": "dig_gallery", "section": "digs", "title": "Old gallery", "kind": "work", "ticks": 54000, "cost": {"scrip": 3}, "reward": {"reagent": 5, "fragments": 2}, "events": {"dig": 4}, "pool": "dig"},
	{"id": "visitor", "section": "visitors", "title": "Visitor", "kind": "stock", "ticks": 12000, "store": 3, "reward": {"scrip": 1}, "events": {"visit": 1}, "trade": {"cost": {"ore": 200}, "reward": {"scrip": 4}}},
	{"id": "star", "section": "stars", "title": "Shooting star", "kind": "stock", "ticks": 9000, "store": 4, "reward": {"xp": 20}, "events": {"star": 1}, "store_effect": "star_store", "auto": "auto_star"},
	{"id": "cast", "section": "water", "title": "Cast a line", "kind": "work", "ticks": 1800, "reward": {"ore": 20}, "events": {"catch": 1}, "queue": 3, "repeat": true},
]

# Chain jobs read their numbers from content/balance/chains.gd, so they are built
# on demand. They open only once the chain gate is open (a Reforge, Great
# Heirlooms and an owned crew). `later` is the clock of every run after the first.
static func chain_jobs() -> Array:
	return [
		{"id": "jackets", "section": "machines", "title": "Vent jacket install", "kind": "work", "chain": true,
			"ticks": Chains.jacket_first_ticks, "later": Chains.jacket_later_ticks, "queue": 1,
			"inputs": [{"id": "item:mossbinder", "amount": Chains.jacket_binder}, {"id": "cogs", "amount": Chains.jacket_cogs}],
			"reward": {"jackets": Chains.jacket_yield}},
		{"id": "banked", "section": "fuel", "title": "Banked fuel", "kind": "work", "chain": true,
			"ticks": Chains.banked_ticks, "queue": 1, "tank": "banked",
			"inputs": [{"id": "fuel", "amount": Chains.banked_fuel}, {"id": "item:mossbinder", "amount": Chains.banked_binder}, {"id": "jackets", "amount": Chains.banked_jackets}],
			"reward": {"banked": Chains.banked_yield}},
		{"id": "combustion", "section": "machines", "title": "Combustion tuning", "kind": "work", "chain": true,
			"ticks": Chains.combustion_first_ticks, "later": Chains.combustion_later_ticks, "queue": 0,
			"tank": "combustion", "scaled": "combustion", "reward": {"combustion": 1}},
	]

# What starting this job costs with `level` already built: the list in the entry, or for a
# scaled job the price of the next level.
static func inputs_at(entry: Dictionary, level: int) -> Variant:
	if entry.has("scaled"):
		return Chains.combustion_inputs(level + 1)
	return entry.inputs if entry.has("inputs") else entry.get("cost", {})

static func all_jobs() -> Array:
	return JOBS + chain_jobs()

const ID: String="jobs"
const SAVE_KEY: String="ventures.jobs"
const LIMIT: int=9223372036854775807
const RUNS_MAX: int=1000000
const RankTable=preload("res://content/ranks.gd")
const Chains=preload("res://content/balance/chains.gd")
static var _by_id: Dictionary={}
static var _screens: Dictionary={}

static func job(id: String) -> Dictionary:
	if _by_id.is_empty():
		for entry in JOBS:
			_by_id[entry.id] = entry
	if _by_id.has(id):
		return _by_id[id]
	for entry in chain_jobs(): # Built fresh: tools may change a number.
		if entry.id == id:
			return entry
	return {}

static func screen_of(entry: Dictionary) -> String:
	if _screens.is_empty():
		for section in SECTIONS:
			_screens[section.id] = section.screen
	return _screens.get(entry.section, "")

# Maximum historical rank contribution for tolerant timer restore.
static func _most(effect: String) -> int:
	var total := 0
	for entry in RankTable.RANKS:
		if entry.effect == effect:
			total += entry.step * entry.max
	return total

static func time_text(ticks: int) -> String:
	var seconds: int = (ticks + 19) / 20 # Playing; time away counts half.
	if seconds >= 3600:
		return "%dh %02dm" % [seconds / 3600, seconds % 3600 / 60]
	if seconds >= 60:
		return "%dm %02ds" % [seconds / 60, seconds % 60]
	return "%ds" % seconds
