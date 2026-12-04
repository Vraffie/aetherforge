extends RefCounted
## Goals/trials/rewards owner; adapters provide primitive facts and public actions.
signal effects_changed
const Content=preload("res://content/goals.gd")
const Saved=preload("res://core/saved.gd")
const Large=preload("res://core/large.gd")
const Frame=preload("res://contracts/goals_frame.gd")
const Currency=preload("res://contracts/currency_port.gd")
const LIMIT: int=Content.LIMIT
const TICKS_PER_SECOND: int=Content.TICKS_PER_SECOND
const LOG_SIZE: int=Content.LOG_SIZE
const LINE_LIMIT: int=Content.LINE_LIMIT
var _passed: Array[String] = [] # Trials passed.
var _run: Dictionary = {} # The running trial: {id, rocks, left}.
var _bases: Dictionary = {} # Task id to its metric at the last claim.
var _turns: Dictionary = {} # Task id to claims.
var _steps: Dictionary = {} # Mastery id to steps claimed.
var _feats: Array[String] = [] # Achievements claimed.
var _progress: Dictionary = {} # Event id to progress.
var _filled: Dictionary = {} # Event id to the turn in which it last filled.
var _seasons: Dictionary = {} # Season id to events claimed for it.
var _honours: Array[String] = [] # Season rewards claimed.
var _contracts: int = 0 # Filled ones; the Market forgets them at a Reforge.
var _logged_run: int = 0 # The last Bastion run written to the history.
var _runs: Array[String] = [] # The Chronicle: runs, trials, Reforges and time away, oldest first.
var _totals: Dictionary = {} # Effect to total, worked out from the above.
var _currency: Currency
var _note_callback: Callable
var _reset_trial: Callable
func _init(currency: Currency = null, note: Callable = Callable()) -> void:
	_currency=currency if currency!=null else Currency.new()
	_note_callback=note
func bind_trial_reset(callback: Callable) -> void:
	_reset_trial=callback
func _record_note(words: String) -> void:
	if _note_callback.is_valid(): _note_callback.call(words)
func refresh() -> void:
	_refresh_totals()
func record_run(words: String) -> void:
	_log(words)

func bonus(effect: String) -> int:
	return _totals.get(effect, 0)

func _refresh_totals() -> void:
	_totals.clear()
	for entry in Content.TRIALS:
		if _passed.has(entry.id):
			_add(entry, 1)
	for entry in Content.MASTERY:
		_add(entry, _steps.get(entry.id, 0))
	for entry in Content.SEASONS:
		if _honours.has(entry.id):
			_add(entry, 1)

func _add(entry: Dictionary, times: int) -> void:
	if times > 0:
		_totals[entry.effect] = _totals.get(entry.effect, 0) + entry.amount * times

func _changed() -> void:
	_refresh_totals()
	effects_changed.emit()

func _log(words: String) -> void:
	_runs.append(words.left(LINE_LIMIT))
	if _runs.size() > LOG_SIZE:
		_runs.remove_at(0)

func forbids(rule: String) -> bool:
	return not _run.is_empty() and Content.find(Content.TRIALS, _run.id).rules.has(rule)

func restrict(damage: float) -> float:
	if not forbids("damage"):
		return damage
	var percent: int = Content.find(Content.TRIALS, _run.id).rules.damage
	return maxf(1.0, Large.up(damage, percent))

func banner() -> String:
	if _run.is_empty():
		return ""
	var trial := Content.find(Content.TRIALS, _run.id)
	return "Trial %s · %d/%d on floor %d+ · %s" % [trial.title, _run.rocks, trial.rocks, trial.floor, Content._clock(_run.left)]

func start_trial(facts: Dictionary, id: String) -> bool:
	var trial := Content.find(Content.TRIALS, id)
	if not _reset_trial.is_valid() or trial.is_empty() or not _run.is_empty() or _passed.has(id) or Frame.count(facts,"best_floor") < trial.floor:
		return false
	_run = {"id": id, "rocks": 0, "left": Content._trial_ticks(trial)}
	if _reset_trial.call()!=true:
		_run={}
		return false # Missing/refusing reset must not create a running trial.
	return true

func stop_trial() -> bool:
	if _run.is_empty():
		return false
	_end_trial("given up")
	return true

func _end_trial(how: String) -> void:
	var trial := Content.find(Content.TRIALS, _run.id)
	_log("Trial %s: %s at %d/%d" % [trial.title, how, _run.rocks, trial.rocks])
	_run = {}

func advance_tick(facts: Dictionary) -> void:
	if not _run.is_empty():
		_run.left -= 1
		if _run.left <= 0:
			_end_trial("out of time")
	var last: Dictionary = Frame.summary(facts)
	if not last.is_empty() and last.run > _logged_run:
		_logged_run = last.run
		_log("Bastion run %d: tier %d, %d waves, %d Marks, %s" % [last.run, last.tier, last.cleared, last.marks, last.reason])

func record_reforge(facts: Dictionary, temper: int) -> void:
	if not _run.is_empty():
		_end_trial("ended by Reforge")
	_log("Reforge %d: floor %d, level %d, +%d Temper, after %s" % [Frame.count(facts,"reforges"), Frame.count(facts,"deepest"), Frame.count(facts,"current_level"), temper, Content._clock(Frame.count(facts,"ticks") - Frame.count(facts,"bench_since"))])

func event(facts: Dictionary, name: String) -> void:
	if name == "contract":
		_contracts += mini(1, LIMIT - _contracts)
	var on := Content.event_at(Content.turn(Frame.count(facts,"ticks")))
	var held: int = _progress.get(on.id, 0)
	# Once claimed, an event waits for its next turn.
	if on.source == name and held < on.target and _filled.get(on.id, -1) != Content.turn(Frame.count(facts,"ticks")):
		_progress[on.id] = held + 1
		if held + 1 == on.target:
			_filled[on.id] = Content.turn(Frame.count(facts,"ticks"))
	if name == "rock" and not _run.is_empty():
		var trial := Content.find(Content.TRIALS, _run.id)
		if Frame.count(facts,"floor") >= trial.floor:
			_run.rocks += 1
			if _run.rocks >= trial.rocks:
				_pass(trial)

func _pass(trial: Dictionary) -> void:
	_log("Trial %s: passed with %s left" % [trial.title, Content._clock(_run.left)])
	_run = {}
	_passed.append(trial.id)
	_record_note("Trial reward: %s" % Content._reward(trial))
	_changed()

func measure(facts: Dictionary, metric: String) -> int:
	match metric:
		"contracts": return _contracts
		"trials": return _passed.size()
		"tasks": return _turns.values().reduce(func(sum: int, value: int):return sum+value,0)
	return Frame.metric(facts,metric)

func task_progress(facts: Dictionary, task: Dictionary) -> int:
	var now := measure(facts, task.metric)
	var base: int = _bases.get(task.id, 0)
	return mini(task.target, now - base if base <= now else now)

func _claim(facts: Dictionary, key: String) -> bool:
	var kind := key.get_slice(":", 0)
	var id := key.trim_prefix(kind + ":")
	match kind:
		"task":
			var task := Content.find(Content.TASKS, id)
			if task.is_empty() or task_progress(facts, task) < task.target:
				return false
			_bases[id] = measure(facts, task.metric)
			_turns[id] = _turns.get(id, 0) + 1
			if not _pay(task): return false
		"event":
			var on := Content.find(Content.EVENTS, id)
			if on.is_empty() or _progress.get(id, 0) < on.target:
				return false
			_progress.erase(id)
			var season := Content.season_at(_filled.get(id, Content.turn(Frame.count(facts,"ticks"))))
			_seasons[season.id] = _seasons.get(season.id, 0) + 1
			if not _pay(on): return false
		"season":
			var season := Content.find(Content.SEASONS, id)
			if season.is_empty() or _honours.has(id) or _seasons.get(id, 0) < season.claims:
				return false
			_honours.append(id)
			_record_note("%s: %s" % [season.title, Content._reward(season)])
			_changed()
		"mastery":
			var track := Content.find(Content.MASTERY, id)
			if track.is_empty():
				return false
			var step: int = _steps.get(id, 0)
			if step >= track.steps.size() or measure(facts, track.metric) < track.steps[step]:
				return false
			_steps[id] = step + 1
			_record_note("%s mastery %d: %s" % [track.title, step + 1, Content._reward(track)])
			_changed()
		"feat":
			var feat := Content.find(Content.ACHIEVEMENTS, id)
			if feat.is_empty() or _feats.has(id) or measure(facts, feat.metric) < feat.target:
				return false
			_feats.append(id)
			if not _pay(feat): return false
		_:
			return false
	return true

func _pay(entry: Dictionary) -> bool:
	if not _currency.give(Content.SHARD_ID,entry.shards): return false
	_record_note("%s: shards +%d" % [entry.title,entry.shards])
	return true

func encode() -> Dictionary:
	return {"passed": _passed.duplicate(true), "run": _run.duplicate(true), "bases": _strings(_bases), "turns": _strings(_turns), "steps": _steps.duplicate(true), "feats": _feats.duplicate(true), "progress": _progress.duplicate(true), "filled": _filled.duplicate(true), "seasons": _strings(_seasons), "honours": _honours.duplicate(true), "contracts": str(_contracts), "logged_run": str(_logged_run), "runs": _runs.duplicate(true)}

static func _strings(values: Dictionary) -> Dictionary:
	var out := {}
	for key in values:
		out[key] = str(values[key])
	return out

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= low and value <= high and value == floor(value)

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

static func _known(saved: Variant, table: Array, into: Array[String]) -> void:
	if saved is Array:
		for id in saved:
			if typeof(id) == TYPE_STRING and not into.has(id) and not Content.find(table, id).is_empty():
				into.append(id)

func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	_known(saved.get("passed"), Content.TRIALS, _passed)
	_known(saved.get("feats"), Content.ACHIEVEMENTS, _feats)
	_known(saved.get("honours"), Content.SEASONS, _honours)
	var going: Variant = saved.get("run")
	if going is Dictionary and typeof(going.get("id")) == TYPE_STRING:
		var trial := Content.find(Content.TRIALS, going.id)
		if not trial.is_empty() and not _passed.has(trial.id):
			var rocks := Saved.cut(going.get("rocks"), 0, trial.rocks - 1)
			var ticks := Saved.cut(going.get("left"), 1, Content._trial_ticks(trial))
			if rocks >= 0 and ticks >= 1:
				_run = {"id": trial.id, "rocks": rocks, "left": ticks}
	_bases = _counters(saved.get("bases"), Content.TASKS)
	_turns = _counters(saved.get("turns"), Content.TASKS)
	_seasons = _counters(saved.get("seasons"), Content.SEASONS)
	var claimed: Variant = saved.get("steps")
	if claimed is Dictionary:
		for track in Content.MASTERY:
			if Saved.level(claimed.get(track.id), 1):
				_steps[track.id] = int(claimed[track.id])
	var counted: Variant = saved.get("progress")
	var turned: Variant = saved.get("filled")
	for entry in Content.EVENTS:
		if counted is Dictionary and Saved.cut(counted.get(entry.id), 1, entry.target) >= 1:
			_progress[entry.id] = Saved.cut(counted[entry.id], 1, entry.target)
		if turned is Dictionary and _whole(turned.get(entry.id), 0, 1000000000000):
			_filled[entry.id] = int(turned[entry.id])
	_contracts = _count(saved.get("contracts"))
	_logged_run = _count(saved.get("logged_run"))
	var lines: Variant = saved.get("runs")
	if lines is Array:
		for line in lines.slice(-LOG_SIZE):
			if typeof(line) == TYPE_STRING and line.length() <= LINE_LIMIT:
				_runs.append(line)
	_refresh_totals()

func state_view() -> Dictionary:
	return {"passed":_passed.duplicate(true),"run":_run.duplicate(true),"bases":_bases.duplicate(true),"turns":_turns.duplicate(true),"steps":_steps.duplicate(true),"feats":_feats.duplicate(true),"progress":_progress.duplicate(true),"filled":_filled.duplicate(true),"seasons":_seasons.duplicate(true),"honours":_honours.duplicate(true),"contracts":_contracts,"logged_run":_logged_run,"runs":_runs.duplicate(true)}
func _restore_snapshot(saved: Dictionary) -> void:
	_passed=saved.passed
	_run=saved.run
	_bases=saved.bases
	_turns=saved.turns
	_steps=saved.steps
	_feats=saved.feats
	_progress=saved.progress
	_filled=saved.filled
	_seasons=saved.seasons
	_honours=saved.honours
	_contracts=saved.contracts
	_logged_run=saved.logged_run
	_runs=saved.runs
	_refresh_totals()
func claim(facts: Dictionary, key: String) -> bool:
	var before:=state_view()
	var success:=_claim(facts,key)
	if not success: _restore_snapshot(before)
	return success
func unlocked(access: bool = false) -> bool:
	return access
func actions() -> Array[String]:
	return ["trial_start","trial_stop","goal_claim"]
# Ticks that can pass in one go before a running trial runs out.
func quiet_ticks() -> int:
	return 1 << 40 if _run.is_empty() else maxi(0, int(_run.left) - 1)
func skip(ticks: int) -> void:
	if not _run.is_empty() and ticks > 0:
		_run.left -= mini(ticks, quiet_ticks())
func advance(ticks: int, facts: Dictionary = {}, _away: bool = false) -> bool:
	if ticks<0: return false
	for tick in range(ticks): advance_tick(facts)
	return true
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[Content.TRIAL_PATH]}
