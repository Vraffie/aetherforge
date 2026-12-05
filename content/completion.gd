extends RefCounted
# World 1 completion: one percentage, worked out from the content tables and the
# state a Reforge keeps. Statistics and Records both show this and nothing else.
#
# Only finite things that can be reached on floors 1 to 30 are counted. Endless
# things, such as Bastion waves, rocks and Cogs, are left out; the Bastion counts
# only its tiers. Every area counts the same, whatever its size, and the total is
# rounded down, so it reads 100% only when every area is full.
#
# The projection takes detached facts; World reads each system through its API.
const Grid = preload("res://content/mine.gd")
const Guardians = preload("res://content/guardians.gd")
const Upgrades = preload("res://content/mining_upgrades.gd")
const Research = preload("res://content/research.gd")
const SkillTree = preload("res://content/skills.gd")
const Swarm = preload("res://content/automata.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Bastion = preload("res://content/bastion.gd")
const Heirlooms = preload("res://content/heirlooms.gd")
const Bench = preload("res://content/bench.gd")
## Bastion tiers the completion area counts. Old traces pin it to the ten tiers they were recorded with.
static var bastion_tiers: int = Bastion.MAX_TIER
const Goals = preload("res://content/goals.gd")
const Venture = preload("res://content/ventures.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

const WORKSHOP: Array[String] = ["edge", "seams", "bellows"] # The Upgrades a Reforge keeps.

static func _area(out: Array[Dictionary], id: String, title: String, done: int, of: int) -> void:
	if of > 0:
		out.append({"id": id, "title": title, "done": clampi(done, 0, of), "of": of})

static func _levels(owned: Dictionary, table: Dictionary) -> int:
	var total := 0
	for id in table:
		var value: Variant = owned.get(id, 0)
		if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
			total += clampi(int(value), 0, table[id].max)
	return total

static func _tops(table: Dictionary) -> int:
	var total := 0
	for id in table:
		total += table[id].max
	return total

# Tenths of a percent, rounded down: 1000 only when every area is full.
static func tenths_of(done: int, of: int) -> int:
	return 0 if of <= 0 else clampi(done, 0, of) * 1000 / of

static func tenths(list: Array) -> int:
	if list.is_empty():
		return 0
	var total := 0
	for area in list:
		total += tenths_of(area.done, area.of)
	return total / list.size()

# "42.5%", or "100%" when finished.
static func text(value: int) -> String:
	return "100%" if value >= 1000 else "%d.%d%%" % [value / 10, value % 10]

static func area_text(area: Dictionary) -> String:
	return "%d of %d · %s" % [area.done, area.of, text(tenths_of(area.done, area.of))]

# Unlock points held against the long-term target, from Session.unlock_points().
static func points_text(points: Dictionary) -> String:
	return "Unlock points: %s of %s. %s can be earned now; later regions add the rest." % [grouped(points.owned), grouped(points.target), grouped(points.live)]

# 10000 as "10,000".
static func grouped(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

# What is counted, for the note under the total.
static func explanation(count: int) -> String:
	return "World 1, floors 1 to 30. Each of the %d areas below counts the same. Only what a Reforge keeps is counted, so the total never falls. Endless things such as Bastion waves are left out; the Bastion counts its tiers." % count
