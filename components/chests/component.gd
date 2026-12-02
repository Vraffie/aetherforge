extends RefCounted
# Salvage Caches hold supplies; Sigil Coffers raise permanent sigils. Both are
# earned by breaking rocks and open in a fixed order. All values are provisional.
# Each Coffer opened is also one skill point (domains/skills/skill_tree.gd). Coffers
# past the last sigil give only the point, and each needs more rocks than the last.
const DropBalance = preload("res://content/balance/drops.gd")
const Content = preload("res://content/chests.gd")
const Saved = preload("res://core/saved.gd")
const SIGILS: Array[String] = Content.SIGILS
const MAX_RANK: int = Content.MAX_RANK
const SIGIL_COFFERS: int = Content.SIGIL_COFFERS
const MAX_COFFERS: int = Content.MAX_COFFERS
var _rocks_broken: int = 0
var _caches_opened: int = 0
var _coffers_opened: int = 0

func record_rock() -> void:
	if _rocks_broken < 9223372036854775807:
		_rocks_broken += 1

func caches_ready() -> int:
	# Never below none: more may be open than today's price would have given.
	return maxi(0, _rocks_broken / DropBalance.cache_rocks - _caches_opened)

func coffers_ready() -> int:
	return maxi(0, coffers_earned() - _coffers_opened)

# Rocks broken in total that earn this many Coffers.
static func coffer_total(count: int) -> int:
	var extra := maxi(0, count - SIGIL_COFFERS)
	return DropBalance.coffer_rocks * (count - extra) + DropBalance.coffer_rocks * extra * (extra + 3) / 2

func coffers_earned() -> int:
	var count := 0
	while count < MAX_COFFERS and _rocks_broken >= coffer_total(count + 1):
		count += 1
	return count

func cache_progress() -> float:
	return float(_rocks_broken % DropBalance.cache_rocks) / DropBalance.cache_rocks

func coffer_progress() -> float:
	var count := coffers_earned()
	if count >= MAX_COFFERS:
		return 1.0
	var from := coffer_total(count)
	return float(_rocks_broken - from) / (coffer_total(count + 1) - from)

# Returns [kind, amount], or an empty array when no cache is ready.
func open_cache() -> Array:
	if caches_ready() <= 0:
		return []
	var supply: Array = DropBalance.chest_supplies[_caches_opened % DropBalance.chest_supplies.size()]
	_caches_opened += 1
	return supply.duplicate()

# Returns the raised sigil, "point" past the last sigil, or an empty string when
# no coffer is ready.
func open_coffer() -> String:
	if coffers_ready() <= 0:
		return ""
	var sigil: String = SIGILS[_coffers_opened % SIGILS.size()] if _coffers_opened < SIGIL_COFFERS else "point"
	_coffers_opened += 1
	return sigil

func rank(sigil: String) -> int:
	var index := SIGILS.find(sigil)
	if index < 0:
		return 0
	var counted := mini(_coffers_opened, SIGIL_COFFERS)
	return counted / SIGILS.size() + (1 if index < counted % SIGILS.size() else 0)

# Public counts and detached views replace all external field access.
func count(id: String) -> int:
	match id:
		"rocks": return _rocks_broken
		"caches": return _caches_opened
		"coffers": return _coffers_opened
	return 0
func view() -> Dictionary:
	return {"rocks":_rocks_broken,"caches":_caches_opened,"coffers":_coffers_opened}
func encode() -> Dictionary:
	return {"rocks":str(_rocks_broken),"caches":str(_caches_opened),"coffers":_coffers_opened}
static func _counter(value: Variant) -> bool:
	# Same canonical string check as the legacy aggregate codec.
	return value is String and value.is_valid_int() and value.to_int()>=0 and str(value.to_int())==value
func restore(saved: Variant) -> bool:
	# Validate the complete original section before mutating; callers retain the
	# original load-failure policy. Absence is handled by not calling restore.
	if not saved is Dictionary or not _counter(saved.get("rocks")) or not _counter(saved.get("caches")): return false
	var rocks: int=saved.rocks.to_int()
	var caches: int=saved.caches.to_int()
	if caches>rocks or not Saved.whole(saved.get("coffers"),0,mini(Saved.LEVEL_MAX,rocks)): return false
	_rocks_broken=rocks
	_caches_opened=caches
	_coffers_opened=int(saved.coffers)
	return true
func unlocked() -> bool:
	return true
func actions() -> Array[String]:
	return ["open_cache","open_coffer"]
func advance(ticks: int, _away: bool = false) -> bool:
	# Counts only explicit rock notifications, with no independent clock.
	return ticks>=0
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
