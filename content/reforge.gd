extends RefCounted
# Reforge, the first prestige layer: restart the dig for Temper, which buys
# Heirlooms. Temper itself gives no bonus. The numbers are in
# content/balance/prestige.gd.
const PlayerLevel = preload("res://content/level.gd")
const Heirlooms = preload("res://content/heirlooms.gd")
const Bench = preload("res://content/bench.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const TEMPER_MAX: int = 1000000000000 # Most unspent Temper. Below Saved.HELD_MAX, so more is cut and not refused.
const POINT: int = 1000000 # Fixed point for the doubling curve.
const COUNT_MAX: int = 1000000000

# Every session field is named in exactly one list, and tests/reforge.gd fails
# when a new field is in none, so nothing is reset or kept by accident.
const RESET: Dictionary = {
	"session": ["mining", "refinery", "xp", "market"],
	"levels": ["drill", "swing", "sweep", "aim", "impact", "prospect", "study", "grease", "salvage"],
}
const KEPT: Dictionary = {
	"session": ["guide", "chests", "geodes", "research", "bastion", "prestige", "skills", "automata", "guardians", "lodes", "kegs", "veins", "regions", "bench", "navigation", "clock", "stats", "ventures", "tactics"],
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

# Current player level drives pay, without depending on the mine's floor limit.
# See pay_curve in content/balance/prestige.gd.
static func base_gain(player_level: int, first: bool = false) -> int:
	var gate := PrestigeBalance.gate_level
	if player_level < gate:
		return 0
	var low := PrestigeBalance.first_gate_pay if first else PrestigeBalance.gate_pay
	var high := PrestigeBalance.first_full_pay if first else PrestigeBalance.full_pay
	var at := mini(player_level, PlayerLevel.MAX_LEVEL)
	var anchor := PrestigeBalance.pay_anchor_level
	if PrestigeBalance.pay_curve == "linear" or (first and at <= anchor):
		return low + (at - gate) * (high - low) / maxi(1, anchor - gate)
	return _doubled(high, at - anchor) if first else _doubled(low, at - gate)

# `pay` doubled every pay_doubling_levels levels, in whole numbers.
static func _doubled(pay: int, levels: int) -> int:
	var step := ceili(pow(2.0, 1.0 / PrestigeBalance.pay_doubling_levels) * POINT) # Rounded up, so a whole doubling is exact.
	var scaled := pay * POINT
	for level in range(levels):
		scaled = scaled * step / POINT
	return scaled / POINT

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

static func next_level(player_level: int, heirlooms: Dictionary, great: Dictionary, first: bool = false) -> int:
	var gate := PrestigeBalance.gate_level
	var now := temper_for(maxi(player_level, gate), heirlooms, great, first)
	for at_level in range(maxi(player_level, gate) + 1, PlayerLevel.MAX_LEVEL + 1):
		if temper_for(at_level, heirlooms, great, first) > now:
			return at_level
	return 0

# Every purchase that `held` Temper would pay for, each on its own.

const HEAT_MAX:int=10000
