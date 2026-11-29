extends RefCounted
const Grid = preload("res://domains/mining/grid.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Chests = preload("res://domains/vault/chests.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Materials = preload("res://content/materials.gd")
const STRIKE_TICKS: int = 10 # Automatic mining interval before Drill speed.
const BELLOWS_TICKS: int = 2
const EMBER_TICKS: int = 10
const LIMIT: int = 9223372036854775807
const RESPAWN_TICKS: int = 20
var respawn_ticks: int = 0
var chests = Chests.new()
var bastion = Bastion.new()
var automation_unlocked: bool = false
var mining = Grid.new()
var refinery = Refinery.new()

func refine_all() -> int:
	return refinery.start(mining.ores)

# How many of this alloy the held bars make.
func alloy_room(alloy: int) -> int:
	var count: int = LIMIT - refinery.stock[Materials.BARS + alloy]
	for part in Materials.ALLOYS[alloy].parts:
		count = mini(count, refinery.stock[part])
	return count

# Alloys are made at once, so Auto-feed keeping the forge busy never blocks them.
func make_alloy(alloy: int, limit: int = 1) -> int:
	if alloy < 0 or alloy >= Materials.ALLOYS.size():
		return 0
	var count := clampi(alloy_room(alloy), 0, maxi(0, limit))
	for part in Materials.ALLOYS[alloy].parts:
		refinery.stock[part] -= count
	refinery.add(Materials.BARS + alloy, count)
	return count

# The pickaxe level is `damage`; the other levels live here.
var levels: Dictionary = {"drill": 0, "prospect": 0, "edge": 0, "seams": 0, "bellows": 0, "feeder": 0}
var auto_refine: bool = false

func level(id: String) -> int:
	return damage if id == "pickaxe" else levels[id]

func cap(id: String) -> int:
	# Drill speed only changes automatic mining, so it waits for that research.
	if id == "drill" and not automation_unlocked:
		return 0
	return Upgrades.cap(id, mining.deepest)

func plan(id: String, limit: int = 1) -> Dictionary:
	var allowed := clampi(cap(id) - level(id), 0, maxi(0, limit))
	return Upgrades.plan(id, level(id), mining.deepest, refinery.stock, allowed)

# Buys up to `limit` levels at once and returns how many were bought.
func buy(id: String, limit: int = 1) -> int:
	if not Upgrades.TRACKS.has(id):
		return 0
	var deal := plan(id, limit)
	if deal.count > 0:
		for item in deal.cost:
			refinery.stock[item] -= deal.cost[item]
		if id == "pickaxe":
			damage += deal.count
		else:
			levels[id] += deal.count
		if id == "feeder":
			auto_refine = true
		apply_bonuses()
	return deal.count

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
	# Rounded up, so the first workshop level always adds something.
	return ((damage + chests.rank("keen")) * (100 + 10 * levels.edge) + 99) / 100

func strike_interval() -> int:
	return maxi(2, STRIKE_TICKS - levels.drill)

func strike(index: int) -> bool:
	var tier: int = mining.tier()
	var ore_before: int = mining.ores[tier]
	if not mining.strike(index,strike_damage()):
		return false
	if mining.ores[tier] > ore_before:
		chests.record_rock()
	return true

func open_cache() -> Array:
	var supply: Array = chests.open_cache()
	if supply.is_empty():
		return supply
	var amount: int = supply[1]
	# Ore and bar supplies match the deepest floor reached.
	var tier: int = Materials.tier_of(mining.deepest)
	match supply[0]:
		"ore": mining.ores[tier] += mini(amount, LIMIT - mining.ores[tier])
		"bars": refinery.add(tier, amount)
		"marks": bastion.marks += mini(amount, LIMIT - bastion.marks)
	return supply

func open_coffer() -> String:
	var sigil: String = chests.open_coffer()
	apply_bonuses()
	return sigil

# Bastion milestones pay the first bar into the refinery stock.
func advance_bastion(ticks: int) -> void:
	bastion.advance(ticks)
	if bastion.pending_bars > 0:
		refinery.add(0, bastion.pending_bars)
		bastion.pending_bars = 0

# Effects are derived from sigils and levels and are never stored twice.
func apply_bonuses() -> void:
	refinery.duration = refinery.DURATION_TICKS - EMBER_TICKS * chests.rank("ember") - BELLOWS_TICKS * levels.bellows
	mining.ore_percent = (100 + 10 * levels.prospect) * (100 + 10 * levels.seams) / 100
	bastion.ward = chests.rank("ward")

func advance(ticks: int) -> bool:
	if ticks < 0 or ticks > 1200:
		return false
	for i in range(ticks):
		if auto_refine and levels.feeder > 0 and refinery.remaining == 0:
			refine_all()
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
			if auto_ticks >= strike_interval():
				auto_ticks = 0
				for index in range(mining.nodes.size()):
					if mining.nodes[index] > 0:
						strike(index)
						break
	return true
