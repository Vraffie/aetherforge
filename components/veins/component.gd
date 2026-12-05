extends RefCounted
# Veins: once a kind is surveyed, a broken rock now and then holds a vein of it.
# A vein comes in one of six forms, and richer forms pay many times more. Each kind
# buys its own carving, and every version ever found makes all veins pay more.
# There are fourteen kinds, one per ore and one per alloy, so 84 versions.
# Every name and number here is a placeholder.
const Materials = preload("res://content/materials.gd")
const Content=preload("res://content/veins.gd")
const Payment=preload("res://contracts/stock_payment.gd")
const Saved = preload("res://core/saved.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const EFFECTS: Dictionary=Content.EFFECTS
const CHANCE_BASE: int=Content.CHANCE_BASE
const LIMIT: int=Content.LIMIT
const COUNT_MAX: int=Content.COUNT_MAX

var _rolls: int = 0 # Rocks that could have held a vein.
var _found: int = 0 # Veins found, of any kind.
var _since: Array[int] = [] # Per form: veins since one at least that good.
var _dry: Array[int] = [] # Per kind: rocks that could have held it and did not.
var _surveyed: Array[bool] = []
var _held: Array[int] = []
var _carved: Array[int] = []
var _seen: Array[int] = [] # Per kind: one bit for each form ever found.
var _fraction: Array[int] = [] # Per kind: hundredths of a vein carried over.
var _charm: int = 0 # Percent more vein chance from outside the carvings. Never saved.
var _news: Array = [] # The best find not yet announced. Never saved.
var _auto_wait: int = 0 # Ticks until the next automatic carving may happen. Never saved.

func _init() -> void:
	_since.resize(DropBalance.vein_forms.size())
	_since.fill(0)
	for list in [_dry, _held, _carved, _seen, _fraction]:
		list.resize(DropBalance.vein_kinds.size())
		list.fill(0)
	_surveyed.resize(DropBalance.vein_kinds.size())
	_surveyed.fill(false)

# Out of CHANCE_BASE, with the carved chance bonus counted.
func threshold(kind: int) -> int:
	return CHANCE_BASE * (100 + bonus("luck")) * (100 + _charm) / (10000 * Content.rarity(kind))

# The whole of one carved effect.
func bonus(effect: String) -> int:
	var total := 0
	for kind in Content._giving(effect):
		total += _carved[kind] * DropBalance.vein_kinds[kind].per
	return total

func found_versions(kind: int = -1) -> int:
	var total := 0
	for each in range(DropBalance.vein_kinds.size()):
		if kind >= 0 and each != kind:
			continue
		for form in range(DropBalance.vein_forms.size()):
			total += (_seen[each] >> form) & 1
	return total

# What a vein pays, as a percentage of its form.
func yield_percent() -> int:
	return 100 + bonus("yield") + found_versions()

# True when the floors this kind turns up on have been seen.
func reached(kind: int, best_floor: int) -> bool:
	if kind < Materials.BARS:
		return best_floor >= Materials.first_floor(kind)
	return Content.tiers(kind).all(func(part: int) -> bool: return _surveyed[part])

func can_survey(kind: int, payment: Payment, best_floor: int) -> bool:
	if not Content.exists(kind) or _surveyed[kind] or not reached(kind, best_floor):
		return false
	var price := Content.survey_cost(kind)
	return payment!=null and payment.can_pay(price.bars) and price.veins.all(func(row: Array) -> bool: return _held[row[0]] >= row[1])

# Pays bars through the public port before consuming this owner's veins.
func survey(kind: int, payment: Payment, best_floor: int) -> bool:
	if not can_survey(kind, payment, best_floor):
		return false
	var price := Content.survey_cost(kind)
	if not payment.pay(price.bars): return false
	for row in price.veins:
		_held[row[0]] -= row[1]
	_surveyed[kind] = true
	return true

func carve_cost(kind: int) -> int:
	return (DropBalance.vein_ore_carve_base if kind < Materials.BARS else DropBalance.vein_alloy_carve_base) * (_carved[kind] + 1)

func can_carve(kind: int) -> bool:
	return Content.exists(kind) and _surveyed[kind] and _carved[kind] < DropBalance.vein_carve_max and _held[kind] >= carve_cost(kind)

func carve(kind: int) -> bool:
	if not can_carve(kind):
		return false
	_held[kind] -= carve_cost(kind)
	_carved[kind] += 1
	return true

# Veins of this kind that surveys not yet made still need, for every one of them.
func kept_back(kind: int) -> int:
	var out := 0
	for other in range(DropBalance.vein_kinds.size()):
		if Content.exists(other) and not _surveyed[other]:
			for row in Content.survey_cost(other).veins:
				if row[0] == kind:
					out += row[1]
	return out

# The held kind that is cheapest to carve now without taking what a survey still
# needs, or -1. Ties go to the lower kind. Carving by hand may take those veins.
func cheapest() -> int:
	var best := -1
	for kind in range(DropBalance.vein_kinds.size()):
		if can_carve(kind) and _held[kind] - carve_cost(kind) >= kept_back(kind) and (best < 0 or carve_cost(kind) < carve_cost(best)):
			best = kind
	return best

# One tick of automatic carving, every `interval` ticks (0 means off). When the
# wait is over and nothing can be carved, it tries again each tick. Returns the
# kind carved, or -1.
func auto_tick(interval: int) -> int:
	if interval <= 0:
		_auto_wait = 0
		return -1
	if _auto_wait > 0:
		_auto_wait = mini(_auto_wait, interval) - 1
		if _auto_wait > 0:
			return -1
	var kind := cheapest()
	if kind >= 0 and carve(kind):
		_auto_wait = interval
	return kind

# Ticks that can be skipped before a tick that may carve. When the wait is over,
# whether a kind can be carved changes only as rocks break, so the next try is a
# whole interval away.
func auto_quiet(interval: int) -> int:
	if interval <= 0:
		return Saved.TICK_MAX
	return mini(_auto_wait, interval) - 1 if _auto_wait > 0 else interval

func auto_skip(ticks: int) -> void:
	_auto_wait = maxi(0, _auto_wait - ticks) if _auto_wait > 0 else 0

# A rock of this ore tier broke. Its one digest decides every vein it can hold.
func collect(seed_value: int, tier: int) -> void:
	var here: Array[int] = []
	for kind in Content._on_tier(tier):
		if _surveyed[kind]:
			here.append(kind)
	if here.is_empty() or _rolls >= COUNT_MAX:
		return
	var digest := ("%d:vein:%d" % [seed_value, _rolls]).sha256_buffer()
	_rolls += 1
	for kind in here:
		var roll: int = digest.decode_u32(0 if kind < Materials.BARS else 4) % CHANCE_BASE
		if roll < threshold(kind) or _dry[kind] + 1 >= Content.certain_within(kind):
			_dry[kind] = 0
			_find(seed_value, kind)
		else:
			_dry[kind] += 1

# The form the next vein found will take, with the limits counted.
func _form(seed_value: int) -> int:
	var roll: int = ("%d:vein-form:%d" % [seed_value, _found]).sha256_buffer().decode_u32(0) % 1000
	var form := 0
	var below: int = DropBalance.vein_forms[0].permille
	while roll >= below and form < DropBalance.vein_forms.size() - 1:
		form += 1
		below += DropBalance.vein_forms[form].permille
	for better in range(DropBalance.vein_forms.size() - 1, form, -1):
		if _since[better] + 1 >= DropBalance.vein_forms[better].limit:
			return better
	return form

func _find(seed_value: int, kind: int) -> void:
	var form := _form(seed_value)
	for each in range(1, DropBalance.vein_forms.size()):
		_since[each] = 0 if form >= each else _since[each] + 1
	var new_version: bool = (_seen[kind] >> form) & 1 == 0
	_seen[kind] |= 1 << form
	var total: int = DropBalance.vein_forms[form].pays * yield_percent() + _fraction[kind]
	var amount: int = total / 100
	_fraction[kind] = total % 100
	_held[kind] += mini(amount, LIMIT - _held[kind])
	_found = mini(_found + 1, COUNT_MAX)
	# New versions are worth calling out first, then richer forms.
	if _news.is_empty() or [new_version, form] >= [_news[3], _news[1]]:
		_news = [kind, form, amount, new_version]

# The best find since the last call as [kind, form, amount, new], or nothing.
func take_news() -> Array:
	var news := _news
	_news = []
	return news

func encode() -> Dictionary:
	return {"rolls": _rolls, "found": _found, "since": _since.duplicate(), "dry": _dry.duplicate(), "surveyed": _surveyed.duplicate(), "held": _held.map(func(value: int) -> String: return str(value)), "carved": _carved.duplicate(), "seen": _seen.duplicate(), "fraction": _fraction.duplicate()}

static func _whole(value: Variant, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 0 and value <= high and value == floor(value)

# The saved list when it has one entry per slot, else an empty one.
static func _list(saved: Dictionary, key: String, size: int) -> Array:
	var list: Variant = saved.get(key)
	return list if list is Array and list.size() == size else []

# Missing in earlier saves. A value that cannot be right is left at nothing: veins
# are never a reason to refuse a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	if _whole(saved.get("rolls"), COUNT_MAX):
		_rolls = int(saved.rolls)
	if _whole(saved.get("found"), COUNT_MAX):
		_found = int(saved.found)
	var waits := _list(saved, "since", DropBalance.vein_forms.size())
	for form in range(1, waits.size()):
		var passed := Saved.cut(waits[form], 0, DropBalance.vein_forms[form].limit - 1)
		if passed >= 0:
			_since[form] = passed
	var open := _list(saved, "surveyed", DropBalance.vein_kinds.size())
	var amounts := _list(saved, "held", DropBalance.vein_kinds.size())
	var misses := _list(saved, "dry", DropBalance.vein_kinds.size())
	var cuts := _list(saved, "carved", DropBalance.vein_kinds.size())
	var forms := _list(saved, "seen", DropBalance.vein_kinds.size())
	var parts := _list(saved, "fraction", DropBalance.vein_kinds.size())
	for kind in range(DropBalance.vein_kinds.size()):
		if not open.is_empty() and open[kind] is bool:
			_surveyed[kind] = open[kind]
		if not amounts.is_empty() and amounts[kind] is String and amounts[kind].length() <= 19 and amounts[kind].is_valid_int() and amounts[kind].to_int() >= 0 and str(amounts[kind].to_int()) == amounts[kind]:
			_held[kind] = amounts[kind].to_int()
		var missed := -1 if misses.is_empty() else Saved.cut(misses[kind], 0, Content.certain_within(kind) - 1)
		if missed >= 0:
			_dry[kind] = missed
		if not cuts.is_empty() and Saved.level(cuts[kind]): # Kept above today's top.
			_carved[kind] = int(cuts[kind])
		if not forms.is_empty() and _whole(forms[kind], (1 << DropBalance.vein_forms.size()) - 1):
			_seen[kind] = int(forms[kind])
		if not parts.is_empty() and _whole(parts[kind], 99):
			_fraction[kind] = int(parts[kind])

func count(id: String) -> int:
	match id:
		"rolls": return _rolls
		"found": return _found
		"charm": return _charm
	return 0
func value(id: String, index: int) -> Variant:
	var values: Array=[]
	match id:
		"since": values=_since
		"dry": values=_dry
		"surveyed": values=_surveyed
		"held": values=_held
		"carved": values=_carved
		"seen": values=_seen
		"fraction": values=_fraction
	if index<0 or index>=values.size(): return false if id=="surveyed" else 0
	return values[index]
func view() -> Dictionary:
	return {"rolls":_rolls,"found":_found,"since":_since.duplicate(),"dry":_dry.duplicate(),"surveyed":_surveyed.duplicate(),"held":_held.duplicate(),"carved":_carved.duplicate(),"seen":_seen.duplicate(),"fraction":_fraction.duplicate(),"charm":_charm}
func configure_charm(amount: int) -> void:
	_charm=amount
func unlocked(access: bool = false) -> bool:
	return access # Existing ladder fact; no new gate.
func actions() -> Array[String]:
	return ["survey_vein","carve_vein"]
func advance(ticks: int, _away: bool = false) -> bool:
	return ticks>=0 # Only rock notifications generate attempts.
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
