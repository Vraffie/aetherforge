extends RefCounted
# Guardians: ten gates in world 1, one on every third floor. An unbeaten guardian
# stops the dig from going below its floor. A fight lasts a fixed time with the
# pickaxe swinging by itself, and damage stays on the guardian between fights.
# Beaten guardians stay beaten through a Reforge. Once all ten are down they can
# be fought again by rank, each rank far tougher than the last. Every number, all placeholders
# so far, is in content/balance/guardians.gd.
const Mine=preload("res://content/mine.gd")
const Content=preload("res://content/guardians.gd")
const Frame=preload("res://contracts/guardian_frame.gd")
const Materials = preload("res://content/materials.gd")
const Large = preload("res://core/large.gd")
const Saved = preload("res://core/saved.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")

const SPACING: int = GuardianBalance.SPACING
const COUNT: int = GuardianBalance.COUNT
const RANK_MAX: int = GuardianBalance.RANK_MAX
const RANKED_MOST: int = COUNT * (RANK_MAX - 1)

var _beaten: int = 0 # Beaten ones, always from the first up.
var _ranked: int = 0 # Rank fights won after all ten were first beaten.
var _dealt: float = 0.0 # Damage on the next one.
var _fight: int = 0 # Ticks left in the running fight.
var _cooldown: int = 0
var _swing: int = 0
var _cut: int = 0 # Armour taken away by what the player holds. Worked out, never saved.

static func floor_of(index: int) -> int:
	return Content.floor_of(index)

static func health(index: int) -> float:
	return Content.health(index)
static func armour_of(index: int) -> float:
	return Content.armour_of(index)
static func passed_by(floor_number: int) -> int:
	return Content.passed_by(floor_number)
static func health_at(index: int, rank: int) -> float:
	return Content.health_at(index, rank)
func ceiling() -> int:
	return floor_of(_beaten) if _beaten < COUNT else Mine.MAX_FLOOR

func all_beaten() -> bool:
	return _beaten >= COUNT

# Nothing left to fight, at any rank.
func done() -> bool:
	return _ranked >= RANKED_MOST

# The guardian to fight next.
func target() -> int:
	if _beaten < COUNT:
		return _beaten
	return COUNT - 1 if done() else _ranked % COUNT

func target_rank() -> int:
	return 1 if _beaten < COUNT else mini(RANK_MAX, 2 + _ranked / COUNT)

# Times all ten have been beaten.
func rank() -> int:
	return 0 if _beaten < COUNT else 1 + _ranked / COUNT

# The highest rank this guardian has been beaten at, 0 while it stands.
func rank_of(index: int) -> int:
	if index >= _beaten:
		return 0
	if _beaten < COUNT:
		return 1
	return 1 + _ranked / COUNT + (1 if index < _ranked % COUNT else 0)

# Every fight won, at any rank.
func wins() -> int:
	return _beaten + _ranked

func target_health() -> float:
	return Content.health_at(target(), target_rank())

func target_armour() -> float:
	return Content.armour_at(target(), target_rank())

func armour() -> float:
	return 0.0 if done() else maxf(0.0, target_armour() - _cut)

func remaining() -> float:
	return 0.0 if done() else target_health() - _dealt

# What one hit of this strength takes off.
func pierce(strike: float) -> float:
	return maxf(0.0, strike - armour())

# What one swing does in a fight: what gets past the armour, raised by the Bench
# and rounded up.
func blow(frame:Dictionary) -> float:
	var raised := Large.up(pierce(frame.strike), 100 + frame.breaker)
	return Large.up(raised, 100 + frame.guardian)

# Whether the dig has reached the next guardian.
func reached(frame:Dictionary) -> bool:
	return not done() and frame.deepest >= floor_of(target())

# "" when a fight can start, otherwise the reason it cannot.
func refusal(frame:Dictionary) -> String:
	if done():
		return "done"
	if not reached(frame):
		return "depth"
	if _fight > 0:
		return "fighting"
	if _cooldown > 0:
		return "cooldown"
	if pierce(frame.strike) == 0:
		return "armour"
	return ""

func start(frame:Dictionary) -> bool:
	if not Frame.ready(frame) or refusal(frame) != "":
		return false
	_fight = GuardianBalance.fight_ticks
	_swing = 0
	return true

# Ends a running fight without a cooldown.
func stop() -> void:
	_fight = 0
	_swing = 0

# First-defeat rewards for one guardian. No bonus changes them.
static func reward(index: int) -> Dictionary:
	return Content.reward(index)
# Counts down a cooldown by `ticks` at once, for the catch-up after time away.
# A running fight is always played tick by tick.
func skip(ticks: int) -> void:
	if _fight == 0 and ticks > 0:
		_cooldown = maxi(0, _cooldown - ticks)
func advance_tick(frame:Dictionary) -> int:
	if not Frame.ready(frame):return -1
	if _cooldown > 0:
		_cooldown -= 1
	if _fight == 0:
		return -1
	_swing += 1
	if _swing >= frame.interval:
		_swing = 0
		var full := target_health()
		var hit := blow(frame)
		# Set to the full health on a finishing hit: adding what remains could round short.
		_dealt = full if hit >= remaining() else _dealt + hit
		if _dealt >= full:
			var index := target()
			if _beaten < COUNT:
				_beaten += 1
			else:
				_ranked += 1
			_dealt = 0
			stop()
			return index
	_fight -= 1
	if _fight == 0:
		_swing = 0
		_cooldown = GuardianBalance.cooldown_ticks
	return -1

func encode() -> Dictionary:
	var saved := {"beaten": _beaten, "dealt": Large.to_text(_dealt), "fight": _fight, "cooldown": _cooldown, "swing": _swing}
	if _ranked > 0:
		saved["ranked"] = _ranked
	return saved

static func _whole(value: Variant, high: int) -> bool:
	return Content._whole(value,high)
func restore(saved: Variant, deepest: int) -> bool:
	var readable := true
	if saved is Dictionary:
		if _whole(saved.get("beaten"), COUNT):
			_beaten = int(saved.beaten)
		if _beaten >= COUNT and _whole(saved.get("ranked"), RANKED_MOST):
			_ranked = int(saved.ranked)
		if saved.has("dealt"):
			var hurt := Large.from_text(saved.dealt)
			readable = hurt >= 0
			if not done() and hurt > 0:
				# A guardian that now has less health is left standing, just.
				_dealt = minf(hurt, Large.below(target_health()))
		var rest := Saved.cut(saved.get("cooldown"), 0, GuardianBalance.cooldown_ticks)
		if rest >= 0:
			_cooldown = rest
		var fighting := Saved.cut(saved.get("fight"), 0, GuardianBalance.fight_ticks)
		if not done() and fighting >= 0 and _whole(saved.get("swing"), 1000):
			_fight = fighting
			_swing = int(saved.swing)
	if passed_by(deepest) > _beaten:
		_beaten = passed_by(deepest)
		_dealt = 0
		_cooldown = 0
		stop()
	return readable

func beaten()->int:return _beaten
func ranked()->int:return _ranked
func dealt()->float:return _dealt
func fight()->int:return _fight
func cooldown()->int:return _cooldown
func swing()->int:return _swing
func cut()->int:return _cut
func configure_cut(value:int)->void:_cut=value
func unlocked()->bool:return true
func reforge_policy()->String:return "kept; stop active fight"
