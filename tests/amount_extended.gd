extends SceneTree
const Amount = preload("res://core/amount.gd")
func _initialize() -> void:
	var a = Amount.parse("100000000000000000000")
	var b = Amount.parse("1")
	var ok: bool = a.minus(b).decimal() == "99999999999999999999"
	ok = ok and b.minus(a) == null and a.compare(b) == 1
	ok = ok and a.times(a).decimal() == "10000000000000000000000000000000000000000"
	ok = ok and a.times(Amount.parse("0")).decimal() == "0"
	print(JSON.stringify({"suite":"amount_extended","passed":ok}))
	quit(0 if ok else 1)
