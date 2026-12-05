extends RefCounted
# Bastion tier runs: seeded waves of individual enemies, run upgrades bought with
# Charge, and a permanent workshop bought with Marks. Integer state at 20 ticks/s.
# Enemy curves follow the candidates in docs/GAME_DESIGN.md; the rest is provisional.
const LIMIT: int = 9223372036854775807
# The first six are in every save; LATER_STATS are optional ids that an older save lacks.
const LATER_STATS: Array[String] = ["precision", "split", "barbs", "bounty", "interest", "luck"]
const STATS: Array[String] = ["force", "tempo", "bulwark", "plating", "mend", "salvage", "precision", "split", "barbs", "bounty", "interest", "luck"]
const CATEGORIES: Dictionary = {"Attack": ["force", "tempo", "precision", "split"], "Defense": ["bulwark", "plating", "mend", "barbs"], "Utility": ["salvage", "bounty", "interest", "luck"]}
# A copy of a stat-to-level table without the later stats that are still 0.
static func without_unused(levels: Dictionary) -> Dictionary:
	var out := levels.duplicate()
	for stat in LATER_STATS:
		if out.get(stat, 0) == 0:
			out.erase(stat)
	return out

# Stats that add to a loadout effect: [effect, amount per level, most it adds].
const STAT_EFFECTS: Dictionary = {"precision": ["crit", 1, 60], "split": ["scatter", 1, 50], "barbs": ["thorns", 2, 300]}
# Permanent workshop levels: a base cap, raised by every tier that opens.
const WORKSHOP_BASE_MAX: int = 20
const WORKSHOP_PER_TIER: int = 3
const RUN_MAX: int = 40
const MAX_TIER: int = 20 # Tiers built: their rules, saves and records exist.
const OPEN_TIERS: int = 10 # Tiers open before any guardian rank. Ranks open the rest, see open_tiers_for.
const WORKSHOP_TOP: int = WORKSHOP_BASE_MAX + WORKSHOP_PER_TIER * (MAX_TIER - 1)
const MAX_BEST: int = 1000000000 # Bounds what a save may hold; waves have no end.
# [wave cleared, resource, amount per tier]. Each is paid once per tier. After
# the last one, REPEAT is paid every MILESTONE_STEP waves, without end.
const MILESTONES: Array = [[10, "marks", 20], [25, "bars", 5], [50, "marks", 100]]
const MILESTONE_STEP: int = 25
const REPEAT: Array = ["marks", 100]
const TIER_UNLOCK_WAVE: int = 25
const SPAWN_TICKS: int = 600
const CLEANUP_TICKS: int = 300
# Ticks one wave lasts when waves overlap (spawns still run over SPAWN_TICKS).
const OVERLAP_TICKS: int = 750
# The battle report: counters of a run, by where damage, Charge and harm came from.
const REPORT_DEALT: Array[String] = ["shots", "crits", "scatter", "thorns", "drone", "power"]
const REPORT_CHARGE: Array[String] = ["kills", "bounty", "interest"]
const REPORT_DEFENSE: Array[String] = ["shield", "hound", "wall"]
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
	# Rules from "f6": a gunner stops at `stand`, past the starting range, and shoots from there.
	# Rules from "f6": a vampire heals `leech` percent of its health with every strike.
	"vampire": {"hp": 0.9, "damage": 0.7, "speed": 4, "charge": 8, "leech": 20},
	# Rules from "f6": a ray stops at `stand` and burns the core with a small hit every `rate` ticks.
	"ray": {"hp": 0.8, "damage": 0.1, "speed": 4, "charge": 8, "stand": 400, "rate": 5},
	"gunner": {"hp": 0.7, "damage": 0.4, "speed": 5, "charge": 7, "stand": 740},
	# From tier 11: a marksman stops at `stand`, inside the starting range, and fires a heavy
	# shot every `rate` ticks. Range kills it on the way in; knockback pushes it off its post.
	"marksman": {"hp": 0.9, "damage": 1.6, "speed": 5, "charge": 9, "stand": 600, "rate": 40},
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
# A fourth entry is the first tier a threat joins on; it comes last, so the rolls of
# the earlier tiers do not change.
const THREATS_F6: Array = [["skitter", 11, 15], ["carapace", 16, 10], ["gunner", 18, 3], ["vampire", 23, 3], ["veiler", 21, 5], ["brood", 26, 5], ["ray", 28, 3], ["marksman", 12, 4, 11]]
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
# Run speed unlocked by the Tempo upgrade, on top of SPEEDS.
const FAST_SPEED: int = 8
# Cinders: earned the first time a tenth wave is cleared past the tier's record, tier
# times that tenth. They buy these upgrades; there is no other source.
# cost: Cinders for level n is base * n. skips: waves of an already cleared stretch
# that may be skipped in a run; headstart: waves a run begins past (4 a level, never
# past the record).
const CINDER_UPGRADES: Dictionary = {
	"tempo": {"max": 1, "base": 5},
	"skips": {"max": 4, "base": 6},
	"headstart": {"max": 4, "base": 8},
}
const CINDER_ORDER: Array[String] = ["tempo", "skips", "headstart"]
const HEADSTART_STEP: int = 4
static func cinder_reward(wave_number: int, tier_number: int) -> int:
	return tier_number * (wave_number / 10) if wave_number % 10 == 0 else 0
const MAX_ENEMIES: int = 256 # Further spawns wait until there is room.
# Spawn and stat rules a run was started with. A saved run keeps them.
const RULES: String = "f7"
# Enemy growth by rules: per wave up to LATE_WAVE, per wave after it, and per
# tier. "f1" is kept for runs saved under it: its upper tiers could not be cleared.
const LATE_WAVE: int = 25
const CURVES: Dictionary = {
	"f1": {"health": [1.12, 1.12, 2.2], "damage": [1.09, 1.09, 1.8]},
	"f2": {"health": [1.12, 1.06, 1.31], "damage": [1.09, 1.04, 1.21]},
	# The "f2" curves with the threats above and a loadout carried by each run.
	"f3": {"health": [1.12, 1.06, 1.31], "damage": [1.09, 1.04, 1.21]},
	# The "f3" threats and loadouts with a harder start: enemies toughen faster
	# from the first wave and each tier is a bigger step up. Upgrades, cards and
	# modules then ease it over time.
	"f4": {"health": [1.135, 1.05, 1.30], "damage": [1.10, 1.035, 1.20]},
	# The "f4" curves with waves that overlap: the next wave starts on its timer
	# whether or not the field is clear.
	"f5": {"health": [1.135, 1.05, 1.30], "damage": [1.10, 1.035, 1.20]},
	# The "f5" curves with the gunner among the threats.
	"f6": {"health": [1.135, 1.05, 1.30], "damage": [1.10, 1.035, 1.20]},
	# The "f6" threats with late waves that grow as a power of the wave, not by a
	# fixed factor: see _growth. A deep run lasts hours and every upgrade carries further.
	"f7": {"health": [1.135, 1.035, 1.25], "damage": [1.10, 1.025, 1.17], "power": {"health": 2.2, "damage": 1.6}},
}
const NO_KIT: Dictionary = {"targeting": "closest", "effects": {}}
# Run counters of automatic powers and helpers, with the most each may hold.
const TIMERS: Dictionary = {"power": 600, "overdrive": 600, "deathwave": 600, "blackhole": 600, "burst": 60, "stand": 740, "drone": 40, "wall": 12, "hound": 240}
const DRONE_SHOT_TICKS: int = 30
const DRONE_MEND_TICKS: int = 40
const ORB_TICKS: int = 10 # Between orb hits.
const ORB_REACH: int = 200 # How far from the core an orb strikes.
const SHOCK_CROWD: int = 5 # Enemies within SHOCK_NEAR that set off a Shockwave.
const SHOCK_NEAR: int = 300
const SHOCK_REACH: int = 400
const SHOCK_BACK: int = 600 # Where it throws them.
const PERK_EVERY: int = 10 # A perk is offered after every tenth wave.
const PERK_CHOICES: int = 3


const BEST_TIERS_MAX:int=100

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
	return int(ceil(minf(8.0 * _growth(CURVES[ruleset].health, wave_number, tier_number, CURVES[ruleset].get("power", {}).get("health", 0.0)) * KINDS[kind].hp, 1e15)))


static func enemy_damage(wave_number: int, tier_number: int, kind: String = "normal", ruleset: String = RULES) -> int:
	return int(ceil(minf(2.0 * _growth(CURVES[ruleset].damage, wave_number, tier_number, CURVES[ruleset].get("power", {}).get("damage", 0.0)) * KINDS[kind].damage, 1e15)))


# Without an exponent, late waves grow by curve[1] each. With one, they grow as
# (start + late)^exponent: it leaves the knee at the same slope, curve[1] a wave,
# and flattens out, so a wave far past the knee is only a little harder than the last.
static func _growth(curve: Array, wave_number: int, tier_number: int, exponent: float = 0.0) -> float:
	var late := maxi(0, wave_number - LATE_WAVE)
	var after: float = pow(curve[1], late)
	if exponent > 0.0:
		var start: float = exponent / log(curve[1])
		after = pow((start + late) / start, exponent)
	return pow(curve[0], wave_number - 1 - late) * after * pow(curve[2], tier_number - 1)


# Rules from "f5" on start each wave on a timer, whatever is left on the field.
static func overlaps(ruleset: String) -> bool:
	return ruleset == "f5" or ruleset == "f6" or ruleset == "f7"


# Rules from "f3" on bring the threats, bosses and perks.
static func _threats(ruleset: String) -> bool:
	return ruleset != "f1" and ruleset != "f2"


static func enemy_kind(wave_number: int, index: int, tier_number: int = 1, ruleset: String = RULES) -> String:
	if index == enemy_count(wave_number) - 1:
		if wave_number % 25 == 0:
			return BOSSES[(wave_number / 25) % 3] if _threats(ruleset) else "boss"
		if wave_number % 10 == 0:
			return "elite"
	if _threats(ruleset):
		var roll := spawn_step(tier_number, wave_number, index + 7919) % 100
		for threat in (THREATS_F6 if ruleset == "f6" or ruleset == "f7" else THREATS):
			if wave_number >= threat[1] and roll < threat[2] and (threat.size() < 4 or tier_number >= threat[3]):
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


static func max_health_for(bulwark: int) -> int:
	return 100 + 20 * bulwark

# With a loadout's health effect.

# The most reload a run can hold after this many ticks. One shot a tick takes
# CHARGE_UNIT, so a rate above it (Overdrive, high Tempo) piles reload up.
# Kept below 2^53 so the saved number stays exact.
static func reload_cap(ticks: int) -> int:
	var top: int = 2 * (100 + 5 * (WORKSHOP_TOP + RUN_MAX)) * (100 + Tactics.EFFECTS.tempo.high) / 100
	return CHARGE_UNIT + mini(maxi(ticks, 0), (1 << 52) / top) * top

static func health_cap(bulwark: int, percent: int) -> int:
	return maxi(1, max_health_for(bulwark) * (100 + percent) / 100)


static func shield_cap(bonus: int) -> int:
	return maxi(0, SHIELD + bonus)


static func milestones_between(record: int, reached: int) -> Array:
	var out: Array = MILESTONES.filter(func(m: Array) -> bool: return record < m[0] and reached >= m[0])
	for at in range(_repeat_after(record), reached + 1, MILESTONE_STEP):
		out.append([at, REPEAT[0], REPEAT[1]])
	return out

# Tiers a guardian rank opens: two more per rank after the first, never under the
# base ten. Each still needs wave TIER_UNLOCK_WAVE on the tier below.
static func open_tiers_for(rank: int) -> int:
	return clampi(9 + 2 * rank, OPEN_TIERS, MAX_TIER)

# What a milestone pays on a tier. Past the base tiers the wave 10 and 50 Marks
# grow by a fifth of the tier on top, so each new tier pays more than the last.
# Bars and the repeating Marks stay at amount x tier.
static func milestone_pay(milestone: Array, tier_number: int) -> int:
	var amount: int = milestone[2] * tier_number
	if tier_number > OPEN_TIERS and milestone[1] == "marks" and MILESTONES.any(func(m: Array) -> bool: return m[0] == milestone[0] and m[1] == "marks"):
		return amount * (5 + tier_number) / 5
	return amount

# The first repeating milestone above a record.

static func _repeat_after(record: int) -> int:
	var last: int = MILESTONES[-1][0]
	return last + MILESTONE_STEP * (maxi(0, record - last) / MILESTONE_STEP + 1)

# The cap with the tiers opened so far.

static func workshop_max_for(tier_number: int) -> int:
	return WORKSHOP_BASE_MAX + WORKSHOP_PER_TIER * (clampi(tier_number, 1, MAX_TIER) - 1)

# Past the base cap the price climbs more gently, so raised caps stay reachable.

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

static func seed_for(player_seed: int, serial: int) -> int:
	return ("bastion.run.1:%d:%d" % [player_seed, serial]).sha256_text().left(15).hex_to_int()

# Pausing stops the Bastion only.

static func due_spawns(wave_number: int, ticks: int) -> int:
	var total := enemy_count(wave_number)
	var out := 0
	while out < total and ticks > out * SPAWN_TICKS / total:
		out += 1
	return out

# Whether a full field is holding enemies back.

# Idle gain while the app is closed: Marks only, a quarter of what waves at half
# the record would pay, one wave every 90 seconds. No record, Cinders or milestone moves.
const IDLE_WAVE_SECONDS: int = 90
const IDLE_DEPTH_PERCENT: int = 50
const IDLE_PERCENT: int = 25

static func idle_marks(seconds: int, record: int, tier_number: int) -> int:
	if seconds <= 0 or record < 1:
		return 0
	var depth := maxi(1, record * IDLE_DEPTH_PERCENT / 100)
	return (seconds / IDLE_WAVE_SECONDS) * wave_reward(depth, tier_number) * IDLE_PERCENT / 100

# Marks for one wave. From f7 on a run goes about twice as deep, so past wave 25 the pay
# climbs a quarter as fast: a minute of defense pays about what it did under f6.
const LATE_PAY_WAVE: int = 25
const LATE_PAY_BASE: int = 95
const LATE_PAY_PARTS: int = 20

static func wave_reward(wave_number: int, tier_number: int, ruleset: String = RULES) -> int:
	if ruleset == "f7" and wave_number > LATE_PAY_WAVE:
		return tier_number * (wave_number + LATE_PAY_BASE) / LATE_PAY_PARTS
	return tier_number * (1 + wave_number / 5)

# Enemies still alive stay on the field when the cleanup time runs out.
# Pays the wave once. The best record marks which milestones are already paid.

# Every key of a battle report, in display order: "group.name".
static func report_keys() -> Array[String]:
	var out: Array[String] = []
	for name in REPORT_DEALT:
		out.append("dealt." + name)
	for kind in KINDS:
		out.append("taken." + kind)
	for kind in KINDS:
		out.append("slain." + kind)
	for name in REPORT_CHARGE:
		out.append("charge." + name)
	for name in REPORT_DEFENSE:
		out.append("defense." + name)
	return out

static func empty_report() -> Dictionary:
	var out := {}
	for key in report_keys():
		out[key] = 0
	return out
