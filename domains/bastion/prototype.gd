extends RefCounted
## Stateless compatibility metadata; World constructs the Bastion owner.
const Content=preload("res://content/bastion.gd")
const LIMIT=Content.LIMIT
const STATS=Content.STATS
const LATER_STATS=Content.LATER_STATS
const STAT_EFFECTS=Content.STAT_EFFECTS
const CATEGORIES=Content.CATEGORIES
const WORKSHOP_BASE_MAX=Content.WORKSHOP_BASE_MAX
const WORKSHOP_PER_TIER=Content.WORKSHOP_PER_TIER
const WORKSHOP_TOP=Content.WORKSHOP_TOP
const RUN_MAX=Content.RUN_MAX
const MAX_TIER=Content.MAX_TIER
const OPEN_TIERS=Content.OPEN_TIERS
const MAX_BEST=Content.MAX_BEST
const MILESTONES=Content.MILESTONES
const MILESTONE_STEP=Content.MILESTONE_STEP
const REPEAT=Content.REPEAT
const TIER_UNLOCK_WAVE=Content.TIER_UNLOCK_WAVE
const SPAWN_TICKS=Content.SPAWN_TICKS
const CLEANUP_TICKS=Content.CLEANUP_TICKS
const SPAWN_DISTANCE=Content.SPAWN_DISTANCE
const ANGLE_STEPS=Content.ANGLE_STEPS
const RANGE=Content.RANGE
const CORE_DISTANCE=Content.CORE_DISTANCE
const STRIKE_INTERVAL=Content.STRIKE_INTERVAL
const CHARGE_UNIT=Content.CHARGE_UNIT
const SHIELD=Content.SHIELD
const KINDS=Content.KINDS
const BOSSES=Content.BOSSES
const VEIL=Content.VEIL
const THREATS=Content.THREATS
const THREATS_F6=Content.THREATS_F6
const Tactics=Content.Tactics
const BUILDS=Content.BUILDS
const EFFECT_TICKS=Content.EFFECT_TICKS
const MAX_FALLEN=Content.MAX_FALLEN
const IDLE=Content.IDLE
const RUNNING=Content.RUNNING
const PAUSED=Content.PAUSED
const FINISHED=Content.FINISHED
const DEFEATED=Content.DEFEATED
const RETIRED=Content.RETIRED
const RAIDED=Content.RAIDED
const REASONS=Content.REASONS
const RAID_FIRST=Content.RAID_FIRST
const RAID_LAST=Content.RAID_LAST
const RAID_ELITE=Content.RAID_ELITE
const SPEEDS=Content.SPEEDS
const MAX_ENEMIES=Content.MAX_ENEMIES
const RULES=Content.RULES
const LATE_WAVE=Content.LATE_WAVE
const CURVES=Content.CURVES
const NO_KIT=Content.NO_KIT
const TIMERS=Content.TIMERS
const DRONE_SHOT_TICKS=Content.DRONE_SHOT_TICKS
const DRONE_MEND_TICKS=Content.DRONE_MEND_TICKS
const SHOCK_CROWD=Content.SHOCK_CROWD
const SHOCK_NEAR=Content.SHOCK_NEAR
const SHOCK_REACH=Content.SHOCK_REACH
const SHOCK_BACK=Content.SHOCK_BACK
const PERK_EVERY=Content.PERK_EVERY
const PERK_CHOICES=Content.PERK_CHOICES
static func _levels() -> Dictionary:
	return Content._levels()
static func _no_best() -> Array[int]:
	return Content._no_best()
static func enemy_count(wave_number: int) -> int:
	return Content.enemy_count(wave_number)
static func enemy_health(wave_number: int, tier_number: int, kind: String = "normal", ruleset: String = RULES) -> int:
	return Content.enemy_health(wave_number,tier_number,kind,ruleset)
static func enemy_damage(wave_number: int, tier_number: int, kind: String = "normal", ruleset: String = RULES) -> int:
	return Content.enemy_damage(wave_number,tier_number,kind,ruleset)
static func _growth(curve: Array, wave_number: int, tier_number: int) -> float:
	return Content._growth(curve,wave_number,tier_number)
static func enemy_kind(wave_number: int, index: int, tier_number: int = 1, ruleset: String = RULES) -> String:
	return Content.enemy_kind(wave_number,index,tier_number,ruleset)
static func spawn_step(tier_number: int, wave_number: int, index: int) -> int:
	return Content.spawn_step(tier_number,wave_number,index)
static func angle_of(step: int) -> float:
	return Content.angle_of(step)
static func spawn_angle(tier_number: int, wave_number: int, index: int) -> float:
	return Content.spawn_angle(tier_number,wave_number,index)
static func max_health_for(bulwark: int) -> int:
	return Content.max_health_for(bulwark)
static func health_cap(bulwark: int, percent: int) -> int:
	return Content.health_cap(bulwark,percent)
static func reload_cap(ticks: int) -> int:
	return Content.reload_cap(ticks)
static func shield_cap(bonus: int) -> int:
	return Content.shield_cap(bonus)
static func milestones_between(record: int, reached: int) -> Array:
	return Content.milestones_between(record,reached)
static func _repeat_after(record: int) -> int:
	return Content._repeat_after(record)
static func workshop_max_for(tier_number: int) -> int:
	return Content.workshop_max_for(tier_number)
static func open_tiers_for(rank: int) -> int:
	return Content.open_tiers_for(rank)
static func milestone_pay(milestone: Array, tier_number: int) -> int:
	return Content.milestone_pay(milestone, tier_number)
static func checked_kit(wanted: Variant) -> Dictionary:
	return Content.checked_kit(wanted)
static func seed_for(player_seed: int, serial: int) -> int:
	return Content.seed_for(player_seed,serial)
static func due_spawns(wave_number: int, ticks: int) -> int:
	return Content.due_spawns(wave_number,ticks)
static func idle_marks(seconds: int, record: int, tier_number: int) -> int:
	return Content.idle_marks(seconds,record,tier_number)

static func wave_reward(wave_number: int, tier_number: int, ruleset: String = Content.RULES) -> int:
	return Content.wave_reward(wave_number,tier_number,ruleset)
