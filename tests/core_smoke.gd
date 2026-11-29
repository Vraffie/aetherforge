extends SceneTree
const Amount = preload("res://core/amount.gd")
const Stream = preload("res://core/rng.gd")

func _initialize() -> void:
	var a = Amount.parse("999999999999999999999999")
	var b = Amount.parse("1")
	var ok: bool = a.plus(b).decimal() == "1000000000000000000000000"
	ok = ok and Amount.parse("0000").decimal() == "0"
	ok = ok and Amount.parse("-1") == null and Amount.parse("1.2") == null
	var rng = Stream.new()
	ok = ok and rng.next_int() == 16807 and rng.next_int() == 282475249
	var snapshot: int = rng.state
	var expected: int = rng.next_int()
	ok = ok and rng.restore(snapshot) and rng.next_int() == expected
	ok = ok and not rng.restore(0) and rng.below(0) == -1
	for i in range(100):
		var n: int = rng.below(7)
		ok = ok and n >= 0 and n < 7
	print(JSON.stringify({"suite":"core","passed":ok}))
	quit(0 if ok else 1)
