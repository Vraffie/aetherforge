extends RefCounted
# Veins: once a kind is surveyed, a broken rock now and then holds a vein of it.
# A vein comes in one of six forms, and richer forms pay many times more. Each kind
# buys its own carving, and every version ever found makes all veins pay more.
# There are fourteen kinds, one per ore and one per alloy, so 84 versions.
# Every name and number here is a placeholder.
const Materials = preload("res://content/materials.gd")
const Saved = preload("res://core/saved.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const EFFECTS: Dictionary = {"damage": "pickaxe damage", "ore": "ore from rocks", "xp": "XP from rocks", "cogs": "Cogs", "crew": "automaton damage", "gold": "Gold from sales", "luck": "vein chance", "yield": "vein yield"}
const CHANCE_BASE: int = 10000
const LIMIT: int = 9223372036854775807
const COUNT_MAX: int = 1000000000000

var rolls: int = 0 # Rocks that could have held a vein.
var found: int = 0 # Veins found, of any kind.
var since: Array[int] = [] # Per form: veins since one at least that good.
var dry: Array[int] = [] # Per kind: rocks that could have held it and did not.
var surveyed: Array[bool] = []
var held: Array[int] = []
var carved: Array[int] = []
var seen: Array[int] = [] # Per kind: one bit for each form ever found.
var fraction: Array[int] = [] # Per kind: hundredths of a vein carried over.
var charm: int = 0 # Percent more vein chance from outside the carvings. Never saved.
var _news: Array = [] # The best find not yet announced. Never saved.

func _init() -> void:
	since.resize(DropBalance.vein_forms.size())
	since.fill(0)
	for list in [dry, held, carved, seen, fraction]:
		list.resize(DropBalance.vein_kinds.size())
		list.fill(0)
	surveyed.resize(DropBalance.vein_kinds.size())
	surveyed.fill(false)

static func exists(kind: int) -> bool:
	return kind >= 0 and kind < DropBalance.vein_kinds.size()

static func title(kind: int) -> String:
	return "%s vein" % Materials.short_name(kind)

static func versions() -> int:
	return DropBalance.vein_kinds.size() * DropBalance.vein_forms.size()

# The ore tiers on whose floors this kind turns up.
static func tiers(kind: int) -> Array:
	return [kind] if kind < Materials.BARS else Materials.ALLOYS[kind - Materials.BARS].parts

# Which kinds carve an effect, and which turn up on a tier. Hits and broken rocks
# ask all the time, so each answer is worked out once.
static var _by_effect: Dictionary = {}
static var _by_tier: Dictionary = {}

static func _giving(effect: String) -> Array:
	if not _by_effect.has(effect):
		_by_effect[effect] = range(DropBalance.vein_kinds.size()).filter(func(kind: int) -> bool: return DropBalance.vein_kinds[kind].effect == effect)
	return _by_effect[effect]

static func _on_tier(tier: int) -> Array:
	if not _by_tier.has(tier):
		_by_tier[tier] = range(DropBalance.vein_kinds.size()).filter(func(kind: int) -> bool: return tiers(kind).has(tier))
	return _by_tier[tier]

# One rock in this many holds the vein, before any bonus.
static func rarity(kind: int) -> int:
	if kind < Materials.BARS:
		return DropBalance.vein_rarity_base + DropBalance.vein_rarity_step * kind
	return DropBalance.vein_alloy_rarity_base + DropBalance.vein_alloy_rarity_step * (kind - Materials.BARS)

static func certain_within(kind: int) -> int:
	return DropBalance.vein_certain * rarity(kind)

# Out of CHANCE_BASE, with the carved chance bonus counted.
func threshold(kind: int) -> int:
	return CHANCE_BASE * (100 + bonus("luck")) * (100 + charm) / (10000 * rarity(kind))

# The whole of one carved effect.
func bonus(effect: String) -> int:
	var total := 0
	for kind in _giving(effect):
		total += carved[kind] * DropBalance.vein_kinds[kind].per
	return total

func found_versions(kind: int = -1) -> int:
	var total := 0
	for each in range(DropBalance.vein_kinds.size()):
		if kind >= 0 and each != kind:
			continue
		for form in range(DropBalance.vein_forms.size()):
			total += (seen[each] >> form) & 1
	return total

# What a vein pays, as a percentage of its form.
func yield_percent() -> int:
	return 100 + bonus("yield") + found_versions()

# What a survey takes: stock items and veins, each as [which, amount].
static func survey_cost(kind: int) -> Dictionary:
	if kind < Materials.BARS:
		var veins: Array = [[kind - 1, DropBalance.vein_survey_veins]] if kind > 0 else []
		return {"bars": [[kind, DropBalance.vein_survey_bars * (kind + 1)]], "veins": veins}
	var parts: Array = []
	for part in tiers(kind):
		parts.append([part, DropBalance.vein_alloy_survey_veins])
	return {"bars": [[kind, DropBalance.vein_alloy_survey_bars]], "veins": parts}

# True when the floors this kind turns up on have been seen.
func reached(kind: int, best_floor: int) -> bool:
	if kind < Materials.BARS:
		return best_floor >= Materials.first_floor(kind)
	return tiers(kind).all(func(part: int) -> bool: return surveyed[part])

func can_survey(kind: int, stock: Array[int], best_floor: int) -> bool:
	if not exists(kind) or surveyed[kind] or not reached(kind, best_floor):
		return false
	var price := survey_cost(kind)
	return price.bars.all(func(row: Array) -> bool: return stock[row[0]] >= row[1]) and price.veins.all(func(row: Array) -> bool: return held[row[0]] >= row[1])

# Takes the bars out of `stock` and the veins out of what is held.
func survey(kind: int, stock: Array[int], best_floor: int) -> bool:
	if not can_survey(kind, stock, best_floor):
		return false
	var price := survey_cost(kind)
	for row in price.bars:
		stock[row[0]] -= row[1]
	for row in price.veins:
		held[row[0]] -= row[1]
	surveyed[kind] = true
	return true

func carve_cost(kind: int) -> int:
	return (DropBalance.vein_ore_carve_base if kind < Materials.BARS else DropBalance.vein_alloy_carve_base) * (carved[kind] + 1)

func can_carve(kind: int) -> bool:
	return exists(kind) and surveyed[kind] and carved[kind] < DropBalance.vein_carve_max and held[kind] >= carve_cost(kind)

func carve(kind: int) -> bool:
	if not can_carve(kind):
		return false
	held[kind] -= carve_cost(kind)
	carved[kind] += 1
	return true

# A rock of this ore tier broke. Its one digest decides every vein it can hold.
func collect(seed_value: int, tier: int) -> void:
	var here: Array[int] = []
	for kind in _on_tier(tier):
		if surveyed[kind]:
			here.append(kind)
	if here.is_empty() or rolls >= COUNT_MAX:
		return
	var digest := ("%d:vein:%d" % [seed_value, rolls]).sha256_buffer()
	rolls += 1
	for kind in here:
		var roll: int = digest.decode_u32(0 if kind < Materials.BARS else 4) % CHANCE_BASE
		if roll < threshold(kind) or dry[kind] + 1 >= certain_within(kind):
			dry[kind] = 0
			_find(seed_value, kind)
		else:
			dry[kind] += 1

# The form the next vein found will take, with the limits counted.
func _form(seed_value: int) -> int:
	var roll: int = ("%d:vein-form:%d" % [seed_value, found]).sha256_buffer().decode_u32(0) % 1000
	var form := 0
	var below: int = DropBalance.vein_forms[0].permille
	while roll >= below and form < DropBalance.vein_forms.size() - 1:
		form += 1
		below += DropBalance.vein_forms[form].permille
	for better in range(DropBalance.vein_forms.size() - 1, form, -1):
		if since[better] + 1 >= DropBalance.vein_forms[better].limit:
			return better
	return form

func _find(seed_value: int, kind: int) -> void:
	var form := _form(seed_value)
	for each in range(1, DropBalance.vein_forms.size()):
		since[each] = 0 if form >= each else since[each] + 1
	var new_version: bool = (seen[kind] >> form) & 1 == 0
	seen[kind] |= 1 << form
	var total: int = DropBalance.vein_forms[form].pays * yield_percent() + fraction[kind]
	var amount: int = total / 100
	fraction[kind] = total % 100
	held[kind] += mini(amount, LIMIT - held[kind])
	found = mini(found + 1, COUNT_MAX)
	# New versions are worth calling out first, then richer forms.
	if _news.is_empty() or [new_version, form] >= [_news[3], _news[1]]:
		_news = [kind, form, amount, new_version]

# The best find since the last call as [kind, form, amount, new], or nothing.
func take_news() -> Array:
	var news := _news
	_news = []
	return news

func encode() -> Dictionary:
	return {"rolls": rolls, "found": found, "since": since.duplicate(), "dry": dry.duplicate(), "surveyed": surveyed.duplicate(), "held": held.map(func(value: int) -> String: return str(value)), "carved": carved.duplicate(), "seen": seen.duplicate(), "fraction": fraction.duplicate()}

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
		rolls = int(saved.rolls)
	if _whole(saved.get("found"), COUNT_MAX):
		found = int(saved.found)
	var waits := _list(saved, "since", DropBalance.vein_forms.size())
	for form in range(1, waits.size()):
		var passed := Saved.cut(waits[form], 0, DropBalance.vein_forms[form].limit - 1)
		if passed >= 0:
			since[form] = passed
	var open := _list(saved, "surveyed", DropBalance.vein_kinds.size())
	var amounts := _list(saved, "held", DropBalance.vein_kinds.size())
	var misses := _list(saved, "dry", DropBalance.vein_kinds.size())
	var cuts := _list(saved, "carved", DropBalance.vein_kinds.size())
	var forms := _list(saved, "seen", DropBalance.vein_kinds.size())
	var parts := _list(saved, "fraction", DropBalance.vein_kinds.size())
	for kind in range(DropBalance.vein_kinds.size()):
		if not open.is_empty() and open[kind] is bool:
			surveyed[kind] = open[kind]
		if not amounts.is_empty() and amounts[kind] is String and amounts[kind].length() <= 19 and amounts[kind].is_valid_int() and amounts[kind].to_int() >= 0 and str(amounts[kind].to_int()) == amounts[kind]:
			held[kind] = amounts[kind].to_int()
		var missed := -1 if misses.is_empty() else Saved.cut(misses[kind], 0, certain_within(kind) - 1)
		if missed >= 0:
			dry[kind] = missed
		if not cuts.is_empty() and Saved.level(cuts[kind]): # Kept above today's top.
			carved[kind] = int(cuts[kind])
		if not forms.is_empty() and _whole(forms[kind], (1 << DropBalance.vein_forms.size()) - 1):
			seen[kind] = int(forms[kind])
		if not parts.is_empty() and _whole(parts[kind], 99):
			fraction[kind] = int(parts[kind])
