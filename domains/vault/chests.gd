extends RefCounted
# Salvage Caches hold supplies; Sigil Coffers raise permanent sigils. Both are
# earned by breaking rocks and open in a fixed order. All values are provisional.
# Each Coffer opened is also one skill point (domains/skills/skill_tree.gd). Coffers
# past the last sigil give only the point, and each needs more rocks than the last.
const DropBalance = preload("res://content/balance/drops.gd")
const SIGILS: Array[String] = ["keen", "ember", "ward"]
const MAX_RANK: int = 3
const SIGIL_COFFERS: int = 9 # SIGILS.size() * MAX_RANK
const MAX_COFFERS: int = 33 # Enough points for every skill.
var rocks_broken: int = 0
var caches_opened: int = 0
var coffers_opened: int = 0

func record_rock() -> void:
	if rocks_broken < 9223372036854775807:
		rocks_broken += 1

func caches_ready() -> int:
	# Never below none: more may be open than today's price would have given.
	return maxi(0, rocks_broken / DropBalance.cache_rocks - caches_opened)

func coffers_ready() -> int:
	return maxi(0, coffers_earned() - coffers_opened)

# Rocks broken in total that earn this many Coffers.
static func coffer_total(count: int) -> int:
	var extra := maxi(0, count - SIGIL_COFFERS)
	return DropBalance.coffer_rocks * (count - extra) + DropBalance.coffer_rocks * extra * (extra + 3) / 2

func coffers_earned() -> int:
	var count := 0
	while count < MAX_COFFERS and rocks_broken >= coffer_total(count + 1):
		count += 1
	return count

func cache_progress() -> float:
	return float(rocks_broken % DropBalance.cache_rocks) / DropBalance.cache_rocks

func coffer_progress() -> float:
	var count := coffers_earned()
	if count >= MAX_COFFERS:
		return 1.0
	var from := coffer_total(count)
	return float(rocks_broken - from) / (coffer_total(count + 1) - from)

# Returns [kind, amount], or an empty array when no cache is ready.
func open_cache() -> Array:
	if caches_ready() <= 0:
		return []
	var supply: Array = DropBalance.chest_supplies[caches_opened % DropBalance.chest_supplies.size()]
	caches_opened += 1
	return supply.duplicate()

# Returns the raised sigil, "point" past the last sigil, or an empty string when
# no coffer is ready.
func open_coffer() -> String:
	if coffers_ready() <= 0:
		return ""
	var sigil: String = SIGILS[coffers_opened % SIGILS.size()] if coffers_opened < SIGIL_COFFERS else "point"
	coffers_opened += 1
	return sigil

func rank(sigil: String) -> int:
	var index := SIGILS.find(sigil)
	if index < 0:
		return 0
	var counted := mini(coffers_opened, SIGIL_COFFERS)
	return counted / SIGILS.size() + (1 if index < counted % SIGILS.size() else 0)
