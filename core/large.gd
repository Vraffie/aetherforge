extends RefCounted
# Rock health, guardian health and damage grow with depth, so they are 64-bit
# decimals that always hold whole numbers. See docs/BIG_NUMBERS.md. Below EXACT
# every whole number is exact, and the rounding here gives the same results as the
# whole-number arithmetic it replaced.
const EXACT: float = 9007199254740992.0 # 2^53
const _LOW: int = 4503599627370496 # 2^52: the smallest long-form mantissa.
const _HIGH: int = 9007199254740992 # 2^53
const _MAX_POWER: int = 971 # The largest that still gives a finite number.
# Everything stops here, far past any floor in reach, so that a product with one of
# the multipliers is still finite. Never infinity, never "not a number".
const MOST: float = 1e300

static func bounded(value: float) -> float:
	return 0.0 if is_nan(value) else clampf(value, 0.0, MOST)

# `value` times `top` over `bottom`, rounded up or down.
static func up(value: float, top: int, bottom: int = 100) -> float:
	return bounded(ceil(bounded(value) * top / bottom))

static func down(value: float, top: int, bottom: int = 100) -> float:
	return bounded(floor(bounded(value) * top / bottom))

# The next whole number under `value`, which must be a whole number above zero.
static func below(value: float) -> float:
	value = bounded(value)
	var step := 1.0
	while value - step >= value: # A step this small is lost at this size.
		step *= 2.0
	return value - step

# Text that reads back as the same number on every device. Below EXACT it is the
# plain digits. Above, it is "<mantissa>p<power>", meaning mantissa × 2^power.
# Only for whole numbers that are zero or more.
static func to_text(value: float) -> String:
	value = bounded(value)
	if value < EXACT:
		return str(int(value))
	var power := 0
	while value >= EXACT:
		value /= 2.0 # Halving loses nothing at this size.
		power += 1
	return "%dp%d" % [int(value), power]

# The number, or -1 when the text is not one that to_text writes.
static func from_text(text: Variant) -> float:
	if not text is String or text.length() > 24:
		return -1.0
	var parts: PackedStringArray = text.split("p")
	if parts.size() > 2:
		return -1.0
	for part in parts:
		# The length first: to_int prints an error on text too long for an integer.
		if part.length() > 16 or not part.is_valid_int() or str(part.to_int()) != part or part.to_int() < 0:
			return -1.0
	var mantissa: int = parts[0].to_int()
	if parts.size() == 1:
		return float(mantissa) if mantissa < _HIGH else -1.0
	var power: int = parts[1].to_int()
	if mantissa < _LOW or mantissa >= _HIGH or power < 1 or power > _MAX_POWER:
		return -1.0
	var value := float(mantissa)
	for step in range(power):
		value *= 2.0
	return value
