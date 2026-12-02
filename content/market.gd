extends RefCounted
## Existing Market metadata; balance curves remain in the progression layer.
const ID: String="market"
const SAVE_KEY: String="market"
const PORTIONS: Array[int] = [10, 25, 50, 100] # Percent of an ore sold at once.
const GOLD_MAX: int = 1000000000000000

static func portion(held: int, percent: int) -> int:
	return held / 100 * percent + (held % 100 * percent + 99) / 100

# What selling a portion of one ore would take and pay: [ore, gold].
