extends RefCounted
const COST: int = 5
const DURATION_TICKS: int = 60
const LIMIT: int = 9223372036854775807
var bars: int = 0
var remaining: int = 0
var queued: int = 0 # Bars waiting after the current one; their ore is reserved.
var duration: int = DURATION_TICKS

func start(available_ore: int) -> bool:
	if remaining != 0 or available_ore < COST or bars == LIMIT:
		return false
	remaining = duration
	return true

# How many more bars this much ore can add to the queue.
func room(available_ore: int) -> int:
	var busy := queued + (1 if remaining > 0 else 0)
	return clampi(available_ore / COST, 0, maxi(0, LIMIT - bars - busy))

# Returns the number of bars added. The caller removes COST ore for each.
func enqueue(available_ore: int) -> int:
	var added := room(available_ore)
	if added > 0:
		queued += added
		_next()
	return added

# Drops the waiting bars and returns how many, so their ore can be given back.
func cancel() -> int:
	var dropped := queued
	queued = 0
	return dropped

func _next() -> void:
	if remaining == 0 and queued > 0:
		queued -= 1
		remaining = duration

func advance(ticks: int) -> bool:
	if ticks < 0:
		return false
	while ticks > 0 and remaining > 0:
		var step := mini(ticks, remaining)
		remaining -= step
		ticks -= step
		if remaining == 0:
			bars += 1
			_next()
	return true
