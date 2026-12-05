extends RefCounted
## Coarse catch-up for time away. Playing every tick of a long absence is too
## slow, so the steady parts are worked out directly:
## - mining runs at a measured rate: some ticks are played normally, the damage
##   done per tick is counted, and then rocks are broken in order at that rate,
##   through the normal hit so ore, XP, chests and finds are paid as in play;
## - research, Lab studies, kegs, the refinery, jobs, goals, guardians, the farm
##   and automatic vein carving skip ahead to just before their next event, which
##   is then played as a normal tick.
## The rate is measured again when what drives it changes.

# Ticks in one coarse step at most.
const SPAN_MAX: int = 6000
# Ticks played normally to measure the rate: at least, at most, and the breaks
# that end the measurement early.
const MEASURE_MIN: int = 100
const MEASURE_MAX: int = 1200
const MEASURE_BREAKS: int = 40
# Measured again after this many ticks even when nothing changed (four hours).
const MEASURE_EVERY: int = 288000
# Measured again when the floor is this many floors from the measured one.
const MEASURE_FLOORS: int = 1

# Advances the session `s` by at least `wanted` and at most `most` ticks of
# time away. `engine` carries the measured rate between calls. Returns the
# ticks advanced.
static func advance(world, s, wanted: int, most: int, engine: Dictionary) -> int:
	var done := 0
	while done < wanted and done < most:
		var room := most - done
		if _stale(world, s, engine):
			done += _measure(world, s, engine, room)
			continue
		# One normal tick wakes whatever is due: jobs starting, a finished
		# project's bonuses, a queued item.
		s.advance(1)
		done += 1
		var span := mini(_quiet(s), mini(room - 1, SPAN_MAX))
		if span <= 0:
			continue
		var used := _mine(world, s, engine, span)
		_skip(s, used)
		engine.age = int(engine.get("age", 0)) + used + 1
		done += used
	world.regions_update(s)
	return done

# What the measured rate depends on. A change means measuring again.
static func _signature(s) -> Array:
	var farm = s.ventures.farm
	return [str(s.strike_damage()), str(s.automaton_damage(0)) if s.automata.count() > 0 else "", s.automata.count(), s.automata.speed(), s.automata.reach(), s.automata.worn(), s.mining.levels(), s.mining.auto_enabled(), s.mining.automation_unlocked(), s.automaton_interval() if s.automata.count() > 0 else 0, farm.effect("haste"), farm.effect("reach"), farm.extra("speed", "crew"), s.ventures.goals.forbids("crew")]

static func _stale(world, s, engine: Dictionary) -> bool:
	if not engine.has("rate"):
		return true
	if int(engine.get("age", 0)) >= MEASURE_EVERY:
		return true
	if absi(s.mining.floor_number() - int(engine.floor)) >= MEASURE_FLOORS:
		return true
	return _signature(s) != engine.signature

static func _cog_step(world, s) -> float:
	# Cog hundredths for one automaton break on this floor, at the mean tinker.
	if s.automata.count() == 0:
		return 0.0
	var tinker := 0
	for unit in range(s.automata.count()):
		tinker += world.automaton_bonuses(s, unit).tinker
	var mean: float = float(tinker) / s.automata.count()
	return float(world.rock_cogs(s.mining.floor_number()) * world.session_automaton_cog_percent(s)) * mean / 100.0

# Plays normal ticks and counts the damage done to rocks per tick, the breaks
# and how many of them the automata made. Ticks waiting for a cleared floor to
# come back are not counted; the wait is worked out exactly later.
static func _measure(world, s, engine: Dictionary, room: int) -> int:
	var ticks := 0
	var live := 0
	var damage := 0.0
	var breaks := 0
	var cogs_before: int = s.automata.cogs() * 100 + s.automata.cog_fraction()
	var floor_before: int = s.mining.floor_number()
	var step: float = _cog_step(world, s)
	while ticks < mini(room, MEASURE_MAX) and (ticks < MEASURE_MIN or breaks < MEASURE_BREAKS):
		var before: Array = s.mining.nodes()
		var floor_number: int = s.mining.floor_number()
		var was_cleared: bool = s.mining.cleared()
		var thrown: int = s.kegs.count("thrown")
		s.advance(1)
		ticks += 1
		if s.kegs.count("thrown") != thrown:
			# A keg thrown on its own is not mining: the coarse steps throw it
			# again on schedule, so this tick is left out of the rate.
			continue
		var after: Array = s.mining.nodes()
		var back: bool = s.mining.floor_number() != floor_number
		for index in range(before.size()):
			back = back or after[index] > before[index]
		if back:
			# The floor came back early in this tick and was mined at once.
			before.fill(s.mining.node_health())
		elif was_cleared:
			continue
		live += 1
		for index in range(before.size()):
			if after[index] < before[index]:
				damage += before[index] - after[index]
				if after[index] == 0:
					breaks += 1
	var cogs_after: int = s.automata.cogs() * 100 + s.automata.cog_fraction()
	var cog_breaks: float = float(cogs_after - cogs_before) / step if step > 0.0 else 0.0
	engine.rate = damage / live if live > 0 else 0.0
	engine.share = clampf(cog_breaks / breaks, 0.0, 1.0) if breaks > 0 else 0.0
	engine.floor = floor_before
	engine.signature = _signature(s)
	engine.age = 0
	return ticks

# Ticks that can pass with nothing but mining happening.
static func _quiet(s) -> int:
	if s.guardians.fight() > 0:
		return 0
	var runs: int = 2 if s.ventures.farm.effect("haste") > 0 else 1
	var most: int = s.research.quiet_ticks() / runs
	most = mini(most, s.ventures.jobs.quiet_ticks(s))
	most = mini(most, s.ventures.goals.quiet_ticks())
	most = mini(most, s.ventures.farm.quiet_ticks())
	most = mini(most, s.veins.auto_quiet(s.prestige.auto_carve_interval()))
	most = mini(most, _throw_quiet(s, runs))
	return maxi(0, most)

# Ticks before the keg store fills while full stores are thrown on their own.
# A full store that cannot be thrown waits for a goal or the deepest floor to
# change, which other parts already stop at.
static func _throw_quiet(s, runs: int) -> int:
	if not s.prestige.auto_throw_on():
		return SPAN_MAX
	var left: int = s.kegs.until_full(s.keg_effects())
	if left == 0:
		return 0 if s.kegs_open() and not s.ventures.goals.forbids("kegs") else SPAN_MAX
	return (left - 1) / (runs * (1 + s.ventures.farm.extra("keg")))

# Breaks rocks at the measured rate for up to `span` ticks. Returns the ticks
# used, fewer when the floor moves far enough to measure again.
static func _mine(world, s, engine: Dictionary, span: int) -> int:
	var runs: int = 2 if s.ventures.farm.effect("haste") > 0 else 1
	var rate: float = engine.rate
	var context = world.mining_context(s)
	# Ticks left over from the last step, too few then for the next rock.
	var budget: float = span + float(engine.get("carry", 0.0))
	var used := 0.0
	engine.carry = 0.0
	var batch := _Batch.new(world, s, engine)
	while true:
		if s.mining.cleared():
			batch.flush()
			# The tick the floor comes back is mined, so it is not part of the wait.
			var wait: int = maxi(0, ceili(float(s.mining.respawn_delay(context) - s.mining.respawn_ticks()) / runs) - 1)
			if used + wait + 1 > budget:
				s.mining.skip_refill(context, maxi(0, int(budget - used)) * runs)
				return span
			while s.mining.cleared():
				s.mining.skip_refill(context, s.mining.respawn_delay(context))
			batch.start()
			used += wait
			if absi(s.mining.floor_number() - int(engine.floor)) >= MEASURE_FLOORS:
				return clampi(ceili(used), 1, span)
			continue
		if rate <= 0.0:
			break
		var index := batch.next()
		if index < 0:
			break
		var health: float = batch.nodes[index]
		var cost: float = health / rate
		if used + cost > budget:
			engine.carry = budget - used
			break
		used += cost
		if not batch.take(index):
			break
	batch.flush()
	return span

# Rocks broken in one go on one floor, paid together when the floor clears or
# the step ends.
class _Batch:
	var world
	var s
	var engine: Dictionary
	var nodes: Array
	var floor_number: int
	var tier: int
	var indices: Array = []
	var ore: int = 0
	var xp_counts: Dictionary = {}
	var rich: bool
	var cog_percent: int
	var bonuses: Array = []
	var floor_percent: int

	func _init(world_script, session, state: Dictionary) -> void:
		world = world_script
		s = session
		engine = state
		start()

	func start() -> void:
		nodes = s.mining.nodes()
		floor_number = s.mining.floor_number()
		tier = s.mining.tier()
		rich = s.ventures.farm.effect("rich") > 0
		cog_percent = world.session_automaton_cog_percent(s)
		floor_percent = s.ventures.farm.ore_percent(floor_number)
		bonuses.clear()
		for unit in range(s.automata.count()):
			bonuses.append(world.automaton_bonuses(s, unit))

	func next() -> int:
		if s.mining.floor_number() != floor_number:
			flush()
			start()
		for index in range(nodes.size()):
			if nodes[index] > 0:
				return index
		return -1

	# One rock broken by the pickaxe or, by the measured share, an automaton.
	func take(index: int) -> bool:
		var owed: float = float(engine.get("owed", 0.0)) + float(engine.share)
		var bonus: Dictionary = {"ore": 100, "xp": 100, "tinker": 0}
		if owed >= 1.0 and not bonuses.is_empty():
			owed -= 1.0
			var unit: int = int(engine.get("unit", 0)) % bonuses.size()
			engine.unit = unit + 1
			bonus = bonuses[unit]
		engine.owed = owed
		var ore_bonus: int = bonus.ore
		if rich and s.ventures.farm.roll(s, "rich"):
			ore_bonus *= 3
		ore_bonus = ore_bonus * floor_percent / 100
		var paid: int = s.mining.next_payout(ore_bonus)
		if not s.mining.strike(index, nodes[index], ore_bonus):
			return false
		nodes[index] = 0.0
		indices.append(index)
		ore += paid
		xp_counts[bonus.xp] = int(xp_counts.get(bonus.xp, 0)) + 1
		if bonus.tinker > 0:
			var before: int = s.automata.cogs()
			s.automata.earn(floor_number, cog_percent * bonus.tinker / 100)
			s.stats.add("cogs", s.automata.cogs() - before)
		return true

	func flush() -> void:
		world.mining_notify_rocks(s, tier, indices, ore, xp_counts)
		indices = []
		ore = 0
		xp_counts = {}
		nodes = s.mining.nodes()

# Everything but mining, moved on by `ticks` with no event due.
static func _skip(s, ticks: int) -> void:
	if ticks <= 0:
		return
	var farm = s.ventures.farm
	var runs: int = 2 if farm.effect("haste") > 0 else 1
	s.clock.advance(ticks)
	s.research.skip(ticks * runs)
	s.tactics.advance(ticks * runs)
	s.kegs.skip(ticks * runs * (1 + farm.extra("keg")), s.keg_effects())
	var finishing: int = s.refinery.batch_size() if s.refinery.remaining() > 0 and s.refinery.remaining() <= ticks * runs else 0
	s.refinery.advance(ticks * runs)
	s.stats.add("bars", finishing)
	s.ventures.jobs.skip(ticks)
	s.guardians.skip(ticks)
	s.ventures.goals.skip(ticks)
	s.veins.auto_skip(ticks)
	farm.skip(s, ticks)
