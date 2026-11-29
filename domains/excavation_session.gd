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


var damage: int = 1
var auto_enabled: bool = false
var auto_ticks: int = 0

func strike(index: int) -> bool:
	return mining.strike(index,damage)

func upgrade() -> bool:
	if damage >= 20 or refinery.bars < damage:
		return false
	refinery.bars -= damage
	damage += 1
	return true

func advance(ticks: int) -> bool:
	if ticks < 0 or ticks > 1200:
		return false
	for i in range(ticks):
		refinery.advance(1)
		if auto_enabled:
			auto_ticks += 1
			if auto_ticks >= 10:
				auto_ticks = 0
				for index in range(mining.nodes.size()):
					if mining.nodes[index] > 0:
						strike(index)
						break
	return true
