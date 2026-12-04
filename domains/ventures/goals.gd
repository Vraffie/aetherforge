extends RefCounted
## Legacy presentation/action adapter. Goals rules/state live in their component.
const Content=preload("res://content/goals.gd")
const Guardians=preload("res://domains/mining/guardians.gd")
const Ladder=preload("res://domains/mining/ladder.gd")
const Completion=preload("res://domains/completion.gd")
const DropBalance=preload("res://content/balance/drops.gd")
const PrestigeBalance=preload("res://content/balance/prestige.gd")
const LIMIT: int=Content.LIMIT
const TICKS_PER_SECOND: int=Content.TICKS_PER_SECOND
const LOG_SIZE: int=Content.LOG_SIZE
const LINE_LIMIT: int=Content.LINE_LIMIT
const SHOWN_LINES: int=Content.SHOWN_LINES
var _provider
func _init(provider = null) -> void:
	_provider=provider
func attach_provider(provider) -> void:
	_provider=provider
func provider():
	return _provider
func state_view() -> Dictionary:
	return _provider.state_view() if _provider!=null else {}
func refresh() -> void:
	if _provider!=null: _provider.refresh()
func record_run(words: String) -> void:
	if _provider!=null: _provider.record_run(words)
func bonus(effect: String) -> int:
	return _provider.bonus(effect) if _provider!=null else 0
func forbids(rule: String) -> bool:
	return _provider!=null and _provider.forbids(rule)
func restrict(damage: float) -> float:
	return _provider.restrict(damage) if _provider!=null else damage
func banner() -> String:
	return _provider.banner() if _provider!=null else ""
func start_trial(s, id: String) -> bool:
	return s.clock!=null and _provider!=null and _provider.start_trial(s.goals_progress_frame(),id)
func stop_trial(_s) -> bool:
	return _provider!=null and _provider.stop_trial()
func quiet_ticks() -> int:
	return _provider.quiet_ticks() if _provider!=null else 1 << 40
func skip(ticks: int) -> void:
	if _provider!=null: _provider.skip(ticks)
func advance_tick(s) -> void:
	if s.clock!=null and _provider!=null: _provider.advance_tick(s.goals_clock_frame())
func record_reforge(s, temper: int) -> void:
	if s.clock!=null and _provider!=null: _provider.record_reforge(s.goals_progress_frame(),temper)
func event(s, name: String) -> void:
	if s.clock!=null and _provider!=null: _provider.event(s.goals_clock_frame(),name)
# The same event `count` times at one moment.
func events(s, name: String, count: int) -> void:
	if s.clock==null or _provider==null: return
	var frame: Dictionary = s.goals_clock_frame()
	for i in range(count): _provider.event(frame,name)
func measure(s, metric: String) -> int:
	return _provider.measure(s.goals_progress_frame(),metric) if _provider!=null else 0
func task_progress(s, task: Dictionary) -> int:
	return _provider.task_progress(s.goals_progress_frame(),task) if _provider!=null else 0
func claim(s, key: String) -> bool:
	return s.clock!=null and _provider!=null and _provider.claim(s.goals_progress_frame(),key)
func encode() -> Dictionary:
	return _provider.encode() if _provider!=null else {}
func restore(saved: Variant) -> void:
	if _provider!=null: _provider.restore(saved)

static func find(table: Array, id: String) -> Dictionary:
	return Content.find(table,id)

static func _clock(ticks: int) -> String:
	return Content._clock(ticks)

static func _trial_ticks(trial: Dictionary) -> int:
	return Content._trial_ticks(trial)

static func event_at(number: int) -> Dictionary:
	return Content.event_at(number)

static func season_at(number: int) -> Dictionary:
	return Content.season_at(number)

static func _reward(entry: Dictionary) -> String:
	return Content._reward(entry)

static func turn(s) -> int:
	return Content.turn(s.clock.total() if s.clock!=null else 0)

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
	var _goal_state: Dictionary=state_view()
	var rows: Array = []
	for trial in Content.TRIALS:
		var rules: Array = []
		for rule in trial.rules:
			var words: String = Content.RULES[rule]
			rules.append(words % trial.rules[rule] if rule == "damage" else words)
		var text := "%s.\nBreak %d rocks on floor %d or deeper within %d min.\nReward: %s." % [". ".join(rules), trial.rocks, trial.floor, trial.minutes, _reward(trial)]
		var buttons: Array = []
		var title: String = trial.title
		if _goal_state.passed.has(trial.id):
			title += " · passed"
		elif _goal_state.run.get("id") == trial.id:
			title += " · running"
			text += "\n%d of %d rocks, %s left." % [_goal_state.run.rocks, trial.rocks, _clock(_goal_state.run.left)]
			buttons.append(_button("Give up", true, "trial_stop"))
		else:
			var reached: bool = s.best_floor() >= trial.floor
			if not reached:
				text += "\nLocked: reach floor %d." % trial.floor
			buttons.append(_button("Start", reached and _goal_state.run.is_empty(), "trial_start", {"id": trial.id}))
		rows.append(_row(title, text, buttons))
	return _section("Trials", "One at a time, free to retry. A Reforge ends the running one.", rows)

func _tasks(s) -> Dictionary:
	var rows: Array = []
	for task in Content.TASKS:
		var held := task_progress(s, task)
		rows.append(_row(task.title, "%s: %d of %d · %s" % [Content.METRICS[task.metric], held, task.target, _shards(task.shards)], [_claim_button(held >= task.target, "task:" + task.id)]))
	return _section("Task board", "No time limit. Each task returns after its reward.", rows)

func _events(s) -> Dictionary:
	var _goal_state: Dictionary=state_view()
	var rows: Array = []
	var now := turn(s)
	var on := event_at(now)
	for entry in Content.EVENTS:
		var held: int = _goal_state.progress.get(entry.id, 0)
		var active: bool = entry.id == on.id
		var text := "%s: %d of %d · %s" % [entry.what, held, entry.target, _shards(entry.shards)]
		if active and held == 0 and _goal_state.filled.get(entry.id, -1) == now:
			text += "\nDone for this turn."
		elif not active:
			text += "\nAway. Progress is kept."
		rows.append(_row(entry.title + (" · on now" if active else ""), text, [_claim_button(held >= entry.target, "event:" + entry.id)]))
	var left: int = Content.EVENT_TICKS - (s.clock.total() if s.clock!=null else 0) % Content.EVENT_TICKS
	return _section("Events", "The next event starts after %s of play." % _clock(left), rows)

func _seasons(s) -> Dictionary:
	var _goal_state: Dictionary=state_view()
	var rows: Array = []
	var on := season_at(turn(s))
	for season in Content.SEASONS:
		var held: int = _goal_state.seasons.get(season.id, 0)
		var text := "Events claimed: %d of %d\nReward: %s." % [mini(held, season.claims), season.claims, _reward(season)]
		var buttons: Array = []
		if _goal_state.honours.has(season.id):
			text += " Claimed."
		else:
			buttons.append(_claim_button(held >= season.claims, "season:" + season.id))
		rows.append(_row(season.title + (" · on now" if season.id == on.id else ""), text, buttons))
	return _section("Seasons", "Seasons take turns and keep their counts.", rows)

func _mastery(s) -> Dictionary:
	var _goal_state: Dictionary=state_view()
	var rows: Array = []
	for track in Content.MASTERY:
		var step: int = _goal_state.steps.get(track.id, 0)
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

func checklist(s) -> Array:
	var out: Array = []
	for area in Completion.areas(s):
		out.append([area.title, area.done, area.of])
	return out

func _checklist(s) -> Dictionary:
	var rows: Array = []
	var areas := Completion.areas(s)
	for area in areas:
		rows.append(_row(area.title, Completion.area_text(area) + (" · done" if area.done >= area.of else "")))
	return _section("World 1 completion · %s" % Completion.text(Completion.tenths(areas)), Completion.explanation(areas.size()), rows)

func _achievements(s) -> Dictionary:
	var _goal_state: Dictionary=state_view()
	var open: Array = []
	var claimed: Array = []
	for feat in Content.ACHIEVEMENTS:
		var now := mini(measure(s, feat.metric), feat.target)
		var text := "%s: %d of %d · %s" % [Content.METRICS[feat.metric], now, feat.target, _shards(feat.shards)]
		if _goal_state.feats.has(feat.id):
			claimed.append(_row(feat.title + " · claimed", text))
		else:
			open.append(_row(feat.title, text, [_claim_button(now >= feat.target, "feat:" + feat.id)]))
	return _section("Achievements", "%d of %d claimed." % [_goal_state.feats.size(), Content.ACHIEVEMENTS.size()], open + claimed)

func _milestones(s) -> Dictionary:
	var rows: Array = []
	for index in range(Guardians.COUNT):
		var state := "Beaten" if index < s.guardians.beaten() else ("Next" if index == s.guardians.beaten() else "Ahead")
		rows.append(_row("Floor %d · %s" % [Guardians.floor_of(index), Ladder.title(index)], "%s · %s" % [state, Ladder.RUNGS[index].gives]))
	rows.append(_row("Floor %d · Blast kegs" % DropBalance.keg_unlock_floor, "Reached" if s.best_floor() >= DropBalance.keg_unlock_floor else "Ahead"))
	rows.append(_row("Level %d · Reforge" % PrestigeBalance.gate_level, "Done %d times" % s.prestige.reforges() if s.prestige.reforges() > 0 else ("Reached" if s.best_level() >= PrestigeBalance.gate_level else "Ahead")))
	var tier: int = s.bastion.unlocked_tier()
	var open: int = s.bastion.open_tiers()
	var text := "Tier %d of %d open" % [tier, s.bastion.MAX_TIER]
	if tier < open:
		text += " · the next opens at wave %d on tier %d (best %d)" % [s.bastion.TIER_UNLOCK_WAVE, tier, s.bastion.best()[tier - 1]]
	elif open < s.bastion.MAX_TIER:
		text += " · the next guardian rank opens more"
	rows.append(_row("Bastion tiers", text))
	return _section("Milestones", "", rows)

static func _latest(lines: Array, empty: String) -> String:
	if lines.is_empty():
		return empty
	var shown := lines.slice(-SHOWN_LINES)
	shown.reverse()
	return "\n".join(shown.map(_short_away))

# The saved away line writes every time as hours and minutes; on screen, a time
# under an hour is written in minutes, so it never reads as "0h01".
static func _short_away(line: String) -> String:
	if not line.begins_with("Away "):
		return line
	var parts := line.split(":", true, 1)
	var words := parts[0].split(" ")
	for index in range(words.size()):
		var word := words[index].trim_suffix(",")
		if word.length() == 4 and word.begins_with("0h"):
			var minutes := word.substr(2).to_int()
			var shown := "%d min" % minutes if minutes > 0 else "under 1 min"
			words[index] = words[index].replace(word, shown)
	parts[0] = " ".join(words)
	return ":".join(parts)

func _logs(s) -> Dictionary:
	var _goal_state: Dictionary=state_view()
	return _section("Logs", "Newest first.", [
		_row("Chronicle", _latest(_goal_state.runs, "Finished Bastion runs, trials, Reforges and time away are listed here.")),
		_row("Acquisition log", _latest(s.ventures.finds_view().history, "Finds and claimed rewards are listed here.")),
	])
