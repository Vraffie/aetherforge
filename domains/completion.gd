extends RefCounted
# World 1 completion: one percentage, worked out from the content tables and the
# state a Reforge keeps. Statistics and Records both show this and nothing else.
#
# Only finite things that can be reached on floors 1 to 30 are counted. Endless
# things, such as Bastion waves, rocks and Cogs, are left out; the Bastion counts
# only its tiers. Every area counts the same, whatever its size, and the total is
# rounded down, so it reads 100% only when every area is full.
#
# To add an area, add one line to areas() with the reached and the full amount,
# both read from that system's own tables and kept state.
const Grid = preload("res://domains/mining/grid.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Research = preload("res://domains/research/research.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const Goals = preload("res://content/goals.gd")
const Venture = preload("res://content/ventures.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

const WORKSHOP: Array[String] = ["edge", "seams", "bellows"] # The Upgrades a Reforge keeps.

# Each area: {id, title, done, of}. `done` never passes `of`, and `of` is above 0.
static func areas(s) -> Array[Dictionary]:
	var goals = s.ventures.goals
	var out: Array[Dictionary] = []
	_area(out, "floors", "Deepest floor", s.best_floor(), Grid.MAX_FLOOR)
	_area(out, "guardians", "Guardians beaten", s.guardians.beaten(), Guardians.COUNT)
	_area(out, "research", "Research finished", s.research.state_view().done.size(), Research.PROJECTS.size())
	_area(out, "skills", "Skills learned", s.skills.size(), SkillTree.SKILLS.size())
	var workshop := 0
	var workshop_top := 0
	for id in WORKSHOP:
		# The deepest floor sets how far these can go, so count to that limit.
		var top := Upgrades.cap(id, Grid.MAX_FLOOR, SkillTree.PATTERNS_LEVELS)
		workshop_top += top
		workshop += mini(s.mining.levels().get(id, 0), top)
	_area(out, "workshop", "Workshop levels", workshop, workshop_top)
	var crew: int = s.automata.count() + s.automata.power() + s.automata.speed() + s.automata.reach() + s.automata.shells().size()
	var crew_top: int = Swarm.MAX_COUNT + Swarm.SHELLS.size()
	for id in AutomataBalance.tracks:
		crew_top += AutomataBalance.tracks[id].max
	_area(out, "automatons", "Automatons, upgrades and shells", crew, crew_top)
	_area(out, "lode", "Lode upgrades", _levels(s.lodes.view().levels, DropBalance.lode_upgrades), _tops(DropBalance.lode_upgrades))
	_area(out, "bastion", "Bastion tiers open", s.bastion.unlocked_tier(), Bastion.MAX_TIER)
	_area(out, "heirlooms", "Heirloom levels", _levels(s.prestige.heirlooms(), PrestigeBalance.heirlooms), _tops(PrestigeBalance.heirlooms))
	_area(out, "great", "Great Heirloom levels", _levels(s.prestige.great_heirlooms(), PrestigeBalance.great_heirlooms), _tops(PrestigeBalance.great_heirlooms))
	_area(out, "bench", "Bench levels", _levels(s.bench.levels(), PrestigeBalance.bench), _tops(PrestigeBalance.bench))
	var found := 0
	var items := 0
	var topped := 0
	var tops := 0
	for group in Venture.GROUPS:
		for entry in group.items:
			items += 1
			found += int(s.ventures.level(entry.id) > 0)
			if entry.max > 0: # An item without a top level cannot be finished.
				tops += 1
				topped += int(s.ventures.level(entry.id) >= entry.max)
	_area(out, "finds", "Collectibles found", found, items)
	_area(out, "finds_top", "Collectibles at top level", topped, tops)
	_area(out, "trials", "Trials passed", goals.state_view().passed.size(), Goals.TRIALS.size())
	var mastered := 0
	var all_steps := 0
	for track in Goals.MASTERY:
		mastered += goals.state_view().steps.get(track.id, 0)
		all_steps += track.steps.size()
	_area(out, "mastery", "Mastery steps", mastered, all_steps)
	_area(out, "achievements", "Achievements", goals.state_view().feats.size(), Goals.ACHIEVEMENTS.size())
	_area(out, "seasons", "Season rewards", goals.state_view().honours.size(), Goals.SEASONS.size())
	return out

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

static func percent(s) -> int:
	return tenths(areas(s))

# "42.5%", or "100%" when finished.
static func text(value: int) -> String:
	return "100%" if value >= 1000 else "%d.%d%%" % [value / 10, value % 10]

static func area_text(area: Dictionary) -> String:
	return "%d of %d · %s" % [area.done, area.of, text(tenths_of(area.done, area.of))]

# What is counted, for the note under the total.
static func explanation(count: int) -> String:
	return "World 1, floors 1 to 30. Each of the %d areas below counts the same. Only what a Reforge keeps is counted, so the total never falls. Endless things such as Bastion waves are left out; the Bastion counts its tiers." % count
