extends RefCounted
# Park-Miller stream; intermediate product fits signed 64-bit.
const MODULUS: int = 2147483647
var state: int = 1

func restore(value: int) -> bool:
	if value < 1 or value >= MODULUS:
		return false
	state = value
	return true

func next_int() -> int:
	state = (state * 16807) % MODULUS
	return state

func below(bound: int) -> int:
	if bound < 1 or bound >= MODULUS:
		return -1
	var limit := (MODULUS - 1) - ((MODULUS - 1) % bound)
	while true:
		var sample := next_int() - 1
		if sample < limit:
			return sample % bound
	return -1
