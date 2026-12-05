extends RefCounted
## Private combat model, constructed only by its owner.
const Content=preload("res://content/bastion.gd")
const LIMIT=Content.LIMIT
const STATS=Content.STATS
const LATER_STATS=Content.LATER_STATS
const INTEREST_TOP = 30
const LUCK_TOP = 50 # Percent chance that a run upgrade is free.
static func without_unused(levels: Dictionary) -> Dictionary:
	return Content.without_unused(levels)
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
const FAST_SPEED=Content.FAST_SPEED
const CINDER_UPGRADES=Content.CINDER_UPGRADES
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

# Kept between runs.
var marks: int = 0
var power: int = 1
var ward: int = 0 # Bonus power from sigils.
var open_tiers: int = OPEN_TIERS # Tiers the guardian rank opens. Set by the session, never saved.
var draught: int = 0 # Percent less damage taken from a provision. Set by the session, never saved.
var tier: int = 1
var workshop: Dictionary = _levels()
var best: Array[int] = _no_best()
var speed: int = 1 # Chosen run speed.
var cinders: int = 0 # Earned at tenth waves; spent on Cinder upgrades.
var cinder_ups: Dictionary = {} # Upgrade id to level; owned ones only.
var run_serial: int = 0 # Numbers every run ever started.
var cleared_waves: int = 0 # All waves ever cleared.
var pending_bars: int = 0 # Collected by the session.
# The last run that ended, or empty. Only a record: reading it pays nothing.
var summary: Dictionary = {}
# What the next run takes along: {targeting, effects}, from content/tactics.gd.
var loadout: Dictionary = NO_KIT.duplicate(true)

# Current or last run.
var status: String = IDLE
var running: bool:
	get:
		return status == RUNNING
var run_seed: int = 0
var rules: String = RULES # The curve set of the current run.
var kit: Dictionary = NO_KIT.duplicate(true) # The loadout this run started with.
var mode: String = "tier" # Or "raid".
var start_tick: int = 0 # Session time when the run started.
var base_ticks: int = 0 # Session time spent in this run.
var paid_wave: int = 0 # Last wave paid in this run.
var skips: int = 0 # Wave skips left in this run.
var skipped: int = 0 # Enemies a skip removed in this run, so the saved counts still add up.
var run_bars: int = 0
var wave: int = 1
var health: int = 100
var shield: int = SHIELD
var charge: int = 0 # Hundredths.
var run_levels: Dictionary = _levels()
var enemies: Array[Dictionary] = []
var kills: int = 0
var report: Dictionary = Content.empty_report() # Battle report counters of this run.
var run_marks: int = 0
var elapsed: int = 0 # Ticks in this wave.
var clock: int = 0
var spawned: int = 0
var next_id: int = 0
var reload: int = 0
var mend_progress: int = 0
var timers: Dictionary = {} # See TIMERS; a missing one is 0.
var perks: Array[String] = [] # Run-only perks taken, in order.
var offer: Array[String] = [] # Perks to choose from now, or none.
# Read by the view only.
var aim: float = -PI / 2
var last_shot: Dictionary = {}
var fallen: Array[Dictionary] = []

static func _levels() -> Dictionary:
	return Content._levels()
static func _no_best() -> Array[int]:
	return Content._no_best()
static func empty_report() -> Dictionary:
	return Content.empty_report()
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
func has_active_run() -> bool:
	return status == RUNNING or status == PAUSED

func level(stat: String) -> int:
	return workshop[stat] + (run_levels[stat] if has_active_run() else 0)

# An effect of the run's loadout; nothing outside a run.
# Run stats add to it for the effects they feed (see STAT_EFFECTS), within its bounds.
func fx(effect: String) -> int:
	if not has_active_run():
		return 0
	var out: int = kit.effects.get(effect, 0)
	for stat in STAT_EFFECTS:
		if STAT_EFFECTS[stat][0] == effect:
			out += mini(level(stat) * STAT_EFFECTS[stat][1], STAT_EFFECTS[stat][2])
	return mini(out, Tactics.EFFECTS[effect].high)

func weapon_damage() -> int:
	return maxi(1, (5 + 2 * level("force")) * (100 + 10 * (power + ward - 1)) / 100 * (100 + fx("damage")) / 100)

func reload_rate() -> int:
	var rate := maxi(10, (100 + 5 * level("tempo")) * (100 + fx("tempo")) / 100)
	return rate * 2 if timers.get("burst", 0) > 0 else rate

static func reload_cap(ticks: int) -> int:
	return Content.reload_cap(ticks)

func attacks_per_second() -> float:
	return 20.0 * reload_rate() / CHARGE_UNIT

func max_health() -> int:
	return health_cap(level("bulwark"), fx("health"))

static func max_health_for(bulwark: int) -> int:
	return Content.max_health_for(bulwark)
static func health_cap(bulwark: int, percent: int) -> int:
	return Content.health_cap(bulwark,percent)
func max_shield() -> int:
	return shield_cap(fx("shield"))

static func shield_cap(bonus: int) -> int:
	return Content.shield_cap(bonus)
func fire_range() -> int:
	return RANGE + fx("range")

func armor() -> int:
	return 10 * level("plating")

func damage_taken(raw: int) -> int:
	return maxi(1, raw * 100 / (100 + armor()) * (100 - draught) / 100)

func stat_text(stat: String) -> String:
	match stat:
		"force": return "%d damage" % weapon_damage()
		"tempo": return "%.2f shots/s" % attacks_per_second()
		"bulwark": return "%d core" % max_health()
		"plating": return "%d armor" % armor()
		"mend": return "%d repair/s" % (level("mend") + fx("mend"))
		"precision": return "%d%% crit, double damage" % mini(level("precision"), STAT_EFFECTS.precision[2])
		"split": return "%d%% of shots hit a second enemy" % mini(level("split"), STAT_EFFECTS.split[2])
		"bounty": return "+%d Charge each wave, more later" % level("bounty")
		"interest": return "+%.1f%% of unspent Charge each wave" % (0.5 * mini(level("interest"), INTEREST_TOP))
		"luck": return "%d%% chance an upgrade is free" % mini(2 * level("luck"), LUCK_TOP)
		"barbs": return "%d%% of a shot back at attackers" % mini(2 * level("barbs"), STAT_EFFECTS.barbs[2])
	return "+%d%% Charge" % (10 * level("salvage"))

func unlocked_tier() -> int:
	var out := 1
	while out < mini(open_tiers, best.size()) and best[out - 1] >= TIER_UNLOCK_WAVE:
		out += 1
	return out

func select_tier(value: int) -> bool:
	if has_active_run() or value < 1 or value > unlocked_tier():
		return false
	tier = value
	return true

# The next unpaid milestone for the selected tier. There is always one.
func next_milestone() -> Array:
	for milestone in MILESTONES:
		if best[tier - 1] < milestone[0]:
			return milestone
	return [_repeat_after(best[tier - 1]), REPEAT[0], REPEAT[1]]

# Milestones first reached when a tier's record rises from one wave to another.
static func milestones_between(record: int, reached: int) -> Array:
	return Content.milestones_between(record,reached)
static func _repeat_after(record: int) -> int:
	return Content._repeat_after(record)
func workshop_max() -> int:
	return workshop_max_for(unlocked_tier())

static func workshop_max_for(tier_number: int) -> int:
	return Content.workshop_max_for(tier_number)
func workshop_cost(stat: String) -> int:
	return _workshop_cost_at(workshop[stat])

static func _workshop_cost_at(now: int) -> int:
	var steep := mini(now, WORKSHOP_BASE_MAX)
	return int(ceil(5.0 * pow(1.25, steep) * pow(1.08, now - steep)))

# In whole Charge.
func run_cost(stat: String) -> int:
	return _run_cost_at(run_levels[stat])

static func _run_cost_at(now: int) -> int:
	return int(ceil(8.0 * pow(1.18, now)))

# What buying `amount` levels of a stat in a row would do, without buying: {count,
# cost, level}. An amount below 1 means as many as can be paid for. The cost is in
# Charge during a run and in Marks otherwise. Reads state only.
func upgrade_preview(stat: String, amount: int) -> Dictionary:
	var active := has_active_run()
	var now: int = run_levels[stat] if active else workshop[stat]
	var top: int = RUN_MAX if active else workshop_max()
	var budget: int = charge / 100 if active else marks
	var want: int = amount if amount > 0 else top
	var count := 0
	var cost := 0
	while count < want and now + count < top:
		var next: int = _run_cost_at(now + count) if active else _workshop_cost_at(now + count)
		if cost + next > budget:
			break
		cost += next
		count += 1
	return {"count": count, "cost": cost, "level": now + count}

func can_upgrade(stat: String) -> bool:
	if has_active_run():
		return run_levels[stat] < RUN_MAX and charge >= run_cost(stat) * 100
	return workshop[stat] < workshop_max() and marks >= workshop_cost(stat)

# Buys a run upgrade during a run and a workshop upgrade otherwise.
func upgrade(stat: String) -> bool:
	if not STATS.has(stat) or not can_upgrade(stat):
		return false
	var core_before := max_health()
	if has_active_run():
		# A lucky purchase is free. The roll depends on the run, its clock and the levels bought.
		var free: bool = _roll(977 + run_levels.values().reduce(func(a, b): return a + b, 0)) < mini(2 * level("luck"), LUCK_TOP)
		if not free:
			charge -= run_cost(stat) * 100
		run_levels[stat] += 1
		health += max_health() - core_before
	else:
		marks -= workshop_cost(stat)
		workshop[stat] += 1
	return true

# `player_seed` and `now` are the session's; both are 0 in a bare Bastion.
func cinder_level(id: String) -> int:
	return int(cinder_ups.get(id, 0))

# Cinders the next level costs, or -1 at the top or for an unknown upgrade.
func cinder_cost(id: String) -> int:
	if not Content.CINDER_UPGRADES.has(id) or cinder_level(id) >= Content.CINDER_UPGRADES[id].max:
		return -1
	return Content.CINDER_UPGRADES[id].base * (cinder_level(id) + 1)

func buy_cinder(id: String) -> bool:
	var cost := cinder_cost(id)
	if cost < 0 or cinders < cost:
		return false
	cinders -= cost
	cinder_ups[id] = cinder_level(id) + 1
	return true

# The wave a new tier run begins at: past the record by no more than a head start.
func start_wave() -> int:
	return mini(1 + Content.HEADSTART_STEP * cinder_level("headstart"), best[tier - 1] + 1)

# Skips the current wave when it lies within the tier's record: the wave is cleared
# and paid as if fought. Costs one of the run's skips.
func skip_wave() -> bool:
	if status != RUNNING or mode != "tier" or skips < 1 or wave > best[tier - 1]:
		return false
	skips -= 1
	skipped += enemies.size()
	enemies.clear()
	spawned = enemy_count(wave)
	_clear_wave()
	return true

func start(player_seed: int = 0, now: int = 0) -> bool:
	if has_active_run() or run_serial == LIMIT:
		return false
	run_serial += 1
	run_seed = seed_for(player_seed, run_serial)
	rules = RULES
	mode = "tier"
	kit = checked_kit(loadout)
	start_tick = now
	base_ticks = 0
	paid_wave = 0
	run_bars = 0
	run_levels = _levels()
	status = RUNNING
	wave = start_wave()
	paid_wave = wave - 1
	skips = cinder_level("skips")
	skipped = 0
	health = max_health()
	charge = 0
	enemies.clear()
	_clear_effects()
	kills = 0
	report = Content.empty_report()
	run_marks = 0
	clock = 0
	reload = 0
	mend_progress = 0
	timers = {}
	perks.clear()
	offer.clear()
	next_id = 0
	_begin_wave()
	return true

# A raid on a tier whose record is past its waves.
func start_raid(player_seed: int, now: int, tier_number: int) -> bool:
	if has_active_run() or tier_number < 1 or tier_number > open_tiers or tier_number > best.size() or best[tier_number - 1] < RAID_LAST:
		return false
	tier = tier_number
	if not start(player_seed, now):
		return false
	mode = "raid"
	wave = RAID_FIRST
	paid_wave = RAID_FIRST - 1
	_begin_wave()
	return true

# A loadout as a run may carry it: a known targeting and effects within their
# bounds, or none at all.
static func checked_kit(wanted: Variant) -> Dictionary:
	return Content.checked_kit(wanted)
func _powers() -> void:
	if timers.get("burst", 0) > 0:
		timers.burst -= 1
	# Each carried power keeps its own cooldown (Shockwave keeps the first save key, "power").
	if fx("overdrive") > 0 and _ready("overdrive"):
		timers.burst = TIMERS.burst
		timers.overdrive = TIMERS.overdrive
	if fx("shockwave") > 0 and _ready("power") and enemies.filter(func(e: Dictionary) -> bool: return e.distance <= SHOCK_NEAR).size() >= SHOCK_CROWD:
		for enemy in enemies:
			if enemy.distance <= SHOCK_REACH:
				enemy.distance = SHOCK_BACK
		timers.power = TIMERS.power
	if fx("deathwave") > 0 and _ready("deathwave") and not enemies.is_empty():
		var veiled := _veiled()
		for enemy in enemies.duplicate():
			_hit(enemy, maxi(1, enemy.max_hp / (20 if KINDS[enemy.kind].get("boss", false) else 5)), veiled, "power")
		for i in range(enemies.size() - 1, -1, -1):
			if enemies[i].hp <= 0:
				enemies.remove_at(i)
		timers.deathwave = TIMERS.deathwave
	if fx("blackhole") > 0 and _ready("blackhole") and enemies.size() > 1:
		var total := 0
		for enemy in enemies:
			total += enemy.distance
		var middle := total / enemies.size()
		for enemy in enemies:
			if not KINDS[enemy.kind].get("boss", false):
				enemy.distance = middle
		timers.blackhole = TIMERS.blackhole

# Counts a power's cooldown down; true on the tick it is ready.
func _ready(key: String) -> bool:
	if timers.get(key, 0) > 0:
		timers[key] -= 1
		return false
	return true

# A drone that shoots or repairs, and the hound that waits to catch a strike.
func _helpers() -> void:
	if timers.get("hound", 0) > 0:
		timers.hound -= 1
	if fx("drone_shot") == 0 and fx("drone_mend") == 0 and fx("orbs") == 0:
		return
	if timers.get("drone", 0) > 0:
		timers.drone -= 1
		return
	if fx("orbs") > 0:
		var near := -1
		for i in range(enemies.size()):
			if enemies[i].distance <= Content.ORB_REACH and (near < 0 or enemies[i].distance < enemies[near].distance):
				near = i
		if near < 0:
			return
		if _hit(enemies[near], maxi(1, weapon_damage() * fx("orbs") / 100), _veiled(), "drone"):
			enemies.remove_at(near)
		timers.drone = Content.ORB_TICKS
		return
	if fx("drone_mend") > 0:
		health = mini(max_health(), health + maxi(1, max_health() * fx("drone_mend") / 100))
		timers.drone = DRONE_MEND_TICKS
		return
	var weakest := -1
	var reach := fire_range()
	for i in range(enemies.size()):
		if enemies[i].distance <= reach and (weakest < 0 or enemies[i].hp < enemies[weakest].hp):
			weakest = i
	if weakest < 0:
		return # Ready, waiting for a target.
	if _hit(enemies[weakest], maxi(1, weapon_damage() * fx("drone_shot") / 100), _veiled(), "drone"):
		enemies.remove_at(weakest)
	timers.drone = DRONE_SHOT_TICKS

# Perks offered after a wave: a seeded pick of those not yet taken.
func _offer_perks() -> void:
	var left: Array = Tactics.PERKS.filter(func(p: Dictionary) -> bool: return not perks.has(p.id))
	offer.clear()
	var n := ("bastion.perk:%d:%d" % [run_seed, wave]).sha256_text().left(8).hex_to_int()
	while not left.is_empty() and offer.size() < PERK_CHOICES:
		offer.append(left.pop_at(n % left.size()).id)
		n /= 7

# Takes one offered perk: its effects join the run's for the rest of it.
func take_perk(id: String) -> bool:
	if not has_active_run() or not offer.has(id):
		return false
	var core_before := max_health()
	var gained: Dictionary = Tactics.perk(id).effects
	for effect in gained:
		kit.effects[effect] = clampi(kit.effects.get(effect, 0) + gained[effect], Tactics.EFFECTS[effect].low, Tactics.EFFECTS[effect].high)
	health += maxi(0, max_health() - core_before)
	perks.append(id)
	offer.clear()
	return true

# The pacing probe's way to try an example build with every part at its top.
func equip_build(id: String) -> bool:
	if not BUILDS.has(id):
		return false
	var levels := {}
	for card in BUILDS[id].cards:
		levels[card] = Tactics.CARD_MAX
	loadout = Tactics.kit_for(BUILDS[id], levels)
	return true

# Changes how the running run aims, and what the next one starts with.
func set_targeting(value: String) -> bool:
	if not Tactics.TARGETS.has(value):
		return false
	var changed: bool = loadout.get("targeting") != value or (has_active_run() and kit.targeting != value)
	loadout.targeting = value
	if has_active_run():
		kit.targeting = value
	return changed

# Fixed when a run starts and saved with it.
static func seed_for(player_seed: int, serial: int) -> int:
	return Content.seed_for(player_seed,serial)
func pause() -> bool:
	if status != RUNNING:
		return false
	status = PAUSED
	return true

func resume() -> bool:
	if status != PAUSED:
		return false
	status = RUNNING
	return true

func speeds() -> Array[int]:
	var all: Array[int] = SPEEDS.duplicate()
	if cinder_level("tempo") > 0:
		all.append(Content.FAST_SPEED)
	return all

func set_speed(value: int) -> bool:
	if value == speed or not speeds().has(value):
		return false
	speed = value
	return true

# Ends the run. Marks and milestones already earned are kept.
func retire() -> bool:
	if not has_active_run():
		return false
	_finish(RETIRED, "")
	return true

# Runs `ticks` combat ticks of a running run.
func advance(ticks: int) -> void:
	for i in range(ticks):
		if status != RUNNING:
			return
		_tick()

# One step of session time, counted for a run that is fighting.
func count_base_tick() -> void:
	if status == RUNNING:
		base_ticks += 1

# Records the run once, with the core as it was, and drops unspent Charge.
func _finish(reason: String, source: String) -> void:
	var final_health := max_health()
	var final_stats := {}
	for stat in STATS:
		final_stats[stat] = level(stat)
	summary = {
		"run": run_serial, "reason": reason, "source": source, "tier": tier,
		"wave": wave, "cleared": paid_wave, "kills": kills, "report": report.duplicate(),
		"base_ticks": base_ticks, "combat_ticks": clock,
		"marks": run_marks, "bars": run_bars, "unspent": charge,
		"health": health, "max_health": final_health, "stats": final_stats,
	}
	status = FINISHED
	charge = 0

# Bars the session had no room for were never earned.
func return_bars(lost: int) -> void:
	run_bars -= lost
	if status == FINISHED and not summary.is_empty():
		summary.bars = run_bars

func _clear_effects() -> void:
	aim = -PI / 2
	last_shot = {}
	fallen.clear()

func _begin_wave() -> void:
	elapsed = 0
	spawned = 0
	shield = max_shield()
	timers.erase("stand")
	timers.erase("wall")

func _tick() -> void:
	clock += 1
	elapsed += 1
	_spawn()
	_move_and_strike()
	if status != RUNNING:
		return
	_powers()
	_helpers()
	_fire()
	_mend()
	var total := enemy_count(wave)
	var timed: bool = Content.overlaps(rules)
	if spawned >= total and ((timed and elapsed >= Content.OVERLAP_TICKS) or (enemies.is_empty() and elapsed >= SPAWN_TICKS) or elapsed >= SPAWN_TICKS + CLEANUP_TICKS):
		_clear_wave()

# How many of a wave's enemies are scheduled to have appeared after `ticks`.
static func due_spawns(wave_number: int, ticks: int) -> int:
	return Content.due_spawns(wave_number,ticks)
# Ticks a wave lasts at most: its own timer when waves overlap.
func wave_ticks() -> int:
	return Content.OVERLAP_TICKS if Content.overlaps(rules) else SPAWN_TICKS + CLEANUP_TICKS

func spawns_waiting() -> bool:
	return has_active_run() and enemies.size() >= MAX_ENEMIES and spawned < due_spawns(wave, elapsed)

# Spawns are spread evenly over the spawn window, the first one immediately.
func _spawn() -> void:
	var total := enemy_count(wave)
	while spawned < total and elapsed > spawned * SPAWN_TICKS / total and enemies.size() < MAX_ENEMIES:
		var kind := enemy_kind(wave, spawned, tier, rules)
		if mode == "raid" and kind == "normal" and spawned % RAID_ELITE == RAID_ELITE - 1:
			kind = "elite"
		var hp := enemy_health(wave, tier, kind, rules)
		var step := spawn_step(tier, wave, spawned)
		enemies.append({"id": next_id, "kind": kind, "hp": hp, "max_hp": hp, "damage": enemy_damage(wave, tier, kind, rules), "distance": SPAWN_DISTANCE, "step": step, "angle": angle_of(step), "cooldown": 0, "wave": wave, "index": spawned})
		next_id += 1
		spawned += 1

func _move_and_strike() -> void:
	var struck: Array = []
	for enemy in enemies:
		# A Veiler hangs back through its own wave, then closes in like the rest.
		var stop: int = KINDS[enemy.kind].get("hold", CORE_DISTANCE) if enemy.wave == wave else CORE_DISTANCE
		stop = maxi(stop, KINDS[enemy.kind].get("stand", 0)) # A gunner never closes in.
		if enemy.distance > stop:
			enemy.distance = maxi(stop, enemy.distance - KINDS[enemy.kind].speed)
		elif stop > CORE_DISTANCE and not KINDS[enemy.kind].has("stand"):
			continue # Holding back, it only veils the others.
		elif enemy.cooldown > 0:
			enemy.cooldown -= 1
		else:
			enemy.cooldown = KINDS[enemy.kind].get("rate", STRIKE_INTERVAL) - 1
			if fx("wall") > timers.get("wall", 0) and not KINDS[enemy.kind].get("breach", false):
				timers.wall = timers.get("wall", 0) + 1 # The wall takes this one.
				_tally("defense.wall", 1)
				continue
			var hit := damage_taken(enemy.damage)
			if fx("hound") > 0 and timers.get("hound", 0) == 0:
				timers.hound = 20 * (12 - fx("hound")) # The hound catches this one.
				_tally("defense.hound", 1)
				continue
			var absorbed := 0 if KINDS[enemy.kind].get("breach", false) else mini(shield, hit)
			_tally("defense.shield", absorbed)
			_tally("taken." + enemy.kind, mini(health, hit - absorbed))
			shield -= absorbed
			health -= hit - absorbed
			struck.append(enemy)
			if KINDS[enemy.kind].has("leech"):
				enemy.hp = mini(enemy.max_hp, enemy.hp + maxi(1, enemy.max_hp * KINDS[enemy.kind].leech / 100))
			if fx("laststand") > 0 and health > 0 and health * 100 < max_health() * 30 and timers.get("stand", 0) == 0:
				timers.stand = 1 # Last stand: once a wave, a shield of a quarter of the core.
				shield = max_shield() + max_health() / 4
			if health <= 0:
				health = 0
				_finish(DEFEATED, enemy.kind)
				return
	# Retaliation lands after every strike of the tick, so the field does not change under the loop.
	if fx("thorns") > 0 and not struck.is_empty():
		var veiled := _veiled()
		var back := maxi(1, weapon_damage() * fx("thorns") / 100)
		var slain := false
		for enemy in struck:
			slain = _hit(enemy, back, veiled, "thorns") or slain
		if slain:
			for i in range(enemies.size() - 1, -1, -1):
				if enemies[i].hp <= 0:
					enemies.remove_at(i)

# Targets by the run's targeting among the enemies in range; the older enemy
# wins ties. A scattered part of the shot hits the next pick.
func _fire() -> void:
	reload += reload_rate()
	if reload < CHARGE_UNIT:
		return
	var target := _pick(-1)
	if target < 0:
		reload = CHARGE_UNIT # Hold one ready shot while idle.
		return
	reload -= CHARGE_UNIT
	var enemy: Dictionary = enemies[target]
	aim = enemy.angle
	last_shot = {"tick": clock, "angle": enemy.angle, "distance": enemy.distance}
	var damage := weapon_damage()
	var source := "shots"
	if fx("crit") > 0 and _roll(enemy.id) < fx("crit"):
		damage *= 2
		source = "crits"
		last_shot["crit"] = true
	var second := _pick(target) if fx("scatter") > 0 else -1
	if second >= 0:
		last_shot["second"] = {"angle": enemies[second].angle, "distance": enemies[second].distance}
	var veiled := _veiled()
	var killed := _hit(enemy, damage, veiled, source)
	if second >= 0:
		killed = _hit(enemies[second], maxi(1, damage * fx("scatter") / 100), veiled, "scatter") or killed
	if killed:
		for i in range(enemies.size() - 1, -1, -1):
			if enemies[i].hp <= 0:
				enemies.remove_at(i)

# A whole number from 0 to 99 that depends only on the run's seed, the tick and `salt`.
func _roll(salt: int) -> int:
	var x: int = (run_seed + clock * 7919 + salt * 104729) & 0xFFFFFFFF
	x = ((x ^ (x >> 15)) * 2246822519) & 0xFFFFFFFF
	x = ((x ^ (x >> 13)) * 3266489917) & 0xFFFFFFFF
	return (x ^ (x >> 16)) % 100

# The enemy in range the targeting prefers, other than `skip`, or -1.
func _pick(skip: int) -> int:
	var reach := fire_range()
	var out := -1
	for i in range(enemies.size()):
		if i != skip and enemies[i].distance <= reach and (out < 0 or _prefers(enemies[i], enemies[out])):
			out = i
	return out

# Strict order of preference. Equal keys fall back to distance, then to the lower
# enemy id, so a tie never depends on where an enemy sits in the list.
func _prefers(a: Dictionary, b: Dictionary) -> bool:
	var key := 0
	match kit.targeting:
		"farthest": key = signi(a.distance - b.distance) * -1
		"weakest": key = signi(a.hp - b.hp)
		"toughest": key = signi(a.hp - b.hp) * -1
	if key == 0 and kit.targeting != "farthest":
		key = signi(a.distance - b.distance)
	if key == 0:
		key = signi(a.id - b.id)
	return key < 0

# Whether a Veiler is on the field.
func _veiled() -> bool:
	for enemy in enemies:
		if enemy.kind == "veiler":
			return true
	return false

# One hit, after carapace and veil. True when it killed.
func _hit(enemy: Dictionary, damage: int, veiled: bool, source: String = "shots") -> bool:
	var guard: int = KINDS[enemy.kind].get("guard", 0) * (100 - clampi(fx("pierce"), 0, 100)) / 100
	damage = damage * (100 - guard) / 100
	if veiled and enemy.kind != "veiler":
		damage = damage * (100 - VEIL) / 100
	_tally("dealt." + source, mini(enemy.hp, maxi(1, damage)))
	enemy.hp -= maxi(1, damage)
	if enemy.hp > 0:
		if fx("knock") > 0 and not KINDS[enemy.kind].get("boss", false):
			enemy.distance = mini(SPAWN_DISTANCE, enemy.distance + fx("knock"))
		return false
	for i in range(KINDS[enemy.kind].get("brood", 0)):
		if enemies.size() < MAX_ENEMIES:
			var hp := enemy_health(enemy.wave, tier, "skitter", rules)
			enemies.append({"id": next_id, "kind": "skitter", "hp": hp, "max_hp": hp, "damage": enemy_damage(enemy.wave, tier, "skitter", rules), "distance": enemy.distance, "step": enemy.step, "angle": enemy.angle, "cooldown": 0, "wave": enemy.wave, "index": enemy.index})
			next_id += 1
	kills += 1
	var salvage := mini(KINDS[enemy.kind].charge * maxi(0, 100 + 10 * level("salvage") + fx("charge")), LIMIT - charge)
	charge += salvage
	_tally("slain." + enemy.kind, 1)
	_tally("charge.kills", salvage)
	fallen.append({"tick": clock, "angle": enemy.angle, "distance": enemy.distance, "kind": enemy.kind})
	if fallen.size() > MAX_FALLEN:
		fallen.pop_front()
	return true

func _mend() -> void:
	var regen := fx("regen")
	if regen > 0 and clock % 20 == 0:
		shield = mini(max_shield(), shield + regen)
	if health >= max_health():
		mend_progress = 0
		return
	mend_progress += level("mend") + fx("mend")
	health = mini(max_health(), health + mend_progress / 20)
	mend_progress %= 20

static func idle_marks(seconds: int, record: int, tier_number: int) -> int:
	return Content.idle_marks(seconds,record,tier_number)

# Marks earned by the defense while the app was closed. Returns what was paid.
func idle_gain(seconds: int) -> int:
	var paid := mini(Content.idle_marks(seconds, best[tier - 1], tier), LIMIT - marks)
	marks += paid
	return paid

static func wave_reward(wave_number: int, tier_number: int, ruleset: String = Content.RULES) -> int:
	return Content.wave_reward(wave_number,tier_number,ruleset)
# Charge paid when a wave is cleared: a bounty that grows with the wave, and interest on
# what is still unspent (half a percent a level, at most fifteen).
func _pay_wave_charge() -> void:
	var bounty: int = level("bounty") * (100 + 10 * wave)
	var interest: int = charge * mini(level("interest"), INTEREST_TOP) / 200
	var gain: int = bounty + interest
	charge += mini(gain, LIMIT - charge)
	_tally("charge.bounty", bounty)
	_tally("charge.interest", interest)

# Adds to one battle report counter; a counter stops at LIMIT.
func _tally(key: String, amount: int) -> void:
	if amount > 0:
		report[key] = LIMIT if report[key] > LIMIT - amount else report[key] + amount

func _clear_wave() -> void:
	_pay_wave_charge()
	if mode == "tier" and wave > best[tier - 1]:
		cinders += mini(Content.cinder_reward(wave, tier), LIMIT - cinders)
	_pay_marks(wave_reward(wave, tier, rules) * maxi(0, 100 + fx("marks") + 50 * fx("goldcore")) / 100)
	if wave > best[tier - 1]:
		for milestone in milestones_between(best[tier - 1], wave):
			if milestone[1] == "bars":
				var bars: int = Content.milestone_pay(milestone, tier)
				pending_bars += bars
				run_bars += bars
			else:
				_pay_marks(Content.milestone_pay(milestone, tier))
		best[tier - 1] = mini(wave, MAX_BEST)
	paid_wave = wave
	if mode == "raid" and wave >= RAID_LAST:
		cleared_waves += mini(1, LIMIT - cleared_waves)
		_finish(RAIDED, "")
		return
	if rules != "f1" and rules != "f2" and wave % PERK_EVERY == 0:
		_offer_perks()
	cleared_waves += mini(1, LIMIT - cleared_waves)
	wave += 1
	_begin_wave()

func _pay_marks(amount: int) -> void:
	var paid := mini(amount, LIMIT - marks)
	marks += paid
	run_marks += paid
