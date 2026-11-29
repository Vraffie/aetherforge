extends RefCounted

var tick: int = 0

func advance_ticks(count: int) -> bool:
	if count < 0 or count > 9223372036854775807 - tick:
		return false
	tick += count
	return true
