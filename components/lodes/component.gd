extends RefCounted
# Lode: once researched, some rocks glint with it. Breaking one pays Lode, which
# buys permanent upgrades. Each rock slot rolls again only after its rock is broken,
# so changing floors never rerolls one. Ore bonuses do not change what a rock pays.
# Every name and number here is a placeholder.
const Chance = preload("res://core/chance.gd") # For the seeded draw.
const Content = preload("res://content/lodes.gd")
const Saved = preload("res://core/saved.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const LIMIT: int = 9223372036854775807
const SLOT_MAX: int = 1000000000000

var _held: int = 0
var _broken: Array[int] = [] # Rocks broken in each slot since Lode was researched.
var _dry: int = 0 # Rocks since the last one that paid.
var _since_best: int = 0 # Lode rocks since the last pure one.
var _levels: Dictionary = {} # Upgrade id to level.

func _init() -> void:
	_broken.resize(Content.SLOT_COUNT)
	_broken.fill(0)

func level(id: String) -> int:
	return _levels.get(id, 0)

# The whole effect of an upgrade at its current level.
func bonus(id: String) -> int:
	return level(id) * DropBalance.lode_upgrades[id].per

func cost(id: String) -> int:
	return DropBalance.lode_upgrades[id].base * (level(id) + 1)

func can_buy(id: String) -> bool:
	return DropBalance.lode_upgrades.has(id) and level(id) < DropBalance.lode_upgrades[id].max and _held >= cost(id)

func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	_held -= cost(id)
	_levels[id] = level(id) + 1
	return true

# The grade showing on the rock in this slot, or -1 for a plain rock. `percent` is
# the chance of Lode, 0 before the research.
func grade(seed_value: int, slot: int, percent: int) -> int:
	if percent <= 0 or slot < 0 or slot >= _broken.size():
		return -1
	var number: int = _broken[slot] * Content.SLOT_COUNT + slot
	if Chance.draw(seed_value, "lode", number) >= percent:
		return -1
	var roll := Chance.draw(seed_value, "lode-grade", number)
	var below := 0
	for index in range(DropBalance.lode_grades.size()):
		below += DropBalance.lode_grades[index].percent
		if roll < below:
			return index
	return 0

# The rock in this slot broke. Returns the Lode it paid.
func collect(seed_value: int, slot: int, percent: int) -> int:
	if percent <= 0 or slot < 0 or slot >= _broken.size():
		return 0
	var found := grade(seed_value, slot, percent)
	_broken[slot] = mini(_broken[slot] + 1, SLOT_MAX)
	if found < 0:
		if _dry + 1 < DropBalance.lode_find_limit:
			_dry += 1
			return 0
		found = 0
	_dry = 0
	_since_best += 1
	if _since_best >= DropBalance.lode_best_limit:
		found = DropBalance.lode_grades.size() - 1
	if found == DropBalance.lode_grades.size() - 1:
		_since_best = 0
	var amount: int = DropBalance.lode_grades[found].yield
	_held += mini(amount, LIMIT - _held)
	return amount

func encode() -> Dictionary:
	return {"held": str(_held), "broken": _broken.duplicate(), "dry": _dry, "since_best": _since_best, "levels": _levels.duplicate()}

static func _whole(value: Variant, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 0 and value <= high and value == floor(value)

# Missing in earlier saves. A value that cannot be right is left at nothing: Lode
# is never a reason to refuse a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var amount: Variant = saved.get("held")
	if amount is String and amount.length() <= 19 and amount.is_valid_int() and amount.to_int() >= 0 and str(amount.to_int()) == amount:
		_held = amount.to_int()
	var slots: Variant = saved.get("broken")
	if slots is Array and slots.size() == _broken.size() and slots.all(func(value: Variant) -> bool: return _whole(value, SLOT_MAX)):
		for i in range(_broken.size()):
			_broken[i] = int(slots[i])
	# A bad-luck count past today's limit is cut to just under it.
	var misses := Saved.cut(saved.get("dry"), 0, DropBalance.lode_find_limit - 1)
	if misses >= 0:
		_dry = misses
	var without_best := Saved.cut(saved.get("since_best"), 0, DropBalance.lode_best_limit - 1)
	if without_best >= 0:
		_since_best = without_best
	var owned: Variant = saved.get("levels")
	if owned is Dictionary:
		for id in DropBalance.lode_upgrades:
			if Saved.level(owned.get(id), 1): # A level above today's top is kept.
				_levels[id] = int(owned[id])

func count(id: String) -> int:
	match id:
		"held": return _held
		"dry": return _dry
		"since_best": return _since_best
	return 0
func view() -> Dictionary:
	return {"held":_held,"broken":_broken.duplicate(),"dry":_dry,"since_best":_since_best,"levels":_levels.duplicate()}
func unlocked(percent: int = 0) -> bool:
	return percent>0 or _held>0
func actions() -> Array[String]:
	return ["buy_lode_upgrade"]
func advance(ticks: int, _away: bool = false) -> bool:
	return ticks>=0 # Only explicit rock notifications produce Lode.
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
