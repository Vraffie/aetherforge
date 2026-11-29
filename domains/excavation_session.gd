extends RefCounted
const Grid = preload("res://domains/mining/grid.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Chests = preload("res://domains/vault/chests.gd")
const EMBER_TICKS: int = 10
const LIMIT: int = 9223372036854775807
const RESPAWN_TICKS: int = 20
var respawn_ticks: int = 0
var chests = Chests.new()
var bastion = Bastion.new()
var automation_unlocked: bool = false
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

func unlock_automation() -> bool:
	if automation_unlocked or bastion.marks < 10:
		return false
	bastion.marks -= 10
	automation_unlocked = true
	return true

func strike_damage() -> int:
	return damage + chests.rank("keen")

func strike(index: int) -> bool:
	var ore_before: int = mining.ore
	if not mining.strike(index,strike_damage()):
		return false
	if mining.ore > ore_before:
		chests.record_rock()
	return true

func open_cache() -> Array:
	var supply: Array = chests.open_cache()
	if supply.is_empty():
		return supply
	var amount: int = supply[1]
	match supply[0]:
		"ore": mining.ore += mini(amount, LIMIT - mining.ore)
		"bars": refinery.bars += mini(amount, LIMIT - refinery.bars)
		"marks": bastion.marks += mini(amount, LIMIT - bastion.marks)
	return supply

func open_coffer() -> String:
	var sigil: String = chests.open_coffer()
	apply_sigils()
	return sigil

# Bastion milestones pay bars into the refinery stock.
func advance_bastion(ticks: int) -> void:
	bastion.advance(ticks)
	if bastion.pending_bars > 0:
		refinery.bars += mini(bastion.pending_bars, LIMIT - refinery.bars)
		bastion.pending_bars = 0

# Sigil effects are derived from the coffers opened and are never stored twice.
func apply_sigils() -> void:
	refinery.duration = refinery.DURATION_TICKS - EMBER_TICKS * chests.rank("ember")
	bastion.ward = chests.rank("ward")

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
		if mining.cleared():
			respawn_ticks += 1
			if respawn_ticks >= RESPAWN_TICKS:
				respawn_ticks = 0
				mining.respawn()
		else:
			respawn_ticks = 0
		if auto_enabled and automation_unlocked:
			auto_ticks += 1
			if auto_ticks >= 10:
				auto_ticks = 0
				for index in range(mining.nodes.size()):
					if mining.nodes[index] > 0:
						strike(index)
						break
	return true
