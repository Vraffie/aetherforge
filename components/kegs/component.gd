extends RefCounted
# Blast kegs: a stored charge that hits every rock on the floor at once. They refill
# on the game's clock, also during time away, and do nothing to guardians. Lode
# upgrades improve them. Every name and number here is a placeholder.
const Chance = preload("res://core/chance.gd") # For the seeded draw.
const Large = preload("res://core/large.gd")
const Saved = preload("res://core/saved.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const Content=preload("res://content/kegs.gd")
const Effects=preload("res://contracts/keg_effects.gd")
const COUNT_MAX: int=Content.COUNT_MAX

var _stored: int = DropBalance.keg_capacity
var _progress: int = 0 # Ticks towards the next keg.
var _thrown: int = 0
var _extra: int = 0 # Capacity from outside Lode; derived, never saved.

func capacity(effects: Dictionary = {}) -> int:
	return DropBalance.keg_capacity + _extra + Effects.value(effects,"satchel")

static func refill_ticks(effects: Dictionary = {}) -> int:
	return maxi(1, DropBalance.keg_refill_ticks * (100 - Effects.value(effects,"fuse")) / 100)

# Damage to each rock for a pickaxe hit of `strike`.
static func damage(strike: float, effects: Dictionary = {}) -> float:
	return Large.down(strike, DropBalance.keg_hits * (100 + Effects.value(effects,"powder")))

func advance_tick(effects: Dictionary = {}) -> void:
	if _stored >= capacity(effects):
		_progress = 0
		return
	_progress += 1
	if _progress >= refill_ticks(effects):
		_stored += 1
		_progress = 0

# Uses one keg for a throw, unless the lucky wick keeps it. True when it was kept.
func spend(seed_value: int, effects: Dictionary = {}) -> bool:
	_thrown = mini(_thrown + 1, COUNT_MAX)
	if Chance.draw(seed_value, "wick", _thrown) < Effects.value(effects,"spare"):
		return true
	_stored -= 1
	return false

func encode() -> Dictionary:
	return {"stored": _stored, "progress": _progress, "thrown": str(_thrown)}

# Missing in earlier saves, which start with full kegs. Restore Lode first: it sets
# how many fit. Bad values never refuse a save.
func restore(saved: Variant, effects: Dictionary = {}) -> void:
	if not saved is Dictionary:
		return
	if Saved.level(saved.get("stored")): # Kegs over today's room are kept.
		_stored = int(saved.stored)
	var filled := Saved.cut(saved.get("progress"), 0, refill_ticks(effects) - 1)
	if filled >= 0:
		_progress = filled
	var count: Variant = saved.get("thrown")
	if count is String and count.length() <= 13 and count.is_valid_int() and count.to_int() >= 0 and count.to_int() <= COUNT_MAX:
		_thrown = count.to_int()

func count(id: String) -> int:
	match id:
		"stored": return _stored
		"progress": return _progress
		"thrown": return _thrown
		"extra": return _extra
	return 0
func view() -> Dictionary:
	return {"stored":_stored,"progress":_progress,"thrown":_thrown,"extra":_extra}
func configure_extra(amount: int) -> void:
	_extra=amount # Same externally derived capacity; never serialized.
func receive(amount: int) -> void:
	# Legacy jobs already bound grants against available room before payment.
	# Preserve their arithmetic here; transactions move in Stage 3.
	_stored+=amount
func fill(effects: Dictionary = {}) -> void:
	_stored=capacity(effects)
	_progress=0
# Calls of advance_tick until the store is full; 0 when it is full now.
func until_full(effects: Dictionary = {}) -> int:
	var room := capacity(effects) - _stored
	return 0 if room <= 0 else room * refill_ticks(effects) - _progress
func unlocked(best_floor: int = 0) -> bool:
	return best_floor>=DropBalance.keg_unlock_floor
func can_throw(best_floor: int, targets_remain: bool, permitted: bool = true) -> bool:
	return unlocked(best_floor) and _stored>0 and targets_remain and permitted
func actions() -> Array[String]:
	return ["throw_keg"]
# The same as `ticks` calls of advance_tick, in one step.
func skip(ticks: int, effects: Dictionary = {}) -> void:
	if ticks <= 0:
		return
	var room := capacity(effects) - _stored
	if room <= 0:
		_progress = 0
		return
	var per := refill_ticks(effects)
	var total := _progress + ticks
	var made := mini(total / per, room)
	_stored += made
	_progress = 0 if made == room else total - made * per
func advance(ticks: int, effects: Dictionary = {}, _away: bool = false) -> bool:
	if ticks<0: return false
	for tick in range(ticks): advance_tick(effects)
	return true
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
