extends RefCounted
# Bastion tier runs: seeded waves of individual enemies, run upgrades bought with
# Charge, and a permanent workshop bought with Marks. Integer state at 20 ticks/s.
# Enemy curves follow the candidates in docs/GAME_DESIGN.md; the rest is provisional.
const LIMIT: int = 9223372036854775807
const STATS: Array[String] = ["force", "tempo", "bulwark", "plating", "mend", "salvage"]
const CATEGORIES: Dictionary = {"Attack": ["force", "tempo"], "Defense": ["bulwark", "plating", "mend"], "Utility": ["salvage"]}
# Permanent workshop levels: a base cap, raised by every tier that opens.
const WORKSHOP_BASE_MAX: int = 20
const WORKSHOP_PER_TIER: int = 3
const WORKSHOP_TOP: int = WORKSHOP_BASE_MAX + WORKSHOP_PER_TIER * (MAX_TIER - 1)
const RUN_MAX: int = 40
const MAX_TIER: int = 10
const MAX_BEST: int = 1000000000 # Bounds what a save may hold; waves have no end.
# [wave cleared, resource, amount per tier]. Each is paid once per tier. After
# the last one, REPEAT is paid every MILESTONE_STEP waves, without end.
const MILESTONES: Array = [[10, "marks", 20], [25, "bars", 5], [50, "marks", 100]]
const MILESTONE_STEP: int = 25
const REPEAT: Array = ["marks", 100]
const TIER_UNLOCK_WAVE: int = 25
const SPAWN_TICKS: int = 600
const CLEANUP_TICKS: int = 300
const SPAWN_DISTANCE: int = 1000
const ANGLE_STEPS: int = 3600
const RANGE: int = 700
const CORE_DISTANCE: int = 150
const STRIKE_INTERVAL: int = 20
const CHARGE_UNIT: int = 1600
const SHIELD: int = 20
const KINDS: Dictionary = {
	"normal": {"hp": 1.0, "damage": 1.0, "speed": 5, "charge": 3},
	"elite": {"hp": 5.0, "damage": 2.0, "speed": 4, "charge": 15},
	"boss": {"hp": 20.0, "damage": 4.0, "speed": 3, "charge": 60},
}
const EFFECT_TICKS: int = 8
const MAX_FALLEN: int = 24
# One status is authoritative. A run is active while it runs and while paused.
const IDLE: String = "idle"
const RUNNING: String = "running"
const PAUSED: String = "paused"
const FINISHED: String = "finished"
const DEFEATED: String = "defeated"
const RETIRED: String = "retired"
const REASONS: Array[String] = [DEFEATED, RETIRED]
const SPEEDS: Array[int] = [1, 2, 4]
const MAX_ENEMIES: int = 256 # Further spawns wait until there is room.
# Spawn and stat rules a run was started with. A saved run keeps them.
const RULES: String = "f2"
# Enemy growth by rules: per wave up to LATE_WAVE, per wave after it, and per
# tier. "f1" is kept for runs saved under it: its upper tiers could not be cleared.
const LATE_WAVE: int = 25
const CURVES: Dictionary = {
	"f1": {"health": [1.12, 1.12, 2.2], "damage": [1.09, 1.09, 1.8]},
	"f2": {"health": [1.12, 1.06, 1.31], "damage": [1.09, 1.04, 1.21]},
}

# Kept between runs.
var marks: int = 0
var power: int = 1
var ward: int = 0 # Bonus power from sigils.
var tier: int = 1
var workshop: Dictionary = _levels()
var best: Array[int] = _no_best()
var speed: int = 1 # Chosen run speed.
var run_serial: int = 0 # Numbers every run ever started.
var cleared_waves: int = 0 # All waves ever cleared.
var pending_bars: int = 0 # Collected by the session.
# The last run that ended, or empty. Only a record: reading it pays nothing.
var summary: Dictionary = {}

# Current or last run.
var status: String = IDLE
var running: bool:
	get:
		return status == RUNNING
var run_seed: int = 0
var rules: String = RULES # The curve set of the current run.
var start_tick: int = 0 # Session time when the run started.
var base_ticks: int = 0 # Session time spent in this run.
var paid_wave: int = 0 # Last wave paid in this run.
var run_bars: int = 0
var wave: int = 1
var health: int = 100
var shield: int = SHIELD
var charge: int = 0 # Hundredths.
var run_levels: Dictionary = _levels()
var enemies: Array[Dictionary] = []
var kills: int = 0
var run_marks: int = 0
var elapsed: int = 0 # Ticks in this wave.
var clock: int = 0
var spawned: int = 0
var next_id: int = 0
var reload: int = 0
var mend_progress: int = 0
# Read by the view only.
var aim: float = -PI / 2
var last_shot: Dictionary = {}
var fallen: Array[Dictionary] = []

static func _levels() -> Dictionary:
	var out := {}
	for stat in STATS:
		out[stat] = 0
	return out

static func _no_best() -> Array[int]:
	var out: Array[int] = []
	out.resize(MAX_TIER)
	out.fill(0)
	return out

static func enemy_count(wave_number: int) -> int:
	return mini(120, 4 + wave_number / 3)

static func enemy_health(wave_number: int, tier_number: int, kind: String = "normal", ruleset: String = RULES) -> int:
	return int(ceil(minf(8.0 * _growth(CURVES[ruleset].health, wave_number, tier_number) * KINDS[kind].hp, 1e15)))

static func enemy_damage(wave_number: int, tier_number: int, kind: String = "normal", ruleset: String = RULES) -> int:
	return int(ceil(minf(2.0 * _growth(CURVES[ruleset].damage, wave_number, tier_number) * KINDS[kind].damage, 1e15)))

static func _growth(curve: Array, wave_number: int, tier_number: int) -> float:
	var late := maxi(0, wave_number - LATE_WAVE)
	return pow(curve[0], wave_number - 1 - late) * pow(curve[1], late) * pow(curve[2], tier_number - 1)

static func enemy_kind(wave_number: int, index: int) -> String:
	if index == enemy_count(wave_number) - 1:
		if wave_number % 25 == 0:
			return "boss"
		if wave_number % 10 == 0:
			return "elite"
	return "normal"

# Approach direction depends only on tier, wave and index, so waves replay exactly.
static func spawn_step(tier_number: int, wave_number: int, index: int) -> int:
	var n := (tier_number * 73856093 + wave_number * 19349663 + index * 83492791) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return (n ^ (n >> 16)) % ANGLE_STEPS

static func angle_of(step: int) -> float:
	return TAU * float(step) / ANGLE_STEPS

static func spawn_angle(tier_number: int, wave_number: int, index: int) -> float:
	return angle_of(spawn_step(tier_number, wave_number, index))

func has_active_run() -> bool:
	return status == RUNNING or status == PAUSED

func level(stat: String) -> int:
	return workshop[stat] + (run_levels[stat] if has_active_run() else 0)

func weapon_damage() -> int:
	return (5 + 2 * level("force")) * (100 + 10 * (power + ward - 1)) / 100

func attacks_per_second() -> float:
	return 20.0 * (100 + 5 * level("tempo")) / CHARGE_UNIT

func max_health() -> int:
	return max_health_for(level("bulwark"))

static func max_health_for(bulwark: int) -> int:
	return 100 + 20 * bulwark

func armor() -> int:
	return 10 * level("plating")

func damage_taken(raw: int) -> int:
	return maxi(1, raw * 100 / (100 + armor()))

func stat_text(stat: String) -> String:
	match stat:
		"force": return "%d damage" % weapon_damage()
		"tempo": return "%.2f shots/s" % attacks_per_second()
		"bulwark": return "%d core" % max_health()
		"plating": return "%d armor" % armor()
		"mend": return "%d repair/s" % level("mend")
	return "+%d%% Charge" % (10 * level("salvage"))

func unlocked_tier() -> int:
	var out := 1
	while out < MAX_TIER and best[out - 1] >= TIER_UNLOCK_WAVE:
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
	var out: Array = MILESTONES.filter(func(m: Array) -> bool: return record < m[0] and reached >= m[0])
	for at in range(_repeat_after(record), reached + 1, MILESTONE_STEP):
		out.append([at, REPEAT[0], REPEAT[1]])
	return out

# The first repeating milestone above a record.
static func _repeat_after(record: int) -> int:
	var last: int = MILESTONES[-1][0]
	return last + MILESTONE_STEP * (maxi(0, record - last) / MILESTONE_STEP + 1)

# The cap with the tiers opened so far.
func workshop_max() -> int:
	return workshop_max_for(unlocked_tier())

static func workshop_max_for(tier_number: int) -> int:
	return WORKSHOP_BASE_MAX + WORKSHOP_PER_TIER * (clampi(tier_number, 1, MAX_TIER) - 1)

# Past the base cap the price climbs more gently, so raised caps stay reachable.
func workshop_cost(stat: String) -> int:
	var now: int = workshop[stat]
	var steep := mini(now, WORKSHOP_BASE_MAX)
	return int(ceil(5.0 * pow(1.25, steep) * pow(1.08, now - steep)))

# In whole Charge.
func run_cost(stat: String) -> int:
	return int(ceil(8.0 * pow(1.18, run_levels[stat])))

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
		charge -= run_cost(stat) * 100
		run_levels[stat] += 1
		health += max_health() - core_before
	else:
		marks -= workshop_cost(stat)
		workshop[stat] += 1
	return true

# `player_seed` and `now` are the session's; both are 0 in a bare Bastion.
func start(player_seed: int = 0, now: int = 0) -> bool:
	if has_active_run() or run_serial == LIMIT:
		return false
	run_serial += 1
	run_seed = seed_for(player_seed, run_serial)
	rules = RULES
	start_tick = now
	base_ticks = 0
	paid_wave = 0
	run_bars = 0
	run_levels = _levels()
	status = RUNNING
	wave = 1
	health = max_health()
	charge = 0
	enemies.clear()
	_clear_effects()
	kills = 0
	run_marks = 0
	clock = 0
	reload = 0
	mend_progress = 0
	next_id = 0
	_begin_wave()
	return true

# Fixed when a run starts and saved with it.
static func seed_for(player_seed: int, serial: int) -> int:
	return ("bastion.run.1:%d:%d" % [player_seed, serial]).sha256_text().left(15).hex_to_int()

# Pausing stops the Bastion only.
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

func set_speed(value: int) -> bool:
	if value == speed or not SPEEDS.has(value):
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
		"wave": wave, "cleared": paid_wave, "kills": kills,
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
	shield = SHIELD

func _tick() -> void:
	clock += 1
	elapsed += 1
	_spawn()
	_move_and_strike()
	if status != RUNNING:
		return
	_fire()
	_mend()
	var total := enemy_count(wave)
	if spawned >= total and ((enemies.is_empty() and elapsed >= SPAWN_TICKS) or elapsed >= SPAWN_TICKS + CLEANUP_TICKS):
		_clear_wave()

# How many of a wave's enemies are scheduled to have appeared after `ticks`.
static func due_spawns(wave_number: int, ticks: int) -> int:
	var total := enemy_count(wave_number)
	var out := 0
	while out < total and ticks > out * SPAWN_TICKS / total:
		out += 1
	return out

# Whether a full field is holding enemies back.
func spawns_waiting() -> bool:
	return has_active_run() and enemies.size() >= MAX_ENEMIES and spawned < due_spawns(wave, elapsed)

# Spawns are spread evenly over the spawn window, the first one immediately.
func _spawn() -> void:
	var total := enemy_count(wave)
	while spawned < total and elapsed > spawned * SPAWN_TICKS / total and enemies.size() < MAX_ENEMIES:
		var kind := enemy_kind(wave, spawned)
		var hp := enemy_health(wave, tier, kind, rules)
		var step := spawn_step(tier, wave, spawned)
		enemies.append({"id": next_id, "kind": kind, "hp": hp, "max_hp": hp, "damage": enemy_damage(wave, tier, kind, rules), "distance": SPAWN_DISTANCE, "step": step, "angle": angle_of(step), "cooldown": 0, "wave": wave, "index": spawned})
		next_id += 1
		spawned += 1

func _move_and_strike() -> void:
	for enemy in enemies:
		if enemy.distance > CORE_DISTANCE:
			enemy.distance = maxi(CORE_DISTANCE, enemy.distance - KINDS[enemy.kind].speed)
		elif enemy.cooldown > 0:
			enemy.cooldown -= 1
		else:
			enemy.cooldown = STRIKE_INTERVAL - 1
			var hit := damage_taken(enemy.damage)
			var absorbed := mini(shield, hit)
			shield -= absorbed
			health -= hit - absorbed
			if health <= 0:
				health = 0
				_finish(DEFEATED, enemy.kind)
				return

# Targets the closest enemy in range; the older enemy wins ties.
func _fire() -> void:
	reload += 100 + 5 * level("tempo")
	if reload < CHARGE_UNIT:
		return
	var target := -1
	for i in range(enemies.size()):
		if enemies[i].distance <= RANGE and (target < 0 or enemies[i].distance < enemies[target].distance):
			target = i
	if target < 0:
		reload = CHARGE_UNIT # Hold one ready shot while idle.
		return
	reload -= CHARGE_UNIT
	var enemy: Dictionary = enemies[target]
	enemy.hp -= weapon_damage()
	aim = enemy.angle
	last_shot = {"tick": clock, "angle": enemy.angle, "distance": enemy.distance}
	if enemy.hp <= 0:
		kills += 1
		charge += mini(KINDS[enemy.kind].charge * (100 + 10 * level("salvage")), LIMIT - charge)
		fallen.append({"tick": clock, "angle": enemy.angle, "distance": enemy.distance, "kind": enemy.kind})
		if fallen.size() > MAX_FALLEN:
			fallen.pop_front()
		enemies.remove_at(target)

func _mend() -> void:
	if health >= max_health():
		mend_progress = 0
		return
	mend_progress += level("mend")
	health = mini(max_health(), health + mend_progress / 20)
	mend_progress %= 20

static func wave_reward(wave_number: int, tier_number: int) -> int:
	return tier_number * (1 + wave_number / 5)

# Enemies still alive stay on the field when the cleanup time runs out.
# Pays the wave once. The best record marks which milestones are already paid.
func _clear_wave() -> void:
	_pay_marks(wave_reward(wave, tier))
	if wave > best[tier - 1]:
		for milestone in milestones_between(best[tier - 1], wave):
			if milestone[1] == "bars":
				var bars: int = milestone[2] * tier
				pending_bars += bars
				run_bars += bars
			else:
				_pay_marks(milestone[2] * tier)
		best[tier - 1] = mini(wave, MAX_BEST)
	paid_wave = wave
	cleared_waves += mini(1, LIMIT - cleared_waves)
	wave += 1
	_begin_wave()

func _pay_marks(amount: int) -> void:
	var paid := mini(amount, LIMIT - marks)
	marks += paid
	run_marks += paid
