extends RefCounted
## Bastion's sole runtime interface. Mutable simulation stays in this package.
const _Model=preload("res://components/bastion/model.gd")
const _Codec=preload("res://components/bastion/run_codec.gd")
const Content=preload("res://content/bastion.gd")
const Saved=preload("res://core/saved.gd")
const MineBalance=preload("res://content/balance/mine.gd")
const LIMIT=Content.LIMIT
const STATS=Content.STATS
const LATER_STATS=Content.LATER_STATS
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
const CINDER_UPGRADES=Content.CINDER_UPGRADES
const CINDER_ORDER=Content.CINDER_ORDER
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
var _model=_Model.new()
func marks()->int:return _model.marks
func idle_gain(seconds:int)->int:return _model.idle_gain(seconds)
func power()->int:return _model.power
func ward()->int:return _model.ward
func draught()->int:return _model.draught
func tier()->int:return _model.tier
func workshop()->Dictionary:return _model.workshop.duplicate(true)
func best()->Array[int]:return _model.best.duplicate(true)
func speed()->int:return _model.speed
func speeds()->Array[int]:return _model.speeds()
func cinders()->int:return _model.cinders
func cinder_level(id:String)->int:return _model.cinder_level(id)
func cinder_cost(id:String)->int:return _model.cinder_cost(id)
func buy_cinder(id:String)->bool:return _model.buy_cinder(id)
func skips()->int:return _model.skips
func skip_wave()->bool:return _model.skip_wave()
func run_serial()->int:return _model.run_serial
func cleared_waves()->int:return _model.cleared_waves
func pending_bars()->int:return _model.pending_bars
func summary()->Dictionary:return _model.summary.duplicate(true)
func loadout()->Dictionary:return _model.loadout.duplicate(true)
func status()->String:return _model.status
func running()->bool:return _model.running
func run_seed()->int:return _model.run_seed
func rules()->String:return _model.rules
func kit()->Dictionary:return _model.kit.duplicate(true)
func mode()->String:return _model.mode
func start_tick()->int:return _model.start_tick
func base_ticks()->int:return _model.base_ticks
func paid_wave()->int:return _model.paid_wave
func run_bars()->int:return _model.run_bars
func wave()->int:return _model.wave
func health()->int:return _model.health
func shield()->int:return _model.shield
func charge()->int:return _model.charge
func run_levels()->Dictionary:return _model.run_levels.duplicate(true)
func enemies()->Array[Dictionary]:return _model.enemies.duplicate(true)
func kills()->int:return _model.kills
func report()->Dictionary:return _model.report.duplicate()

# 1234 -> "1.2K"; whole numbers below a thousand.
static func _short(amount: int) -> String:
	var units := ["", "K", "M", "B", "T", "Q"]
	var value := float(amount)
	var step := 0
	while value >= 1000.0 and step < units.size() - 1:
		value /= 1000.0
		step += 1
	return str(amount) if step == 0 else "%.1f%s" % [value, units[step]]

# The battle report as text lines: of the run now, or else of the last one that ended.
# `write` writes a number the way the caller's screens do.
func report_lines(write: Callable = Callable())->Array[String]:
	if not write.is_valid():
		write = _short
	var counts: Dictionary = _model.report if has_active_run() else _model.summary.get("report", {})
	var out: Array[String] = []
	var dealt := 0
	for name in _model.Content.REPORT_DEALT:
		dealt += counts.get("dealt." + name, 0)
	if dealt == 0:
		return out
	var parts: Array[String] = []
	for name in _model.Content.REPORT_DEALT:
		var amount: int = counts.get("dealt." + name, 0)
		if amount > 0:
			parts.append("%s %d%%" % [name, 100 * amount / dealt])
	out.append("Damage dealt %s: %s." % [write.call(dealt), ", ".join(parts)])
	var harm := 0
	var worst := ""
	for kind in _model.KINDS:
		var amount: int = counts.get("taken." + kind, 0)
		harm += amount
		if worst == "" or amount > counts.get("taken." + worst, 0):
			worst = kind
	if harm > 0:
		out.append("Core lost %s, most to %s (%d%%). The shield soaked %s." % [write.call(harm), worst, 100 * counts.get("taken." + worst, 0) / harm, write.call(counts.get("defense.shield", 0))])
	var slain: Array[String] = []
	for kind in _model.KINDS:
		if counts.get("slain." + kind, 0) > 0:
			slain.append("%d %s" % [counts["slain." + kind], kind])
	out.append("Destroyed: %s." % ", ".join(slain))
	var charge := 0
	for name in _model.Content.REPORT_CHARGE:
		charge += counts.get("charge." + name, 0)
	out.append("Charge earned %s: kills %s, wave bounty %s, interest %s." % [write.call(charge / 100), write.call(counts.get("charge.kills", 0) / 100), write.call(counts.get("charge.bounty", 0) / 100), write.call(counts.get("charge.interest", 0) / 100)])
	if counts.get("defense.hound", 0) > 0:
		out.append("The hound caught %d strikes." % counts["defense.hound"])
	if counts.get("defense.wall", 0) > 0:
		out.append("The wall blocked %d strikes." % counts["defense.wall"])
	return out
func run_marks()->int:return _model.run_marks
func elapsed()->int:return _model.elapsed
func wave_ticks()->int:return _model.wave_ticks()
func left_over()->int:return _model.enemies.filter(func(e: Dictionary) -> bool: return e.wave < _model.wave).size()
func clock()->int:return _model.clock
func spawned()->int:return _model.spawned
func next_id()->int:return _model.next_id
func reload()->int:return _model.reload
func mend_progress()->int:return _model.mend_progress
func timers()->Dictionary:return _model.timers.duplicate(true)
func perks()->Array[String]:return _model.perks.duplicate(true)
func offer()->Array[String]:return _model.offer.duplicate(true)
func aim()->float:return _model.aim
func last_shot()->Dictionary:return _model.last_shot.duplicate(true)
func fallen()->Array[Dictionary]:return _model.fallen.duplicate(true)
func has_active_run() -> bool:
	return _model.has_active_run()
func level(stat: String) -> int:
	return _model.level(stat)
func fx(effect: String) -> int:
	return _model.fx(effect)
func weapon_damage() -> int:
	return _model.weapon_damage()
func reload_rate() -> int:
	return _model.reload_rate()
func attacks_per_second() -> float:
	return _model.attacks_per_second()
func max_health() -> int:
	return _model.max_health()
func max_shield() -> int:
	return _model.max_shield()
func fire_range() -> int:
	return _model.fire_range()
func armor() -> int:
	return _model.armor()
func damage_taken(raw: int) -> int:
	return _model.damage_taken(raw)
func stat_text(stat: String) -> String:
	return _model.stat_text(stat)
func unlocked_tier() -> int:
	return _model.unlocked_tier()
func select_tier(value: int) -> bool:
	return _model.select_tier(value)
func next_milestone() -> Array:
	return _model.next_milestone()
func workshop_max() -> int:
	return _model.workshop_max()
func workshop_cost(stat: String) -> int:
	return _model.workshop_cost(stat)
func run_cost(stat: String) -> int:
	return _model.run_cost(stat)
func can_upgrade(stat: String) -> bool:
	return _model.can_upgrade(stat)
func upgrade_preview(stat: String, amount: int) -> Dictionary:
	return _model.upgrade_preview(stat, amount)
func upgrade(stat: String) -> bool:
	return _model.upgrade(stat)
func start(player_seed: int = 0, now: int = 0) -> bool:
	return _model.start(player_seed,now)
func start_raid(player_seed: int, now: int, tier_number: int) -> bool:
	return _model.start_raid(player_seed,now,tier_number)
func take_perk(id: String) -> bool:
	return _model.take_perk(id)
func equip_build(id: String) -> bool:
	return _model.equip_build(id)
func set_targeting(value: String) -> bool:
	return _model.set_targeting(value)
func pause() -> bool:
	return _model.pause()
func resume() -> bool:
	return _model.resume()
func set_speed(value: int) -> bool:
	return _model.set_speed(value)
func retire() -> bool:
	return _model.retire()
func advance(ticks: int) -> void:
	_model.advance(ticks)
func count_base_tick() -> void:
	_model.count_base_tick()
func return_bars(lost: int) -> void:
	_model.return_bars(lost)
func spawns_waiting() -> bool:
	return _model.spawns_waiting()
static func _levels() -> Dictionary:
	return Content._levels()
static func _no_best() -> Array[int]:
	return Content._no_best()
# The record list as saved: the open-from-the-start tiers, and past them only up to
# the last tier with a record, so a game that never went past tier ten saves the
# same ten numbers it always did.
func _saved_best() -> Array[int]:
	var size := Content.OPEN_TIERS
	for i in range(_model.best.size()):
		if _model.best[i] > 0:
			size = maxi(size, i + 1)
	return _model.best.slice(0, mini(size, _model.best.size()))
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
static func shield_cap(bonus: int) -> int:
	return Content.shield_cap(bonus)
static func milestones_between(record: int, reached: int) -> Array:
	return Content.milestones_between(record,reached)
static func _repeat_after(record: int) -> int:
	return Content._repeat_after(record)
static func workshop_max_for(tier_number: int) -> int:
	return Content.workshop_max_for(tier_number)
static func checked_kit(wanted: Variant) -> Dictionary:
	return Content.checked_kit(wanted)
static func seed_for(player_seed: int, serial: int) -> int:
	return Content.seed_for(player_seed,serial)
static func due_spawns(wave_number: int, ticks: int) -> int:
	return Content.due_spawns(wave_number,ticks)
static func wave_reward(wave_number: int, tier_number: int, ruleset: String = Content.RULES) -> int:
	return Content.wave_reward(wave_number,tier_number,ruleset)

func take_marks(amount:int)->bool:
	if amount<0 or _model.marks<amount:return false
	_model.marks-=amount
	return true
func give_marks(amount:int)->int:
	if amount<0:return 0
	var paid:=mini(amount,LIMIT-_model.marks)
	_model.marks+=paid
	return paid
func credit_raid_marks(amount:int)->int:
	var paid:=give_marks(amount)
	_model.run_marks+=paid
	if not _model.summary.is_empty():_model.summary.marks=_model.run_marks
	return paid
func configure_ward(value:int)->void:_model.ward=value
# The guardian rank decides how many tiers may open.
func configure_rank(rank:int)->void:_model.open_tiers=Content.open_tiers_for(rank)
func open_tiers()->int:return _model.open_tiers
static func milestone_pay(milestone:Array,tier_number:int)->int:return Content.milestone_pay(milestone,tier_number)
func configure_draught(value:int)->void:_model.draught=value
func configure_loadout(value:Dictionary)->void:_model.loadout=value.duplicate(true)
func clear_pending_bars()->void:_model.pending_bars=0
func can_raise_power(bars:int)->bool:return _model.power<MineBalance.power_max and bars>=MineBalance.power_bars
func raise_power(payment)->bool:
	if _model.power>=MineBalance.power_max or payment==null or not payment.pay([[0,MineBalance.power_bars]]):return false
	_model.power+=1
	return true
func encode_run()->Dictionary:return _Codec.encode(_model)
func restore_run(saved:Variant)->String:return _Codec.restore(saved,_model)
func seed_cleared()->void:_Codec.seed_cleared(_model)
func encode_wallet()->Dictionary:return {"marks":str(_model.marks),"power":_model.power}
func restore_wallet(saved:Dictionary)->bool:
	var marks:Variant=saved.get("marks")
	if not (marks is String and marks.is_valid_int() and marks.to_int()>=0 and str(marks.to_int())==marks and Saved.level(saved.get("power"),1)):return false
	_model.marks=marks.to_int()
	_model.power=int(saved.power)
	return true
# Later stats are left out until they are bought, so an unchanged save keeps its bytes.
func encode_defense()->Dictionary:
	var out:={"tier":_model.tier,"workshop":Content.without_unused(_model.workshop),"best":_saved_best()}
	# Left out until a Cinder is earned, so an unchanged save keeps its bytes.
	if _model.cinders>0 or not _model.cinder_ups.is_empty():
		out["cinders"]={"owned":str(_model.cinders),"ups":_model.cinder_ups.duplicate()}
	return out
func _restore_cinders(saved:Variant)->bool:
	if saved==null:return true
	if not saved is Dictionary or not saved.get("owned") is String or not saved.get("ups") is Dictionary:return false
	var owned:String=saved.owned
	if not owned.is_valid_int() or owned.to_int()<0 or owned.to_int()>_model.LIMIT or str(owned.to_int())!=owned:return false
	var ups:={}
	for id in saved.ups:
		if not Content.CINDER_UPGRADES.has(id) or not Saved.whole(saved.ups[id],1,Content.CINDER_UPGRADES[id].max):return false
		ups[id]=int(saved.ups[id])
	_model.cinders=owned.to_int()
	_model.cinder_ups=ups
	return true
func restore_defense(saved:Variant)->bool:
	if not saved is Dictionary or not saved.get("workshop") is Dictionary or not saved.get("best") is Array:
		return false
	# A record per tier. A shorter list is from a game with fewer tiers, and records
	# of tiers no longer offered are kept.
	if saved.best.is_empty() or saved.best.size() > Content.BEST_TIERS_MAX:
		return false
	if saved.best.size() > _model.best.size():
		_model.best.resize(saved.best.size())
	for i in range(saved.best.size()):
		if not Saved.whole(saved.best[i],0,_model.MAX_BEST):
			return false
		_model.best[i] = int(saved.best[i])
	for stat in _model.STATS:
		# Later stats are missing from older saves.
		if _model.LATER_STATS.has(stat) and not saved.workshop.has(stat):
			_model.workshop[stat] = 0
			continue
		if not Saved.level(saved.workshop.get(stat)):
			return false
		_model.workshop[stat] = int(saved.workshop[stat])
	if not Saved.whole(saved.get("tier"),1,mini(_model.best.size(),Content.MAX_TIER)):
		return false
	_model.tier = int(saved.tier)
	return _restore_cinders(saved.get("cinders"))

func encode()->Dictionary:
	return {"marks":str(_model.marks),"power":_model.power,"defense":encode_defense(),"bastion_runtime":encode_run()}
func restore(saved:Dictionary)->Dictionary:
	if not restore_wallet(saved):return {"valid":false}
	if saved.has("defense") and not restore_defense(saved.defense):return {"valid":false}
	return {"valid":true,"run_problem":restore_run(saved.get("bastion_runtime"))}
func unlocked()->bool:return true
func reforge_policy()->String:return "kept"
