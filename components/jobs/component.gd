extends RefCounted
## Timed Jobs owner. Own rules/state; all neighbours arrive as public capabilities.
signal effects_changed
const Content=preload("res://content/jobs.gd")
const Saved=preload("res://core/saved.gd")
const Context=preload("res://contracts/job_context.gd")
const RUNS_MAX: int=Content.RUNS_MAX
var _left: Dictionary={}
var _ready: Dictionary={}
var _queued: Dictionary={}
var _runs: Dictionary={}
var _repeating: Array[String]=[]
var _cooling: Dictionary={}
static var _stocks: Array=Content.JOBS.filter(func(entry: Dictionary):return entry.kind=="stock")
var _recipes: Dictionary={} # Extra or replacing jobs by id, for composition and tests. Never saved.

func _init(recipes: Dictionary = {}) -> void:
	_recipes=recipes.duplicate(true)

func _recipe(id: String) -> Dictionary:
	return _recipes[id] if _recipes.has(id) else Content.job(id)

# What a start or a trade costs: a list or dictionary of `inputs` through the shared ledger,
# else the legacy `cost` dictionary.
static func _cost(source: Dictionary) -> Variant:
	return source.inputs if source.has("inputs") else source.get("cost",{})

# What a start costs now. A scaled job asks the price of its next level, counting runs that
# are running or waiting to be collected.
func price(context: Context, entry: Dictionary) -> Variant:
	if not entry.has("scaled"):
		return _cost(entry)
	var pending: int = (1 if _left.has(entry.id) else 0) + _queued.get(entry.id, 0) + _ready.get(entry.id, 0)
	return Content.inputs_at(entry, context.value("held", entry.scaled) + pending)

func running_bonus(effect: String) -> int:
	var total := 0
	for id in _left:
		var entry := _recipe(id)
		if entry.has("while"):
			total += entry["while"].get(effect, 0)
	return total

func available(context: Context, entry: Dictionary) -> bool:
	if entry.has("rank") and context.value("rank",entry.rank[0]) < entry.rank[1]:
		return false
	if entry.get("chain", false) and context.value("chain") == 0:
		return false
	var companions: int = entry.get("companions", 0)
	return bool(context.value("screen",Content.screen_of(entry))) and (companions == 0 or context.value("companions") >= companions)

func _pool_busy(entry: Dictionary) -> bool:
	if not entry.has("pool"):
		return false
	for id in _left:
		if id != entry.id and _recipe(id).get("pool", "") == entry.pool:
			return true
	return false

# A run for a tanked stock starts only if everything it and the runs before it will make
# still fits in the tank.
func _tank_fits(context: Context, entry: Dictionary) -> bool:
	var pending: int = (1 if _left.has(entry.id) else 0) + _queued.get(entry.id, 0) + _ready.get(entry.id, 0)
	return (pending + 1) * int(entry.reward.get(entry.tank, 0)) <= context.value("tank_room", entry.tank)

func can_start(context: Context, id: String) -> bool:
	var entry := _recipe(id)
	if entry.is_empty() or entry.kind != "work" or _cooling.has(id) or not available(context, entry) or not context.costs.can_pay(price(context, entry)):
		return false
	if entry.has("tank") and not _tank_fits(context, entry):
		return false
	if _left.has(id):
		return _queued.get(id, 0) < entry.get("queue", 0)
	return not _pool_busy(entry) and _ready.get(id, 0) < Content.WORK_STORE

# Starts an idle job, or queues one more run behind a running one.

func start(context: Context, id: String) -> bool:
	if not can_start(context, id):
		return false
	var entry := _recipe(id)
	if not context.costs.pay(price(context, entry)): return false
	if _left.has(id):
		_queued[id] = _queued.get(id, 0) + 1
	else:
		_begin(context, entry)
	return true

func _begin(context: Context, entry: Dictionary) -> void:
	_left[entry.id] = duration(context, entry)
	if entry.has("while"):
		effects_changed.emit()

# Spells last longer with a trained arcanist.

func duration(context: Context, entry: Dictionary) -> int:
	if entry.has("later") and _runs.get(entry.id, 0) > 0:
		return entry.later # Every install after the first.
	if entry.get("pool", "") != "spell":
		return entry.ticks
	return entry.ticks * (100 + context.value("bonus","arcane")) / 100

# How many finished fills a stock holds.

static func store(context: Context, entry: Dictionary) -> int:
	return entry.store + (context.value("bonus",entry.store_effect) if entry.has("store_effect") else 0)

# Starts what may start without being asked: stocks with room, and repeats.

func _wake(context: Context) -> void:
	for entry in _stocks:
		if entry.has("auto") and _ready.get(entry.id, 0) > 0 and context.value("bonus",entry.auto) > 0:
			collect(context, entry.id)
		if not _left.has(entry.id) and available(context, entry) and _ready.get(entry.id, 0) < store(context, entry):
			_left[entry.id] = entry.ticks
	for id in _repeating:
		if not _left.has(id) and can_start(context, id):
			start(context, id)

func advance_tick(context: Context) -> void:
	if not _cooling.is_empty():
		for id in _cooling.keys():
			_cooling[id] -= 1
			if _cooling[id] <= 0:
				_cooling.erase(id)
	_wake(context)
	var done: Array = []
	for id in _left:
		_left[id] -= 1
		if _left[id] <= 0:
			done.append(id)
	for id in done:
		_finish(context, id)

func _finish(context: Context, id: String) -> void:
	var entry := _recipe(id)
	_left.erase(id)
	# A job that pays nothing leaves nothing to collect.
	if not entry.reward.is_empty():
		_ready[id] = _ready.get(id, 0) + 1
	if entry.kind == "work":
		_runs[id] = mini(_runs.get(id, 0) + 1, RUNS_MAX)
		if entry.has("cool"):
			_cooling[id] = entry.cool
		_resume(context, entry)
	if not _left.has(id) and entry.has("while"):
		effects_changed.emit()

# Counts never hold a zero, so a save reads back the same.

static func _take(counts: Dictionary, id: String, amount: int) -> void:
	counts[id] -= amount
	if counts[id] <= 0:
		counts.erase(id)

# The next queued run, or a repeat.

func _resume(context: Context, entry: Dictionary) -> void:
	var id: String = entry.id
	if _left.has(id) or _ready.get(id, 0) >= Content.WORK_STORE:
		return
	if _queued.get(id, 0) > 0 and not _pool_busy(entry):
		_take(_queued, id, 1)
		_begin(context, entry)
	elif _repeating.has(id) and can_start(context, id):
		start(context, id)

# What one collected run pays, as a percentage of the table.

func pay_percent(context: Context, entry: Dictionary) -> int:
	if entry.get("pool", "") != "team":
		return 100
	return 100 + Content.TEAM_PERCENT * context.value("companion_levels")

# What one run pays, in the amounts that would arrive.

func amounts(context: Context, entry: Dictionary, reward: Dictionary) -> Dictionary:
	var out := {}
	for kind in reward:
		var amount: int = reward[kind] * pay_percent(context, entry) / 100
		match kind:
			"cogs": amount *= context.value("cog_factor")
			"xp": amount *= context.value("xp_factor")
		out[kind] = amount
	return out

# Runs that can be collected now. Kegs only come as far as they fit.

func collectable(context: Context, id: String) -> int:
	var entry := _recipe(id)
	var count: int = _ready.get(id, 0)
	if entry.get("reward", {}).has("kegs"):
		count = mini(count, context.value("keg_room") / entry.reward.kegs)
	return count

func collect(context: Context, id: String) -> bool:
	var count := collectable(context, id)
	if count <= 0 or not context.rewards.can_deliver(_recipe(id).get("reward",{}),_recipe(id).get("events",{})):
		return false
	var entry := _recipe(id)
	_pay_out(context, entry, entry.reward, count)
	return true

func can_trade(context: Context, id: String) -> bool:
	var entry := _recipe(id)
	return entry.has("trade") and _ready.get(id, 0) > 0 and context.costs.can_pay(_cost(entry.trade)) and context.rewards.can_deliver(entry.trade.reward,entry.get("events",{}))

# Collects one run the other way.

func trade(context: Context, id: String) -> bool:
	if not can_trade(context, id):
		return false
	var entry := _recipe(id)
	if not context.costs.pay(_cost(entry.trade)): return false
	_pay_out(context, entry, entry.trade.reward, 1)
	return true

func _pay_out(context: Context, entry: Dictionary, reward: Dictionary, count: int) -> void:
	_take(_ready, entry.id, count)
	for i in range(count):
		var paid := amounts(context, entry, reward)
		for kind in paid:
			var amount: int = paid[kind]
			context.rewards.grant(kind,amount)
		for event in entry.get("events", {}):
			for n in range(entry.events[event]):
				context.rewards.notify(event)
	if entry.kind == "work":
		_resume(context, entry)

func repeat_open(id: String) -> bool:
	return _recipe(id).get("repeat", false) and _runs.get(id, 0) >= Content.REPEAT_AFTER

func toggle_repeat(context: Context, id: String) -> bool:
	if not repeat_open(id):
		return false
	if _repeating.has(id):
		_repeating.erase(id)
	else:
		_repeating.append(id)
		if not _left.has(id) and can_start(context, id):
			start(context, id)
	return true

func encode() -> Dictionary:
	return state_view()

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= low and value <= high and value == floor(value)

# Whatever cannot be right starts from nothing and never refuses a save.

func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	for entry in Content.all_jobs():
		var work: bool = entry.kind == "work"
		# The most a rank can add; the ranks themselves may not be what filled it.
		var longest: int = entry.ticks * (100 + Content._most("arcane")) / 100 if entry.get("pool", "") == "spell" else entry.ticks
		# A timer longer than today's is cut to it. Stored fills and queued runs were
		# earned or paid for, so they stay even above today's room.
		for timer in [["left", _left, longest], ["cooling", _cooling, entry.get("cool", 0)]]:
			var times: Variant = saved.get(timer[0])
			if times is Dictionary and Saved.cut(times.get(entry.id), 1, timer[2]) >= 1:
				timer[1][entry.id] = Saved.cut(times[entry.id], 1, timer[2])
		for count in [["ready", _ready], ["queued", _queued]]:
			var held: Variant = saved.get(count[0])
			if held is Dictionary and Saved.level(held.get(entry.id), 1):
				count[1][entry.id] = int(held[entry.id])
		var counted: Variant = saved.get("runs")
		if work and counted is Dictionary and _whole(counted.get(entry.id), 1, RUNS_MAX):
			_runs[entry.id] = int(counted[entry.id])
	var on: Variant = saved.get("repeating")
	if on is Array:
		for id in on:
			if typeof(id) == TYPE_STRING and not _repeating.has(id) and repeat_open(id):
				_repeating.append(id)

func state_view() -> Dictionary:
	return {"left":_left.duplicate(true),"ready":_ready.duplicate(true),"queued":_queued.duplicate(true),"runs":_runs.duplicate(true),"repeating":_repeating.duplicate(true),"cooling":_cooling.duplicate(true)}
func shorten_work(amount: int, apply: bool) -> bool:
	var shortened:=false
	for id in _left:
		var work: Dictionary=_recipe(id)
		if work.kind!="work" or work.has("while") or _left[id]<=1: continue
		shortened=true
		if apply: _left[id]=maxi(1,_left[id]-amount)
	return shortened
func clear_spell_rest(apply: bool) -> bool:
	var resting: Array=_cooling.keys().filter(func(id: String)->bool:return _recipe(id).get("pool","")=="spell")
	if apply:
		for id in resting: _cooling.erase(id)
	return not resting.is_empty()
func unlocked(context: Context, screen: String) -> bool:
	return bool(context.value("screen",screen))
func actions() -> Array[String]:
	return ["venture_start","venture_collect","venture_trade","venture_repeat"]
# Ticks that can pass in one go with no job finishing or cooling down, for the
# catch-up after time away. None when the next tick would start or collect
# something, as `_wake` does.
func quiet_ticks(context: Context = null) -> int:
	if context != null and _would_wake(context):
		return 0
	var most: int = 1 << 40
	for id in _left:
		most = mini(most, _left[id] - 1)
	for id in _cooling:
		most = mini(most, _cooling[id] - 1)
	return maxi(0, most)
func _would_wake(context: Context) -> bool:
	for entry in _stocks:
		if entry.has("auto") and _ready.get(entry.id, 0) > 0 and context.value("bonus",entry.auto) > 0:
			return true
		if not _left.has(entry.id) and available(context, entry) and _ready.get(entry.id, 0) < store(context, entry):
			return true
	for id in _repeating:
		if not _left.has(id) and can_start(context, id):
			return true
	return false
func skip(ticks: int) -> void:
	var step := mini(ticks, quiet_ticks())
	if step <= 0:
		return
	for id in _left:
		_left[id] -= step
	for id in _cooling:
		_cooling[id] -= step
func advance(ticks: int, context: Context, _away: bool = false) -> bool:
	if ticks<0: return false
	for tick in range(ticks): advance_tick(context)
	return true
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
