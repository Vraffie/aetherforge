extends RefCounted
# Tables for the goals, which run on components/goals/component.gd. These are first
# working versions: every name and number is a placeholder. A reward "effect" is
# one of the effects in content/ventures.gd.

const SCREENS: Array[String] = ["challenges", "mastery", "records"]

# What a goal counts, as its row names it. All of them only ever grow.
const METRICS: Dictionary = {
	"rocks": "Rocks broken",
	"floor": "Deepest floor",
	"level": "Best player level",
	"guardians": "Guardians beaten",
	"bars": "Bars made",
	"cogs": "Cogs from automatons",
	"automatons": "Automatons built",
	"waves": "Bastion waves cleared",
	"geodes": "Geodes opened",
	"contracts": "Contracts filled",
	"reforges": "Reforges",
	"finds": "Collectibles found",
	"trials": "Trials passed",
	"tasks": "Tasks claimed",
}

# What a trial takes from the player. "%d" is the percentage left.
const RULES: Dictionary = {
	"damage": "Pickaxe damage at %d%%",
	"auto": "No automatic mining",
	"crew": "Automatons rest",
	"kegs": "No blast kegs",
}

# A trial opens once its floor has been reached. Only rocks broken on that floor
# or deeper count, within `minutes` of play. It is passed once.
const TRIALS: Array[Dictionary] = [
	{"id": "trial_blunt", "title": "Blunted Pick", "rules": {"damage": 50}, "floor": 4, "rocks": 60, "minutes": 10, "effect": "sharp", "amount": 2},
	{"id": "trial_hands", "title": "Bare Hands", "rules": {"auto": true, "crew": true, "kegs": true}, "floor": 6, "rocks": 60, "minutes": 5, "effect": "damage", "amount": 5},
	{"id": "trial_dull", "title": "Dull Iron", "rules": {"damage": 40}, "floor": 9, "rocks": 100, "minutes": 10, "effect": "armour", "amount": 2},
	{"id": "trial_alone", "title": "Lone Shift", "rules": {"crew": true, "kegs": true}, "floor": 12, "rocks": 120, "minutes": 10, "effect": "ore", "amount": 8},
	{"id": "trial_warden", "title": "Warden's Test", "rules": {"damage": 25, "crew": true, "kegs": true}, "floor": 18, "rocks": 100, "minutes": 15, "effect": "armour", "amount": 3},
]

# The task board. A task can be claimed again after another `target` of its
# metric, counted from the last claim. Nothing expires.
const TASKS: Array[Dictionary] = [
	{"id": "task_quarry", "title": "Quarry order", "metric": "rocks", "target": 250, "shards": 1},
	{"id": "task_forge", "title": "Forge order", "metric": "bars", "target": 60, "shards": 1},
	{"id": "task_wall", "title": "Wall watch", "metric": "waves", "target": 15, "shards": 2},
	{"id": "task_stones", "title": "Open the stones", "metric": "geodes", "target": 5, "shards": 2},
	{"id": "task_crew", "title": "Crew shift", "metric": "cogs", "target": 2000, "shards": 2},
]

# One event is on at a time, and they take turns on the session clock, so time
# the game did not run costs nothing. Progress is kept while an event is away.
const EVENT_TICKS: int = 36000 # 30 minutes of play, at twenty ticks a second.
const EVENTS: Array[Dictionary] = [
	{"id": "event_rush", "title": "Seam Rush", "source": "rock", "what": "Break rocks", "target": 300, "shards": 2},
	{"id": "event_night", "title": "Long Night", "source": "wave", "what": "Clear Bastion waves", "target": 12, "shards": 2},
	{"id": "event_fair", "title": "Stone Fair", "source": "geode", "what": "Open geodes", "target": 3, "shards": 2},
]

# Seasons take turns too, each lasting SEASON_EVENTS events. An event finished in
# a season counts for it; the count is kept and carries on when it returns.
const SEASON_EVENTS: int = 4
const SEASONS: Array[Dictionary] = [
	{"id": "season_ember", "title": "Season of Embers", "claims": 3, "effect": "refine", "amount": 4},
	{"id": "season_seam", "title": "Season of Seams", "claims": 3, "effect": "ore", "amount": 4},
	{"id": "season_echo", "title": "Season of Echoes", "claims": 3, "effect": "xp", "amount": 5},
]

# World 1 mastery: each step is claimed in order and gives the reward again.
const MASTERY: Array[Dictionary] = [
	{"id": "mastery_depth", "title": "Depth", "metric": "floor", "steps": [10, 20, 30], "effect": "armour", "amount": 1},
	{"id": "mastery_gates", "title": "Gatebreaking", "metric": "guardians", "steps": [3, 6, 10], "effect": "damage", "amount": 4},
	{"id": "mastery_quarry", "title": "Quarrying", "metric": "rocks", "steps": [1000, 10000, 50000], "effect": "ore", "amount": 4},
	{"id": "mastery_smith", "title": "Smithing", "metric": "bars", "steps": [100, 1000, 5000], "effect": "refine", "amount": 3},
	{"id": "mastery_study", "title": "Study", "metric": "level", "steps": [15, 30, 50], "effect": "xp", "amount": 5},
	{"id": "mastery_watch", "title": "The Watch", "metric": "waves", "steps": [25, 100, 300], "effect": "sharp", "amount": 2},
	{"id": "mastery_crew", "title": "Crew work", "metric": "cogs", "steps": [1000, 20000, 100000], "effect": "cogs", "amount": 5},
	{"id": "mastery_return", "title": "Returning", "metric": "reforges", "steps": [1, 5, 15], "effect": "damage", "amount": 3},
]

# Achievements are claimed once and pay shards.
const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "feat_gate", "title": "First gate", "metric": "guardians", "target": 1, "shards": 1},
	{"id": "feat_halfway", "title": "Halfway down", "metric": "guardians", "target": 5, "shards": 2},
	{"id": "feat_heart", "title": "Heart of the matter", "metric": "guardians", "target": 10, "shards": 5},
	{"id": "feat_deep", "title": "Into the dark", "metric": "floor", "target": 15, "shards": 2},
	{"id": "feat_bottom", "title": "Bottom of the Hollow", "metric": "floor", "target": 30, "shards": 4},
	{"id": "feat_rocks", "title": "Rubble maker", "metric": "rocks", "target": 1000, "shards": 1},
	{"id": "feat_bars", "title": "Warm anvil", "metric": "bars", "target": 100, "shards": 1},
	{"id": "feat_crew", "title": "Small crew", "metric": "automatons", "target": 5, "shards": 2},
	{"id": "feat_geode", "title": "Cracked open", "metric": "geodes", "target": 1, "shards": 1},
	{"id": "feat_wall", "title": "Held the wall", "metric": "waves", "target": 25, "shards": 2},
	{"id": "feat_deal", "title": "Paid in full", "metric": "contracts", "target": 1, "shards": 1},
	{"id": "feat_finds", "title": "Magpie", "metric": "finds", "target": 5, "shards": 2},
	{"id": "feat_reforge", "title": "Begin again", "metric": "reforges", "target": 1, "shards": 2},
	{"id": "feat_trial", "title": "Tried", "metric": "trials", "target": 1, "shards": 2},
	{"id": "feat_trials", "title": "Every trial", "metric": "trials", "target": 5, "shards": 5},
	{"id": "feat_tasks", "title": "Reliable", "metric": "tasks", "target": 10, "shards": 3},
]

const ID: String="goals"
const SAVE_KEY: String="ventures.goals"
const TRIAL_PATH: String="ventures.goals.run"
const SHARD_ID: String="shards"
const EffectText=preload("res://content/ventures.gd")
const LIMIT: int = 9223372036854775807
const TICKS_PER_SECOND: int = 20 # The session clock while playing.
const LOG_SIZE: int = 30
const LINE_LIMIT: int = 80
const SHOWN_LINES: int = 12 # Of each log on the records screen.

static func find(table: Array, id: String) -> Dictionary:
	for entry in table:
		if entry.id == id:
			return entry
	return {}

static func _clock(ticks: int) -> String:
	var seconds := (ticks + TICKS_PER_SECOND - 1) / TICKS_PER_SECOND
	return "%d:%02d" % [seconds / 60, seconds % 60]

static func _trial_ticks(trial: Dictionary) -> int:
	return trial.minutes * 60 * TICKS_PER_SECOND

static func event_at(number: int) -> Dictionary:
	return EVENTS[number % EVENTS.size()]

static func season_at(number: int) -> Dictionary:
	return SEASONS[number / SEASON_EVENTS % SEASONS.size()]

static func _reward(entry: Dictionary) -> String:
	return EffectText.EFFECTS[entry.effect] % entry.amount

static func turn(ticks: int) -> int:
	return ticks / EVENT_TICKS
