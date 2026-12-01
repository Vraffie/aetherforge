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
	# Threats of the "f3" rules, each with a counter. `guard` is the percent of
	# every hit a carapace stops; `hold` is where a Veiler waits out its own wave.
	"skitter": {"hp": 0.4, "damage": 0.5, "speed": 9, "charge": 3},
	"carapace": {"hp": 0.6, "damage": 0.8, "speed": 3, "charge": 6, "guard": 50},
	"veiler": {"hp": 0.8, "damage": 1.0, "speed": 4, "charge": 8, "hold": 600},
	# Breaks into `brood` skitters when it falls.
	"brood": {"hp": 0.6, "damage": 0.6, "speed": 4, "charge": 4, "brood": 2},
	# Bosses of the "f3" rules take turns with the first: a Titan wears a carapace,
	# a Siege engine's strikes go past the shield.
	"titan": {"hp": 10.0, "damage": 4.0, "speed": 3, "charge": 60, "guard": 50, "boss": true},
	"siege": {"hp": 16.0, "damage": 3.0, "speed": 3, "charge": 60, "breach": true, "boss": true},
}
const BOSSES: Array[String] = ["siege", "boss", "titan"] # By (wave / 25) % 3.
# While a Veiler lives, every other enemy takes this percent less damage.
const VEIL: int = 15
# Waves from which each threat joins, and its share of a wave in percent.
const THREATS: Array = [["skitter", 11, 15], ["carapace", 16, 10], ["veiler", 21, 5], ["brood", 26, 5]]
const Tactics = preload("res://content/tactics.gd")
# Example loadouts the pacing probe can try; see equip_build.
const BUILDS: Dictionary = Tactics.BUILDS
const EFFECT_TICKS: int = 8
const MAX_FALLEN: int = 24
# One status is authoritative. A run is active while it runs and while paused.
const IDLE: String = "idle"
const RUNNING: String = "running"
const PAUSED: String = "paused"
const FINISHED: String = "finished"
const DEFEATED: String = "defeated"
const RETIRED: String = "retired"
const RAIDED: String = "raided" # A raid's last wave was cleared.
const REASONS: Array[String] = [DEFEATED, RETIRED, RAIDED]
# A local raid: waves RAID_FIRST to RAID_LAST of a tier already past them, with an
# elite in every RAID_ELITE enemies. Clearing the last ends it.
const RAID_FIRST: int = 21
const RAID_LAST: int = 25
const RAID_ELITE: int = 3
const SPEEDS: Array[int] = [1, 2, 4]
const MAX_ENEMIES: int = 256 # Further spawns wait until there is room.
# Spawn and stat rules a run was started with. A saved run keeps them.
const RULES: String = "f3"
# Enemy growth by rules: per wave up to LATE_WAVE, per wave after it, and per
# tier. "f1" is kept for runs saved under it: its upper tiers could not be cleared.
const LATE_WAVE: int = 25
const CURVES: Dictionary = {
	"f1": {"health": [1.12, 1.12, 2.2], "damage": [1.09, 1.09, 1.8]},
	"f2": {"health": [1.12, 1.06, 1.31], "damage": [1.09, 1.04, 1.21]},
	# The "f2" curves with the threats above and a loadout carried by each run.
	"f3": {"health": [1.12, 1.06, 1.31], "damage": [1.09, 1.04, 1.21]},
}
const NO_KIT: Dictionary = {"targeting": "closest", "effects": {}}
# Run counters of automatic powers and helpers, with the most each may hold.
const TIMERS: Dictionary = {"power": 600, "burst": 60, "stand": 1, "drone": 40, "hound": 240}
const DRONE_SHOT_TICKS: int = 30
const DRONE_MEND_TICKS: int = 40
const SHOCK_CROWD: int = 5 # Enemies within SHOCK_NEAR that set off a Shockwave.
const SHOCK_NEAR: int = 300
const SHOCK_REACH: int = 400
const SHOCK_BACK: int = 600 # Where it throws them.
const PERK_EVERY: int = 10 # A perk is offered after every tenth wave.
const PERK_CHOICES: int = 3

# Kept between runs.
var marks: int = 0
var power: int = 1
var ward: int = 0 # Bonus power from sigils.
var draught: int = 0 # Percent less damage taken from a provision. Set by the session, never saved.
var tier: int = 1
var workshop: Dictionary = _levels()
var best: Array[int] = _no_best()
var speed: int = 1 # Chosen run speed.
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
var timers: Dictionary = {} # See TIMERS; a missing one is 0.
var perks: Array[String] = [] # Run-only perks taken, in order.
var offer: Array[String] = [] # Perks to choose from now, or none.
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

static func enemy_kind(wave_number: int, index: int, tier_number: int = 1, ruleset: String = RULES) -> String:
	if index == enemy_count(wave_number) - 1:
		if wave_number % 25 == 0:
			return BOSSES[(wave_number / 25) % 3] if ruleset == "f3" else "boss"
		if wave_number % 10 == 0:
			return "elite"
	if ruleset == "f3":
		var roll := spawn_step(tier_number, wave_number, index + 7919) % 100
		for threat in THREATS:
			if wave_number >= threat[1] and roll < threat[2]:
				return threat[0]
			roll -= threat[2]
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

# An effect of the run's loadout; nothing outside a run.
func fx(effect: String) -> int:
	return kit.effects.get(effect, 0) if has_active_run() else 0

func weapon_damage() -> int:
	return maxi(1, (5 + 2 * level("force")) * (100 + 10 * (power + ward - 1)) / 100 * (100 + fx("damage")) / 100)

func reload_rate() -> int:
	var rate := maxi(10, (100 + 5 * level("tempo")) * (100 + fx("tempo")) / 100)
	return rate * 2 if timers.get("burst", 0) > 0 else rate

func attacks_per_second() -> float:
	return 20.0 * reload_rate() / CHARGE_UNIT

func max_health() -> int:
	return health_cap(level("bulwark"), fx("health"))

static func max_health_for(bulwark: int) -> int:
	return 100 + 20 * bulwark

# With a loadout's health effect.
static func health_cap(bulwark: int, percent: int) -> int:
	return maxi(1, max_health_for(bulwark) * (100 + percent) / 100)

func max_shield() -> int:
	return shield_cap(fx("shield"))

static func shield_cap(bonus: int) -> int:
	return maxi(0, SHIELD + bonus)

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
	mode = "tier"
	kit = checked_kit(loadout)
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
	timers = {}
	perks.clear()
	offer.clear()
	next_id = 0
	_begin_wave()
	return true

# A raid on a tier whose record is past its waves.
func start_raid(player_seed: int, now: int, tier_number: int) -> bool:
	if has_active_run() or tier_number < 1 or tier_number > MAX_TIER or best[tier_number - 1] < RAID_LAST:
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
	if not wanted is Dictionary or not Tactics.is_target(wanted.get("targeting")) or not wanted.get("effects") is Dictionary:
		return NO_KIT.duplicate(true)
	var effects := {}
	for effect in wanted.effects:
		var value: Variant = wanted.effects[effect]
		if Tactics.EFFECTS.has(effect) and (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT):
			effects[effect] = clampi(int(value), Tactics.EFFECTS[effect].low, Tactics.EFFECTS[effect].high)
	return {"targeting": wanted.targeting, "effects": effects}

# Automatic powers of the loadout. Shockwave throws a crowd at the core back;
# Overdrive doubles the fire rate for 3 seconds in every 30.
func _powers() -> void:
	if timers.get("burst", 0) > 0:
		timers.burst -= 1
	if fx("shockwave") == 0 and fx("overdrive") == 0:
		return
	if timers.get("power", 0) > 0:
		timers.power -= 1
		return
	if fx("overdrive") > 0:
		timers.burst = TIMERS.burst
		timers.power = TIMERS.power
	elif enemies.filter(func(e: Dictionary) -> bool: return e.distance <= SHOCK_NEAR).size() >= SHOCK_CROWD:
		for enemy in enemies:
			if enemy.distance <= SHOCK_REACH:
				enemy.distance = SHOCK_BACK
		timers.power = TIMERS.power

# A drone that shoots or repairs, and the hound that waits to catch a strike.
func _helpers() -> void:
	if timers.get("hound", 0) > 0:
		timers.hound -= 1
	if fx("drone_shot") == 0 and fx("drone_mend") == 0:
		return
	if timers.get("drone", 0) > 0:
		timers.drone -= 1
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
	if _hit(enemies[weakest], maxi(1, weapon_damage() * fx("drone_shot") / 100), _veiled()):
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
	shield = max_shield()
	timers.erase("stand")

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
		var kind := enemy_kind(wave, spawned, tier, rules)
		if mode == "raid" and kind == "normal" and spawned % RAID_ELITE == RAID_ELITE - 1:
			kind = "elite"
		var hp := enemy_health(wave, tier, kind, rules)
		var step := spawn_step(tier, wave, spawned)
		enemies.append({"id": next_id, "kind": kind, "hp": hp, "max_hp": hp, "damage": enemy_damage(wave, tier, kind, rules), "distance": SPAWN_DISTANCE, "step": step, "angle": angle_of(step), "cooldown": 0, "wave": wave, "index": spawned})
		next_id += 1
		spawned += 1

func _move_and_strike() -> void:
	for enemy in enemies:
		# A Veiler hangs back through its own wave, then closes in like the rest.
		var stop: int = KINDS[enemy.kind].get("hold", CORE_DISTANCE) if enemy.wave == wave else CORE_DISTANCE
		if enemy.distance > stop:
			enemy.distance = maxi(stop, enemy.distance - KINDS[enemy.kind].speed)
		elif stop > CORE_DISTANCE:
			continue # Holding back, it only veils the others.
		elif enemy.cooldown > 0:
			enemy.cooldown -= 1
		else:
			enemy.cooldown = STRIKE_INTERVAL - 1
			var hit := damage_taken(enemy.damage)
			if fx("hound") > 0 and timers.get("hound", 0) == 0:
				timers.hound = 20 * (12 - fx("hound")) # The hound catches this one.
				continue
			var absorbed := 0 if KINDS[enemy.kind].get("breach", false) else mini(shield, hit)
			shield -= absorbed
			health -= hit - absorbed
			if fx("laststand") > 0 and health > 0 and health * 100 < max_health() * 30 and timers.get("stand", 0) == 0:
				timers.stand = 1 # Last stand: once a wave, a shield of a quarter of the core.
				shield = max_shield() + max_health() / 4
			if health <= 0:
				health = 0
				_finish(DEFEATED, enemy.kind)
				return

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
	var second := _pick(target) if fx("scatter") > 0 else -1
	var veiled := _veiled()
	var killed := _hit(enemy, damage, veiled)
	if second >= 0:
		killed = _hit(enemies[second], maxi(1, damage * fx("scatter") / 100), veiled) or killed
	if killed:
		for i in range(enemies.size() - 1, -1, -1):
			if enemies[i].hp <= 0:
				enemies.remove_at(i)

# The enemy in range the targeting prefers, other than `skip`, or -1.
func _pick(skip: int) -> int:
	var reach := fire_range()
	var out := -1
	for i in range(enemies.size()):
		if i != skip and enemies[i].distance <= reach and (out < 0 or _prefers(enemies[i], enemies[out])):
			out = i
	return out

func _prefers(a: Dictionary, b: Dictionary) -> bool:
	match kit.targeting:
		"farthest": return a.distance > b.distance
		"weakest": return a.hp < b.hp or (a.hp == b.hp and a.distance < b.distance)
		"toughest": return a.hp > b.hp or (a.hp == b.hp and a.distance < b.distance)
	return a.distance < b.distance

# Whether a Veiler is on the field.
func _veiled() -> bool:
	for enemy in enemies:
		if enemy.kind == "veiler":
			return true
	return false

# One hit, after carapace and veil. True when it killed.
func _hit(enemy: Dictionary, damage: int, veiled: bool) -> bool:
	var guard: int = KINDS[enemy.kind].get("guard", 0) * (100 - clampi(fx("pierce"), 0, 100)) / 100
	damage = damage * (100 - guard) / 100
	if veiled and enemy.kind != "veiler":
		damage = damage * (100 - VEIL) / 100
	enemy.hp -= maxi(1, damage)
	if enemy.hp > 0:
		return false
	for i in range(KINDS[enemy.kind].get("brood", 0)):
		if enemies.size() < MAX_ENEMIES:
			var hp := enemy_health(enemy.wave, tier, "skitter", rules)
			enemies.append({"id": next_id, "kind": "skitter", "hp": hp, "max_hp": hp, "damage": enemy_damage(enemy.wave, tier, "skitter", rules), "distance": enemy.distance, "step": enemy.step, "angle": enemy.angle, "cooldown": 0, "wave": enemy.wave, "index": enemy.index})
			next_id += 1
	kills += 1
	charge += mini(KINDS[enemy.kind].charge * maxi(0, 100 + 10 * level("salvage") + fx("charge")), LIMIT - charge)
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

static func wave_reward(wave_number: int, tier_number: int) -> int:
	return tier_number * (1 + wave_number / 5)

# Enemies still alive stay on the field when the cleanup time runs out.
# Pays the wave once. The best record marks which milestones are already paid.
func _clear_wave() -> void:
	_pay_marks(wave_reward(wave, tier) * maxi(0, 100 + fx("marks")) / 100)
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
