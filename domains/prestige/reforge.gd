extends RefCounted
## Stateless metadata/Session compatibility facade.
const Content=preload("res://content/reforge.gd")
const PlayerLevel=Content.PlayerLevel
const Heirlooms=Content.Heirlooms
const Bench=Content.Bench
const AutomataBalance=Content.AutomataBalance
const PrestigeBalance=Content.PrestigeBalance
const TEMPER_MAX=Content.TEMPER_MAX
const COUNT_MAX=Content.COUNT_MAX
const RESET=Content.RESET
const KEPT=Content.KEPT
const RESET_TEXT=Content.RESET_TEXT
const CREW_KEPT=Content.CREW_KEPT
const KEPT_TEXT=Content.KEPT_TEXT
static func reset_text() -> Array[String]:
	return Content.reset_text()
static func kept_text() -> Array[String]:
	return Content.kept_text()
static func base_gain(player_level: int, first: bool = false) -> int:
	return Content.base_gain(player_level,first)
static func most_base_pay() -> int:
	return Content.most_base_pay()
static func bonus_percent(heirlooms: Dictionary, great: Dictionary) -> int:
	return Content.bonus_percent(heirlooms,great)
static func temper_for(player_level: int, heirlooms: Dictionary, great: Dictionary = {}, first: bool = false) -> int:
	return Content.temper_for(player_level,heirlooms,great,first)
static func _with_bonus(pay: int, percent: int) -> int:
	return Content._with_bonus(pay,percent)
static func most_per_reforge() -> int:
	return Content.most_per_reforge()
static func defense_ready(s) -> bool:
	return s.prestige.defense_ready(s.prestige_context())
static func revision(s) -> String:
	return s.prestige.revision(s.prestige_context())
static func next_level(player_level: int, heirlooms: Dictionary, great: Dictionary, first: bool = false) -> int:
	return Content.next_level(player_level,heirlooms,great,first)
static func affordable(s, held: int) -> Array[String]:
	return s.prestige.affordable(s.prestige_context(),held)
static func losses(s, write: Callable = func(value: int) -> String: return str(value)) -> String:
	return s.prestige.losses(s.prestige_context(), write)
static func preview(s) -> Dictionary:
	return s.prestige.preview(s.prestige_context())
static func due(s) -> bool:
	return s.prestige.due(s.prestige_context())
static func apply(s, seen: String) -> bool:
	return s.prestige.apply(s.prestige_context(),seen)
