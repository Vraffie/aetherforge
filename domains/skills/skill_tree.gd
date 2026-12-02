extends RefCounted
## Compatibility facade; state and purchase rules live in the Skills owner.
const Content=preload("res://content/skills.gd")
const ROOT=Content.ROOT
const BRANCHES=Content.BRANCHES
const SKILLS=Content.SKILLS
const SPARK_DAMAGE=Content.SPARK_DAMAGE
const QUIET_DAMAGE=Content.QUIET_DAMAGE
const QUIET_DIVISOR=Content.QUIET_DIVISOR
const POCKETS_FACTOR=Content.POCKETS_FACTOR
const POCKETS_PERCENT=Content.POCKETS_PERCENT
const MOTHERLODE_PERCENT=Content.MOTHERLODE_PERCENT
const MOTHERLODE_DAMAGE=Content.MOTHERLODE_DAMAGE
const CLAWS_PERCENT=Content.CLAWS_PERCENT
const SPRINGS_PERCENT=Content.SPRINGS_PERCENT
const HARVEST_PERCENT=Content.HARVEST_PERCENT
const CRUCIBLE_PERCENT=Content.CRUCIBLE_PERCENT
const PATTERNS_LEVELS=Content.PATTERNS_LEVELS
const MOULD_ORE=Content.MOULD_ORE
static func pick(owned, id:String,value:int,without:int)->int:
	return Content.pick(owned,id,value,without) if owned is Array else owned.pick(id,value,without)
static func spent(owned:Array)->int:return Content.spent(owned)
static func total_cost()->int:return Content.total_cost()
static func sound(owned:Variant)->bool:return Content.sound(owned)
static func earned(s)->int:return s.chests.count("coffers")+s.ventures.bonus("skill_points")
static func available(s)->int:return s.skills.available(earned(s))
static func state(s,id:String)->String:return s.skills.state(id,earned(s))
static func buy(s,id:String)->bool:
	if not s.skills.buy(id,earned(s)):return false
	s.apply_bonuses()
	return true
