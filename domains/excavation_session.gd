extends RefCounted
const Grid = preload("res://domains/mining/grid.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
var mining = Grid.new()
var refinery = Refinery.new()

func refine() -> bool:
	if not refinery.start(mining.ore):
		return false
	mining.ore -= refinery.COST
	return true

func advance(ticks: int) -> bool:
	return refinery.advance(ticks)
