extends SceneTree
# Pacing benchmark. A fixed policy plays the real rules through Game.act and
# Game.step, from a new game, with only what it earns. It measures an automated
# player, never a human one. Nothing is saved to disk.
#
#   godot --headless --path . --script res://tools/pacing.gd -- campaign [key=value ...]
#     policy=active|handoff|casual|bursts  seeds=77,1  hours=3  cycles=4  target=15  stall=300
#   Any mode also takes set=file.name:value,... to change balance numbers for the run.
#   godot --headless --path . --script res://tools/pacing.gd -- tiers
#   godot --headless --path . --script res://tools/pacing.gd -- depth [tiers=1,5,10] [levels=most] [hours=6]
#   godot --headless --path . --script res://tools/pacing.gd -- days [days= sessions= minutes= policy= target=101 stall=600 fast=1]; offline [minutes=20,60] [away=8]
#   godot --headless --path . --script res://tools/pacing.gd -- fastcheck [days=2 ...]
# fast=10 plays in blocks of 10 s: one decision, the block's taps, then the coarse
# engine of time away (a Bastion run's own ticks are still all played).
# fastcheck plays both ways and fails if an unlock differs by more than half.
#
# The same file runs against older builds: actions and fields they do not have are
# skipped, so before and after use one policy.
const World=preload("res://simulation/world.gd")
const CatchUp = preload("res://simulation/catch_up.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Game = preload("res://simulation/game.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Swing = preload("res://domains/mining/swing.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Materials = preload("res://content/materials.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const Overrides = preload("res://tools/overrides.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")

# think: seconds between decisions. taps: strikes a second before automatic mining,
# auto_taps: after it. every/burst: play only `burst` seconds out of each `every`.
const POLICIES: Dictionary = {
	"active": {"think": 1, "taps": 2, "auto_taps": 2},
	"handoff": {"think": 1, "taps": 2, "auto_taps": 0},
	"casual": {"think": 10, "taps": 1, "auto_taps": 0},
	"bursts": {"think": 5, "taps": 2, "auto_taps": 1, "every": 600, "burst": 120},
}
# Actions that count as a purchase or decision the player would notice.
const NOTICED: Array[String] = ["buy_upgrade", "upgrade_defense", "buy_automaton", "upgrade_automata", "buy_shell", "buy_skill", "start_research", "survey_vein", "carve_vein", "buy_gear", "fill_contract", "buy_lode_upgrade", "buy_bench", "raise_power", "unlock_heirloom", "upgrade_heirloom", "buy_great_heirloom", "buy_tier_heirloom", "reforge", "research_auto_mine", "challenge_guardian"]

var game
var s
var clock: int = 0
var noticed: Array[int] = []
var run_buys: int = 0
var defeated: int = 0
var last_reset: Dictionary = {}
var reforge_basis: String = "level"
# climb=1 (days): the player ends a run once it has opened a tier not tried yet.
var climb: bool = false
# ranks= (days): while a deep guardian and a rank fight both stand, 0 never presses
# the choice (the page's default: rank fights until rank 3, then the deep guardian),
# 1 switches between them after each win, 2 takes rank fights first, 3 takes the
# deep guardian first.
var ranks: int = 0
var top_tried: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var words := OS.get_cmdline_user_args()
	var mode: String = words[0] if words.size() > 0 else "campaign"
	var options := {}
	for word in words.slice(1):
		var pair := word.split("=")
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	if options.has("set"):
		var refused := Overrides.apply(options["set"])
		if refused != "":
			printerr("ERROR: " + refused)
			quit(1)
			return
	match mode:
		"campaign": _campaigns(options)
		"tiers": _tiers(options)
		"ladder": _ladder(options)
		"depth": _depth(options)
		"offline": _offline(options)
		"days": print(JSON.stringify(_days(options)))
		"fastcheck":
			quit(0 if _fastcheck(options) else 1)
			return
		_: print("unknown mode: " + mode)
	quit()

# --- the policy ---------------------------------------------------------------

func _begin(seed_value: int) -> void:
	s = Session.new()
	game = Game.new(s)
	clock = 0
	noticed = []
	run_buys = 0
	defeated = 0
	last_reset = {}
	held = 0
	top_tried = 0
	_act("seed_heirlooms", {"seed": seed_value})
	_act("set_guide_paused", {"on": true})

var held: int = 0 # Swing time not yet used, in hundredths.

func _act(id: String, args: Dictionary = {}) -> bool:
	if not Game.ACTIONS.has(id):
		return false
	var in_run: bool = id == "upgrade_defense" and s.bastion.has_method("has_active_run") and s.bastion.has_active_run()
	if not game.act(id, args).ok:
		return false
	if in_run:
		run_buys += 1
	elif NOTICED.has(id):
		noticed.append(clock)
	return true

func _ids(path: String, table: String) -> Array:
	var script = load(path)
	if script == null or not script.get_script_constant_map().has(table):
		# A moved or renamed table must not make the player quietly stop buying.
		push_error("No table %s in %s" % [table, path])
		return []
	var rows = script.get_script_constant_map()[table]
	return rows.keys() if rows is Dictionary else rows.map(func(row) -> Variant: return row.id)

# One round of decisions with everything that is open.
func _decide(target: int, stall: bool) -> void:
	if not _act("open_all"):
		for id in ["open_cache", "open_coffer", "open_geode"]:
			while _act(id):
				pass
	_prestige(target, stall)
	for id in _ids("res://domains/skills/skill_tree.gd", "SKILLS"):
		_act("buy_skill", {"id": id})
	if s.mining.damage() > 1 and s.automata.count() == 0:
		_act("buy_automaton")
	if not s.mining.automation_unlocked():
		if _act("research_auto_mine"):
			_act("set_auto_mine", {"on": true})
	_defend()
	for id in UpgradeBalance.tracks:
		if not _act("buy_upgrade", {"id": id, "limit": 1}) and UpgradeBalance.tracks[id].menu == "Workshop":
			_alloy_for(id)
	# Spare bars of the first tier become Bastion power.
	if s.refinery.stock()[0] >= 12 or (s.mining.damage() > 5 and s.refinery.stock()[0] >= 2):
		_act("raise_power")
	for id in AutomataBalance.tracks.keys():
		_act("upgrade_automata", {"id": id})
	if s.automata.count() > 0:
		_act("buy_automaton")
	for id in _ids("res://domains/research/research.gd", "PROJECTS"):
		if Unlocks.open(s, "research"):
			_act("start_research", {"id": id})
	if Unlocks.open(s, "veins"):
		for kind in range(14):
			_act("survey_vein", {"kind": kind})
			_act("carve_vein", {"kind": kind})
	if Unlocks.open(s, "market"):
		_trade()
	for id in DropBalance.lode_upgrades.keys():
		_act("buy_lode_upgrade", {"id": id})
	# Heirlooms first: the Bench takes what they leave.
	_spend_temper()
	if s.prestige.heirlooms().size() >= 2:
		for id in PrestigeBalance.bench.keys():
			_act("buy_bench", {"id": id})
	if ranks > 0 and s.guardians.choosing():
		_act("prefer_rank_fight", {"on": ranks == 2 or (ranks == 1 and s.guardians.wins() % 2 == 1)})
	_act("challenge_guardian")
	_act("throw_keg")
	_navigate()
	if s.refinery.room(s.mining.ores()) > 0:
		_act("refine_all")

func _defend() -> void:
	var active: bool = s.bastion.has_active_run() if s.bastion.has_method("has_active_run") else s.bastion.running()
	if not active:
		# Marks are saved for automatic mining first.
		if s.mining.automation_unlocked():
			_spend_defense()
		# The highest open tier, falling back after a run that got nowhere there.
		var wanted: int = s.bastion.unlocked_tier()
		var last: Dictionary = s.bastion.summary()
		if wanted > 1 and last.get("tier", 0) == wanted and last.get("cleared", 0) < 10:
			wanted -= 1
		_act("select_tier", {"tier": wanted})
		_act("start_run")
		top_tried = maxi(top_tried, wanted)
	elif climb and s.bastion.unlocked_tier() > top_tried:
		_act("retire_run")
	elif s.bastion.status() == "paused":
		_act("resume_run")
	_spend_defense()

# Buys the cheapest affordable level until nothing is affordable.
func _spend_defense() -> void:
	for round_number in range(200):
		var best := ""
		var price := 0
		for stat in s.bastion.STATS:
			if s.bastion.can_upgrade(stat):
				var now: bool = s.bastion.running()
				var cost: int = s.bastion.run_cost(stat) if now else s.bastion.workshop_cost(stat)
				if best == "" or cost < price:
					best = stat
					price = cost
		if best == "" or not _act("upgrade_defense", {"stat": best}):
			return

# Makes one alloy bar when a Workshop track is waiting for it.
func _alloy_for(id: String) -> void:
	var level: int = s.level(id)
	if level >= s.cap(id):
		return
	var price: Dictionary = Upgrades.cost(id, level)
	if price.item >= Materials.BARS and s.refinery.stock()[price.item] < price.amount:
		_act("make_alloy", {"alloy": price.item - Materials.BARS, "limit": 1})

# Sells a quarter of an ore that is piling up, then buys what the Gold allows.
func _trade() -> void:
	for tier in range(Materials.ORES.size()):
		if s.mining.ores()[tier] > 600:
			_act("sell_ore", {"tier": tier, "percent": 25})
	_act("fill_contract")
	for id in ProgressionBalance.market_gear.keys():
		_act("buy_gear", {"id": id})

func _spend_temper() -> void:
	if _act("unlock_heirloom"):
		return
	var cheapest := ""
	var price := 0
	for id in s.prestige.heirlooms():
		var cost: int = load("res://domains/prestige/heirlooms.gd").upgrade_price(s.prestige.heirlooms(), id)
		if cost >= 0 and (cheapest == "" or cost < price):
			cheapest = id
			price = cost
	# A later Heirloom is bought when it costs no more than that.
	var rules = load("res://domains/prestige/heirlooms.gd")
	var later := ""
	var later_price := -1
	for id in PrestigeBalance.tier_heirlooms:
		var cost: int = rules.tier_price(s.prestige.tier_heirlooms(), id)
		if cost >= 0 and s.guardians.rank() >= PrestigeBalance.heirloom_tiers[PrestigeBalance.tier_heirlooms[id].tier].gate_rank and (later == "" or cost < later_price):
			later = id
			later_price = cost
	if later != "" and (cheapest == "" or later_price <= price) and _act("buy_tier_heirloom", {"id": later}):
		# A player who owns the carving Heirloom switches it on.
		if s.prestige.auto_carve_interval() == 0 and _act("set_auto_carve", {"on": true}):
			pass
		if not s.prestige.auto_throw_on() and _act("set_auto_throw", {"on": true}):
			pass
		return
	# A Great Heirloom is bought when it costs no more than that.
	var great: Dictionary = PrestigeBalance.great_heirlooms
	if Game.ACTIONS.has("buy_great_heirloom"):
		var pick := ""
		for id in great:
			var cost: int = load("res://domains/prestige/heirlooms.gd").great_price(s.prestige.great_heirlooms(), id)
			if cost >= 0 and (pick == "" or cost < load("res://domains/prestige/heirlooms.gd").great_price(s.prestige.great_heirlooms(), pick)):
				pick = id
		if pick != "" and (cheapest == "" or load("res://domains/prestige/heirlooms.gd").great_price(s.prestige.great_heirlooms(), pick) <= price) and _act("buy_great_heirloom", {"id": pick}):
			return
	if cheapest != "":
		_act("upgrade_heirloom", {"id": cheapest})

# Reforges at the requested level (default) or explicit historical floor target.
# The stall fallback still requires the real level-based Reforge offer.
func _prestige(target: int, stall: bool) -> void:
	var offer: Dictionary = Reforge.preview(s)
	var progress: int = s.player_level() if reforge_basis=="level" else s.mining.deepest()
	if offer.available and (progress >= target or stall):
		var before := _snapshot()
		if _act("reforge", {"revision": offer.revision}):
			last_reset = {"before": before, "after": _snapshot(), "gain": offer.temper_gain}

# Farms the first floor of what the next pickaxe level needs, otherwise pushes.
func _navigate() -> void:
	var target: int = s.mining.deepest()
	var farm := false
	if s.mining.damage() < UpgradeBalance.tracks.pickaxe.max:
		var price: Dictionary = Upgrades.cost("pickaxe", s.mining.damage())
		var floor_needed: int = Materials.first_floor(price.item)
		if s.refinery.stock()[price.item] < price.amount and floor_needed <= s.mining.deepest():
			if s.mining.ores()[price.item] < price.amount * s.refinery.cost():
				target = floor_needed
				farm = true
	while s.mining.floor_number() > target:
		if not _act("previous_floor"):
			break
	while s.mining.floor_number() < target:
		if not _act("next_floor"):
			break
	if s.mining.repeating() != farm:
		_act("set_repeat", {"on": farm})

# `count` is swings a second while held, at the starting swing speed. The rocks
# lie as on a phone, five to a row, with no scatter.
func _tap(count: int) -> void:
	held += count * Swing.rate(s.level("swing"))
	var swings: int = held / MineBalance.swing_base_rate
	held %= MineBalance.swing_base_rate
	for hit in range(swings):
		for i in range(s.mining.nodes().size()):
			if s.mining.nodes()[i] > 0:
				var places: Array[Vector2] = []
				for other in range(s.mining.nodes().size()):
					places.append(Vector2(other % 5, other / 5))
				_act("wide_strike", {"index": i, "near": Swing.around(places, s.mining.nodes(), i, s.level("sweep"))})
				break

# What holds the dig back this second.
func _bottleneck() -> String:
	var guards = s.guardians
	if not guards.all_beaten() and guards.reached(s):
		if guards.pierce(s.strike_damage()) == 0:
			return "guardian armour"
		return "guardian fight"
	if s.mining.damage() >= UpgradeBalance.tracks.pickaxe.max:
		return "rocks"
	var price: Dictionary = Upgrades.cost("pickaxe", s.mining.damage())
	if s.refinery.stock()[price.item] >= price.amount:
		return "rocks"
	if Materials.first_floor(price.item) > s.mining.deepest():
		return "rocks"
	return "pickaxe materials"

# --- campaigns ----------------------------------------------------------------

static func _gaps(times: Array[int], from: int, to: int) -> Dictionary:
	var gaps: Array[int] = []
	var last := from
	for time in times:
		if time < from or time > to:
			continue
		if time > last:
			gaps.append(time - last)
		last = time
	if to > last:
		gaps.append(to - last)
	if gaps.is_empty():
		return {}
	gaps.sort()
	var count := 0
	for time in times:
		if time >= from and time <= to:
			count += 1
	return {"purchases": count, "median_gap": gaps[gaps.size() / 2], "p90_gap": gaps[mini(gaps.size() - 1, gaps.size() * 9 / 10)], "longest_gap": gaps[-1]}

func _campaigns(options: Dictionary) -> void:
	var names: PackedStringArray = str(options.get("policy", "active,handoff,casual,bursts")).split(",")
	var seeds: PackedStringArray = str(options.get("seeds", "77")).split(",")
	for name in names:
		for seed_text in seeds:
			var result := _campaign(name, seed_text.to_int(), options)
			if options.has("set"):
				result["set"] = options["set"]
			print(JSON.stringify(result))

func _campaign(name: String, seed_value: int, options: Dictionary) -> Dictionary:
	var policy: Dictionary = POLICIES[name]
	var limit: int = int(float(options.get("hours", "4")) * 3600)
	var wanted_cycles: int = int(options.get("cycles", "4"))
	var target: int = int(options.get("target", "15"))
	reforge_basis = str(options.get("basis", "level"))
	var stall_after: int = int(options.get("stall", "600"))
	_begin(seed_value)
	var milestones := {}
	var cycles: Array = []
	var held := {}
	var start := 0
	var reforges := 0
	var deepest := 1
	var deepest_at := 0
	var gate_at := -1
	var guardian_times: Array[int] = []
	var guardian_facts: Array = []
	var snapshots := {}
	while clock < limit and cycles.size() < wanted_cycles:
		clock += 1
		var playing: bool = not policy.has("every") or clock % int(policy.every) < int(policy.burst)
		if playing:
			var before_deepest: int = s.mining.deepest()
			var before_temper: int = Reforge.preview(s).temper_gain
			var before_best: int = s.bastion.best().max()
			var before_level: int = s.player_level()
			if clock % int(policy.think) == 0:
				_decide(target, clock - deepest_at >= stall_after)
			if s.prestige.reforges() > reforges:
				reforges = s.prestige.reforges()
				var length := clock - start
				var gain: int = last_reset.get("gain",before_temper)
				cycles.append({"cycle": cycles.size() + 1, "level": last_reset.get("before",{}).get("level",before_level), "ended_at": clock, "seconds": length, "deepest": before_deepest, "gate_level_after": gate_at, "temper": gain, "temper_per_minute": snappedf(gain * 60.0 / maxi(1, length), 0.01), "guardians": s.guardians.beaten(), "best_wave": before_best, "blocked_seconds": held, "reset": last_reset.duplicate(true)})
				held = {}
				start = clock
				deepest = 1
				deepest_at = clock
				gate_at = -1
			_tap(int(policy.auto_taps if s.mining.automation_unlocked() else policy.taps))
		game.step(20, 1)
		if s.mining.deepest() > deepest:
			deepest = s.mining.deepest()
			deepest_at = clock
		if gate_at < 0 and s.player_level() >= PrestigeBalance.gate_level:
			gate_at = clock - start
		var cause := _bottleneck()
		held[cause] = held.get(cause, 0) + 1
		_marks(milestones)
		while s.guardians.beaten() > defeated:
			defeated += 1
			guardian_times.append(clock)
			guardian_facts.append({"guardian": defeated, "at": clock, "level": s.player_level(), "strike": s.strike_damage(), "reforges": s.prestige.reforges()})
			_mark(milestones, "guardian %d" % defeated, true)
		for tier in range(1, s.bastion.unlocked_tier() + 1):
			_mark(milestones, "bastion tier %d" % tier, true)
		for minute in [15, 30, 60, 120, 180]:
			if clock == minute * 60:
				snapshots["%d min" % minute] = _snapshot()
	return {"mode": "campaign", "automated": true, "policy": name, "seed": seed_value, "reforge_target": target, "reforge_basis": reforge_basis, "seconds_played": clock, "milestones": milestones, "cycles": cycles, "guardian_times": guardian_times, "guardian_facts": guardian_facts, "first_15_min": _gaps(noticed, 0, mini(900, clock)), "first_60_min": _gaps(noticed, 0, mini(3600, clock)), "run_upgrades": run_buys, "snapshots": snapshots, "end": _snapshot(), "open_blocked_seconds": held}

func _marks(milestones: Dictionary) -> void:
	_mark(milestones, "first pickaxe upgrade", s.mining.damage() > 1)
	_mark(milestones, "first automaton", s.automata.count() > 0)
	_mark(milestones, "automatic mining", s.mining.automation_unlocked())
	_mark(milestones, "first reforge", s.prestige.reforges() > 0)
	_mark(milestones, "first heirloom", not s.prestige.heirlooms().is_empty())
	_mark(milestones, "reforge available", Reforge.preview(s).available)
	for id in ["automatons", "skills", "veins", "research", "market", "lodes", "reforge"]:
		_mark(milestones, "opens " + id, Unlocks.open(s, id))
	for floor_number in [3, 6, 9, 12, 15, 21, 30]:
		_mark(milestones, "floor %d" % floor_number, s.mining.deepest() >= floor_number)

func _mark(milestones: Dictionary, id: String, reached: bool) -> void:
	if reached and not milestones.has(id):
		milestones[id] = clock

func _snapshot() -> Dictionary:
	var great: Variant = s.prestige.great_heirlooms()
	var out := {"deepest": s.mining.deepest(), "best_floor": s.best_floor(), "pickaxe": s.mining.damage(), "strike": s.strike_damage(), "level": s.player_level(), "automatons": s.automata.count(), "guardians": s.guardians.beaten(), "guardian_rank": s.guardians.rank(), "tier_heirlooms": s.prestige.tier_heirlooms(), "reforges": s.prestige.reforges(), "temper": s.prestige.temper(), "heirlooms": s.prestige.heirlooms().duplicate(), "marks": s.bastion.marks(), "bastion_best": s.bastion.best().duplicate(), "bastion_tier": s.bastion.unlocked_tier(), "power": s.bastion.power(), "workshop": s.bastion.workshop().duplicate(), "research": s.research.state_view().done.size(), "great": great.duplicate() if great is Dictionary else great, "crew_levels": {"power": s.automata.power(), "speed": s.automata.speed(), "reach": s.automata.reach()}, "mining_levels": s.mining.levels().duplicate(), "cogs": s.automata.cogs(), "skills": s.skills.owned(), "bench": s.bench.levels().duplicate(), "damage_at_pickaxe_1": s.strike_damage_at(1) if s.has_method("strike_damage_at") else null, "damage_at_pickaxe_40": s.strike_damage_at(40) if s.has_method("strike_damage_at") else null}
	return out

# --- Bastion tiers ------------------------------------------------------------

# A fresh Bastion with every permanent stat at `workshop` levels and this power.
# In-run levels are bought with the Charge the run earns, cheapest first.
func _bastion_run(tier: int, workshop: int, power: int, ward: int, until_wave: int, build: String) -> Dictionary:
	var b = World.create_bastion()
	b.restore_wallet({"marks":str(b.marks()),"power":power})
	b.configure_ward(ward)
	var levels:Dictionary=b.workshop()
	for stat in b.STATS:levels[stat]=workshop
	b.restore_defense({"tier":tier,"workshop":levels,"best":b.best()})
	if build != "" and b.has_method("equip_build"):
		b.equip_build(build)
	b.start(77, 0)
	var seconds := 0
	while b.running() and seconds < 7200 and b.best()[tier - 1] < until_wave:
		for round_number in range(100):
			var best := ""
			var price := 0
			for stat in b.STATS:
				if b.can_upgrade(stat) and (best == "" or b.run_cost(stat) < price):
					best = stat
					price = b.run_cost(stat)
			if best == "":
				break
			b.upgrade(best)
		b.advance(20)
		seconds += 1
	return {"cleared": b.best()[tier - 1], "seconds": seconds, "marks": b.run_marks(), "kills": b.kills()}

# For each tier and milestone wave: the least permanent level that gets there.
func _tiers(options: Dictionary) -> void:
	var probe = World.create_bastion()
	var most: int = probe.workshop_max() if probe.has_method("workshop_max") else probe.WORKSHOP_MAX
	var power: int = int(options.get("power", MineBalance.power_max))
	var ward := int(options.get("ward", "3"))
	var builds: Array = [""]
	var script: Script = load("res://domains/bastion/prototype.gd")
	var table: Dictionary = script.get_script_constant_map().get("BUILDS", {})
	if not table.is_empty():
		builds = [""] + table.keys() # An empty loadout first.
	for build in builds:
		for tier in range(1, Bastion.MAX_TIER + 1):
			if probe.has_method("workshop_max_for"):
				most = probe.workshop_max_for(tier)
			var row := {"mode": "tier", "automated": true, "build": build, "tier": tier, "power": power, "ward": ward, "most_workshop": most}
			for wave in [10, 25, 50]:
				var full := _bastion_run(tier, most, power, ward, wave, build)
				if full.cleared < wave:
					row["wave %d" % wave] = {"reached": false, "best_wave": full.cleared}
					continue
				var low := 0
				var high := most
				var found := full
				while low < high:
					var middle := (low + high) / 2
					var result := _bastion_run(tier, middle, power, ward, wave, build)
					if result.cleared >= wave:
						high = middle
						found = result
					else:
						low = middle + 1
				row["wave %d" % wave] = {"reached": true, "least_workshop": high, "seconds": found.seconds, "marks": found.marks}
			print(JSON.stringify(row))

# From a new Bastion, paid for by nothing but the Marks its own runs earn: run the
# highest open tier until the wall, then spend on the cheapest workshop level.
# rank= is the guardian rank that sets how many tiers are open (0 keeps ten).
func _ladder(options: Dictionary) -> void:
	var b = World.create_bastion()
	b.configure_rank(int(options.get("rank", "0")))
	var top: int = b.open_tiers() - 1
	b.restore_wallet({"marks":str(b.marks()),"power":int(options.get("power","1"))})
	var runs := 0
	var seconds := 0
	var opened := 1
	while runs < int(options.get("runs", "600")):
		runs += 1
		b.select_tier(b.unlocked_tier())
		b.start(77, 0)
		var ticks := 0
		while b.running() and ticks < 7200 and b.best()[b.tier() - 1] < 50:
			_cheapest(b)
			b.advance(20)
			ticks += 1
		seconds += ticks
		b.retire()
		_cheapest(b)
		if b.unlocked_tier() > opened or b.best()[top] >= 25:
			opened = b.unlocked_tier()
			print(JSON.stringify({"mode": "ladder", "automated": true, "run": runs, "combat_seconds": seconds, "tier_open": opened, "best": b.best(), "workshop": b.workshop()["force"], "marks": b.marks()}))
			if b.best()[top] >= 25:
				return
	print(JSON.stringify({"mode": "ladder", "automated": true, "run": runs, "combat_seconds": seconds, "tier_open": opened, "best": b.best(), "stopped": true}))

# Buys the cheapest affordable level until nothing more can be paid for.
func _cheapest(b) -> void:
	for round_number in range(200):
		var best := ""
		var price := 0
		for stat in b.STATS:
			if not b.can_upgrade(stat):
				continue
			var cost: int = b.run_cost(stat) if b.has_active_run() else b.workshop_cost(stat)
			if best == "" or cost < price:
				best = stat
				price = cost
		if best == "":
			return
		b.upgrade(best)

# How deep one run goes and how long it lasts (seconds at speed 1) when it is
# fought to the end: every permanent stat at `levels` ("most" is the tier's cap,
# "most-N" below it), Charge spent cheapest first. `force+1` is the same run with
# one more Force level, so the gap shows the waves one workshop level buys.
func _depth(options: Dictionary) -> void:
	var probe = World.create_bastion()
	var power: int = int(options.get("power", MineBalance.power_max))
	var ward := int(options.get("ward", "3"))
	var cap: int = int(float(options.get("hours", "6")) * 3600)
	for text in str(options.get("tiers", "1,3,5,10")).split(","):
		var tier := text.to_int()
		var most: int = probe.workshop_max_for(tier)
		for spec in str(options.get("levels", "most,most-10")).split(","):
			var level := most - (spec.substr(5).to_int() if spec.begins_with("most-") else 0) if spec.begins_with("most") else spec.to_int()
			var row := {"mode": "depth", "automated": true, "rules": Bastion.RULES, "tier": tier, "workshop": level, "power": power, "ward": ward}
			for extra in [0, 1]:
				var b = World.create_bastion()
				b.restore_wallet({"marks":str(b.marks()),"power":power})
				b.configure_ward(ward)
				var levels: Dictionary = b.workshop()
				for stat in b.STATS:levels[stat]=level
				levels["force"] = level + extra
				b.restore_defense({"tier":tier,"workshop":levels,"best":b.best()})
				b.start(77, 0)
				var seconds := 0
				while b.running() and seconds < cap:
					_cheapest(b)
					b.advance(20)
					seconds += 1
				row["force+1" if extra else "run"] = {"waves": b.best()[tier - 1], "seconds": seconds, "minutes": snappedf(seconds / 60.0, 0.1), "marks": b.run_marks(), "ended": "cap" if b.running() else "defeat"}
			print(JSON.stringify(row))

# --- real days ----------------------------------------------------------------

# Each target is [unit, value]: hours of play, or the calendar day (1 is the first).
# These are the unlocks that give something new to do.
const CALENDAR := {
	"opens supplies": ["hours", 1], "opens exploration": ["hours", 1], "opens research": ["hours", 1], "opens market": ["hours", 1],
	"first reforge": ["hours", 2], "opens arcanum": ["hours", 2], "opens veins": ["hours", 2],
	"first heirloom": ["day", 1], "opens lodes": ["day", 1], "opens tactics": ["day", 1], "guardian 7": ["day", 1],
	"guardian 8": ["day", 3], "guardian 10": ["day", 5],
	# Rank 1 is won with the tenth guardian, so it has no row of its own.
	"guardian rank 2": ["day", 10], "tier heirloom": ["day", 10], "guardian rank 3": ["day", 15],
	"guardian rank 4": ["day", 20], "guardian rank 5": ["day", 25], "guardian rank 6": ["day", 30],
	# Tiers past ten open with guardian ranks, two per rank.
	"bastion tier 11": ["day", 7], "bastion tier 15": ["day", 21], "bastion tier 20": ["day", 30],
}
const SCREENS := ["supplies", "exploration", "cultivation", "provisions", "arcanum", "research", "market", "veins", "lodes", "tactics", "challenges", "mastery", "collections", "companions"]

# `per_day` sessions of `minutes` each, evenly spread, with the time between them
# caught up as time away. Options: days, sessions, minutes, policy, seed, target, climb, ranks.
func _days(options: Dictionary) -> Dictionary:
	var days: int = int(options.get("days", "30"))
	var per_day: int = maxi(1, int(options.get("sessions", "3")))
	var length: int = int(float(options.get("minutes", "20")) * 60)
	var name: String = str(options.get("policy", "casual"))
	var policy: Dictionary = POLICIES[name]
	# A person pushes until the run stops moving, then Reforges: by default no new
	# floor, level, guardian or rank for `stall` seconds of play. target= forces an
	# earlier Reforge at that level, as the campaign mode does.
	var target: int = int(options.get("target", "101"))
	var stall_after: int = int(options.get("stall", "600"))
	climb = str(options.get("climb", "0")) == "1"
	ranks = int(options.get("ranks", "0"))
	reforge_basis = str(options.get("basis", "level"))
	_begin(int(options.get("seed", "77")))
	var milestones := {}
	var when := {}
	var ends: Array = []
	var deepest := 1
	var deepest_at := 0
	var reforges := 0
	var saved_at := 0
	var codec := Save.new()
	var block: int = maxi(0, int(options.get("fast", "0")))
	for day in range(days):
		for number in range(per_day):
			var wall: int = day * 86400 + number * (86400 / per_day)
			if wall > 0:
				var text: String = codec.encode(s, saved_at)
				codec = Save.new()
				s = codec.decode(text).session
				game = Game.new(s)
				codec.catch_up(s, saved_at, wall)
			var engine := {}
			var played := 0
			while played < length:
				var seconds: int = mini(maxi(1, block), length - played)
				played += seconds
				clock += seconds
				if block > 0 or clock % int(policy.think) == 0:
					_decide(target, clock - deepest_at >= stall_after)
				if s.prestige.reforges() > reforges:
					reforges = s.prestige.reforges()
					deepest = 0
					deepest_at = clock
				_tap(seconds * int(policy.auto_taps if s.mining.automation_unlocked() else policy.taps))
				if block == 0:
					game.step(20, 1)
				else:
					_coarse(seconds * 20, engine)
				var moved: int = s.mining.deepest() * 1000000 + s.player_level() * 1000 + s.guardians.beaten() * 10 + s.guardians.rank()
				if moved > deepest:
					deepest = moved
					deepest_at = clock
				if block > 0 or clock % 10 == 0:
					_marks(milestones)
					for screen in SCREENS:
						_mark(milestones, "opens " + screen, Unlocks.open(s, screen))
					for i in range(1, s.guardians.beaten() + 1):
						_mark(milestones, "guardian %d" % i, true)
					for rank in range(1, s.guardians.rank() + 1):
						_mark(milestones, "guardian rank %d" % rank, true)
					for tier in range(1, s.bastion.unlocked_tier() + 1):
						_mark(milestones, "bastion tier %d" % tier, true)
					_mark(milestones, "tier heirloom", not s.prestige.tier_heirlooms().is_empty())
					for id in milestones:
						if not when.has(id):
							when[id] = {"day": day + 1, "session": number + 1, "hours": snappedf(clock / 3600.0, 0.01)}
			saved_at = wall + length
		# Temper held at the end of a day, against what the last Reforge paid: a
		# large ratio means nothing is left worth buying.
		var paid: int = int(last_reset.get("gain", 0))
		ends.append({"day": day + 1, "idle_temper_reforges": snappedf(s.prestige.temper() / float(maxi(1, paid)), 0.1), "level": s.player_level(), "guardians": s.guardians.beaten(), "rank": s.guardians.rank(), "temper": s.prestige.temper(), "reforges": s.prestige.reforges(), "bastion_tier": s.bastion.unlocked_tier(), "unlock_points": int(World.unlock_points(s).owned)})
		if not options.has("quiet"):
			print(JSON.stringify({"mode": "days", "end_of": ends[-1]}))
	var rows: Array = []
	var starred: Array[int] = []
	for id in CALENDAR:
		var goal: Array = CALENDAR[id]
		var row := {"unlock": id, "unit": goal[0], "target": goal[1], "reached": null, "within": false}
		if when.has(id):
			row.reached = when[id][goal[0]]
			# Early is also a miss: within half of the target either way. Day and hour
			# targets of the first row only have to be reached in time.
			var early: bool = goal[1] > 2 and row.reached < goal[1] * 0.5
			row.within = row.reached <= goal[1] * 1.5 and not early
			starred.append(when[id].day)
		rows.append(row)
	starred.sort()
	var gap := 0
	var last := 1
	for day in starred:
		if day <= mini(28, days):
			gap = maxi(gap, day - last)
			last = day
	gap = maxi(gap, mini(28, days) - last)
	return {"mode": "days", "automated": true, "fast": block, "policy": name, "days": days, "sessions": per_day, "session_minutes": length / 60.0, "rows": rows, "longest_gap_days": gap, "unlocks": when, "end": ends[-1] if not ends.is_empty() else {}}

func _coarse(ticks: int, engine: Dictionary) -> void:
	# A Bastion run is not part of the coarse engine: its ticks are all played, and
	# the rest of the session is worked out beside it.
	for tick in range(ticks):
		if not s.bastion.running():
			break
		s.advance_bastion_tick(1)
	CatchUp.advance(World, s, ticks, ticks, engine)

# The fast run is only worth using while it agrees with the detailed one: every
# unlock reached by either must be reached by both, within half of the played time.
# Unlocks near the very start are given ten minutes of slack, as one block is long
# against them.
func _fastcheck(options: Dictionary) -> bool:
	var days: Dictionary = options.duplicate()
	days.merge({"days": "2", "quiet": "1"})
	var took := {}
	var found := {}
	for kind in ["detailed", "fast"]:
		days["fast"] = "0" if kind == "detailed" else str(options.get("fast", "10"))
		var from := Time.get_ticks_msec()
		found[kind] = _days(days)
		took[kind] = snappedf((Time.get_ticks_msec() - from) / 1000.0, 0.1)
	var slow: Dictionary = found.detailed.unlocks
	var quick: Dictionary = found.fast.unlocks
	var apart: Array = []
	var compared := 0
	# An unlock one run has and the other lacks only counts against the fast run when the
	# other run had time to reach it within half again of the first one's time.
	var played: float = float(found.detailed.days) * float(found.detailed.sessions) * float(found.detailed.session_minutes) / 60.0
	for id in slow.keys() + quick.keys().filter(func(key) -> bool: return not slow.has(key)):
		compared += 1
		if not slow.has(id) or not quick.has(id):
			var seen: float = (slow[id] if slow.has(id) else quick[id]).hours
			if seen * 1.5 > played:
				continue
			apart.append({"unlock": id, "detailed": slow.get(id), "fast": quick.get(id)})
			continue
		var a: float = slow[id].hours
		var b: float = quick[id].hours
		if absf(a - b) > maxf(a * 0.5, 0.17):
			apart.append({"unlock": id, "detailed": a, "fast": b})
	print(JSON.stringify({"mode": "fastcheck", "passed": apart.is_empty(), "compared": compared, "apart": apart, "seconds": took, "end": {"detailed": found.detailed.end, "fast": found.fast.end}}))
	return apart.is_empty()

# --- time away ----------------------------------------------------------------

func _offline(options: Dictionary) -> void:
	var away: int = int(float(options.get("away", "8")) * 3600)
	for text in str(options.get("minutes", "20,60")).split(","):
		var played := text.to_int()
		_campaign("handoff", 77, {"hours": str(played / 60.0), "cycles": "99"})
		var codec := Save.new()
		var loaded = codec.decode(codec.encode(s, 0)).session
		var before := _holdings(loaded)
		var started := Time.get_ticks_msec()
		var counted: int = codec.catch_up(loaded, 1000, 1000 + away)
		var took := Time.get_ticks_msec() - started
		var after := _holdings(loaded)
		s = loaded
		game = Game.new(s)
		noticed = []
		_decide(99, false)
		for round_number in range(60):
			var had := noticed.size()
			_decide(99, false)
			if noticed.size() == had:
				break
		print(JSON.stringify({"mode": "offline", "automated": true, "played_minutes": played, "away_seconds": away, "credited_seconds": counted, "offline_percent": ProgressionBalance.offline_percent, "catch_up_ms": took, "before": before, "after": after, "purchases_on_return": noticed.size()}))

func _holdings(state) -> Dictionary:
	var ore := 0
	for amount in state.mining.ores():
		ore += amount
	var bars := 0
	for amount in state.refinery.stock():
		bars += amount
	return {"ore": ore, "bars": bars, "cogs": state.automata.cogs(), "xp": state.xp.total(), "deepest": state.mining.deepest(), "marks": state.bastion.marks(), "wave": state.bastion.wave()}
