extends RefCounted
# Automatons mine on their own and bring back Cogs, which pay for more automatons,
# their upgrades and their shells. The first one is free, because only automatons
# earn Cogs. Reforge keeps all of this. Every number here is a placeholder.
const MAX_COUNT: int = 4
const PRICES: Array[int] = [0, 100, 800, 5000] # By how many are already owned.
const TRACKS: Dictionary = {
	"power": {"title": "Power", "max": 10},
	"speed": {"title": "Speed", "max": 10},
	"reach": {"title": "Reach", "max": 3},
}
const TRACK_PRICES: Array[int] = [20, 35, 60, 100, 160, 260, 420, 650, 1000, 1500] # Power and Speed, by level.
const REACH_PRICES: Array[int] = [400, 2500, 12000]
const SHELLS: Dictionary = {
	"breaker": {"title": "Breaker", "effect": "hits 50% harder"},
	"hauler": {"title": "Hauler", "effect": "50% more ore"},
	"scholar": {"title": "Scholar", "effect": "50% more XP"},
	"tinker": {"title": "Tinker", "effect": "50% more Cogs"},
}
const SHELL_PRICE: int = 600
const DAMAGE_PERCENT: int = 20 # Share of the pickaxe's damage.
const DAMAGE_STEP: int = 10
const SWING_TICKS: int = 30
const SWING_STEP: int = 2
const BREAKER_PERCENT: int = 150
const HAULER_PERCENT: int = 150
const SCHOLAR_PERCENT: int = 150
const TINKER_PERCENT: int = 150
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

# -1 when no more can be had.
func automaton_price() -> int:
	return PRICES[count] if count < MAX_COUNT else -1

func upgrade_price(id: String) -> int:
	if not TRACKS.has(id) or level(id) >= TRACKS[id].max:
		return -1
	return REACH_PRICES[reach] if id == "reach" else TRACK_PRICES[level(id)]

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
	if count == 0 or not SHELLS.has(id) or shells.has(id) or not _pay(SHELL_PRICE):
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
	return DAMAGE_PERCENT + DAMAGE_STEP * power

# Cogs one rock on this floor is worth before any bonus.
static func rock_cogs(floor_number: int) -> int:
	return 1 + (floor_number - 1) / 10

# Cogs for one rock on this floor, with `percent` from skills.
func earn(floor_number: int, percent: int) -> void:
	var total := rock_cogs(floor_number) * percent + cog_fraction
	cogs += mini(total / 100, LIMIT - cogs)
	cog_fraction = total % 100
