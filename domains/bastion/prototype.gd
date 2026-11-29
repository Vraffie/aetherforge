extends RefCounted
# Bastion tier runs: seeded waves of individual enemies, run upgrades bought with
# Charge, and a permanent workshop bought with Marks. Integer state at 20 ticks/s.
# Enemy curves follow the candidates in docs/GAME_DESIGN.md; the rest is provisional.
const LIMIT: int = 9223372036854775807
const STATS: Array[String] = ["force", "tempo", "bulwark", "plating", "mend", "salvage"]
const CATEGORIES: Dictionary = {"Attack": ["force", "tempo"], "Defense": ["bulwark", "plating", "mend"], "Utility": ["salvage"]}
const WORKSHOP_MAX: int = 20
const RUN_MAX: int = 40
const MAX_TIER: int = 10
const MAX_BEST: int = 100000
# [wave cleared, resource, amount per tier]. Each is paid once per tier.
const MILESTONES: Array = [[10, "marks", 20], [25, "bars", 5], [50, "marks", 100]]
const TIER_UNLOCK_WAVE: int = 25
const SPAWN_TICKS: int = 600
const CLEANUP_TICKS: int = 300
const SPAWN_DISTANCE: int = 1000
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

# Kept between runs.
var marks: int = 0
var power: int = 1
var ward: int = 0 # Bonus power from sigils.
var tier: int = 1
var workshop: Dictionary = _levels()
var best: Array[int] = _no_best()
var pending_bars: int = 0 # Collected by the session.

# Current or last run. Not saved.
var running: bool = false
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

static func enemy_health(wave_number: int, tier_number: int, kind: String = "normal") -> int:
	return int(ceil(minf(8.0 * pow(1.12, wave_number - 1) * pow(2.2, tier_number - 1) * KINDS[kind].hp, 1e15)))

static func enemy_damage(wave_number: int, tier_number: int, kind: String = "normal") -> int:
	return int(ceil(minf(2.0 * pow(1.09, wave_number - 1) * pow(1.8, tier_number - 1) * KINDS[kind].damage, 1e15)))

# The last enemy of a boss wave is a boss; of an elite wave, an elite.
static func enemy_kind(wave_number: int, index: int) -> String:
	if index == enemy_count(wave_number) - 1:
		if wave_number % 25 == 0:
			return "boss"
		if wave_number % 10 == 0:
			return "elite"
	return "normal"

# Approach direction depends only on tier, wave and index, so waves replay exactly.
static func spawn_angle(tier_number: int, wave_number: int, index: int) -> float:
	var n := (tier_number * 73856093 + wave_number * 19349663 + index * 83492791) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return TAU * float((n ^ (n >> 16)) % 3600) / 3600.0

func level(stat: String) -> int:
	return workshop[stat] + (run_levels[stat] if running else 0)

func weapon_damage() -> int:
	return (5 + 2 * level("force")) * (100 + 10 * (power + ward - 1)) / 100

func attacks_per_second() -> float:
	return 20.0 * (100 + 5 * level("tempo")) / CHARGE_UNIT

func max_health() -> int:
	return 100 + 20 * level("bulwark")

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
	if running or value < 1 or value > unlocked_tier():
		return false
	tier = value
	return true

# The next unpaid milestone for the selected tier, or an empty array.
func next_milestone() -> Array:
	for milestone in MILESTONES:
		if best[tier - 1] < milestone[0]:
			return milestone
	return []

func workshop_cost(stat: String) -> int:
	return int(ceil(5.0 * pow(1.25, workshop[stat])))

# In whole Charge.
func run_cost(stat: String) -> int:
	return int(ceil(8.0 * pow(1.18, run_levels[stat])))

func can_upgrade(stat: String) -> bool:
	if running:
		return run_levels[stat] < RUN_MAX and charge >= run_cost(stat) * 100
	return workshop[stat] < WORKSHOP_MAX and marks >= workshop_cost(stat)

# Buys a run upgrade during a run and a workshop upgrade otherwise.
func upgrade(stat: String) -> bool:
	if not STATS.has(stat) or not can_upgrade(stat):
		return false
	var core_before := max_health()
	if running:
		charge -= run_cost(stat) * 100
		run_levels[stat] += 1
		health += max_health() - core_before
	else:
		marks -= workshop_cost(stat)
		workshop[stat] += 1
	return true

func start() -> bool:
	if running:
		return false
	run_levels = _levels()
	running = true
	wave = 1
	health = max_health()
	charge = 0
	enemies.clear()
	fallen.clear()
	last_shot = {}
	kills = 0
	run_marks = 0
	clock = 0
	reload = 0
	mend_progress = 0
	next_id = 0
	_begin_wave()
	return true

# Ends the run. Marks and milestones already earned are kept.
func retire() -> bool:
	if not running:
		return false
	running = false
	return true

func advance(ticks: int) -> void:
	for i in range(ticks):
		if not running:
			return
		_tick()

func _begin_wave() -> void:
	elapsed = 0
	spawned = 0
	shield = SHIELD

func _tick() -> void:
	clock += 1
	elapsed += 1
	_spawn()
	_move_and_strike()
	if not running:
		return
	_fire()
	_mend()
	var total := enemy_count(wave)
	if spawned >= total and ((enemies.is_empty() and elapsed >= SPAWN_TICKS) or elapsed >= SPAWN_TICKS + CLEANUP_TICKS):
		_clear_wave()

# Spawns are spread evenly over the spawn window, the first one immediately.
func _spawn() -> void:
	var total := enemy_count(wave)
	while spawned < total and elapsed > spawned * SPAWN_TICKS / total:
		var kind := enemy_kind(wave, spawned)
		var hp := enemy_health(wave, tier, kind)
		enemies.append({"id": next_id, "kind": kind, "hp": hp, "max_hp": hp, "damage": enemy_damage(wave, tier, kind), "distance": SPAWN_DISTANCE, "angle": spawn_angle(tier, wave, spawned), "cooldown": 0})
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
				running = false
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
		charge += KINDS[enemy.kind].charge * (100 + 10 * level("salvage"))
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
func _clear_wave() -> void:
	_pay_marks(wave_reward(wave, tier))
	if wave > best[tier - 1]:
		for milestone in MILESTONES:
			if best[tier - 1] < milestone[0] and wave >= milestone[0]:
				if milestone[1] == "bars":
					pending_bars += milestone[2] * tier
				else:
					_pay_marks(milestone[2] * tier)
		best[tier - 1] = mini(wave, MAX_BEST)
	wave += 1
	_begin_wave()

func _pay_marks(amount: int) -> void:
	var paid := mini(amount, LIMIT - marks)
	marks += paid
	run_marks += paid
