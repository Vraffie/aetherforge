extends RefCounted
const COST: int = 5
const DURATION_TICKS: int = 60
var bars: int = 0
var remaining: int = 0
var duration: int = DURATION_TICKS

func start(available_ore: int) -> bool:
	if remaining != 0 or available_ore < COST or bars == 9223372036854775807:
		return false
	remaining = duration
	return true

func advance(ticks: int) -> bool:
	if ticks < 0:
		return false
	if remaining > 0:
		remaining -= mini(ticks,remaining)
		if remaining == 0:
			bars += 1
	return true
