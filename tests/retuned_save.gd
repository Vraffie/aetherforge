extends SceneTree
# A save made before a number was lowered must still load, and must keep what the
# player owns. A number cannot be lowered from a test, so each case writes a value
# above today's limit, which is the same thing seen from the save. Timers and
# bad-luck counts are cut to the limit. Damaged data is still refused.
const Save = preload("res://persistence/excavation_save.gd")
const Session = preload("res://domains/excavation_session.gd")
const Saved = preload("res://core/saved.gd")
const Large = preload("res://core/large.gd")
const Grid = preload("res://domains/mining/grid.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Chests = preload("res://components/chests/component.gd")
const Geodes = preload("res://components/geodes/component.gd")
const Rules = preload("res://content/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Tactics = preload("res://domains/bastion/tactics.gd")
const TacticsContent = preload("res://content/tactics.gd")
const Lodes = preload("res://components/lodes/component.gd")
const Veins = preload("res://components/veins/component.gd")
const VeinContent=preload("res://content/veins.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Market = preload("res://domains/market/market.gd")
const Research = preload("res://domains/research/research.gd")
const VentureContent = preload("res://content/ventures.gd")
const JobContent = preload("res://content/jobs.gd")
const RankContent = preload("res://content/ranks.gd")
const GoalContent = preload("res://content/goals.gd")
const FarmContent = preload("res://content/farm.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const HIGH: int = 500000000 # Above every timer and bad-luck limit.

var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_helpers()
	_mine()
	_forge_and_chests()
	_skills_and_automata()
	_prestige()
	_reprice()
	_bastion()
	_gathering()
	_market_and_research()
	_ventures()
	_goals()
	_farm()
	_tactics()
	_damaged()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "retuned_save", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# The bare state of a new game, as JSON reads it back.
func _state() -> Dictionary:
	return JSON.parse_string(Save.new().encode(Session.new(), 1000))

func _read(d: Dictionary):
	return Save.new().decode(JSON.stringify(d)).get("session")

# Loads, plays on, saves and loads again. Returns the session after each load, or
# [] when either load failed.
func _loads(d: Dictionary, what: String) -> Array:
	var first = _read(d)
	check(first != null, what + ": refused")
	if first == null:
		return []
	var again = _read(JSON.parse_string(Save.new().encode(first, 2000)))
	check(again != null, what + ": its next save is refused")
	if again == null:
		return []
	var played = _read(d)
	for burst in range(4):
		played.advance(300)
	var after = _read(JSON.parse_string(Save.new().encode(played, 3000)))
	check(after != null, what + ": refused after playing on")
	return [] if after == null else [first, again, after]

# `read` gives `want` on each load of `d`.
func _keeps(d: Dictionary, what: String, read: Callable, want: Variant, after_play: bool = true) -> void:
	var sessions := _loads(d, what)
	for i in range(sessions.size() if after_play else mini(2, sessions.size())):
		var got: Variant = read.call(sessions[i])
		check(got == want, "%s: load %d gives %s, not %s" % [what, i + 1, got, want])

# The value right after loading.
func _cuts(d: Dictionary, what: String, read: Callable, want: Variant) -> void:
	var sessions := _loads(d, what)
	if not sessions.is_empty():
		var got: Variant = read.call(sessions[0])
		check(got == want, "%s: gives %s, not %s" % [what, got, want])

func _helpers() -> void:
	check(Saved.whole(3.0, 0, 5) and Saved.whole(5, 0, 5), "whole numbers pass")
	for bad in [-1, 6, 2.5, "3", true, null, NAN, INF]:
		check(not Saved.whole(bad, 0, 5), "not a whole number in range: %s" % str(bad))
	check(Saved.level(Saved.LEVEL_MAX) and not Saved.level(Saved.LEVEL_MAX + 1) and not Saved.level(0, 1), "level limits")
	check(Saved.cut(3, 0, 5) == 3 and Saved.cut(HIGH, 0, 5) == 5, "a long timer is cut")
	check(Saved.cut(-1, 0, 5) == -1 and Saved.cut(1.5, 0, 5) == -1 and Saved.cut(1.0e30, 0, 5) == -1, "damage is not cut")
	for value in [10.0, 9007199254740992.0, 1.0e300]:
		var under: float = Large.below(value)
		check(under < value and under == floor(under), "below %s" % value)
	check(Large.below(10.0) == 9.0, "below ten is nine")

func _mine() -> void:
	var d := _state()
	var damage: int = UpgradeBalance.tracks.pickaxe.max + 15
	d.damage = damage
	_keeps(d, "pickaxe above the top", func(s): return s.mining.damage(), damage)
	d = _state()
	var health := Grid.health_for(1)
	d.nodes[0] = Large.to_text(health * 3)
	_cuts(d, "rock healthier than the floor allows", func(s): return s.mining.nodes()[0], health)
	d = _state()
	d.version = 6
	d.nodes = d.nodes.map(func(_text): return health * 3)
	_cuts(d, "older rock healthier than the floor allows", func(s): return s.mining.nodes()[0], health)
	d = _state()
	d.auto = true
	d.automation_unlocked = true
	d.auto_ticks = HIGH
	var early = _read(d)
	check(early != null and early.mining.auto_ticks() == MineBalance.strike_ticks - 1, "automatic swing timer cut")
	d = _state()
	d.respawn_ticks = HIGH
	early = _read(d)
	check(early != null and early.mining.respawn_ticks() == early.respawn_delay() - 1, "refill timer cut")
	d = _state()
	d.crit = {"rolls": "200", "dry": 150}
	_cuts(d, "critical misses", func(s): return s.mining.crit().rolls, 200)
	d = _state()
	var xp: int = PlayerLevel.total_for(PlayerLevel.MAX_LEVEL) + 5000
	d.xp = xp
	_cuts(d, "XP past the last level", func(s): return s.xp.total() >= xp and s.player_level() == PlayerLevel.MAX_LEVEL, true)
	d = _state()
	d.stats.best_floor = Grid.MAX_FLOOR + 4
	d.stats.best_level = PlayerLevel.MAX_LEVEL + 4
	_keeps(d, "best floor and level", func(s): return [s.stats.view({}).best_floor, s.stats.view({}).best_level], [Grid.MAX_FLOOR + 4, PlayerLevel.MAX_LEVEL + 4])

# Heirlooms bought near the most their Reforges paid, then every price changed.
func _reprice() -> void:
	var held := {"maul": 10, "compass": 10, "spring": 10, "ledger": 10}
	var cost: int = Heirlooms.spent(held)
	var d := _state()
	d.reforges = "2"
	d.temper = 3
	d.heirlooms = held
	d.erase("temper_paid") # Saved before the record was kept.
	var scale: int = PrestigeBalance.heirloom_price_scale
	var growth: int = PrestigeBalance.heirloom_level_growth
	var view := func(s): return [s.prestige.temper(), s.prestige.heirlooms(), s.prestige.paid()]
	PrestigeBalance.heirloom_price_scale = 2
	PrestigeBalance.heirloom_level_growth = 140
	_keeps(d, "dearer prices take nothing", view, [3, held, Heirlooms.spent(held)])
	d.temper_paid = cost
	_keeps(d, "a recorded price survives a rise", view, [3, held, cost])
	PrestigeBalance.heirloom_price_scale = scale
	PrestigeBalance.heirloom_level_growth = growth
	d.temper_paid = cost + 40
	_keeps(d, "cheaper prices refund the difference once", view, [43, held, cost])
	d.erase("temper_paid")
	_keeps(d, "an old save records today's prices", view, [3, held, cost])
	d.temper_paid = "lots"
	_keeps(d, "an unreadable record is replaced", view, [3, held, cost])
	d = _state()
	d.reforges = "2"
	d.temper = PrestigeBalance.bench.lessons.base * 3 + 5
	d.heirlooms = {}
	d.temper_paid = 0
	var s = _read(d)
	if s != null:
		var before: int = s.prestige.temper()
		check(s.prestige.take_temper(7) and s.prestige.paid() == 7 and s.prestige.temper() == before - 7, "a Bench buy is recorded")
	d = _state()
	d.temper = Rules.TEMPER_MAX + 9
	_cuts(d, "Temper past the cap is cut to it", func(s2): return s2.prestige.temper(), Rules.TEMPER_MAX)

func _forge_and_chests() -> void:
	var d := _state()
	d.batch[0] = "1"
	d.remaining = HIGH
	var early = _read(d)
	check(early != null and early.refinery.remaining() == ProgressionBalance.refine_ticks, "forge timer cut")
	_keeps(d, "forge still pays the batch", func(s): return s.refinery.stock()[0] + s.refinery.batch()[0], 1)
	d = _state()
	for id in UpgradeBalance.tracks:
		if d.levels.has(id) and id != "feeder":
			d.levels[id] = UpgradeBalance.tracks[id].max + 5
	var want := {}
	for id in Session.new().mining.levels():
		want[id] = UpgradeBalance.tracks[id].max + 5
	_keeps(d, "forge and drill levels above the top", func(s): return s.mining.levels(), want)
	# More caches and coffers opened than today's rock counts would give.
	d = _state()
	d.chests = {"rocks": "40", "caches": "10", "coffers": 9}
	_keeps(d, "opened chests", func(s): return [s.chests.count("caches"), s.chests.count("coffers")], [10, 9], false)
	_cuts(d, "no negative chests", func(s): return [s.chests.caches_ready(), s.chests.coffers_ready()], [0, 0])

func _skills_and_automata() -> void:
	var root := ""
	for id in SkillTree.SKILLS:
		if SkillTree.SKILLS[id].needs == "":
			root = id
			break
	var d := _state()
	d.tree = [root]
	_cuts(d, "skills that cost more than is earned are refunded", func(s): return s.skills.size(), 0)
	d = _state()
	var count: int = Swarm.MAX_COUNT + 2
	var worn: Array = []
	worn.resize(count)
	worn.fill("")
	d.automata = {"cogs": "0", "fraction": 0, "count": count, "power": AutomataBalance.tracks.power.max + 3, "speed": AutomataBalance.tracks.speed.max + 3, "reach": AutomataBalance.tracks.reach.max + 3, "shells": [], "worn": worn, "ticks": HIGH}
	var early = _read(d)
	check(early != null and early.automata.ticks() == AutomataBalance.swing_ticks - 1, "automaton timer cut")
	_keeps(d, "automatons above the top", func(s): return [s.automata.count(), s.automata.power(), s.automata.speed(), s.automata.reach(), s.automata.worn().size()],
		[count, AutomataBalance.tracks.power.max + 3, AutomataBalance.tracks.speed.max + 3, AutomataBalance.tracks.reach.max + 3, count])
	var loaded = _read(d)
	if loaded != null:
		check(loaded.automata.automaton_price() == -1, "no further automaton is sold")
		for id in AutomataBalance.tracks:
			check(loaded.automata.upgrade_price(id) == -1, "no further %s is sold" % id)

func _prestige() -> void:
	var first: String = Heirlooms.FIRST
	var great: String = PrestigeBalance.great_heirlooms.keys()[0]
	var d := _state()
	d.reforges = "500"
	d.temper = 500
	d.heirlooms = {first: PrestigeBalance.heirlooms[first].max + 3}
	d.great_heirlooms = {great: PrestigeBalance.great_heirlooms[great].max + 2}
	_keeps(d, "heirlooms above the top", func(s): return [s.prestige.heirlooms().get(first), s.prestige.great_heirlooms().get(great)],
		[PrestigeBalance.heirlooms[first].max + 3, PrestigeBalance.great_heirlooms[great].max + 2])
	d = _state()
	d.reforges = "500"
	d.temper = 500
	d.bench = {"levels": {"lessons": PrestigeBalance.bench.lessons.max + 5, "clockwork": 1}, "on": false, "floor": 99, "wait": 20, "since": "0"}
	_keeps(d, "bench levels above the top", func(s): return s.bench.level("lessons"), PrestigeBalance.bench.lessons.max + 5)
	_cuts(d, "automatic Reforge settings", func(s): return [s.bench.auto_floor(), s.bench.auto_wait()], [Bench.FLOOR_HIGH, 30])
	d.bench.wait = HIGH
	d.bench.floor = 1
	_cuts(d, "automatic Reforge settings past both ends", func(s): return [s.bench.auto_floor(), s.bench.auto_wait()], [Bench.floor_low(), Bench.WAITS[-1]])

func _bastion() -> void:
	var base := preload("res://simulation/world.gd").create_bastion()
	var tiers: int = base.MAX_TIER
	var best: Array = []
	for i in range(tiers + 2):
		best.append(3 + i)
	var d := _state()
	d.defense.best = best
	var workshop: int = base.workshop_max() + 4
	for stat in d.defense.workshop:
		d.defense.workshop[stat] = workshop
	_keeps(d, "tiers and workshop above the top", func(s): return [s.bastion.best().size(), s.bastion.best()[-1], s.bastion.workshop().bulwark], [tiers + 2, tiers + 4, workshop])
	d = _state()
	d.defense.best = [4, 2]
	_keeps(d, "fewer tiers than today", func(s): return [s.bastion.best().size(), s.bastion.best()[0], s.bastion.best()[1], s.bastion.best()[-1]], [base.OPEN_TIERS, 4, 2, 0])
	d = _state()
	d.defense.tier = 3
	_keeps(d, "a chosen tier that is locked now", func(s): return s.bastion.tier(), 3)
	# Marks and Bastion power are only read from a save that has them all.
	d = _state()
	d.power = MineBalance.power_max + 5
	_keeps(d, "defense power above the top", func(s): return s.bastion.power(), MineBalance.power_max + 5)

func _gathering() -> void:
	var d := _state()
	var hurt := Guardians.health(0) * 5
	d.guardians = {"beaten": 0, "dealt": Large.to_text(hurt), "fight": HIGH, "cooldown": HIGH, "swing": 0}
	_cuts(d, "guardian damage past its health", func(s): return s.guardians.dealt(), Large.below(Guardians.health(0)))
	var early = _read(d)
	check(early != null and early.guardians.fight() == GuardianBalance.fight_ticks and early.guardians.cooldown() == GuardianBalance.cooldown_ticks, "guardian timers cut")
	d = _state()
	var id: String = DropBalance.lode_upgrades.keys()[0]
	var top: int = DropBalance.lode_upgrades[id].max
	d.lodes = {"held": "7", "broken": d.lodes.broken, "dry": HIGH, "since_best": HIGH, "levels": {id: top + 4}}
	_keeps(d, "Lode upgrades above the top", func(s): return s.lodes.level(id), top + 4)
	_cuts(d, "Lode bad-luck counts", func(s): return [s.lodes.count("dry"), s.lodes.count("since_best")], [DropBalance.lode_find_limit - 1, DropBalance.lode_best_limit - 1])
	d = _state()
	d.kegs = {"stored": 50, "progress": 0, "thrown": "0"}
	_keeps(d, "more kegs than fit", func(s): return s.kegs.count("stored"), 50)
	d = _state()
	d.kegs = {"stored": 0, "progress": HIGH, "thrown": "0"}
	early = _read(d)
	check(early != null and early.kegs.count("progress") == early.kegs.refill_ticks(early.keg_effects()) - 1, "keg timer cut")
	d = _state()
	d.geodes = {"rolls": "1000", "dry": 999, "found": "100", "opened": "50", "since_best": 40}
	_keeps(d, "geode record", func(s): return [s.geodes.count("opened"), s.geodes.count("found")], [50, 100], false)
	_cuts(d, "geode bad-luck counts", func(s): return [s.geodes.count("dry"), s.geodes.count("since_best")], [DropBalance.geode_find_limit - 1, mini(40, DropBalance.geode_best_limit - 1)])
	d = _state()
	d.veins.since[1] = HIGH
	d.veins.dry[0] = HIGH
	d.veins.carved[0] = DropBalance.vein_carve_max + 4
	_keeps(d, "carvings above the top", func(s): return s.veins.value("carved",0), DropBalance.vein_carve_max + 4)
	_cuts(d, "vein bad-luck counts", func(s): return [s.veins.value("since",1), s.veins.value("dry",0)], [DropBalance.vein_forms[1].limit - 1, VeinContent.certain_within(0) - 1])

func _market_and_research() -> void:
	var gear: String = ProgressionBalance.market_gear.keys()[0]
	var d := _state()
	d.market = {"gold": "50", "gear": {gear: ProgressionBalance.market_gear[gear].max + 3}, "contracts": ProgressionBalance.contract_max + 7, "wanted": 0}
	_keeps(d, "gear and contracts above the top", func(s): return [s.market.state_view().gear.get(gear), s.market.state_view().contracts], [ProgressionBalance.market_gear[gear].max + 3, ProgressionBalance.contract_max + 7])
	var open: Array = []
	for project in Research.PROJECTS:
		if project.needs.is_empty():
			open.append(project.id)
	# More waiting than the queue holds today.
	var queue: Array = []
	var chain: Array = Research.PROJECTS.slice(0, Research.QUEUE_MAX + 2)
	for project in chain:
		queue.append([project.id, "0"])
	d = _state()
	d.research = {"done": [], "queue": queue, "progress": HIGH}
	var early = _read(d)
	check(early != null and early.research.state_view().queue.size() == queue.size(), "a long research queue is kept")
	check(early != null and early.research.state_view().progress == Research.ticks_for(chain[0].id) - 1, "research timer cut")
	_loads(d, "a long research queue")

func _ventures() -> void:
	var d := _state()
	var group: Dictionary = VentureContent.GROUPS[0]
	var item: Dictionary = group.items[0]
	d.ventures.owned = {item.id: item.max + 3}
	d.ventures.dry = {group.id: HIGH}
	_keeps(d, "a collectible above its top", func(s): return s.ventures.level(item.id), item.max + 3)
	_cuts(d, "collectible bad-luck count", func(s): return s.ventures.finds_view().dry.get(group.id), group.limit - 1)
	for growing in VentureContent.GROUPS:
		if growing.has("grows"):
			var one: Dictionary = growing.items[0]
			d = _state()
			d.ventures.owned = {one.id: 1}
			d.ventures.growth = {one.id: HIGH}
			var early = _read(d)
			check(early != null and early.ventures.finds_view().growth.get(one.id) == growing.grows.per - 1, "growth cut")
			break
	var rank: Dictionary = RankContent.RANKS[0]
	d = _state()
	d.ventures.ranks = {rank.id: rank.max + 6}
	_keeps(d, "a rank above its top", func(s): return s.ventures.ranks.level(rank.id), rank.max + 6)
	var work: Dictionary = {}
	var spell: Dictionary = {}
	var queued: Dictionary = {}
	for entry in JobContent.JOBS:
		if work.is_empty() and entry.kind == "work":
			work = entry
		if spell.is_empty() and entry.has("cool"):
			spell = entry
		if queued.is_empty() and entry.kind != "work" and entry.has("store"):
			queued = entry
	d = _state()
	d.ventures.jobs = {"left": {work.id: HIGH}, "ready": {queued.id: 500}, "queued": {queued.id: 50}, "runs": {}, "repeating": [], "cooling": {spell.id: HIGH}}
	_keeps(d, "finished and queued work above the top", func(s): return [s.ventures.jobs.state_view().ready.get(queued.id), s.ventures.jobs.state_view().queued.get(queued.id)], [500, 50], false)
	var loaded = _read(d)
	if loaded != null:
		var left: int = loaded.ventures.jobs.state_view().left.get(work.id, 0)
		check(left > 0 and left <= work.ticks * 3, "work timer cut: %d" % left)
		check(loaded.ventures.jobs.state_view().cooling.get(spell.id) == spell.cool, "cooldown cut")

func _goals() -> void:
	var trial: Dictionary = GoalContent.TRIALS[0]
	var track: Dictionary = GoalContent.MASTERY[0]
	var on: Dictionary = GoalContent.EVENTS[0]
	var d := _state()
	d.ventures.goals.run = {"id": trial.id, "rocks": HIGH, "left": HIGH}
	d.ventures.goals.steps = {track.id: track.steps.size() + 2}
	d.ventures.goals.progress = {on.id: HIGH}
	_keeps(d, "mastery steps above the top", func(s): return s.ventures.goals.state_view().steps.get(track.id), track.steps.size() + 2)
	var loaded = _read(d)
	if loaded != null:
		var run: Dictionary = loaded.ventures.goals.state_view().run
		check(run.get("rocks") == trial.rocks - 1 and run.get("left") == trial.minutes * 60 * 20, "trial counts cut: %s" % str(run))
		check(loaded.ventures.goals.state_view().progress.get(on.id) == on.target, "event progress cut")
		check(not loaded.ventures.goals.claim(loaded, "mastery:" + track.id), "no step past the last")

func _farm() -> void:
	var crop: Dictionary = FarmContent.CROPS[0]
	var pie: Dictionary = {}
	var meal: Dictionary = FarmContent.ITEMS[0]
	for entry in FarmContent.ITEMS:
		if entry.get("permanent", 0) > 0:
			pie = entry
	var queue: Array = []
	for i in range(6):
		queue.append({"id": meal.id, "left": HIGH, "cycle": 0, "tier": 0})
	var d := _state()
	d.ventures.farm.plots = [{"crop": crop.id, "left": HIGH}]
	d.ventures.farm.crops = {crop.id: FarmContent.CROP_LIMIT + 9}
	d.ventures.farm.held = {meal.id: FarmContent.ITEM_LIMIT + 9}
	d.ventures.farm.eaten = FarmContent.PERMANENT_CAP + 9
	d.ventures.farm.queue = queue
	d.ventures.farm.slots = {meal.slot: {"id": meal.id, "left": HIGH}}
	_keeps(d, "crops, food and pies above the top", func(s): return [s.ventures.farm.crop_held(crop.id), s.ventures.farm.item_held(meal.id), s.ventures.farm.state_view().eaten],
		[FarmContent.CROP_LIMIT + 9, FarmContent.ITEM_LIMIT + 9, FarmContent.PERMANENT_CAP + 9], false)
	var loaded = _read(d)
	if loaded == null:
		return
	var farm = loaded.ventures.farm
	check(farm.state_view().queue.size() == 6, "a long bench queue is kept")
	check(farm.state_view().queue.is_empty() or farm.state_view().queue[0].left == meal.craft, "bench timer cut")
	check(farm.state_view().plots[0].get("left") == crop.ticks * 100, "plot timer cut")
	check(farm.state_view().slots.get(meal.slot, {}).get("left") == 2 * meal.ticks, "meal timer cut")
	# Getting crops back must not trim what was above the limit.
	var crops_before := {}
	for name in meal.crops:
		crops_before[name] = farm.crop_held(name)
	farm.cancel(loaded, farm.state_view().queue.size() - 1)
	for name in meal.crops:
		check(farm.crop_held(name) >= crops_before[name], "cancelling keeps the crops held")
	if not pie.is_empty():
		d.ventures.farm.held = {pie.id: 1}
		d.ventures.farm.slots = {}
		d.deepest = pie.floor
		d.floor = 1
		loaded = _read(d)
		check(loaded.ventures.farm.use(loaded, pie.id, true), "the pie is eaten")
		check(loaded.ventures.farm.state_view().eaten == FarmContent.PERMANENT_CAP + 9, "eating keeps what pies left behind")

func _tactics() -> void:
	var card: String = TacticsContent.CARDS[0].id
	var d := _state()
	var presets: Array = d.tactics.presets.duplicate()
	presets.append(Tactics.blank())
	d.tactics.presets = presets
	d.tactics.cards = {card: TacticsContent.CARD_MAX + 2}
	d.tactics.seals = TacticsContent.RAID_SEALS + 5
	d.tactics.seal_waves = HIGH
	for group in TacticsContent.DROPS:
		d.tactics.dry[group] = HIGH
	_keeps(d, "cards, seals and presets above the top", func(s): return [s.tactics.cards().get(card), s.tactics.seals(), s.tactics.presets().size()],
		[TacticsContent.CARD_MAX + 2, TacticsContent.RAID_SEALS + 5, TacticsContent.PRESETS + 1])
	var loaded = _read(d)
	if loaded != null:
		check(loaded.tactics.seal_waves() == TacticsContent.RAID_WAVES - 1, "raid count cut")
		for group in TacticsContent.DROPS:
			check(loaded.tactics.dry()[group] == TacticsContent.DROPS[group].limit - 1, "%s bad-luck count cut" % group)

# Damage is refused as before.
func _damaged() -> void:
	for bad in [0, -1, 1.5, "9", Saved.LEVEL_MAX + 1, 1.0e30]:
		var d := _state()
		d.damage = bad
		check(_read(d) == null, "pickaxe %s is refused" % str(bad))
	var cases := {"remaining": -1, "auto_ticks": 1.5, "respawn_ticks": -1}
	for key in cases:
		var d := _state()
		d[key] = cases[key]
		check(_read(d) == null, "%s %s is refused" % [key, cases[key]])
	var d := _state()
	d.nodes[0] = "-5"
	check(_read(d) == null, "negative rock health is refused")
	d = _state()
	d.chests = {"rocks": "40", "caches": "41", "coffers": 0}
	check(_read(d) == null, "more caches than rocks is refused")
	d = _state()
	d.tree = ["no_such_skill"]
	check(_read(d) == null, "an unknown skill is refused")
	d = _state()
	d.automata.count = 2
	check(_read(d) == null, "shells that do not match the automatons are refused")
	d = _state()
	d.reforges = "1000000"
	d.heirlooms = {Heirlooms.FIRST: 100000}
	check(_read(d) == null, "an impossible heirloom level is refused")
	d = _state()
	d.defense.best = []
	check(_read(d) == null, "no tiers at all is refused")
	for bad in [0, 1.5, "3", Saved.LEVEL_MAX + 1]:
		d = _state()
		d.power = bad
		check(_read(d) == null, "defense power %s is refused" % str(bad))
	d = _state()
	d.defense.tier = 0
	check(_read(d) == null, "tier nothing is refused")
