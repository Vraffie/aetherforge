extends RefCounted
# Exact nonnegative integer amounts, little-endian base 10000 limbs.
const BASE: int = 10000
var limbs: Array[int] = [0]

static func parse(value: String) -> RefCounted:
	if value.is_empty() or not value.is_valid_int() and not _digits(value):
		return null
	if not _digits(value):
		return null
	var result = new()
	result.limbs.clear()
	var end := value.length()
	while end > 0:
		var start := maxi(0, end - 4)
		result.limbs.append(value.substr(start, end-start).to_int())
		end = start
	result._normalize()
	return result

static func _digits(value: String) -> bool:
	for i in range(value.length()):
		var c := value.unicode_at(i)
		if c < 48 or c > 57:
			return false
	return not value.is_empty()

func _normalize() -> void:
	while limbs.size() > 1 and limbs.back() == 0:
		limbs.pop_back()

func decimal() -> String:
	var result := str(limbs.back())
	for i in range(limbs.size()-2, -1, -1):
		result += "%04d" % limbs[i]
	return result

func plus(other: RefCounted) -> RefCounted:
	var result = new()
	result.limbs.clear()
	var carry := 0
	for i in range(maxi(limbs.size(), other.limbs.size())):
		var total: int = carry
		if i < limbs.size():
			total += limbs[i]
		if i < other.limbs.size():
			total += other.limbs[i]
		result.limbs.append(total % BASE)
		@warning_ignore("integer_division")
		carry = total / BASE
	if carry > 0:
		result.limbs.append(carry)
	return result

func compare(other: RefCounted) -> int:
	if limbs.size() != other.limbs.size():
		return 1 if limbs.size() > other.limbs.size() else -1
	for i in range(limbs.size()-1,-1,-1):
		if limbs[i] != other.limbs[i]:
			return 1 if limbs[i] > other.limbs[i] else -1
	return 0

func minus(other: RefCounted) -> RefCounted:
	if compare(other) < 0:
		return null
	var result = new()
	result.limbs.clear()
	var borrow := 0
	for i in range(limbs.size()):
		var digit: int = limbs[i] - borrow
		if i < other.limbs.size():
			digit -= other.limbs[i]
		borrow = 1 if digit < 0 else 0
		result.limbs.append(digit + borrow * BASE)
	result._normalize()
	return result

func times(other: RefCounted) -> RefCounted:
	var result = new()
	result.limbs.resize(limbs.size()+other.limbs.size())
	result.limbs.fill(0)
	for i in range(limbs.size()):
		var carry := 0
		for j in range(other.limbs.size()):
			var total: int = result.limbs[i+j] + limbs[i]*other.limbs[j]+carry
			result.limbs[i+j] = total % BASE
			@warning_ignore("integer_division")
			carry = total / BASE
		result.limbs[i+other.limbs.size()] = carry
	result._normalize()
	return result

# Integer division by a positive bounded divisor; returns quotient and remainder.
func div_small(divisor: int) -> Dictionary:
	if divisor <= 0 or divisor > 1000000000:
		return {}
	var result = new()
	result.limbs.resize(limbs.size())
	var remainder: int = 0
	for i in range(limbs.size()-1,-1,-1):
		var total: int = remainder * BASE + limbs[i]
		@warning_ignore("integer_division")
		result.limbs[i] = total / divisor
		remainder = total % divisor
	result._normalize()
	return {"quotient":result,"remainder":remainder}

func pow_int(exponent: int) -> RefCounted:
	if exponent < 0 or exponent > 10000:
		return null
	var result = parse("1")
	var factor = parse(decimal())
	var remaining := exponent
	while remaining > 0:
		if remaining & 1:
			result = result.times(factor)
		remaining >>= 1
		if remaining > 0:
			factor = factor.times(factor)
	return result
