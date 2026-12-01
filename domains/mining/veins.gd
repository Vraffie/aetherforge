extends RefCounted
# Veins: once a kind is surveyed, a broken rock now and then holds a vein of it.
# A vein comes in one of six forms, and richer forms pay many times more. Each kind
# buys its own carving, and every version ever found makes all veins pay more.
# There are fourteen kinds, one per ore and one per alloy, so 84 versions.
# Every name and number here is a placeholder.
const Materials = preload("res://content/materials.gd")
const Saved = preload("res://core/saved.gd")
# Numbered as the stock items are: 0-9 follow the ores, 10-13 the alloys.
const KINDS: Array[Dictionary] = [
	{"effect": "damage", "per": 3},
	{"effect": "ore", "per": 3},
	{"effect": "xp", "per": 3},
	{"effect": "cogs", "per": 4},
	{"effect": "crew", "per": 3},
	{"effect": "gold", "per": 3},
	{"effect": "luck", "per": 4},
	{"effect": "yield", "per": 5},
	{"effect": "ore", "per": 5},
	{"effect": "damage", "per": 5},
	{"effect": "damage", "per": 5},
	{"effect": "gold", "per": 6},
	{"effect": "luck", "per": 6},
	{"effect": "yield", "per": 8},
]
const EFFECTS: Dictionary = {"damage": "pickaxe damage", "ore": "ore from rocks", "xp": "XP from rocks", "cogs": "Cogs", "crew": "automaton damage", "gold": "Gold from sales", "luck": "vein chance", "yield": "vein yield"}
# `permille` is the chance of the form, `limit` the most veins it takes to see that
# form or a better one, and `pays` how many veins it is worth.
const FORMS: Array[Dictionary] = [
	{"title": "Plain", "permille": 700, "pays": 1, "limit": 0},
	{"title": "Banded", "permille": 190, "pays": 2, "limit": 12},
	{"title": "Sunlit", "permille": 70, "pays": 5, "limit": 30},
	{"title": "Prismatic", "permille": 30, "pays": 25, "limit": 100},
	{"title": "Starlit", "permille": 9, "pays": 100, "limit": 350},
	{"title": "Eclipse", "permille": 1, "pays": 500, "limit": 2000},
]
const CARVE_MAX: int = 10
const ORE_CARVE_BASE: int = 10 # The next level costs this times its number.
const ALLOY_CARVE_BASE: int = 8
const SURVEY_BARS: int = 5 # Bars of the ore, once more for every tier.
const SURVEY_VEINS: int = 15 # Veins of the ore before it.
const ALLOY_SURVEY_BARS: int = 2
const ALLOY_SURVEY_VEINS: int = 10 # Of each part.
const CERTAIN: int = 3 # A kind is certain within this times its usual wait.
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
	since.resize(FORMS.size())
	since.fill(0)
	for list in [dry, held, carved, seen, fraction]:
		list.resize(KINDS.size())
		list.fill(0)
	surveyed.resize(KINDS.size())
	surveyed.fill(false)

static func exists(kind: int) -> bool:
	return kind >= 0 and kind < KINDS.size()

static func title(kind: int) -> String:
	return "%s vein" % Materials.short_name(kind)

static func versions() -> int:
	return KINDS.size() * FORMS.size()

# The ore tiers on whose floors this kind turns up.
static func tiers(kind: int) -> Array:
	return [kind] if kind < Materials.BARS else Materials.ALLOYS[kind - Materials.BARS].parts

# Which kinds carve an effect, and which turn up on a tier. Hits and broken rocks
# ask all the time, so each answer is worked out once.
static var _by_effect: Dictionary = {}
static var _by_tier: Dictionary = {}

static func _giving(effect: String) -> Array:
	if not _by_effect.has(effect):
		_by_effect[effect] = range(KINDS.size()).filter(func(kind: int) -> bool: return KINDS[kind].effect == effect)
	return _by_effect[effect]

static func _on_tier(tier: int) -> Array:
	if not _by_tier.has(tier):
		_by_tier[tier] = range(KINDS.size()).filter(func(kind: int) -> bool: return tiers(kind).has(tier))
	return _by_tier[tier]

# One rock in this many holds the vein, before any bonus.
static func rarity(kind: int) -> int:
	return 15 + 3 * kind if kind < Materials.BARS else 60 + 20 * (kind - Materials.BARS)

static func certain_within(kind: int) -> int:
	return CERTAIN * rarity(kind)

# Out of CHANCE_BASE, with the carved chance bonus counted.
func threshold(kind: int) -> int:
	return CHANCE_BASE * (100 + bonus("luck")) * (100 + charm) / (10000 * rarity(kind))

# The whole of one carved effect.
func bonus(effect: String) -> int:
	var total := 0
	for kind in _giving(effect):
		total += carved[kind] * KINDS[kind].per
	return total

func found_versions(kind: int = -1) -> int:
	var total := 0
	for each in range(KINDS.size()):
		if kind >= 0 and each != kind:
			continue
		for form in range(FORMS.size()):
			total += (seen[each] >> form) & 1
	return total

# What a vein pays, as a percentage of its form.
func yield_percent() -> int:
	return 100 + bonus("yield") + found_versions()

# What a survey takes: stock items and veins, each as [which, amount].
static func survey_cost(kind: int) -> Dictionary:
	if kind < Materials.BARS:
		var veins: Array = [[kind - 1, SURVEY_VEINS]] if kind > 0 else []
		return {"bars": [[kind, SURVEY_BARS * (kind + 1)]], "veins": veins}
	var parts: Array = []
	for part in tiers(kind):
		parts.append([part, ALLOY_SURVEY_VEINS])
	return {"bars": [[kind, ALLOY_SURVEY_BARS]], "veins": parts}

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
	return (ORE_CARVE_BASE if kind < Materials.BARS else ALLOY_CARVE_BASE) * (carved[kind] + 1)

func can_carve(kind: int) -> bool:
	return exists(kind) and surveyed[kind] and carved[kind] < CARVE_MAX and held[kind] >= carve_cost(kind)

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
	var below: int = FORMS[0].permille
	while roll >= below and form < FORMS.size() - 1:
		form += 1
		below += FORMS[form].permille
	for better in range(FORMS.size() - 1, form, -1):
		if since[better] + 1 >= FORMS[better].limit:
			return better
	return form

func _find(seed_value: int, kind: int) -> void:
	var form := _form(seed_value)
	for each in range(1, FORMS.size()):
		since[each] = 0 if form >= each else since[each] + 1
	var new_version: bool = (seen[kind] >> form) & 1 == 0
	seen[kind] |= 1 << form
	var total: int = FORMS[form].pays * yield_percent() + fraction[kind]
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
	var waits := _list(saved, "since", FORMS.size())
	for form in range(1, waits.size()):
		var passed := Saved.cut(waits[form], 0, FORMS[form].limit - 1)
		if passed >= 0:
			since[form] = passed
	var open := _list(saved, "surveyed", KINDS.size())
	var amounts := _list(saved, "held", KINDS.size())
	var misses := _list(saved, "dry", KINDS.size())
	var cuts := _list(saved, "carved", KINDS.size())
	var forms := _list(saved, "seen", KINDS.size())
	var parts := _list(saved, "fraction", KINDS.size())
	for kind in range(KINDS.size()):
		if not open.is_empty() and open[kind] is bool:
			surveyed[kind] = open[kind]
		if not amounts.is_empty() and amounts[kind] is String and amounts[kind].length() <= 19 and amounts[kind].is_valid_int() and amounts[kind].to_int() >= 0 and str(amounts[kind].to_int()) == amounts[kind]:
			held[kind] = amounts[kind].to_int()
		var missed := -1 if misses.is_empty() else Saved.cut(misses[kind], 0, certain_within(kind) - 1)
		if missed >= 0:
			dry[kind] = missed
		if not cuts.is_empty() and Saved.level(cuts[kind]): # Kept above today's top.
			carved[kind] = int(cuts[kind])
		if not forms.is_empty() and _whole(forms[kind], (1 << FORMS.size()) - 1):
			seen[kind] = int(forms[kind])
		if not parts.is_empty() and _whole(parts[kind], 99):
			fraction[kind] = int(parts[kind])
