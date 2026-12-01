extends RefCounted
# Guardians: ten gates in world 1, one on every third floor. An unbeaten guardian
# stops the dig from going below its floor. A fight lasts a fixed time with the
# pickaxe swinging by itself, and damage stays on the guardian between fights.
# Beaten guardians stay beaten through a Reforge. Every number, all placeholders
# so far, is in content/balance/guardians.gd.
const Grid = preload("res://domains/mining/grid.gd")
const Materials = preload("res://content/materials.gd")
const Large = preload("res://core/large.gd")
const Saved = preload("res://core/saved.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")

const SPACING: int = GuardianBalance.SPACING
const COUNT: int = GuardianBalance.COUNT

var beaten: int = 0 # Beaten ones, always from the first up.
var dealt: float = 0.0 # Damage on the next one.
var fight: int = 0 # Ticks left in the running fight.
var cooldown: int = 0
var swing: int = 0
var cut: int = 0 # Armour taken away by what the player holds. Worked out, never saved.

static func floor_of(index: int) -> int:
	return SPACING * (index + 1)

static func health(index: int) -> float:
	var at := floor_of(index)
	if GuardianBalance.health_overrides.has(at):
		return float(GuardianBalance.health_overrides[at])
	return GuardianBalance.health_rocks * Grid.base_health_for(at)

# Taken off every hit.
static func armour_of(index: int) -> float:
	return round(health(index) / GuardianBalance.armour_share)

# How many guardians stand on floors above this one.
static func passed_by(floor_number: int) -> int:
	return clampi((floor_number - 1) / SPACING, 0, COUNT)

# The deepest floor the dig may reach for now.
func ceiling() -> int:
	return floor_of(beaten) if beaten < COUNT else Grid.MAX_FLOOR

func all_beaten() -> bool:
	return beaten >= COUNT

func armour() -> float:
	return 0.0 if all_beaten() else maxf(0.0, armour_of(beaten) - cut)

func remaining() -> float:
	return 0.0 if all_beaten() else health(beaten) - dealt

# What one hit of this strength takes off.
func pierce(strike: float) -> float:
	return maxf(0.0, strike - armour())

# What one swing does in a fight: what gets past the armour, raised by the Bench
# and rounded up.
func blow(s) -> float:
	var raised := Large.up(pierce(s.strike_damage()), 100 + s.bench.bonus("breaker"))
	return Large.up(raised, 100 + s.ventures.farm.effect("guardian"))

# Whether the dig has reached the next guardian.
func reached(s) -> bool:
	return not all_beaten() and s.mining.deepest >= floor_of(beaten)

# "" when a fight can start, otherwise the reason it cannot.
func refusal(s) -> String:
	if all_beaten():
		return "done"
	if not reached(s):
		return "depth"
	if fight > 0:
		return "fighting"
	if cooldown > 0:
		return "cooldown"
	if pierce(s.strike_damage()) == 0:
		return "armour"
	return ""

func start(s) -> bool:
	if refusal(s) != "":
		return false
	fight = GuardianBalance.fight_ticks
	swing = 0
	return true

# Ends a running fight without a cooldown.
func stop() -> void:
	fight = 0
	swing = 0

# First-defeat rewards for one guardian. No bonus changes them.
static func reward(index: int) -> Dictionary:
	return {"item": Materials.tier_of(floor_of(index)), "bars": GuardianBalance.reward_bars + GuardianBalance.reward_bars_each * (index + 1)}

# One tick. Returns the index of a guardian beaten on it, or -1.
func advance_tick(s) -> int:
	if cooldown > 0:
		cooldown -= 1
	if fight == 0:
		return -1
	swing += 1
	if swing >= s.strike_interval():
		swing = 0
		var full := health(beaten)
		var hit := blow(s)
		# Set to the full health on a finishing hit: adding what remains could round short.
		dealt = full if hit >= remaining() else dealt + hit
		if dealt >= full:
			var index := beaten
			beaten += 1
			dealt = 0
			stop()
			return index
	fight -= 1
	if fight == 0:
		swing = 0
		cooldown = GuardianBalance.cooldown_ticks
	return -1

func encode() -> Dictionary:
	return {"beaten": beaten, "dealt": Large.to_text(dealt), "fight": fight, "cooldown": cooldown, "swing": swing}

static func _whole(value: Variant, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 0 and value <= high and value == floor(value)

# `deepest` is the deepest floor ever reached: a game that dug past a guardian
# before they existed has beaten it. A bad value is left at its default. Returns
# false when saved damage cannot be read: the caller decides whether that rejects
# the save, so that progress is never replaced by zero without saying so.
func restore(saved: Variant, deepest: int) -> bool:
	var readable := true
	if saved is Dictionary:
		if _whole(saved.get("beaten"), COUNT):
			beaten = int(saved.beaten)
		if saved.has("dealt"):
			var hurt := Large.from_text(saved.dealt)
			readable = hurt >= 0
			if not all_beaten() and hurt > 0:
				# A guardian that now has less health is left standing, just.
				dealt = minf(hurt, Large.below(health(beaten)))
		var rest := Saved.cut(saved.get("cooldown"), 0, GuardianBalance.cooldown_ticks)
		if rest >= 0:
			cooldown = rest
		var fighting := Saved.cut(saved.get("fight"), 0, GuardianBalance.fight_ticks)
		if not all_beaten() and fighting >= 0 and _whole(saved.get("swing"), 1000):
			fight = fighting
			swing = int(saved.swing)
	if passed_by(deepest) > beaten:
		beaten = passed_by(deepest)
		dealt = 0
		cooldown = 0
		stop()
	return readable
