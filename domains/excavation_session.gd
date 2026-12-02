extends RefCounted
const Grid = preload("res://domains/mining/grid.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Veins = preload("res://content/veins.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Materials = preload("res://content/materials.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Screens = preload("res://domains/screens.gd")
const Large = preload("res://core/large.gd")
const World = preload("res://simulation/world.gd")
const Tactics = preload("res://domains/bastion/tactics.gd")
const Swing = preload("res://domains/mining/swing.gd")
const FarmContent = preload("res://content/farm.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const BELLOWS_TICKS: int = 2
const EMBER_TICKS: int = 10
const LIMIT: int = 9223372036854775807
const OPEN_ALL: int = 1000 # Of each kind in one go.
var respawn_ticks: int = 0
var guide = preload("res://domains/guided_start.gd").new()
var chests = World.create_chests()
var geodes = World.create_geodes()
var research = World.create_research()
var market = World.create_market()
var guardians = Guardians.new()
var lodes = World.create_lodes()
var kegs = World.create_kegs()
var veins = World.create_veins()
var bench = Bench.new()
var bastion = Bastion.new()
var access: Array[String] = [] # Ladder ids a save from before the ladder keeps.
var fresh: Array[String] = [] # Screens a guardian added something to, not opened since.
var automation_unlocked: bool = false
var temper: int = 0 # Unspent; Reforge pays it.
var heirlooms: Dictionary = {} # Unlocked ones, id to level.
var great_heirlooms: Dictionary = {} # The second set, id to level.
var heirloom_seed: int = 0 # Fixes the Heirloom order and geode results. The screen picks it once.
var reforges: int = 0
var skills: Array[String] = [] # Owned skills, in the order bought.
var automata = Swarm.new()
var pins: Array[String] = Screens.DEFAULT_PINS.duplicate() # Screens on the bottom bar, in order.
var stats = World.create_statistics()
var ventures = World.create_ventures() # The smaller systems: collections and the like.
var tactics = Tactics.new() # Bastion loadout, tactic cards, modules and presets.
var mining = Grid.new()
var refinery = Refinery.new()

func _init() -> void:
	mining.ceiling = guardians.ceiling()
	World.bind_venture_effects(ventures,apply_bonuses)
	World.bind_goal_reset(ventures,reset_trial_rocks)
	World.bind_job_effects(ventures,venture_jobs_changed)
	World.bind_farm_effects(ventures,apply_bonuses,venture_farm_changed)

# Primitive facts for the extracted Statistics owner; this legacy composition
# adapter is replaced owner-by-owner as the remaining systems migrate.
func statistics_frame() -> Dictionary:
	return World.statistics_frame(sim_ticks,offline_ticks,chests.count("rocks"))
func statistics_view() -> Dictionary:
	return stats.view(statistics_frame())

# The deepest floor of any cycle; Reforge resets the one in `mining`.
func best_floor() -> int:
	return maxi(stats.recorded_floor(), mining.deepest)

func set_pins(ids: Array) -> bool:
	if not Screens.valid(ids) or Array(pins) == ids:
		return false
	pins.assign(ids)
	return true

func buy_skill(id: String) -> bool:
	return SkillTree.buy(self, id)

func unlock_heirloom() -> String:
	return Heirlooms.unlock(self)

func upgrade_heirloom(id: String) -> bool:
	return Heirlooms.upgrade(self, id)

func buy_great_heirloom(id: String) -> bool:
	return Ladder.has(self, Heirlooms.GREAT_GATE) and Heirlooms.buy_great(self, id)

func buy_bench(id: String) -> bool:
	var price: int = bench.price(id)
	if price < 0 or temper < price or not Ladder.has(self, "bench." + id):
		return false
	temper -= price
	bench.levels[id] = bench.level(id) + 1
	return true

func set_auto_reforge(on: bool, player_level: int, minutes: int) -> bool:
	return bench.set_auto(on, player_level, minutes, sim_ticks)

# 100 plus what the Heirloom's levels add.
func _heirloom_percent(id: String) -> int:
	return 100 + Heirlooms.bonus(heirlooms, id)

# Levels added to the Workshop's depth limits by Master Patterns.
func extra_cap() -> int:
	return SkillTree.pick(skills, "patterns", SkillTree.PATTERNS_LEVELS, 0)

func refine_all() -> int:
	return refinery.start(mining.ores)

# How many of this alloy the held bars make.
func alloy_room(alloy: int) -> int:
	var count: int = LIMIT - refinery.stock[Materials.BARS + alloy]
	for part in Materials.ALLOYS[alloy].parts:
		count = mini(count, refinery.stock[part])
	return count

# Alloys are made at once, so a running batch never blocks them.
func make_alloy(alloy: int, limit: int = 1) -> int:
	if alloy < 0 or alloy >= Materials.ALLOYS.size():
		return 0
	var count := clampi(alloy_room(alloy), 0, maxi(0, limit))
	for part in Materials.ALLOYS[alloy].parts:
		refinery.stock[part] -= count
	refinery.add(Materials.BARS + alloy, count)
	stats.add("bars", count)
	return count

# The pickaxe level is `damage`; the other levels live here.
var levels: Dictionary = {"drill": 0, "swing": 0, "sweep": 0, "aim": 0, "impact": 0, "prospect": 0, "study": 0, "grease": 0, "salvage": 0, "edge": 0, "seams": 0, "bellows": 0}
# Pickaxe swings drawn for a critical hit, and those since the last one.
var crit: Dictionary = {"rolls": 0, "dry": 0}
# Hundredths of XP earned since the last Reforge. The player level comes from it.
var xp: int = 0

func level(id: String) -> int:
	return damage if id == "pickaxe" else levels[id]

func cap(id: String) -> int:
	# Drill speed only changes automatic mining, so it waits for that research.
	if id == "drill" and not automation_unlocked:
		return 0
	# Levels already owned keep working below the player level; no more are sold.
	if player_level() < Upgrades.unlock_level(id):
		return 0
	return Upgrades.cap(id, mining.deepest, extra_cap())

func plan(id: String, limit: int = 1) -> Dictionary:
	var allowed := clampi(cap(id) - level(id), 0, maxi(0, limit))
	return Upgrades.plan(id, level(id), mining.deepest, refinery.stock, allowed, extra_cap())

func player_level() -> int:
	return PlayerLevel.level_for(xp)

# No XP is earned past this level.
func level_limit() -> int:
	return PlayerLevel.limit(guardians.beaten)

# Adds hundredths of XP up to the level limit and returns how many were added.
func gain_xp(hundredths: int) -> int:
	var added := clampi(hundredths, 0, maxi(0, PlayerLevel.total_for(level_limit()) - xp))
	xp += added
	return added

# The highest player level ever reached.
func best_level() -> int:
	return maxi(stats.recorded_level(), player_level())

# Buys up to `limit` levels at once and returns how many were bought.
func buy(id: String, limit: int = 1) -> int:
	if not UpgradeBalance.tracks.has(id):
		return 0
	var deal := plan(id, limit)
	if deal.count > 0:
		for item in deal.cost:
			refinery.stock[item] -= deal.cost[item]
		if id == "pickaxe":
			damage += deal.count
		else:
			levels[id] += deal.count
		apply_bonuses()
	return deal.count

# The simulation clock: every tick ever run, and the part of it that was credited
# for time away. It only counts up and never follows the device clock.
var sim_ticks: int = 0
var offline_ticks: int = 0
var damage: int = 1
var auto_enabled: bool = false
var auto_ticks: int = 0

func unlock_automation() -> bool:
	if automation_unlocked or bastion.marks < 10:
		return false
	bastion.marks -= 10
	automation_unlocked = true
	return true

func can_raise_power() -> bool:
	return bastion.power < MineBalance.power_max and refinery.stock[0] >= MineBalance.power_bars

# Forges bars into one more level of Bastion power.
func raise_power() -> bool:
	if not can_raise_power():
		return false
	refinery.stock[0] -= MineBalance.power_bars
	bastion.power += 1
	return true

func strike_damage() -> float:
	return strike_damage_at(damage)

# Pure preview shared by gameplay and UI; never changes the session.
func strike_damage_at(pickaxe_level: int) -> float:
	# Rounded up, so the first workshop level always adds something.
	var base: int = pickaxe_level + ventures.bonus("sharp") + chests.rank("keen") + SkillTree.pick(skills, "spark", SkillTree.SPARK_DAMAGE, 0) + SkillTree.pick(skills, "quiet", SkillTree.QUIET_DAMAGE, 0)
	var vein: int = SkillTree.pick(skills, "motherlode", SkillTree.MOTHERLODE_DAMAGE, 100)
	var factors: int = (100 + 10 * levels.edge) * _heirloom_percent("maul") * vein * _research_percent("damage")
	var damage := Large.up(base, factors, 100000000)
	# Applied last, on the finished number, so the factors above stay a small whole number.
	damage = Large.up(damage, 100 + ventures.bonus("damage"))
	damage = Large.up(damage, 100 + ventures.farm.effect("damage"))
	damage = Large.up(damage, 100 + market.bonus("damage"))
	damage = Large.up(damage, 100 + lodes.bonus("edge"))
	return ventures.goals.restrict(Large.up(damage, 100 + veins.bonus("damage")))

func _research_percent(effect: String) -> int:
	return 100 + research.bonus(effect)

# Paid for now, finished later. Its bonus applies when it is done.
func sell_ore(tier: int, percent: int) -> bool:
	return market.sell(self, tier, percent) > 0

func buy_gear(id: String) -> bool:
	if not market.buy(id):
		return false
	apply_bonuses()
	return true

func fill_contract() -> bool:
	if not market.fill(self):
		return false
	ventures.event(self, "contract")
	return true

func raise_rank(id: String) -> bool:
	return ventures.ranks.raise(id,rank_frame(),job_costs())

func equip_venture(id: String) -> bool:
	return ventures.equip(self, id)

func upgrade_venture(id: String) -> bool:
	return ventures.upgrade(self, id)

func start_job(id: String) -> bool:
	return ventures.jobs.start(self, id)

func collect_job(id: String) -> bool:
	return ventures.jobs.collect(self, id)

func trade_job(id: String) -> bool:
	return ventures.jobs.trade(self, id)

func toggle_repeat(id: String) -> bool:
	return ventures.jobs.toggle_repeat(self, id)

# Cultivation and provisions: domains/ventures/farm.gd.
func farm_plant(plot: int, crop: String) -> bool:
	return ventures.farm.plant(self, plot, crop)

func farm_harvest(plot: int) -> bool:
	return ventures.farm.harvest(self, plot)

func farm_replant(plot: int) -> bool:
	return ventures.farm.replant(self, plot)

func farm_uproot(plot: int) -> bool:
	return ventures.farm.uproot(plot)

func provision_craft(id: String) -> bool:
	return ventures.farm.craft(self, id)

func provision_cancel(index: int) -> bool:
	return ventures.farm.cancel(self, index)

func provision_use(id: String, replace: bool) -> bool:
	return ventures.farm.use(self, id, replace)

func provision_away(on: bool) -> bool:
	return ventures.farm.set_use_away(self, on)

func challenge_guardian() -> bool:
	return guardians.start(self)

# Cogs for the first defeat of one guardian.
func guardian_cogs(index: int) -> int:
	return GuardianBalance.reward_cog_rocks * Swarm.rock_cogs(Guardians.floor_of(index))

# Bars and Cogs for the first defeat, and the way down opens.
func _reward_guardian(index: int) -> void:
	var reward: Dictionary = Guardians.reward(index)
	refinery.add(reward.item, reward.bars)
	ventures.event(self, "guardian")
	automata.cogs += mini(guardian_cogs(index), LIMIT - automata.cogs)
	mining.ceiling = guardians.ceiling()
	for id in Ladder.RUNGS[index].opens:
		var screen := Ladder.screen_of(id)
		if not access.has(id) and not fresh.has(screen):
			fresh.append(screen)

# Drops the "New" mark of a screen the player has opened.
func see_screen(id: String) -> bool:
	if not fresh.has(id):
		return false
	fresh.erase(id)
	return true

func start_research(id: String) -> bool:
	return research.start(self, id)

func cancel_research(id: String) -> int:
	return research.cancel(self, id)

# Ticks a cleared floor takes to refill.
func respawn_delay() -> int:
	var ticks: int = MineBalance.respawn_ticks * (100 - Heirlooms.bonus(heirlooms, "pulse")) / 100
	# Never zero, even for an owned level above today's top.
	return maxi(1, ticks / SkillTree.pick(skills, "quiet", SkillTree.QUIET_DIVISOR, 1))

func strike_interval() -> int:
	return maxi(MineBalance.strike_ticks_min, MineBalance.strike_ticks - levels.drill)

# One swing of the pickaxe at a rock. `near` are the rocks beside it, nearest
# first: a wide swing also hits as many as its level allows, just as hard. The
# swing may be critical, by the pickaxe's own chance or a provision's, or both.
# A provision may also let it reach more rocks: the next ones still standing after
# this one take half.
func strike(index: int, near: Array = []) -> bool:
	if index < 0 or index >= mining.nodes.size() or mining.nodes[index] <= 0:
		return false
	var amount := strike_damage()
	if Swing.draw_crit(crit, heirloom_seed, Swing.crit_chance(levels.aim)):
		amount = Large.down(amount, Swing.crit_force(levels.impact))
	if ventures.farm.roll(self, "crit"):
		amount = Large.down(amount, FarmContent.CRIT_PERCENT)
	if not _hit(index, amount):
		return false
	var struck: Array[int] = [index]
	for other in near:
		if struck.size() > levels.sweep:
			break
		if other is int and other >= 0 and other < mining.nodes.size() and not other in struck and mining.nodes[other] > 0:
			_hit(other, amount)
			struck.append(other)
	var more: int = ventures.farm.effect("reach")
	var size: int = mining.nodes.size()
	for step in range(1, size):
		if more <= 0:
			break
		var other: int = (index + step) % size
		if not other in struck and mining.nodes[other] > 0:
			_hit(other, maxf(1.0, floor(amount / 2.0)))
			more -= 1
	return true

# One hit from the pickaxe or an automaton. A broken rock counts for the chests
# and has its chance of a geode.
func _hit(index: int, amount: float, ore_bonus: int = 100, xp_bonus: int = 100) -> bool:
	var tier: int = mining.tier()
	var ore_before: int = mining.ores[tier]
	var farm = ventures.farm
	if index >= 0 and index < mining.nodes.size() and mining.nodes[index] > 0:
		if amount >= mining.nodes[index] and farm.roll(self, "rich"):
			ore_bonus *= 3
		ore_bonus = ore_bonus * farm.ore_percent(mining.floor_number) / 100
	if not mining.strike(index, amount, ore_bonus):
		return false
	if mining.ores[tier] > ore_before:
		chests.record_rock()
		geodes.record_rock(heirloom_seed)
		lodes.collect(heirloom_seed, index, lode_percent())
		veins.collect(heirloom_seed, tier)
		var gained: int = ProgressionBalance.rock_xp[tier] * (PlayerLevel.POINT + 10 * levels.study) * _research_percent("xp") / 100 * (100 + market.bonus("xp")) / 100 * (100 + bench.bonus("lessons")) / 100 * (100 + veins.bonus("xp")) / 100
		gain_xp(gained * (100 + ventures.bonus("xp")) / 100 * (100 + farm.effect("xp")) / 100 * xp_bonus / 100)
		stats.add("ore", mining.ores[tier] - ore_before)
		ventures.event(self, "rock")
	return true

# Surveying a kind of vein costs bars, and veins of what it grows from.
func survey_vein(kind: int) -> bool:
	return veins.survey(kind, vein_payment(), best_floor())

func carve_vein(kind: int) -> bool:
	if not veins.carve(kind):
		return false
	apply_bonuses()
	return true

# The chance that a rock holds Lode: nothing until it is researched.
func lode_percent() -> int:
	return research.bonus("lodes")

# The Lode grade showing on each rock still standing, -1 for none.
func lode_grades() -> Array[int]:
	var grades: Array[int] = []
	for slot in range(mining.nodes.size()):
		grades.append(lodes.grade(heirloom_seed, slot, lode_percent()) if mining.nodes[slot] > 0 else -1)
	return grades

func buy_lode_upgrade(id: String) -> bool:
	if not lodes.buy(id):
		return false
	apply_bonuses()
	return true

# Kegs stay open once the floor has been reached, also after a Reforge.
func keg_effects() -> Dictionary:
	return World.keg_effects(lodes)

func kegs_open() -> bool:
	return kegs.unlocked(best_floor())

func can_throw_keg() -> bool:
	return kegs.can_throw(best_floor(),not mining.cleared(),not ventures.goals.forbids("kegs"))

func keg_damage() -> float:
	var amount := Large.down(kegs.damage(strike_damage(), keg_effects()), 100 + ventures.bonus("keg_damage"))
	return Large.down(amount, 100 + ventures.farm.effect("keg"))

# Hits every rock still standing. Broken ones count like any other.
func throw_keg() -> bool:
	if not can_throw_keg():
		return false
	var amount := keg_damage()
	for index in range(mining.nodes.size()):
		if mining.nodes[index] > 0:
			_hit(index, amount, 100 + ventures.bonus("keg_ore"))
	kegs.spend(heirloom_seed, keg_effects())
	var bars: int = ventures.bonus("keg_bars")
	if bars > 0:
		refinery.add(Materials.tier_of(mining.deepest), bars)
	ventures.give("scrip", ventures.bonus("keg_scrip"))
	ventures.event(self, "keg")
	return true

func automaton_damage(unit: int) -> float:
	var claws: int = SkillTree.pick(skills, "claws", SkillTree.CLAWS_PERCENT, 100)
	var breaker: bool = unit >= 0 and unit < automata.count and automata.worn[unit] == "breaker"
	var shell: int = AutomataBalance.breaker_percent + ventures.bonus("breaker") if breaker else 100
	var grease: int = 100 + 10 * levels.grease
	var factors: int = automata.power_percent() * claws * shell * _heirloom_percent("spring") * grease
	var amount := Large.up(strike_damage(), factors, 10000000000)
	amount = Large.up(amount, 100 + veins.bonus("crew"))
	return Large.up(amount, 100 + ventures.bonus("swarm"))

func automaton_interval() -> int:
	return maxi(1, (AutomataBalance.swing_ticks - AutomataBalance.swing_step * automata.speed) * SkillTree.pick(skills, "springs", SkillTree.SPRINGS_PERCENT, 100) / 100)

# Crew work has a saved random destination and a travel clock per automaton.
func _advance_automata() -> void:
	if automata.count == 0 or ventures.goals.forbids("crew"):
		return
	if mining.cleared():
		automata.reset_work()
		return
	automata.prepare_floor(mining.floor_number)
	var effort: int = 1 + ventures.farm.extra("speed", "crew")
	automata.ticks = (automata.ticks + effort) % automaton_interval()
	var reach: int = automata.rocks_per_swing() + ventures.farm.effect("reach")
	var cog_percent: int = SkillTree.pick(skills, "harvest", SkillTree.HARVEST_PERCENT, 100) * _heirloom_percent("ledger") * (100 + 10 * levels.salvage) * _research_percent("cogs") / 1000000 * (100 + veins.bonus("cogs")) / 100 * (100 + ventures.bonus("cogs")) / 100
	for unit in range(automata.count):
		var target: int = automata.work(unit,mining.nodes,heirloom_seed,automaton_interval(),effort)
		if target < 0:
			continue
		var alive: Array[int] = []
		for index in range(mining.nodes.size()):
			if mining.nodes[index] > 0 and Swarm.rock_point(index).distance_squared_to(Swarm.rock_point(target)) <= Swarm.REACH_RADIUS * Swarm.REACH_RADIUS:
				alive.append(index)
		# A distant remaining rock needs a new route, not an extra hit across
		# the whole floor. Reach counts only the destination's neighborhood.
		alive.sort_custom(func(a: int,b: int) -> bool:
			var da := Swarm.rock_point(a).distance_squared_to(Swarm.rock_point(target))
			var db := Swarm.rock_point(b).distance_squared_to(Swarm.rock_point(target))
			return a < b if da == db else da < db)
		var amount := automaton_damage(unit)
		var worn: String = automata.worn[unit]
		var ore_bonus: int = AutomataBalance.hauler_percent + ventures.bonus("hauler") if worn == "hauler" else 100
		var xp_bonus: int = AutomataBalance.scholar_percent + ventures.bonus("scholar") if worn == "scholar" else 100
		var tinker: int = AutomataBalance.tinker_percent + ventures.bonus("tinker") if worn == "tinker" else 100
		var hit: Array[int] = []
		for index in alive.slice(0,mini(reach,alive.size())):
			if _hit(index, amount, ore_bonus, xp_bonus):
				hit.append(index)
				if mining.nodes[index] == 0:
					var cogs_before: int = automata.cogs
					automata.earn(mining.floor_number, cog_percent * tinker / 100)
					stats.add("cogs", automata.cogs - cogs_before)
		automata.targets[unit] = hit
		automata.swings += 1

func open_cache() -> Array:
	var supply: Array = chests.open_cache()
	if supply.is_empty():
		return supply
	supply[1] *= SkillTree.pick(skills, "pockets", SkillTree.POCKETS_FACTOR, 1)
	var amount: int = supply[1]
	# Ore and bar supplies match the deepest floor reached.
	var tier: int = Materials.tier_of(mining.deepest)
	match supply[0]:
		"ore": mining.ores[tier] += mini(amount, LIMIT - mining.ores[tier])
		"bars": refinery.add(tier, amount)
		"marks": bastion.marks += mini(amount, LIMIT - bastion.marks)
	return supply

# Opens one geode and pays what is inside, sized by the deepest floor like cache
# supplies. Returns [grade index, kind, amount], or nothing when none is waiting.
func open_geode() -> Array:
	var result: Array = geodes.open(heirloom_seed)
	if result.is_empty():
		return result
	ventures.event(self, "geode")
	var amount := geode_amount(result[0], result[1])
	match result[1]:
		"bars": refinery.add(Materials.tier_of(mining.deepest), amount)
		"cogs": automata.cogs += mini(amount, LIMIT - automata.cogs)
		"xp": amount = gain_xp(amount * PlayerLevel.POINT) / PlayerLevel.POINT # Report what arrived.
	result.append(amount)
	return result

# What a geode of this grade holds on the deepest floor: bars, Cogs or XP points.
func geode_amount(grade: int, kind: String) -> int:
	var worth: int = DropBalance.geode_grades[grade].worth
	match kind:
		"cogs": return worth * DropBalance.geode_cogs_per_worth * Swarm.rock_cogs(mining.deepest)
		"xp": return worth * DropBalance.geode_xp_per_worth * ProgressionBalance.rock_xp[Materials.tier_of(mining.deepest)]
	return worth

func open_coffer() -> String:
	var sigil: String = chests.open_coffer()
	if sigil != "":
		ventures.event(self, "coffer")
	apply_bonuses()
	return sigil

# How many of each kind wait to be opened.
func openable() -> int:
	return chests.caches_ready() + chests.coffers_ready() + geodes.waiting()

# Opens what waits, with the same results as one at a time, at most OPEN_ALL of
# each kind in one go. Returns the totals, or nothing when nothing waits:
# {caches, coffers, geodes, grades, tier, ore, bars, marks, cogs, xp, points,
# sigils}. "grades" counts the geodes of each grade and "sigils" gives the new
# rank of each raised sigil.
func open_all() -> Dictionary:
	if openable() <= 0:
		return {}
	var total := {"caches": 0, "coffers": 0, "geodes": 0, "grades": [], "tier": Materials.tier_of(mining.deepest), "ore": 0, "bars": 0, "marks": 0, "cogs": 0, "xp": 0, "points": 0, "sigils": {}}
	total.grades.resize(DropBalance.geode_grades.size())
	total.grades.fill(0)
	while total.caches < OPEN_ALL:
		var supply := open_cache()
		if supply.is_empty():
			break
		total.caches += 1
		total[supply[0]] += supply[1]
	while total.coffers < OPEN_ALL:
		var sigil := open_coffer()
		if sigil == "":
			break
		total.coffers += 1
		total.points += 1
		if sigil != "point":
			total.sigils[sigil] = chests.rank(sigil)
	while total.geodes < OPEN_ALL:
		var inside := open_geode()
		if inside.is_empty():
			break
		total.geodes += 1
		total.grades[inside[0]] += 1
		total[inside[1]] += inside[2]
	return total

# The run takes a copy of the loadout as it is now.
func start_run() -> bool:
	if not bastion.has_active_run():
		bastion.loadout = tactics.kit(self)
	return bastion.start(heirloom_seed, sim_ticks)

# A raid takes the loadout along as a run does.
func start_raid(tier_number: int) -> bool:
	if bastion.has_active_run():
		return false
	bastion.loadout = tactics.kit(self)
	return bastion.start_raid(heirloom_seed, sim_ticks, tier_number)

func act_tactics(op: String, id: String) -> bool:
	return tactics.act(self, op, id)

# One tick of session time for the Bastion, at its chosen speed.
func advance_bastion_tick(run_speed: int) -> void:
	bastion.count_base_tick()
	advance_bastion(run_speed)

# Bastion milestones pay the first bar into the refinery stock.
func advance_bastion(ticks: int) -> void:
	var marks_before: int = bastion.marks
	var waves_before: int = bastion.paid_wave
	var farm = ventures.farm
	if farm.effect("ward") > 0:
		# One combat tick at a time, so the draught is used up only by ticks
		# actually fought and ends on the right one.
		var left: int = ticks
		while left > 0 and farm.effect("ward") > 0 and bastion.status == bastion.RUNNING:
			bastion.draught = farm.effect("ward")
			bastion.advance(1)
			farm.spend(self, "combat")
			left -= 1
		bastion.draught = 0
		bastion.advance(left)
	else:
		bastion.advance(ticks)
	stats.add("marks", bastion.marks - marks_before)
	for i in range(maxi(0, bastion.paid_wave - waves_before)):
		ventures.event(self, "wave")
		tactics.wave_cleared(self, waves_before + 1 + i)
	if bastion.pending_bars > 0:
		# The stock and a running batch must still fit one number together.
		var paid: int = clampi(bastion.pending_bars, 0, LIMIT - refinery.stock[0] - refinery.batch[0])
		refinery.add(0, paid)
		if paid < bastion.pending_bars:
			bastion.return_bars(bastion.pending_bars - paid)
		bastion.pending_bars = 0

# Effects are derived from sigils, levels, skills and Heirlooms, never stored twice.
func apply_bonuses() -> void:
	refinery.duration = ProgressionBalance.refine_ticks - EMBER_TICKS * chests.rank("ember") - BELLOWS_TICKS * levels.bellows
	refinery.duration = refinery.duration * SkillTree.pick(skills, "crucible", SkillTree.CRUCIBLE_PERCENT, 100) / 100
	refinery.duration = refinery.duration * (100 - Heirlooms.bonus(heirlooms, "coal")) / 100
	refinery.duration = refinery.duration * (100 - research.bonus("refine")) / 100
	refinery.duration = maxi(1, refinery.duration * 100 / (100 + ventures.bonus("refine")))
	var skill_ore: int = SkillTree.pick(skills, "pockets", SkillTree.POCKETS_PERCENT, 100) * SkillTree.pick(skills, "motherlode", SkillTree.MOTHERLODE_PERCENT, 100)
	mining.ore_percent = (100 + 10 * levels.prospect) * (100 + 10 * levels.seams) * _heirloom_percent("compass") * skill_ore * _research_percent("ore") / 10000000000 * (100 + market.bonus("ore")) / 100 * (100 + veins.bonus("ore")) / 100 * (100 + ventures.bonus("ore")) / 100
	# Spells and meals: their own multiplier, capped together.
	mining.ore_percent = mining.ore_percent * (100 + ventures.temporary_ore()) / 100
	refinery.cost = SkillTree.pick(skills, "mould", SkillTree.MOULD_ORE, ProgressionBalance.refine_cost)
	bastion.ward = chests.rank("ward")
	mining.ceiling = guardians.ceiling()
	guardians.cut = ventures.bonus("armour") + Heirlooms.great_bonus(great_heirlooms, "wedge")
	veins.configure_charm(Heirlooms.great_bonus(great_heirlooms, "dowser") + ventures.farm.effect("vein"))
	kegs.configure_extra(ventures.bonus("keg_store"))

func advance(ticks: int) -> bool:
	if ticks < 0 or ticks > 1200:
		return false
	var farm = ventures.farm
	for i in range(ticks):
		# Counted tick by tick, so what reads the clock sees the same time
		# however the ticks are batched.
		sim_ticks += 1
		# Haste runs the world twice; guardians, jobs, goals and the farm once.
		var runs: int = 2 if farm.effect("haste") > 0 else 1
		var fought: bool = guardians.fight > 0
		for run in range(runs):
			_world_early()
		ventures.jobs.advance_tick(self)
		var beaten: int = guardians.advance_tick(self)
		if beaten >= 0:
			_reward_guardian(beaten)
		for run in range(runs):
			_world_late()
		ventures.goals.advance_tick(self)
		# Last, so an item that starts on this tick works for exactly its ticks.
		farm.advance_tick(self, fought)
	return true

# The part of a tick before jobs and guardians: research and kegs.
func _world_early() -> void:
	if research.advance_tick() != "":
		apply_bonuses()
	kegs.advance_tick(keg_effects())
	for step in range(ventures.farm.extra("keg")):
		kegs.advance_tick(keg_effects())

# The part after: the Forge, the floor, automatons and automatic mining.
func _world_late() -> void:
	var finishing: int = refinery.batch_size() if refinery.remaining == 1 else 0
	refinery.advance(1)
	stats.add("bars", finishing)
	if mining.cleared():
		respawn_ticks += 1
		if respawn_ticks >= respawn_delay():
			respawn_ticks = 0
			if mining.respawn():
				ventures.farm.respawned(self)
	else:
		respawn_ticks = 0
	_advance_automata()
	if auto_enabled and automation_unlocked and not ventures.goals.forbids("auto"):
		auto_ticks += 1 + ventures.farm.extra("speed")
		if auto_ticks >= strike_interval():
			auto_ticks = 0
			for index in range(mining.nodes.size()):
				if mining.nodes[index] > 0:
					strike(index)
					break

func vein_payment():
	return World.stock_payment(refinery)

func rank_frame() -> Dictionary:
	return World.rank_frame(self)
func job_costs():
	return World.job_costs(self)

func reset_trial_rocks() -> bool:
	return mining.reset_trial_nodes()
func goals_clock_frame() -> Dictionary:
	return World.goals_clock_frame(self)
func goals_progress_frame() -> Dictionary:
	return World.goals_progress_frame(self)

func jobs_context():
	return World.job_context(self)
func venture_jobs_changed() -> void:
	ventures.changed(self)

func farm_context():
	return World.farm_context(self)
func venture_farm_changed() -> void:
	ventures.changed(self)

func market_context():
	return World.market_context(self)
func reset_market_provider() -> void:
	market=World.create_market()

func research_context():
	return World.research_context(self)
