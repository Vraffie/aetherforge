extends RefCounted
# Goals: trials, the task board, local events and seasons, World 1 mastery,
# achievements and the records screen. Held by the venture engine as `goals`.
# Rewards are claimed once earned, and a Reforge keeps everything here except the
# running trial. Time is only the session clock, never the device's.
const Content = preload("res://content/goals.gd")
const Venture = preload("res://content/ventures.gd")
const Grid = preload("res://domains/mining/grid.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Kegs = preload("res://domains/mining/kegs.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")

const LIMIT: int = 9223372036854775807
const TICKS_PER_SECOND: int = 10
const LOG_SIZE: int = 30
const LINE_LIMIT: int = 80
const SHOWN_LINES: int = 12 # Of each log on the records screen.

var passed: Array[String] = [] # Trials passed.
var run: Dictionary = {} # The running trial: {id, rocks, left}.
var bases: Dictionary = {} # Task id to its metric at the last claim.
var turns: Dictionary = {} # Task id to claims.
var steps: Dictionary = {} # Mastery id to steps claimed.
var feats: Array[String] = [] # Achievements claimed.
var progress: Dictionary = {} # Event id to progress.
var filled: Dictionary = {} # Event id to the turn in which it last filled.
var seasons: Dictionary = {} # Season id to events claimed for it.
var honours: Array[String] = [] # Season rewards claimed.
var contracts: int = 0 # Filled ones; the Market forgets them at a Reforge.
var logged_run: int = 0 # The last Bastion run written to the history.
var runs: Array[String] = [] # Run history, oldest first.
var _totals: Dictionary = {} # Effect to total, worked out from the above.

static func find(table: Array, id: String) -> Dictionary:
	for entry in table:
		if entry.id == id:
			return entry
	return {}

# What the claimed rewards add to this effect.
func bonus(effect: String) -> int:
	return _totals.get(effect, 0)

func _refresh_totals() -> void:
	_totals.clear()
	for entry in Content.TRIALS:
		if passed.has(entry.id):
			_add(entry, 1)
	for entry in Content.MASTERY:
		_add(entry, steps.get(entry.id, 0))
	for entry in Content.SEASONS:
		if honours.has(entry.id):
			_add(entry, 1)

func _add(entry: Dictionary, times: int) -> void:
	if times > 0:
		_totals[entry.effect] = _totals.get(entry.effect, 0) + entry.amount * times

func _changed(s) -> void:
	_refresh_totals()
	s.apply_bonuses()

func _log(words: String) -> void:
	runs.append(words.left(LINE_LIMIT))
	if runs.size() > LOG_SIZE:
		runs.remove_at(0)

static func _clock(ticks: int) -> String:
	var seconds := (ticks + TICKS_PER_SECOND - 1) / TICKS_PER_SECOND
	return "%d:%02d" % [seconds / 60, seconds % 60]

static func _trial_ticks(trial: Dictionary) -> int:
	return trial.minutes * 60 * TICKS_PER_SECOND

# Whether the running trial takes this away.
func forbids(rule: String) -> bool:
	return not run.is_empty() and find(Content.TRIALS, run.id).rules.has(rule)

# Pickaxe damage under the running trial, never below one.
func restrict(damage: int) -> int:
	if not forbids("damage"):
		return damage
	var percent: int = find(Content.TRIALS, run.id).rules.damage
	return maxi(1, damage / 100 * percent + (damage % 100 * percent + 99) / 100)

# One line about the running trial, or "".
func banner() -> String:
	if run.is_empty():
		return ""
	var trial := find(Content.TRIALS, run.id)
	return "Trial %s · %d/%d on floor %d+ · %s" % [trial.title, run.rocks, trial.rocks, trial.floor, _clock(run.left)]

func start_trial(s, id: String) -> bool:
	var trial := find(Content.TRIALS, id)
	if trial.is_empty() or not run.is_empty() or passed.has(id) or s.best_floor() < trial.floor:
		return false
	run = {"id": id, "rocks": 0, "left": _trial_ticks(trial)}
	s.mining.nodes.fill(s.mining.node_health()) # No rock starts half broken.
	return true

# Gives up the running trial. It can be started again at once.
func stop_trial(_s) -> bool:
	if run.is_empty():
		return false
	_end_trial("given up")
	return true

func _end_trial(how: String) -> void:
	var trial := find(Content.TRIALS, run.id)
	_log("Trial %s: %s at %d/%d" % [trial.title, how, run.rocks, trial.rocks])
	run = {}

func advance_tick(s) -> void:
	if not run.is_empty():
		run.left -= 1
		if run.left <= 0:
			_end_trial("out of time")
	var last: Dictionary = s.bastion.summary
	if not last.is_empty() and last.run > logged_run:
		logged_run = last.run
		_log("Bastion run %d: tier %d, %d waves, %d Marks, %s" % [last.run, last.tier, last.cleared, last.marks, last.reason])

# Called by a Reforge before it clears the dig.
func record_reforge(s, temper: int) -> void:
	if not run.is_empty():
		_end_trial("ended by Reforge")
	_log("Reforge %d: floor %d, +%d Temper, after %s" % [s.reforges, s.mining.deepest, temper, _clock(s.sim_ticks - s.bench.since)])

# Which turn of the events the session clock is in.
static func turn(s) -> int:
	return s.sim_ticks / Content.EVENT_TICKS

static func event_at(number: int) -> Dictionary:
	return Content.EVENTS[number % Content.EVENTS.size()]

static func season_at(number: int) -> Dictionary:
	return Content.SEASONS[number / Content.SEASON_EVENTS % Content.SEASONS.size()]

# One thing that happened in the game.
func event(s, name: String) -> void:
	if name == "contract":
		contracts += mini(1, LIMIT - contracts)
	var on := event_at(turn(s))
	var held: int = progress.get(on.id, 0)
	# Once claimed, an event waits for its next turn.
	if on.source == name and held < on.target and filled.get(on.id, -1) != turn(s):
		progress[on.id] = held + 1
		if held + 1 == on.target:
			filled[on.id] = turn(s)
	if name == "rock" and not run.is_empty():
		var trial := find(Content.TRIALS, run.id)
		if s.mining.floor_number >= trial.floor:
			run.rocks += 1
			if run.rocks >= trial.rocks:
				_pass(s, trial)

func _pass(s, trial: Dictionary) -> void:
	_log("Trial %s: passed with %s left" % [trial.title, _clock(run.left)])
	run = {}
	passed.append(trial.id)
	s.ventures._note("Trial reward: %s" % _reward(trial))
	_changed(s)

func measure(s, metric: String) -> int:
	match metric:
		"rocks": return s.chests.rocks_broken
		"floor": return s.best_floor()
		"level": return s.best_level()
		"guardians": return s.guardians.beaten
		"bars": return s.stats.bars
		"cogs": return s.stats.cogs
		"automatons": return s.automata.count
		"waves": return s.bastion.cleared_waves
		"geodes": return s.ventures.count("geode")
		"contracts": return contracts
		"reforges": return s.reforges
		"finds": return s.ventures.owned.size()
		"trials": return passed.size()
		"tasks": return turns.values().reduce(func(sum: int, value: int): return sum + value, 0)
	return 0

# How far a task is since its last claim.
func task_progress(s, task: Dictionary) -> int:
	var now := measure(s, task.metric)
	var base: int = bases.get(task.id, 0)
	return mini(task.target, now - base if base <= now else now)

# Takes one earned reward: "task:<id>", "event:<id>", "season:<id>",
# "mastery:<id>" or "feat:<id>".
func claim(s, key: String) -> bool:
	var kind := key.get_slice(":", 0)
	var id := key.trim_prefix(kind + ":")
	match kind:
		"task":
			var task := find(Content.TASKS, id)
			if task.is_empty() or task_progress(s, task) < task.target:
				return false
			bases[id] = measure(s, task.metric)
			turns[id] = turns.get(id, 0) + 1
			_pay(s, task)
		"event":
			var on := find(Content.EVENTS, id)
			if on.is_empty() or progress.get(id, 0) < on.target:
				return false
			progress.erase(id)
			var season := season_at(filled.get(id, turn(s)))
			seasons[season.id] = seasons.get(season.id, 0) + 1
			_pay(s, on)
		"season":
			var season := find(Content.SEASONS, id)
			if season.is_empty() or honours.has(id) or seasons.get(id, 0) < season.claims:
				return false
			honours.append(id)
			s.ventures._note("%s: %s" % [season.title, _reward(season)])
			_changed(s)
		"mastery":
			var track := find(Content.MASTERY, id)
			if track.is_empty():
				return false
			var step: int = steps.get(id, 0)
			if step >= track.steps.size() or measure(s, track.metric) < track.steps[step]:
				return false
			steps[id] = step + 1
			s.ventures._note("%s mastery %d: %s" % [track.title, step + 1, _reward(track)])
			_changed(s)
		"feat":
			var feat := find(Content.ACHIEVEMENTS, id)
			if feat.is_empty() or feats.has(id) or measure(s, feat.metric) < feat.target:
				return false
			feats.append(id)
			_pay(s, feat)
		_:
			return false
	return true

func _pay(s, entry: Dictionary) -> void:
	s.ventures.give("shards", entry.shards)
	s.ventures._note("%s: shards +%d" % [entry.title, entry.shards])

static func _reward(entry: Dictionary) -> String:
	return Venture.EFFECTS[entry.effect] % entry.amount

# Screens, described the way the venture engine's page draws them.
func view(s, screen: String) -> Dictionary:
	match screen:
		"challenges": return {"intro": "Optional goals. Rewards last through a Reforge, and nothing is lost by being away.", "sections": [_trials(s), _tasks(s), _events(s), _seasons(s)]}
		"mastery": return {"intro": "Long goals for the Hollow. Each step gives its reward for good.", "sections": [_mastery(s)]}
		"records": return {"intro": "What you have done, and what is left in the Hollow.", "sections": [_checklist(s), _achievements(s), _milestones(s), _logs(s)]}
	return {"intro": "", "sections": []}

static func _shards(amount: int) -> String:
	return "1 shard" if amount == 1 else "%d shards" % amount

static func _section(title: String, note: String, rows: Array) -> Dictionary:
	return {"title": title, "note": note, "rows": rows}

static func _row(title: String, text: String, buttons: Array = []) -> Dictionary:
	return {"title": title, "text": text, "buttons": buttons}

static func _button(text: String, enabled: bool, action: String, args: Dictionary = {}) -> Dictionary:
	return {"text": text, "enabled": enabled, "action": action, "args": args}

static func _claim_button(enabled: bool, key: String) -> Dictionary:
	return _button("Claim", enabled, "goal_claim", {"id": key})

func _trials(s) -> Dictionary:
	var rows: Array = []
	for trial in Content.TRIALS:
		var rules: Array = []
		for rule in trial.rules:
			var words: String = Content.RULES[rule]
			rules.append(words % trial.rules[rule] if rule == "damage" else words)
		var text := "%s.\nBreak %d rocks on floor %d or deeper within %d min.\nReward: %s." % [". ".join(rules), trial.rocks, trial.floor, trial.minutes, _reward(trial)]
		var buttons: Array = []
		var title: String = trial.title
		if passed.has(trial.id):
			title += " · passed"
		elif run.get("id") == trial.id:
			title += " · running"
			text += "\n%d of %d rocks, %s left." % [run.rocks, trial.rocks, _clock(run.left)]
			buttons.append(_button("Give up", true, "trial_stop"))
		else:
			var reached: bool = s.best_floor() >= trial.floor
			if not reached:
				text += "\nLocked: reach floor %d." % trial.floor
			buttons.append(_button("Start", reached and run.is_empty(), "trial_start", {"id": trial.id}))
		rows.append(_row(title, text, buttons))
	return _section("Trials", "One at a time, free to retry. A Reforge ends the running one.", rows)

func _tasks(s) -> Dictionary:
	var rows: Array = []
	for task in Content.TASKS:
		var held := task_progress(s, task)
		rows.append(_row(task.title, "%s: %d of %d · %s" % [Content.METRICS[task.metric], held, task.target, _shards(task.shards)], [_claim_button(held >= task.target, "task:" + task.id)]))
	return _section("Task board", "No time limit. Each task returns after its reward.", rows)

func _events(s) -> Dictionary:
	var rows: Array = []
	var now := turn(s)
	var on := event_at(now)
	for entry in Content.EVENTS:
		var held: int = progress.get(entry.id, 0)
		var active: bool = entry.id == on.id
		var text := "%s: %d of %d · %s" % [entry.what, held, entry.target, _shards(entry.shards)]
		if active and held == 0 and filled.get(entry.id, -1) == now:
			text += "\nDone for this turn."
		elif not active:
			text += "\nAway. Progress is kept."
		rows.append(_row(entry.title + (" · on now" if active else ""), text, [_claim_button(held >= entry.target, "event:" + entry.id)]))
	var left: int = Content.EVENT_TICKS - s.sim_ticks % Content.EVENT_TICKS
	return _section("Events", "The next event starts after %s of play." % _clock(left), rows)

func _seasons(s) -> Dictionary:
	var rows: Array = []
	var on := season_at(turn(s))
	for season in Content.SEASONS:
		var held: int = seasons.get(season.id, 0)
		var text := "Events claimed: %d of %d\nReward: %s." % [mini(held, season.claims), season.claims, _reward(season)]
		var buttons: Array = []
		if honours.has(season.id):
			text += " Claimed."
		else:
			buttons.append(_claim_button(held >= season.claims, "season:" + season.id))
		rows.append(_row(season.title + (" · on now" if season.id == on.id else ""), text, buttons))
	return _section("Seasons", "Seasons take turns and keep their counts.", rows)

func _mastery(s) -> Dictionary:
	var rows: Array = []
	for track in Content.MASTERY:
		var step: int = steps.get(track.id, 0)
		var title := "%s · %d of %d" % [track.title, step, track.steps.size()]
		var text := "Each step: %s." % _reward(track)
		var buttons: Array = []
		if step < track.steps.size():
			var now := measure(s, track.metric)
			text += "\n%s: %d of %d" % [Content.METRICS[track.metric], mini(now, track.steps[step]), track.steps[step]]
			buttons.append(_claim_button(now >= track.steps[step], "mastery:" + track.id))
		else:
			text += "\nMastered."
		rows.append(_row(title, text, buttons))
	return _section("World 1 mastery", "", rows)

# The finite list for the Hollow: [what, done, of].
func checklist(s) -> Array:
	var mastered := 0
	var all_steps := 0
	for track in Content.MASTERY:
		mastered += steps.get(track.id, 0)
		all_steps += track.steps.size()
	var found := 0
	var items := 0
	var topped := 0
	var tops := 0
	for group in Venture.GROUPS:
		for entry in group.items:
			items += 1
			found += int(s.ventures.level(entry.id) > 0)
			if entry.max > 0: # An item without a top level cannot be finished.
				tops += 1
				topped += int(s.ventures.level(entry.id) >= entry.max)
	var heirlooms: int = Heirlooms.ITEMS.keys().filter(func(id): return s.heirlooms.has(id)).size()
	return [
		["Guardians beaten", s.guardians.beaten, Guardians.COUNT],
		["Deepest floor", s.best_floor(), Grid.MAX_FLOOR],
		["Trials passed", passed.size(), Content.TRIALS.size()],
		["Mastery steps", mastered, all_steps],
		["Achievements", feats.size(), Content.ACHIEVEMENTS.size()],
		["Season rewards", honours.size(), Content.SEASONS.size()],
		["Collectibles found", found, items],
		["Collectibles at top level", topped, tops],
		["Heirlooms unlocked", heirlooms, Heirlooms.ITEMS.size()],
	]

func _checklist(s) -> Dictionary:
	var rows: Array = []
	var lines := checklist(s)
	var done := 0
	for line in lines:
		var full: bool = line[1] >= line[2]
		done += int(full)
		rows.append(_row(line[0], "%d of %d%s" % [line[1], line[2], " · done" if full else ""]))
	return _section("World 1 checklist", "%d of %d complete." % [done, lines.size()], rows)

# Unclaimed ones first, so a reward waiting is seen.
func _achievements(s) -> Dictionary:
	var open: Array = []
	var claimed: Array = []
	for feat in Content.ACHIEVEMENTS:
		var now := mini(measure(s, feat.metric), feat.target)
		var text := "%s: %d of %d · %s" % [Content.METRICS[feat.metric], now, feat.target, _shards(feat.shards)]
		if feats.has(feat.id):
			claimed.append(_row(feat.title + " · claimed", text))
		else:
			open.append(_row(feat.title, text, [_claim_button(now >= feat.target, "feat:" + feat.id)]))
	return _section("Achievements", "%d of %d claimed." % [feats.size(), Content.ACHIEVEMENTS.size()], open + claimed)

func _milestones(s) -> Dictionary:
	var rows: Array = []
	for index in range(Guardians.COUNT):
		var state := "Beaten" if index < s.guardians.beaten else ("Next" if index == s.guardians.beaten else "Ahead")
		rows.append(_row("Floor %d · %s" % [Guardians.floor_of(index), Ladder.title(index)], "%s · %s" % [state, Ladder.RUNGS[index].gives]))
	rows.append(_row("Floor %d · Blast kegs" % Kegs.UNLOCK_FLOOR, "Reached" if s.best_floor() >= Kegs.UNLOCK_FLOOR else "Ahead"))
	rows.append(_row("Floor %d · Reforge" % Reforge.GATE_FLOOR, "Done %d times" % s.reforges if s.reforges > 0 else ("Reached" if s.best_floor() >= Reforge.GATE_FLOOR else "Ahead")))
	var tier: int = s.bastion.unlocked_tier()
	var text := "Tier %d of %d open" % [tier, s.bastion.MAX_TIER]
	if tier < s.bastion.MAX_TIER:
		text += " · the next opens at wave %d on tier %d (best %d)" % [s.bastion.TIER_UNLOCK_WAVE, tier, s.bastion.best[tier - 1]]
	rows.append(_row("Bastion tiers", text))
	return _section("Milestones", "", rows)

static func _latest(lines: Array, empty: String) -> String:
	if lines.is_empty():
		return empty
	var shown := lines.slice(-SHOWN_LINES)
	shown.reverse()
	return "\n".join(shown)

func _logs(s) -> Dictionary:
	return _section("Logs", "Newest first.", [
		_row("Run history", _latest(runs, "Finished Bastion runs, trials and Reforges are listed here.")),
		_row("Acquisition log", _latest(s.ventures.history, "Finds and claimed rewards are listed here.")),
	])

func encode() -> Dictionary:
	return {"passed": passed, "run": run, "bases": _strings(bases), "turns": _strings(turns), "steps": steps, "feats": feats, "progress": progress, "filled": filled, "seasons": _strings(seasons), "honours": honours, "contracts": str(contracts), "logged_run": str(logged_run), "runs": runs}

static func _strings(values: Dictionary) -> Dictionary:
	var out := {}
	for key in values:
		out[key] = str(values[key])
	return out

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= low and value <= high and value == floor(value)

# A saved count, or 0 for anything else.
static func _count(value: Variant) -> int:
	if value is String and value.is_valid_int() and value.to_int() > 0 and str(value.to_int()) == value:
		return value.to_int()
	return 0

static func _counters(saved: Variant, table: Array) -> Dictionary:
	var out := {}
	if saved is Dictionary:
		for entry in table:
			var value := _count(saved.get(entry.id))
			if value > 0:
				out[entry.id] = value
	return out

# The saved ids found in the table, each once.
static func _known(saved: Variant, table: Array, into: Array[String]) -> void:
	if saved is Array:
		for id in saved:
			if typeof(id) == TYPE_STRING and not into.has(id) and not find(table, id).is_empty():
				into.append(id)

# Missing in earlier saves. Whatever cannot be right starts from nothing: none
# of this is a reason to refuse a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	_known(saved.get("passed"), Content.TRIALS, passed)
	_known(saved.get("feats"), Content.ACHIEVEMENTS, feats)
	_known(saved.get("honours"), Content.SEASONS, honours)
	var going: Variant = saved.get("run")
	if going is Dictionary and typeof(going.get("id")) == TYPE_STRING:
		var trial := find(Content.TRIALS, going.id)
		if not trial.is_empty() and not passed.has(trial.id) and _whole(going.get("rocks"), 0, trial.rocks - 1) and _whole(going.get("left"), 1, _trial_ticks(trial)):
			run = {"id": trial.id, "rocks": int(going.rocks), "left": int(going.left)}
	bases = _counters(saved.get("bases"), Content.TASKS)
	turns = _counters(saved.get("turns"), Content.TASKS)
	seasons = _counters(saved.get("seasons"), Content.SEASONS)
	var claimed: Variant = saved.get("steps")
	if claimed is Dictionary:
		for track in Content.MASTERY:
			if _whole(claimed.get(track.id), 1, track.steps.size()):
				steps[track.id] = int(claimed[track.id])
	var counted: Variant = saved.get("progress")
	var turned: Variant = saved.get("filled")
	for entry in Content.EVENTS:
		if counted is Dictionary and _whole(counted.get(entry.id), 1, entry.target):
			progress[entry.id] = int(counted[entry.id])
		if turned is Dictionary and _whole(turned.get(entry.id), 0, 1000000000000):
			filled[entry.id] = int(turned[entry.id])
	contracts = _count(saved.get("contracts"))
	logged_run = _count(saved.get("logged_run"))
	var lines: Variant = saved.get("runs")
	if lines is Array:
		for line in lines.slice(-LOG_SIZE):
			if typeof(line) == TYPE_STRING and line.length() <= LINE_LIMIT:
				runs.append(line)
	_refresh_totals()
