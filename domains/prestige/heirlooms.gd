extends RefCounted
## Stateless metadata/Session compatibility facade.
const Content=preload("res://content/heirlooms.gd")
const Saved=Content.Saved
const PrestigeBalance=Content.PrestigeBalance
const FIRST=Content.FIRST
const SEED_MAX=Content.SEED_MAX
const SAVED_LEVELS=Content.SAVED_LEVELS
const GREAT_GATE=Content.GREAT_GATE
static func level(owned: Dictionary, id: String) -> int:
	return Content.level(owned,id)
static func bonus(owned: Dictionary, id: String) -> int:
	return Content.bonus(owned,id)
static func item(id: String) -> Dictionary:
	return Content.item(id)
static func effect(id: String, at_level: int) -> String:
	return Content.effect(id,at_level)
static func great_bonus(great: Dictionary, id: String) -> int:
	return Content.great_bonus(great,id)
static func great_price(great: Dictionary, id: String) -> int:
	return Content.great_price(great,id)
static func first_great_price(id: String) -> int:
	return Content.first_great_price(id)
static func buy_great(s, id: String) -> bool:
	return s.prestige.buy_great(s.prestige_context(),id)
static func great_spent(great: Dictionary) -> int:
	return Content.great_spent(great)
static func restore_great(saved: Variant) -> Dictionary:
	return Content.restore_great(saved)
static func tier_price(owned: Dictionary, id: String) -> int:
	return Content.tier_price(owned,id)
static func tier_count(owned: Dictionary, tier: int) -> int:
	return Content.tier_count(owned,tier)
static func tier_spent(owned: Dictionary) -> int:
	return Content.tier_spent(owned)
static func tier_percent(owned: Dictionary, kind: String) -> int:
	return Content.tier_percent(owned,kind)
static func carve_interval(owned: Dictionary) -> int:
	return Content.carve_interval(owned)
static func throws(owned: Dictionary) -> bool:
	return Content.throws(owned)
static func buy_tier(s, id: String) -> bool:
	return s.prestige.buy_tier(s.prestige_context(),id)
static func locked(owned: Dictionary) -> Array[String]:
	return Content.locked(owned)
static func unlock_price(owned: Dictionary) -> int:
	return Content.unlock_price(owned)
static func price_at(id: String, from: int) -> int:
	return Content.price_at(id,from)
static func upgrade_price(owned: Dictionary, id: String) -> int:
	return Content.upgrade_price(owned,id)
static func next_pick(owned: Dictionary, seed_value: int) -> String:
	return Content.next_pick(owned,seed_value)
static func unlock(s) -> String:
	return s.prestige.unlock(s.prestige_context())
static func upgrade(s, id: String) -> bool:
	return s.prestige.upgrade(s.prestige_context(),id)
static func spent(owned: Dictionary) -> int:
	return Content.spent(owned)
static func valid(saved: Variant) -> bool:
	return Content.valid(saved)
