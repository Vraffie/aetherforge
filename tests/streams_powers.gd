extends SceneTree
const Amount = preload("res://core/amount.gd")
const Streams = preload("res://core/streams.gd")
func _initialize() -> void:
	var a = Amount.parse("12345678901234567890")
	var division: Dictionary = a.div_small(7)
	var ok: bool = division.quotient.times(Amount.parse("7")).plus(Amount.parse(str(division.remainder))).compare(a) == 0
	ok = ok and a.div_small(0).is_empty() and Amount.parse("2").pow_int(100).decimal() == "1267650600228229401496703205376"
	var s = Streams.new()
	ok = ok and s.initialize(42)
	var before: Dictionary = s.snapshot()
	s.streams.mining.next_int()
	ok = ok and s.streams.combat.state == before.combat
	ok = ok and s.restore(before) and s.snapshot() == before
	print(JSON.stringify({"suite":"streams_powers","passed":ok}))
	quit(0 if ok else 1)
