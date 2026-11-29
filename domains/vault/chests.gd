extends RefCounted
# Salvage Caches hold supplies; Sigil Coffers raise permanent sigils. Both are
# earned by breaking rocks and open in a fixed order. All values are provisional.
const CACHE_ROCKS: int = 20
const COFFER_ROCKS: int = 60
const SIGILS: Array[String] = ["keen", "ember", "ward"]
const MAX_RANK: int = 3
const MAX_COFFERS: int = 9 # SIGILS.size() * MAX_RANK
const SUPPLIES: Array = [["ore", 5], ["bars", 1], ["marks", 5]]
var rocks_broken: int = 0
var caches_opened: int = 0
var coffers_opened: int = 0

func record_rock() -> void:
	if rocks_broken < 9223372036854775807:
		rocks_broken += 1

func caches_ready() -> int:
	return rocks_broken / CACHE_ROCKS - caches_opened

func coffers_ready() -> int:
	return mini(rocks_broken / COFFER_ROCKS, MAX_COFFERS) - coffers_opened

func cache_progress() -> float:
	return float(rocks_broken % CACHE_ROCKS) / CACHE_ROCKS

func coffer_progress() -> float:
	if rocks_broken / COFFER_ROCKS >= MAX_COFFERS:
		return 1.0
	return float(rocks_broken % COFFER_ROCKS) / COFFER_ROCKS

# Returns [kind, amount], or an empty array when no cache is ready.
func open_cache() -> Array:
	if caches_ready() <= 0:
		return []
	var supply: Array = SUPPLIES[caches_opened % SUPPLIES.size()]
	caches_opened += 1
	return supply.duplicate()

# Returns the raised sigil, or an empty string when no coffer is ready.
func open_coffer() -> String:
	if coffers_ready() <= 0:
		return ""
	var sigil := SIGILS[coffers_opened % SIGILS.size()]
	coffers_opened += 1
	return sigil

func rank(sigil: String) -> int:
	var index := SIGILS.find(sigil)
	if index < 0:
		return 0
	return coffers_opened / SIGILS.size() + (1 if index < coffers_opened % SIGILS.size() else 0)
