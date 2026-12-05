extends SceneTree
# The unlock registry: every row is well formed, and every source table is counted.
const Registry = preload("res://content/unlocks/registry.gd")
const Bastion = preload("res://content/bastion.gd")
const Ventures = preload("res://content/ventures.gd")
const Ranks = preload("res://content/ranks.gd")
const Goals = preload("res://content/goals.gd")
const Tactics = preload("res://content/tactics.gd")
const Farm = preload("res://content/farm.gd")
const Research = preload("res://content/research.gd")
const Skills = preload("res://content/skills.gd")
const Guardians = preload("res://content/guardians.gd")
const Prestige = preload("res://content/balance/prestige.gd")
const Drops = preload("res://content/balance/drops.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Automata = preload("res://content/automata.gd")
const Gates = preload("res://content/region_gates.gd")
const Effigies = preload("res://content/region_effigies.gd")

var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var rows := Registry.rows()
	_shape(rows)
	_coverage(rows)
	_stable(rows)
	_owned(rows)
	_reachable(rows)
	var families := Registry.by_family(rows)
	print(JSON.stringify({"rows": rows.size(), "points": Registry.points(rows), "live": Registry.points(rows, true), "target": Registry.TARGET, "families": families}))
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "unlock_registry", "failures": failures.size(), "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _shape(rows: Array[Dictionary]) -> void:
	var ids := {}
	var id_form := RegEx.create_from_string("^[a-z]+\\.[a-z_]+\\.[a-z0-9_]+$")
	var gate_form := RegEx.create_from_string("^([a-z]+):([0-9]+)$")
	for row in rows:
		check(not ids.has(row.id), "id %s is used once" % row.id)
		ids[row.id] = true
		check(id_form.search(row.id) != null, "id %s is region.family.row" % row.id)
		check(row.id.begins_with("%s.%s." % [row.region, row.family]), "id %s starts with its region and family" % row.id)
		check(row.kind in Registry.KINDS, "%s has a known kind" % row.id)
		check(row.max is int and row.max > 0, "%s is worth at least a point" % row.id)
		check(row.live is bool, "%s says whether it is live" % row.id)
		if row.gate != "start":
			var found := gate_form.search(row.gate)
			check(found != null and Registry.GATES.has(found.get_string(1)), "%s has a known gate kind: %s" % [row.id, row.gate])
			if found != null and Registry.GATES.has(found.get_string(1)):
				var value := found.get_string(2).to_int()
				check(value >= 0 and value <= int(Registry.GATES[found.get_string(1)]), "%s gate is in range: %s" % [row.id, row.gate])

func _count(rows: Array[Dictionary], family: String) -> int:
	return rows.filter(func(r): return r.family == family).size()

func _coverage(rows: Array[Dictionary]) -> void:
	var finds := 0
	for group in Ventures.GROUPS:
		finds += group.items.size()
	check(_count(rows, "finds") == finds, "every find is a row")
	check(_count(rows, "ranks") == Ranks.RANKS.size(), "every rank is a row")
	check(_count(rows, "lode") == Drops.lode_upgrades.size(), "every Lode upgrade is a row")
	check(_count(rows, "heirlooms") == Prestige.heirlooms.size(), "every Heirloom is a row")
	check(_count(rows, "great_heirlooms") == Prestige.great_heirlooms.size(), "every Great Heirloom is a row")
	check(_count(rows, "bench") == Prestige.bench.size(), "every bench upgrade is a row")
	check(_count(rows, "tier_heirlooms") == Prestige.tier_heirlooms.size(), "every tier Heirloom is a row")
	check(_count(rows, "bastion_workshop") == Bastion.STATS.size(), "every Bastion stat is a row")
	check(_count(rows, "bastion_tiers") == Bastion.MAX_TIER - 1, "every Bastion tier past the first is a row")
	check(_count(rows, "automata") == 1 + AutomataBalance.tracks.size() + Automata.SHELLS.size(), "automaton count, tracks and shells are rows")
	check(_count(rows, "goals") == Goals.TRIALS.size() + Goals.MASTERY.size() + Goals.ACHIEVEMENTS.size() + Goals.SEASONS.size(), "every goal is a row")
	check(_count(rows, "tactics") == Tactics.CARDS.size() + Tactics.MODULES.size() + Tactics.RESEARCH.size() + Tactics.POWERS.size() + Tactics.RINGS.size(), "every tactic is a row")
	check(_count(rows, "farm") == Farm.CROPS.size() + Farm.ITEMS.size(), "every crop and farm item is a row")
	check(_count(rows, "research") == Research.PROJECTS.size(), "every research project is a row")
	check(_count(rows, "skills") == Skills.SKILLS.size(), "every skill is a row")
	check(_count(rows, "guardians") == Guardians.COUNT, "every guardian is a row")
	var regions: int = Gates.REGIONS.size()
	check(_count(rows, "roles") == Gates.ROLES.size() * (regions - 1) + Gates.LAST_FORGE_SLOTS.size(), "every guardian role is a row")
	check(_count(rows, "works") == Gates.WORKS.size() * regions, "every Work of every region is a row")
	check(_count(rows, "seal") == regions - 1, "every Seal is a row")
	var effigies := 0
	for r in range(regions):
		effigies += Effigies.effigies(r).size()
	check(_count(rows, "effigies") == effigies, "every Effigy of every region is a row")
	check(_count(rows, "colossi") == regions, "every region's Colossus is a row")
	check(_count(rows, "boons") == regions, "every region's boon slot is a row")
	# Run perks last until the run ends, so they are not kept unlocks.
	check(rows.all(func(r): return not r.id.begins_with("hollow.tactics.perk_")), "run-only perks are not rows")
	# Rows nothing plays yet are the Effigies and Colossi, and only those. Every
	# region's roles, Works, Seal and boon slot are played.
	for row in rows:
		var later: bool = row.family in ["effigies", "colossi"]
		check(row.live == not later, "%s is live only if something plays it" % row.id)
	check(rows.filter(func(r): return r.family == "seal" and r.region == "hollow").size() == 1, "the Hollow has one Seal")
	# The Bastion rows follow the tier count and the rank gate.
	var gates := {}
	for row in rows:
		if row.family == "bastion_tiers":
			gates[row.id] = row.gate
	check(gates.get("hollow.bastion_tiers.2") == "tier:1", "tier 2 opens on tier 1")
	if Bastion.MAX_TIER > Bastion.OPEN_TIERS:
		check(String(gates.get("hollow.bastion_tiers.%d" % Bastion.MAX_TIER, "")).begins_with("rank:"), "the last tier waits for a rank")

func _stable(rows: Array[Dictionary]) -> void:
	var again := Registry.rows()
	check(again.size() == rows.size(), "the registry is the same each time")
	for i in range(mini(rows.size(), again.size())):
		check(again[i].id == rows[i].id and again[i].max == rows[i].max, "row %d is the same each time" % i)

# Owned points: levels are held between 0 and each row's max, and unknown ids count nothing.
func _owned(rows: Array[Dictionary]) -> void:
	check(Registry.owned(rows, {}) == 0, "nothing owned is 0 points")
	var first: Dictionary = rows[0]
	var second: Dictionary = rows[1]
	check(Registry.owned(rows, {first.id: int(first.max) + 5}) == int(first.max), "a level past the max counts as the max")
	check(Registry.owned(rows, {first.id: 1, second.id: -3, "hollow.nothing.here": 9}) == 1, "a negative level or an unknown id counts nothing")
	var all := {}
	for row in rows:
		all[row.id] = row.max
	check(Registry.owned(rows, all) == Registry.points(rows), "every row at its max is every point")

# Every row has a gate the game can meet, and a region's rows ask no more than
# that region holds: its floors, the guardians up to its last, the Seals that
# open it. The Hollow's rows need no Seal at all.
func _reachable(rows: Array[Dictionary]) -> void:
	var index := {}
	for r in range(Gates.REGIONS.size()):
		index[Gates.REGIONS[r].key] = r
	check(Registry.GATES.guardian == Gates.GUARDIANS, "the guardian gate names at most the game's guardians")
	check(Registry.GATES.seal == Gates.REGIONS.size() - 1, "the seal gate names at most the game's Seals")
	for row in rows:
		check(index.has(row.region), "%s names a region" % row.id)
		var r: int = index.get(row.region, 0)
		var region: Dictionary = Gates.REGIONS[r]
		if row.gate == "start":
			continue
		var kind: String = row.gate.get_slice(":", 0)
		var value: int = row.gate.get_slice(":", 1).to_int()
		match kind:
			"floor": check(value >= 1 and value <= int(region.last), "%s asks a floor of its region or before: %s" % [row.id, row.gate])
			"guardian": check(value >= 1 and value <= mini((r + 1) * 10, Gates.GUARDIANS), "%s asks a guardian of its region or before: %s" % [row.id, row.gate])
			"seal": check(value >= 1 and value <= r, "%s asks only the Seals that open its region: %s" % [row.id, row.gate])
			"rank": check(value >= 1 and value <= Ranks.RANKS.size(), "%s asks a rank that exists: %s" % [row.id, row.gate])
			"tier": check(value >= 1 and value <= Bastion.MAX_TIER, "%s asks a Bastion tier that exists: %s" % [row.id, row.gate])
			_: check(false, "%s has a gate the game can meet: %s" % [row.id, row.gate])
	# Each later region's rows open no sooner than the region: roles with its own
	# guardians, the rest with its Seal or its first floor.
	for row in rows:
		var r: int = index.get(row.region, 0)
		if r == 0 or row.gate == "start":
			continue
		var value: int = row.gate.get_slice(":", 1).to_int()
		match row.gate.get_slice(":", 0):
			"guardian": check(value > r * 10, "%s waits for its region's guardians" % row.id)
			"seal": check(value == r, "%s opens with its region's Seal" % row.id)
			"floor": check(value >= int(Gates.REGIONS[r].first), "%s waits for its region's floors" % row.id)
