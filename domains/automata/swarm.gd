extends RefCounted
# Automatons mine on their own and bring back Cogs, which pay for more automatons,
# their upgrades and their shells. The first one is free, because only automatons
# earn Cogs. Reforge keeps all of this, unless the balance setting resets the
# upgrade levels. The numbers are in content/balance/automata.gd.
const AutomataBalance = preload("res://content/balance/automata.gd")
const MAX_COUNT: int = 4
const SHELLS: Dictionary = {
	"breaker": {"title": "Breaker"},
	"hauler": {"title": "Hauler"},
	"scholar": {"title": "Scholar"},
	"tinker": {"title": "Tinker"},
}
const LIMIT: int = 9223372036854775807

var cogs: int = 0
var cog_fraction: int = 0 # Hundredths of a Cog carried to the next rock.
var count: int = 0
var power: int = 0
var speed: int = 0
var reach: int = 0
var shells: Array[String] = [] # Bought shells.
var worn: Array[String] = [] # One entry per automaton: a shell id, or "".
var ticks: int = 0 # Counts up to the next swing.
# For the cave view only, never saved: the rocks each automaton hit last.
var targets: Array = []
var swings: int = 0

func level(id: String) -> int:
	return {"power": power, "speed": speed, "reach": reach}[id]

# For a Reforge, when the balance setting asks for it.
func reset_levels() -> void:
	power = 0
	speed = 0
	reach = 0

# What a shell does, in words, from the balance numbers.
static func shell_effect(id: String) -> String:
	match id:
		"breaker": return "hits %d%% harder" % (AutomataBalance.breaker_percent - 100)
		"hauler": return "%d%% more ore" % (AutomataBalance.hauler_percent - 100)
		"scholar": return "%d%% more XP" % (AutomataBalance.scholar_percent - 100)
		"tinker": return "%d%% more Cogs" % (AutomataBalance.tinker_percent - 100)
	return ""

# -1 when no more can be had.
func automaton_price() -> int:
	return AutomataBalance.count_prices[count] if count < MAX_COUNT else -1

func upgrade_price(id: String) -> int:
	if not AutomataBalance.tracks.has(id) or level(id) >= AutomataBalance.tracks[id].max:
		return -1
	var prices := AutomataBalance.reach_prices if id == "reach" else AutomataBalance.track_prices
	return prices[mini(level(id), prices.size() - 1)]

func _pay(price: int) -> bool:
	if price < 0 or cogs < price:
		return false
	cogs -= price
	return true

func buy_automaton() -> bool:
	if not _pay(automaton_price()):
		return false
	count += 1
	worn.append("")
	return true

# Upgrades are shared by every automaton, so there must be one to upgrade.
func buy_upgrade(id: String) -> bool:
	if count == 0 or not _pay(upgrade_price(id)):
		return false
	set(id, level(id) + 1)
	return true

func buy_shell(id: String) -> bool:
	if count == 0 or not SHELLS.has(id) or shells.has(id) or not _pay(AutomataBalance.shell_price):
		return false
	shells.append(id)
	return true

# A shell is a single suit: putting it on one automaton takes it off any other.
# An empty id takes off whatever this automaton wears.
func wear(unit: int, id: String) -> bool:
	if unit < 0 or unit >= count or (id != "" and not shells.has(id)):
		return false
	if id != "":
		for other in range(count):
			if worn[other] == id:
				worn[other] = ""
	worn[unit] = id
	return true

func rocks_per_swing() -> int:
	return 1 + reach

func power_percent() -> int:
	return AutomataBalance.damage_percent + AutomataBalance.damage_step * power

# Cogs one rock on this floor is worth before any bonus.
static func rock_cogs(floor_number: int) -> int:
	return 1 + (floor_number - 1) / AutomataBalance.rock_cogs_floors

# Cogs for one rock on this floor, with `percent` from skills.
func earn(floor_number: int, percent: int) -> void:
	var total := rock_cogs(floor_number) * percent + cog_fraction
	cogs += mini(total / 100, LIMIT - cogs)
	cog_fraction = total % 100
