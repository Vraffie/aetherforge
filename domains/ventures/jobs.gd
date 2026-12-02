extends RefCounted
# Timed work from content/jobs.gd: what runs, what waits to be collected, and the
# rows its screens show. The venture engine owns it and keeps the currencies.
const Content = preload("res://content/jobs.gd")
const Saved = preload("res://core/saved.gd")
const Effects = preload("res://content/ventures.gd")
const Materials = preload("res://content/materials.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const RankTable = preload("res://content/ranks.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")

const LIMIT: int = 9223372036854775807
const RUNS_MAX: int = 1000000

var left: Dictionary = {} # Job id to ticks left, only while it runs.
var ready: Dictionary = {} # Job id to finished runs not collected.
var queued: Dictionary = {} # Job id to paid starts waiting behind the running one.
var runs: Dictionary = {} # Work job id to runs ever finished.
var repeating: Array[String] = []
var cooling: Dictionary = {} # Job id to ticks until it can start again.
static var _stocks: Array = Content.JOBS.filter(func(entry: Dictionary): return entry.kind == "stock")
# Looked up for every bonus on every hit, so kept by id.
static var _by_id: Dictionary = {}

static func job(id: String) -> Dictionary:
	if _by_id.is_empty():
		for entry in Content.JOBS:
			_by_id[entry.id] = entry
	return _by_id.get(id, {})

static var _screens: Dictionary = {}

static func screen_of(entry: Dictionary) -> String:
	if _screens.is_empty():
		for section in Content.SECTIONS:
			_screens[section.id] = section.screen
	return _screens.get(entry.section, "")

# What the running jobs add to this effect.
func running_bonus(effect: String) -> int:
	var total := 0
	for id in left:
		var entry := job(id)
		if entry.has("while"):
			total += entry["while"].get(effect, 0)
	return total

func available(s, entry: Dictionary) -> bool:
	if entry.has("rank") and s.ventures.ranks.level(entry.rank[0]) < entry.rank[1]:
		return false
	var companions: int = entry.get("companions", 0)
	return s.ventures.screen_open(s, screen_of(entry)) and (companions == 0 or s.ventures.owned_in("companions") >= companions)

static func _held(s, kind: String) -> int:
	if kind == "ore":
		return s.mining.ores[Materials.tier_of(s.mining.deepest)]
	if kind.begins_with("bar") and kind.trim_prefix("bar").is_valid_int():
		return s.refinery.stock[kind.trim_prefix("bar").to_int()]
	return s.ventures.held(kind)

# Ore is the one of the deepest floor reached; anything else is a currency.
static func can_pay(s, cost: Dictionary) -> bool:
	for kind in cost:
		if _held(s, kind) < cost[kind]:
			return false
	return true

static func pay(s, cost: Dictionary) -> void:
	for kind in cost:
		if kind == "ore":
			s.mining.ores[Materials.tier_of(s.mining.deepest)] -= cost[kind]
		elif kind.begins_with("bar") and kind.trim_prefix("bar").is_valid_int():
			s.refinery.stock[kind.trim_prefix("bar").to_int()] -= cost[kind]
		else:
			s.ventures.wallet[kind] -= cost[kind]

static func _most(effect: String) -> int:
	var total := 0
	for entry in RankTable.RANKS:
		if entry.effect == effect:
			total += entry.step * entry.max
	return total

func _pool_busy(entry: Dictionary) -> bool:
	if not entry.has("pool"):
		return false
	for id in left:
		if id != entry.id and job(id).get("pool", "") == entry.pool:
			return true
	return false

func can_start(s, id: String) -> bool:
	var entry := job(id)
	if entry.is_empty() or entry.kind != "work" or cooling.has(id) or not available(s, entry) or not can_pay(s, entry.get("cost", {})):
		return false
	if left.has(id):
		return queued.get(id, 0) < entry.get("queue", 0)
	return not _pool_busy(entry) and ready.get(id, 0) < Content.WORK_STORE

# Starts an idle job, or queues one more run behind a running one.
func start(s, id: String) -> bool:
	if not can_start(s, id):
		return false
	var entry := job(id)
	pay(s, entry.get("cost", {}))
	if left.has(id):
		queued[id] = queued.get(id, 0) + 1
	else:
		_begin(s, entry)
	return true

func _begin(s, entry: Dictionary) -> void:
	left[entry.id] = duration(s, entry)
	if entry.has("while"):
		s.ventures.changed(s)

# Spells last longer with a trained arcanist.
static func duration(s, entry: Dictionary) -> int:
	if entry.get("pool", "") != "spell":
		return entry.ticks
	return entry.ticks * (100 + s.ventures.bonus("arcane")) / 100

# How many finished fills a stock holds.
static func store(s, entry: Dictionary) -> int:
	return entry.store + (s.ventures.bonus(entry.store_effect) if entry.has("store_effect") else 0)

# Starts what may start without being asked: stocks with room, and repeats.
func _wake(s) -> void:
	for entry in _stocks:
		if entry.has("auto") and ready.get(entry.id, 0) > 0 and s.ventures.bonus(entry.auto) > 0:
			collect(s, entry.id)
		if not left.has(entry.id) and available(s, entry) and ready.get(entry.id, 0) < store(s, entry):
			left[entry.id] = entry.ticks
	for id in repeating:
		if not left.has(id) and can_start(s, id):
			start(s, id)

func advance_tick(s) -> void:
	if not cooling.is_empty():
		for id in cooling.keys():
			cooling[id] -= 1
			if cooling[id] <= 0:
				cooling.erase(id)
	_wake(s)
	var done: Array = []
	for id in left:
		left[id] -= 1
		if left[id] <= 0:
			done.append(id)
	for id in done:
		_finish(s, id)

func _finish(s, id: String) -> void:
	var entry := job(id)
	left.erase(id)
	# A job that pays nothing leaves nothing to collect.
	if not entry.reward.is_empty():
		ready[id] = ready.get(id, 0) + 1
	if entry.kind == "work":
		runs[id] = mini(runs.get(id, 0) + 1, RUNS_MAX)
		if entry.has("cool"):
			cooling[id] = entry.cool
		_resume(s, entry)
	if not left.has(id) and entry.has("while"):
		s.ventures.changed(s)

# Counts never hold a zero, so a save reads back the same.
static func _take(counts: Dictionary, id: String, amount: int) -> void:
	counts[id] -= amount
	if counts[id] <= 0:
		counts.erase(id)

# The next queued run, or a repeat.
func _resume(s, entry: Dictionary) -> void:
	var id: String = entry.id
	if left.has(id) or ready.get(id, 0) >= Content.WORK_STORE:
		return
	if queued.get(id, 0) > 0 and not _pool_busy(entry):
		_take(queued, id, 1)
		_begin(s, entry)
	elif repeating.has(id) and can_start(s, id):
		start(s, id)

# What one collected run pays, as a percentage of the table.
func pay_percent(s, entry: Dictionary) -> int:
	if entry.get("pool", "") != "team":
		return 100
	return 100 + Content.TEAM_PERCENT * s.ventures.levels_in("companions")

# What one run pays, in the amounts that would arrive.
func amounts(s, entry: Dictionary, reward: Dictionary) -> Dictionary:
	var out := {}
	for kind in reward:
		var amount: int = reward[kind] * pay_percent(s, entry) / 100
		match kind:
			"cogs": amount *= Swarm.rock_cogs(s.mining.deepest)
			"xp": amount *= ProgressionBalance.rock_xp[Materials.tier_of(s.mining.deepest)]
		out[kind] = amount
	return out

# Runs that can be collected now. Kegs only come as far as they fit.
func collectable(s, id: String) -> int:
	var entry := job(id)
	var count: int = ready.get(id, 0)
	if entry.get("reward", {}).has("kegs"):
		count = mini(count, maxi(0, s.kegs.capacity(s.keg_effects()) - s.kegs.count("stored")) / entry.reward.kegs)
	return count

func collect(s, id: String) -> bool:
	var count := collectable(s, id)
	if count <= 0:
		return false
	var entry := job(id)
	_pay_out(s, entry, entry.reward, count)
	return true

func can_trade(s, id: String) -> bool:
	var entry := job(id)
	return entry.has("trade") and ready.get(id, 0) > 0 and can_pay(s, entry.trade.cost)

# Collects one run the other way.
func trade(s, id: String) -> bool:
	if not can_trade(s, id):
		return false
	var entry := job(id)
	pay(s, entry.trade.cost)
	_pay_out(s, entry, entry.trade.reward, 1)
	return true

func _pay_out(s, entry: Dictionary, reward: Dictionary, count: int) -> void:
	_take(ready, entry.id, count)
	for i in range(count):
		var paid := amounts(s, entry, reward)
		for kind in paid:
			var amount: int = paid[kind]
			var tier: int = Materials.tier_of(s.mining.deepest)
			match kind:
				"ore": s.mining.ores[tier] += mini(amount, LIMIT - s.mining.ores[tier])
				"bars": s.refinery.add(tier, amount)
				"cogs": s.automata.cogs += mini(amount, LIMIT - s.automata.cogs)
				"xp": s.gain_xp(amount * PlayerLevel.POINT)
				"kegs": s.kegs.receive(amount)
				_: s.ventures.give(kind, amount)
		for event in entry.get("events", {}):
			for n in range(entry.events[event]):
				s.ventures.event(s, event)
	if entry.kind == "work":
		_resume(s, entry)

func repeat_open(id: String) -> bool:
	return job(id).get("repeat", false) and runs.get(id, 0) >= Content.REPEAT_AFTER

func toggle_repeat(s, id: String) -> bool:
	if not repeat_open(id):
		return false
	if repeating.has(id):
		repeating.erase(id)
	else:
		repeating.append(id)
		if not left.has(id) and can_start(s, id):
			start(s, id)
	return true

static func time_text(ticks: int) -> String:
	var seconds: int = (ticks + 19) / 20 # Playing; time away counts half.
	if seconds >= 3600:
		return "%dh %02dm" % [seconds / 3600, seconds % 3600 / 60]
	if seconds >= 60:
		return "%dm %02ds" % [seconds / 60, seconds % 60]
	return "%ds" % seconds

static func items_text(s, values: Dictionary) -> String:
	var tier: int = Materials.tier_of(s.mining.deepest)
	var parts: Array = []
	for kind in values:
		var amount: int = values[kind]
		match kind:
			"ore": parts.append("%d %s ore" % [amount, Materials.ORES[tier]])
			"bars": parts.append("%d %s" % [amount, Materials.item_name(tier, amount)])
			"cogs": parts.append("%d Cogs" % amount)
			"xp": parts.append("%d XP" % amount)
			"kegs": parts.append("%d blast keg%s" % [amount, "" if amount == 1 else "s"])
			_:
				if kind.begins_with("bar") and kind.trim_prefix("bar").is_valid_int():
					parts.append("%d %s" % [amount, Materials.item_name(kind.trim_prefix("bar").to_int(), amount)])
				else:
					parts.append("%d %s" % [amount, kind])
	return ", ".join(parts)

# Sections in the form the venture engine's screens use.
func view(s, screen: String) -> Array:
	var sections: Array = []
	for section in Content.SECTIONS:
		if section.screen != screen:
			continue
		var rows: Array = []
		for entry in Content.JOBS:
			if entry.section == section.id:
				rows.append(_stock_row(s, entry) if entry.kind == "stock" else _work_row(s, entry))
		sections.append({"title": section.title, "note": section.note, "rows": rows})
	return sections

static func _button(text: String, enabled: bool, action: String, id: String) -> Dictionary:
	return {"text": text, "enabled": enabled, "action": action, "args": {"id": id}}

func _stock_row(s, entry: Dictionary) -> Dictionary:
	var id: String = entry.id
	var count: int = ready.get(id, 0)
	var most := store(s, entry)
	var lines: Array = ["Each: %s." % items_text(s, amounts(s, entry, entry.reward))]
	if entry.has("events"):
		lines[0] += " May bring a find."
	if entry.has("auto") and s.ventures.bonus(entry.auto) > 0:
		lines.append("Collected by itself.")
	if count >= most:
		lines.append("Full. Collect to fill again.")
	else:
		lines.append("Next in %s." % time_text(left.get(id, entry.ticks)))
	var buttons: Array = [_button("Collect %d" % count if count > 0 else "Collect", count > 0, "venture_collect", id)]
	if entry.has("trade"):
		var words := "Trade %s for %s" % [items_text(s, entry.trade.cost), items_text(s, entry.trade.reward)]
		buttons.append(_button(words, can_trade(s, id), "venture_trade", id))
	return {"title": "%s · %d of %d ready" % [entry.title, count, most], "text": "\n".join(lines), "buttons": buttons}

func _work_row(s, entry: Dictionary) -> Dictionary:
	var id: String = entry.id
	var running: bool = left.has(id)
	var count: int = ready.get(id, 0)
	var lines: Array = []
	if not entry.reward.is_empty():
		lines.append("Gives %s.%s" % [items_text(s, amounts(s, entry, entry.reward)), " May bring a find." if entry.has("events") else ""])
	for effect in entry.get("while", {}):
		lines.append("While it runs: %s." % Effects.effect_text(effect, entry["while"][effect]))
	var cost: Dictionary = entry.get("cost", {})
	var spell: bool = entry.has("cool")
	lines.append("%s %s%s." % ["Lasts" if spell else "Takes", time_text(duration(s, entry)), "" if cost.is_empty() else ", costs " + items_text(s, cost)])
	if spell:
		lines.append("Rests %s afterwards." % time_text(entry.cool))
	if entry.has("rank") and s.ventures.ranks.level(entry.rank[0]) < entry.rank[1]:
		lines.append("Needs Arcanist training at level %d." % entry.rank[1])
	elif cooling.has(id):
		lines.append("Resting, %s left." % time_text(cooling[id]))
	elif s.ventures.owned_in("companions") < entry.get("companions", 0):
		lines.append("Needs %d companion%s." % [entry.companions, "" if entry.companions == 1 else "s"])
	elif running:
		var waiting: int = queued.get(id, 0)
		lines.append("Running, %s left%s." % [time_text(left[id]), " · %d queued" % waiting if waiting > 0 else ""])
	else:
		lines.append("Idle.")
	var words: String = "Cast" if spell else "Start"
	if running:
		words = "Queue one more" if entry.get("queue", 0) > 0 else "Running"
	var buttons: Array = [_button(words, can_start(s, id), "venture_start", id)]
	if not entry.reward.is_empty():
		buttons.append(_button("Collect %d" % count if count > 0 else "Collect", collectable(s, id) > 0, "venture_collect", id))
	if entry.get("repeat", false):
		var repeat := "Repeat: %s" % ("on" if repeating.has(id) else "off")
		if not repeat_open(id):
			repeat = "Repeat after %d runs (%d)" % [Content.REPEAT_AFTER, runs.get(id, 0)]
		buttons.append(_button(repeat, repeat_open(id), "venture_repeat", id))
	return {"title": entry.title if count == 0 else "%s · %d ready" % [entry.title, count], "text": "\n".join(lines), "buttons": buttons}

func encode() -> Dictionary:
	return {"left": left, "ready": ready, "queued": queued, "runs": runs, "repeating": repeating, "cooling": cooling}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= low and value <= high and value == floor(value)

# Whatever cannot be right starts from nothing and never refuses a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	for entry in Content.JOBS:
		var work: bool = entry.kind == "work"
		# The most a rank can add; the ranks themselves may not be what filled it.
		var longest: int = entry.ticks * (100 + _most("arcane")) / 100 if entry.get("pool", "") == "spell" else entry.ticks
		# A timer longer than today's is cut to it. Stored fills and queued runs were
		# earned or paid for, so they stay even above today's room.
		for timer in [["left", left, longest], ["cooling", cooling, entry.get("cool", 0)]]:
			var times: Variant = saved.get(timer[0])
			if times is Dictionary and Saved.cut(times.get(entry.id), 1, timer[2]) >= 1:
				timer[1][entry.id] = Saved.cut(times[entry.id], 1, timer[2])
		for count in [["ready", ready], ["queued", queued]]:
			var held: Variant = saved.get(count[0])
			if held is Dictionary and Saved.level(held.get(entry.id), 1):
				count[1][entry.id] = int(held[entry.id])
		var counted: Variant = saved.get("runs")
		if work and counted is Dictionary and _whole(counted.get(entry.id), 1, RUNS_MAX):
			runs[entry.id] = int(counted[entry.id])
	var on: Variant = saved.get("repeating")
	if on is Array:
		for id in on:
			if typeof(id) == TYPE_STRING and not repeating.has(id) and repeat_open(id):
				repeating.append(id)
