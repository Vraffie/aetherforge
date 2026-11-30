extends RefCounted
# Blast kegs: a stored charge that hits every rock on the floor at once. They refill
# on the game's clock, also during time away, and do nothing to guardians. Lode
# upgrades improve them. Every name and number here is a placeholder.
const Geodes = preload("res://domains/vault/geodes.gd") # For the seeded draw.
const Lodes = preload("res://domains/mining/lodes.gd")
const UNLOCK_FLOOR: int = 6
const CAPACITY: int = 3
const REFILL_TICKS: int = 3600 # Three minutes a keg.
const HITS: int = 8 # A keg does this many pickaxe hits to every rock.
const COUNT_MAX: int = 1000000000000

var stored: int = CAPACITY
var progress: int = 0 # Ticks towards the next keg.
var thrown: int = 0
var extra: int = 0 # Capacity from outside Lode; derived, never saved.

func capacity(lodes: Lodes) -> int:
	return CAPACITY + extra + lodes.bonus("satchel")

static func refill_ticks(lodes: Lodes) -> int:
	return REFILL_TICKS * (100 - lodes.bonus("fuse")) / 100

# Damage to each rock for a pickaxe hit of `strike`.
static func damage(strike: int, lodes: Lodes) -> int:
	var percent: int = HITS * (100 + lodes.bonus("powder"))
	return mini(strike, Lodes.LIMIT / percent) * percent / 100

func advance_tick(lodes: Lodes) -> void:
	if stored >= capacity(lodes):
		progress = 0
		return
	progress += 1
	if progress >= refill_ticks(lodes):
		stored += 1
		progress = 0

# Uses one keg for a throw, unless the lucky wick keeps it. True when it was kept.
func spend(seed_value: int, lodes: Lodes) -> bool:
	thrown = mini(thrown + 1, COUNT_MAX)
	if Geodes.draw(seed_value, "wick", thrown) < lodes.bonus("spare"):
		return true
	stored -= 1
	return false

func encode() -> Dictionary:
	return {"stored": stored, "progress": progress, "thrown": str(thrown)}

# Missing in earlier saves, which start with full kegs. Restore Lode first: it sets
# how many fit. Bad values never refuse a save.
func restore(saved: Variant, lodes: Lodes) -> void:
	if not saved is Dictionary:
		return
	if Lodes._whole(saved.get("stored"), capacity(lodes)):
		stored = int(saved.stored)
	if Lodes._whole(saved.get("progress"), refill_ticks(lodes) - 1):
		progress = int(saved.progress)
	var count: Variant = saved.get("thrown")
	if count is String and count.length() <= 13 and count.is_valid_int() and count.to_int() >= 0 and count.to_int() <= COUNT_MAX:
		thrown = count.to_int()
