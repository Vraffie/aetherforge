extends RefCounted
## Original Veins catalog, costs, odds and deterministic lookup membership.
const Materials=preload("res://content/materials.gd")
const DropBalance=preload("res://content/balance/drops.gd")
const ID: String="veins"
const SAVE_KEY: String="veins"
const EFFECTS: Dictionary = {"damage": "pickaxe damage", "ore": "ore from rocks", "xp": "XP from rocks", "cogs": "Cogs", "crew": "automaton damage", "gold": "Gold from sales", "luck": "vein chance", "yield": "vein yield"}
const CHANCE_BASE: int = 10000
const LIMIT: int = 9223372036854775807
const COUNT_MAX: int = 1000000000000
static var _by_effect: Dictionary={}
static var _by_tier: Dictionary={}

static func exists(kind: int) -> bool:
	return kind >= 0 and kind < DropBalance.vein_kinds.size()

static func title(kind: int) -> String:
	return "%s vein" % Materials.short_name(kind)

static func versions() -> int:
	return DropBalance.vein_kinds.size() * DropBalance.vein_forms.size()

static func tiers(kind: int) -> Array:
	return [kind] if kind < Materials.BARS else Materials.ALLOYS[kind - Materials.BARS].parts.duplicate()

static func _giving(effect: String) -> Array:
	if not _by_effect.has(effect):
		_by_effect[effect] = range(DropBalance.vein_kinds.size()).filter(func(kind: int) -> bool: return DropBalance.vein_kinds[kind].effect == effect)
	return _by_effect[effect].duplicate()

static func _on_tier(tier: int) -> Array:
	if not _by_tier.has(tier):
		_by_tier[tier] = range(DropBalance.vein_kinds.size()).filter(func(kind: int) -> bool: return tiers(kind).has(tier))
	return _by_tier[tier].duplicate()

static func rarity(kind: int) -> int:
	if kind < Materials.BARS:
		return DropBalance.vein_rarity_base + DropBalance.vein_rarity_step * kind
	return DropBalance.vein_alloy_rarity_base + DropBalance.vein_alloy_rarity_step * (kind - Materials.BARS)

static func certain_within(kind: int) -> int:
	return DropBalance.vein_certain * rarity(kind)

static func survey_cost(kind: int) -> Dictionary:
	if kind < Materials.BARS:
		var veins: Array = [[kind - 1, DropBalance.vein_survey_veins]] if kind > 0 else []
		return {"bars": [[kind, DropBalance.vein_survey_bars * (kind + 1)]], "veins": veins}
	var parts: Array = []
	for part in tiers(kind):
		parts.append([part, DropBalance.vein_alloy_survey_veins])
	return {"bars": [[kind, DropBalance.vein_alloy_survey_bars]], "veins": parts}
