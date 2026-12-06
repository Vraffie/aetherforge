extends RefCounted
# Guardians: ten gates in world 1, one on every third floor. An unbeaten guardian
# stops the dig from going below its floor. A fight lasts a fixed time with the
# pickaxe swinging by itself, and damage stays on the guardian between fights.
# Beaten guardians stay beaten through a Reforge. Once all ten are down they can
# be fought again by rank, each rank far tougher than the last. Every number, all placeholders
# so far, is in content/balance/guardians.gd. Past the Hollow, guardians 11 to 83
# stand in the deeper regions, one every third floor; each is beaten once, and
# the one in an open region comes before the rank fights.
const Mine=preload("res://content/mine.gd")
const Content=preload("res://content/guardians.gd")
const Frame=preload("res://contracts/guardian_frame.gd")
const Materials = preload("res://content/materials.gd")
const Large = preload("res://core/large.gd")
const Saved = preload("res://core/saved.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
const Gates = preload("res://content/region_gates.gd")

const SPACING: int = GuardianBalance.SPACING
const COUNT: int = GuardianBalance.COUNT
const RANK_MAX: int = GuardianBalance.RANK_MAX
const RANKED_MOST: int = COUNT * (RANK_MAX - 1)
const RANK_FIRST_UNTIL: int = COUNT * 2
const TOTAL: int = GuardianBalance.TOTAL

var _beaten: int = 0 # Beaten ones, always from the first up.
var _ranked: int = 0 # Rank fights won after all ten were first beaten.
var _dealt: float = 0.0 # Damage on the next one.
var _fight: int = 0 # Ticks left in the running fight.
var _cooldown: int = 0
var _swing: int = 0
var _cut: int = 0 # Armour taken away by what the player holds. Worked out, never saved.
var _deep_dealt: float = 0.0 # Damage on the next guardian past the Hollow.
var _last_won := Vector2i(-1, 0) # The last guardian beaten and its rank, this run only.
var _open_floor: int = Mine.MAX_FLOOR # Last floor of the deepest open region. Set by the session, never saved.
# The player's choice: -1 none yet, 0 the deep guardian first, 1 the next rank fight first.
# With none, rank fights come first until rank 3 (RANK_FIRST_UNTIL rank wins), then the deep guardian.
var _pick: int = -1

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
# The deepest floor the guardians allow. The session also stops the dig at the
# end of the deepest open region.
func ceiling() -> int:
	return mini(floor_of(_beaten) if _beaten < TOTAL else Gates.LAST_FLOOR, _open_floor)

# Whether the next guardian stands past the Hollow, in an open region.
func deep() -> bool:
	return _deep_open() and not rank_first()

func _deep_open() -> bool:
	return _beaten >= COUNT and _beaten < TOTAL and floor_of(_beaten) <= _open_floor

# True while a deep guardian and a rank fight both stand, so the player may pick.
func choosing() -> bool:
	return _deep_open() and _ranked < RANKED_MOST

func rank_first() -> bool:
	return choosing() and (_pick == 1 or (_pick < 0 and _ranked < RANK_FIRST_UNTIL))

# Picks the rank fight or the deep guardian. Each keeps its own damage; a running
# fight has to end first.
func prefer_rank(on: bool) -> bool:
	if not choosing() or on == rank_first() or _fight > 0:
		return false
	_pick = 1 if on else 0
	_swing = 0
	return true

func all_beaten() -> bool:
	return _beaten >= COUNT

# Nothing left to fight, at any rank.
func done() -> bool:
	return not deep() and _ranked >= RANKED_MOST

# The guardian to fight next.
func target() -> int:
	if _beaten < COUNT or deep():
		return _beaten
	return COUNT - 1 if done() else _ranked % COUNT

func target_rank() -> int:
	return 1 if _beaten < COUNT or deep() else next_rank()

# The rank of the next rank fight, once all ten have been beaten.
func next_rank() -> int:
	return mini(RANK_MAX, 2 + _ranked / COUNT)

# Times all ten have been beaten.
func rank() -> int:
	return 0 if _beaten < COUNT else 1 + _ranked / COUNT

# The highest rank this guardian has been beaten at, 0 while it stands.
func rank_of(index: int) -> int:
	if index >= _beaten:
		return 0
	if _beaten < COUNT or index >= COUNT:
		return 1
	return 1 + _ranked / COUNT + (1 if index < _ranked % COUNT else 0)

# The last guardian beaten in play and the rank it was beaten at; x is -1 before any.
func last_won() -> Vector2i:
	return _last_won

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
	return 0.0 if done() else target_health() - dealt()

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
		var was_deep := deep()
		# Set to the full health on a finishing hit: adding what remains could round short.
		var now := full if hit >= remaining() else dealt() + hit
		if was_deep:
			_deep_dealt = now
		else:
			_dealt = now
		if now >= full:
			var index := target()
			_last_won = Vector2i(index, target_rank())
			if _beaten < COUNT or was_deep:
				_beaten += 1
			else:
				_ranked += 1
			if was_deep:
				_deep_dealt = 0
			else:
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
	if _deep_dealt > 0:
		saved["deep_dealt"] = Large.to_text(_deep_dealt)
	if _pick >= 0:
		saved["rank_first"] = _pick == 1
	return saved

static func _whole(value: Variant, high: int) -> bool:
	return Content._whole(value,high)
func restore(saved: Variant, deepest: int) -> bool:
	var readable := true
	if saved is Dictionary:
		if _whole(saved.get("beaten"), TOTAL):
			_beaten = int(saved.beaten)
		if _beaten >= COUNT and _whole(saved.get("ranked"), RANKED_MOST):
			_ranked = int(saved.ranked)
		# Read before the damage: it decides which guardian "dealt" is checked against.
		_pick = (1 if saved.rank_first else 0) if _beaten >= COUNT and saved.get("rank_first") is bool else -1
		if saved.has("dealt"):
			var hurt := Large.from_text(saved.dealt)
			readable = hurt >= 0
			if not done() and hurt > 0:
				# A guardian that now has less health is left standing, just.
				_dealt = minf(hurt, Large.below(target_health()))
		if saved.has("deep_dealt"):
			var deep_hurt := Large.from_text(saved.deep_dealt)
			readable = readable and deep_hurt >= 0
			if _beaten >= COUNT and _beaten < TOTAL and deep_hurt > 0:
				_deep_dealt = minf(deep_hurt, Large.below(Content.health_at(_beaten, 1)))
		var rest := Saved.cut(saved.get("cooldown"), 0, GuardianBalance.cooldown_ticks)
		if rest >= 0:
			_cooldown = rest
		var fighting := Saved.cut(saved.get("fight"), 0, GuardianBalance.fight_ticks)
		# A fight on a guardian past the Hollow is kept too: the open regions are set after this.
		var standing := not done() or (_beaten >= COUNT and _beaten < TOTAL)
		if standing and fighting >= 0 and _whole(saved.get("swing"), 1000):
			_fight = fighting
			_swing = int(saved.swing)
	if passed_by(deepest) > _beaten:
		_beaten = passed_by(deepest)
		_dealt = 0
		_deep_dealt = 0
		_cooldown = 0
		stop()
	return readable

func beaten()->int:return _beaten
func ranked()->int:return _ranked
func dealt()->float:return _deep_dealt if deep() else _dealt
func fight()->int:return _fight
func cooldown()->int:return _cooldown
func swing()->int:return _swing
func cut()->int:return _cut
func configure_cut(value:int)->void:_cut=value
func configure_open_floor(value:int)->void:_open_floor=clampi(value,Mine.MAX_FLOOR,Gates.LAST_FLOOR)
func unlocked()->bool:return true
func reforge_policy()->String:return "kept; stop active fight"
