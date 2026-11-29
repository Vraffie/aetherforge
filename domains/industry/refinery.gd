extends RefCounted
const COST: int = 5
const DURATION_TICKS: int = 60
const LIMIT: int = 9223372036854775807
var bars: int = 0
var remaining: int = 0
var queued: int = 0 # Extra bars in the running batch; their ore is already taken.
var duration: int = DURATION_TICKS

func start(available_ore: int) -> bool:
	if remaining != 0 or available_ore < COST or bars == LIMIT:
		return false
	remaining = duration
	return true

# How many bars a new batch from this much ore would hold. One batch runs at a time.
func room(available_ore: int) -> int:
	if remaining > 0:
		return 0
	return clampi(available_ore / COST, 0, LIMIT - bars)

# Starts a batch and returns its size. The caller removes COST ore for each bar.
# The whole batch finishes together, in the time of one bar.
func enqueue(available_ore: int) -> int:
	var added := room(available_ore)
	if added > 0:
		queued = added - 1
		remaining = duration
	return added

func advance(ticks: int) -> bool:
	if ticks < 0:
		return false
	if remaining > 0:
		remaining -= mini(ticks, remaining)
		if remaining == 0:
			bars += mini(1 + queued, LIMIT - bars)
			queued = 0
	return true
