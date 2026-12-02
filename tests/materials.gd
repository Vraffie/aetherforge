extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Materials = preload("res://content/materials.gd")
const Registry = preload("res://content/registry.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Palette = preload("res://art/palette.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _init() -> void:
	_data()
	_floors()
	_alloys()
	_costs()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "materials", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _data() -> void:
	check(Materials.ORES.size() == 10 and Materials.BARS == 10 and Materials.ALLOYS.size() == 4 and Materials.ITEMS == 14, "counts")
	check(Registry.new().load_entries(Materials.registry_rows()), "registry accepts the materials")
	check(Materials.registry_rows().size() == 24, "ten ores, ten bars, four alloys")
	var names := {}
	for item in range(Materials.ITEMS):
		names[Materials.item_name(item)] = true
	check(names.size() == Materials.ITEMS, "names are unique")
	var colours := {}
	for item in range(Materials.ITEMS):
		colours[Palette.material(item).to_html()] = true
	check(Palette.ORES.size() == Materials.BARS and colours.size() == Materials.ITEMS, "one colour per material")

func _floors() -> void:
	for pair in [[1, 0], [3, 0], [4, 1], [15, 4], [28, 9], [30, 9]]:
		check(Materials.tier_of(pair[0]) == pair[1], "tier of floor %d" % pair[0])
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
	for floor_number in [1, 4, 15, 30]:
		preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":floor_number})
		s.mining.reset_trial_nodes()
		var tier := Materials.tier_of(floor_number)
		var before: Array = s.mining.ores().duplicate()
		while s.mining.nodes()[0] > 0:
			s.mining.strike(0, 100000)
		before[tier] += 1
		check(s.mining.ores() == before, "floor %d pays only its own ore" % floor_number)

func _alloys() -> void:
	var s = Session.new()
	check(s.make_alloy(0) == 0 and s.make_alloy(-1) == 0 and s.make_alloy(4) == 0, "nothing to make")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,5)
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,1,3)
	check(s.alloy_room(0) == 3 and s.make_alloy(0) == 1, "one alloy")
	check(s.refinery.stock()[0] == 4 and s.refinery.stock()[1] == 2 and s.refinery.stock()[10] == 1, "one of each bar")
	check(s.make_alloy(0, 100) == 2 and s.refinery.stock()[0] == 2 and s.refinery.stock()[1] == 0 and s.refinery.stock()[10] == 3, "make all")
	check(s.make_alloy(0, -5) == 0, "negative limit")
	# A busy forge does not block alloys.
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],500)
	s.refine_all()
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,1,1)
	check(s.make_alloy(0) == 1, "alloys while refining")

# Along a track the materials only move forward, and every material has a use.
# Whether the order can be played through is checked by mining it in order: a
# pickaxe level never asks for ore from deeper than the next unmined material.
func _costs() -> void:
	var used := {}
	for id in UpgradeBalance.tracks:
		var previous := 0
		for level in range(1 if id == "pickaxe" else 0, UpgradeBalance.tracks[id].max):
			var price: Dictionary = Upgrades.cost(id, level)
			check(price.item >= previous and price.item < Materials.ITEMS and price.amount > 0, "valid cost %s %d" % [id, level])
			if id == "pickaxe":
				check(price.item <= previous + 1, "pickaxe skips a bar at level %d" % level)
			previous = price.item
			used[price.item] = true
			if price.item >= Materials.BARS:
				for bar in Materials.ALLOYS[price.item - Materials.BARS].parts:
					used[bar] = true
	check(used.size() == Materials.ITEMS, "every bar and alloy has a use, %d of %d" % [used.size(), Materials.ITEMS])
