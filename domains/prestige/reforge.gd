extends RefCounted
# Reforge, the first prestige layer: restart the dig for Temper, which buys
# Heirlooms. Temper itself gives no bonus. The numbers are in
# content/balance/prestige.gd.
const Grid = preload("res://domains/mining/grid.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Market = preload("res://domains/market/market.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const TEMPER_MAX: int = 1000000 # Most unspent Temper.
const COUNT_MAX: int = 1000000000

# Every session field is named in exactly one list, and tests/reforge.gd fails
# when a new field is in none, so nothing is reset or kept by accident.
const RESET: Dictionary = {
	"session": ["mining", "refinery", "damage", "respawn_ticks", "auto_ticks", "xp", "market"],
	"levels": ["drill", "swing", "sweep", "aim", "impact", "prospect", "study", "grease", "salvage"],
}
const KEPT: Dictionary = {
	"session": ["guide", "levels", "crit", "auto_enabled", "automation_unlocked", "chests", "geodes", "research", "bastion", "temper", "heirlooms", "great_heirlooms", "heirloom_seed", "reforges", "skills", "automata", "guardians", "lodes", "kegs", "veins", "bench", "access", "fresh", "sim_ticks", "offline_ticks", "pins", "stats", "ventures", "tactics"],
	"levels": ["edge", "seams", "bellows"],
}
const RESET_TEXT: Array[String] = ["Floor and deepest floor", "All ore, bars and alloys, and the running batch", "Player level and XP", "All Upgrades and Field kit levels", "Gold, market gear and filled contracts", "Repeat floor, which is switched off"]
const CREW_KEPT := "Automatons, Cogs, their upgrades and shells"
const KEPT_TEXT: Array[String] = ["Temper, your Heirlooms and Great Heirlooms", "Workshop levels", "Sigils, chests, skills and research", "Geodes, critical hits and their bad-luck counts", CREW_KEPT, "Automatic mining", "Bastion progress and Marks", "Beaten guardians and damage on the next", "Lode, its upgrades and stored blast kegs", "Veins, their surveys and carvings", "Bench upgrades and automatic Reforge settings", "Collections, shards and bad-luck counts", "Plots, crops and their upgrades, provisions and what is working", "Trial, mastery and goal rewards, tasks, events and records", "Bastion tactics, modules, research and presets", "Statistics"]

# What this Reforge resets and keeps, in words. Both follow the balance settings.
static func reset_text() -> Array[String]:
	var text := RESET_TEXT.duplicate()
	if AutomataBalance.levels_reset_on_reforge:
		text.append("Automaton Power, Speed and Reach levels")
	return text

static func kept_text() -> Array[String]:
	var text := KEPT_TEXT.duplicate()
	if AutomataBalance.levels_reset_on_reforge:
		text[text.find(CREW_KEPT)] = "Automatons, Cogs and shells"
	return text

# Current player level drives pay. The anchor sets the slope, not a cap;
# higher levels continue to pay more without depending on the mine's floor limit.
static func base_gain(player_level: int, first: bool = false) -> int:
	var gate := PrestigeBalance.gate_level
	if player_level < gate:
		return 0
	var low := PrestigeBalance.first_gate_pay if first else PrestigeBalance.gate_pay
	var high := PrestigeBalance.first_full_pay if first else PrestigeBalance.full_pay
	return low + (mini(player_level, PlayerLevel.MAX_LEVEL) - gate) * (high - low) / maxi(1, PrestigeBalance.pay_anchor_level - gate)

# Maximum legal saved level, including older ownership above today's XP cap.
static func most_base_pay() -> int:
	return maxi(base_gain(PlayerLevel.MAX_LEVEL), base_gain(PlayerLevel.MAX_LEVEL, true))

# What the Quench Stone and the Colossus Anvil add, as a percentage.
static func bonus_percent(heirlooms: Dictionary, great: Dictionary) -> int:
	return Heirlooms.bonus(heirlooms, "quench") + Heirlooms.great_bonus(great, "anvil")

# With those added, rounded up so every level of them pays something.
static func temper_for(player_level: int, heirlooms: Dictionary, great: Dictionary = {}, first: bool = false) -> int:
	return _with_bonus(base_gain(player_level, first), bonus_percent(heirlooms, great))

static func _with_bonus(pay: int, percent: int) -> int:
	return (pay * (100 + percent) + 99) / 100

# The most one Reforge can ever pay.
static func most_per_reforge() -> int:
	return _with_bonus(most_base_pay(), bonus_percent({"quench": PrestigeBalance.heirlooms.quench.max}, {"anvil": PrestigeBalance.great_heirlooms.anvil.max}))

static func defense_ready(s) -> bool:
	return s.reforges > 0 or s.bastion.best[0] >= 1

# Changes whenever what a Reforge would pay changes. Held amounts are left out:
# mining keeps adding to them while the player reads the preview.
static func revision(s) -> String:
	return "%d:%d:%d:%d:%d" % [int(defense_ready(s)), s.reforges, s.player_level(), temper_for(s.player_level(), s.heirlooms, s.great_heirlooms, s.reforges == 0), s.temper]

# The first higher player level that pays more, or 0 at the legal level maximum.
static func next_level(player_level: int, heirlooms: Dictionary, great: Dictionary, first: bool = false) -> int:
	var gate := PrestigeBalance.gate_level
	var now := temper_for(maxi(player_level, gate), heirlooms, great, first)
	for at_level in range(maxi(player_level, gate) + 1, PlayerLevel.MAX_LEVEL + 1):
		if temper_for(at_level, heirlooms, great, first) > now:
			return at_level
	return 0

# Every purchase that `held` Temper would pay for, each on its own.
static func affordable(s, held: int) -> Array[String]:
	var out: Array[String] = []
	var price := Heirlooms.unlock_price(s.heirlooms)
	if price >= 0 and price <= held:
		if s.heirlooms.is_empty():
			out.append("Unlock %s, %s (%d Temper)" % [PrestigeBalance.heirlooms[Heirlooms.FIRST].title, Heirlooms.effect(Heirlooms.FIRST, 1), price])
		else:
			out.append("Unlock one of the %d locked Heirlooms, picked at random (%d Temper)" % [Heirlooms.locked(s.heirlooms).size(), price])
	if Ladder.has(s, Heirlooms.GREAT_GATE):
		for id in PrestigeBalance.great_heirlooms:
			var level := Heirlooms.level(s.great_heirlooms, id)
			price = Heirlooms.great_price(s.great_heirlooms, id)
			if price >= 0 and price <= held:
				out.append("%s level %d, %s (%d Temper)" % [PrestigeBalance.great_heirlooms[id].title, level + 1, Heirlooms.effect(id, level + 1), price])
	for id in s.heirlooms:
		price = Heirlooms.upgrade_price(s.heirlooms, id)
		if price >= 0 and price <= held:
			var level := Heirlooms.level(s.heirlooms, id)
			out.append("%s level %d, %s (%d Temper)" % [PrestigeBalance.heirlooms[id].title, level + 1, Heirlooms.effect(id, level + 1), price])
	for id in PrestigeBalance.bench:
		price = s.bench.price(id)
		if price >= 0 and price <= held and Ladder.has(s, "bench." + id):
			out.append("Bench: %s, %s (%d Temper)" % [PrestigeBalance.bench[id].title, Bench.effect(id, s.bench.level(id) + 1), price])
	return out

# What this dig holds right now that a Reforge takes away.
static func losses(s) -> String:
	var ore := 0
	for amount in s.mining.ores:
		ore += amount
	var bars := 0
	for amount in s.refinery.stock:
		bars += amount
	var levels := 0
	for id in RESET.levels:
		levels += s.levels[id]
	var text := "Right now: deepest floor %d back to 1, player level %d back to 1, pickaxe damage %d back to %d, %d ore, %d bars and alloys, %d Gold, %d Upgrade and Field kit levels." % [s.mining.deepest, s.player_level(), s.damage, 1 + s.bench.bonus("edge"), ore, bars, s.market.gold, levels]
	if AutomataBalance.levels_reset_on_reforge:
		text += " Also %d automaton upgrade levels." % (s.automata.power + s.automata.speed + s.automata.reach)
	return text

# Reads the session and changes nothing.
static func preview(s) -> Dictionary:
	var first: bool = s.reforges == 0
	var gain := mini(temper_for(s.player_level(), s.heirlooms, s.great_heirlooms, first), TEMPER_MAX - s.temper)
	var higher := next_level(s.player_level(), s.heirlooms, s.great_heirlooms, first)
	return {
		"revision": revision(s),
		"available": defense_ready(s) and gain > 0 and s.reforges < COUNT_MAX,
		"temper_gain": gain,
		"temper_after": s.temper + gain,
		"level_pay": base_gain(s.player_level(), first),
		"bonus_percent": bonus_percent(s.heirlooms, s.great_heirlooms),
		"next_level": higher,
		"next_gain": temper_for(higher, s.heirlooms, s.great_heirlooms, first),
		"buys": affordable(s, s.temper + gain),
		"losing": losses(s),
		"reset": reset_text(),
		"kept": kept_text(),
	}

# Whether automatic Reforge, if the player switched it on, should happen now.
static func due(s) -> bool:
	return s.bench.due(s.sim_ticks, s.player_level()) and preview(s).available

# All or nothing, and only for the preview the player saw.
static func apply(s, seen: String) -> bool:
	var offer := preview(s)
	if not offer.available or offer.revision != seen:
		return false
	s.temper = offer.temper_after
	s.reforges += 1
	s.stats.best_floor = s.best_floor()
	s.stats.best_level = s.best_level()
	s.stats.record_reforge(s, offer.temper_gain)
	s.ventures.goals.record_reforge(s, offer.temper_gain)
	s.mining = Grid.new()
	s.refinery = Refinery.new()
	s.market = Market.new()
	s.damage = 1 + s.bench.bonus("edge")
	s.bench.since = s.sim_ticks
	s.guardians.stop()
	s.xp = 0
	s.respawn_ticks = 0
	s.automata.reset_work() # The rocks they pointed at are gone.
	if AutomataBalance.levels_reset_on_reforge:
		s.automata.reset_levels()
	s.auto_ticks = 0
	for id in RESET.levels:
		s.levels[id] = 0
	s.apply_bonuses() # Rebuilds the values derived from what was kept.
	return true
