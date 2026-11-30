extends SceneTree
## Floors 1-30 as they were before the mine grew past them (docs/FLOORS_250.md).
## A change here changes the Hollow for existing players.
const Grid = preload("res://domains/mining/grid.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Session = preload("res://domains/excavation_session.gd")

const ROCKS: Array = [8, 10, 11, 13, 15, 17, 20, 23, 27, 31, 36, 41, 48, 56, 64, 75, 86, 100, 116, 135, 156, 181, 210, 244, 282, 327, 380, 441, 511, 593]
const GUARDIAN_HEALTH: Array = [165, 255, 405, 615, 960, 1500, 2340, 3660, 5700, 8895]
const GUARDIAN_ARMOUR: Array = [0, 1, 1, 2, 3, 4, 7, 11, 17, 26]

var failures: Array[String] = []

func same(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		failures.append("%s: got %s, want %s" % [what, got, want])

func _initialize() -> void:
	for index in range(30):
		same(int(Grid.health_for(index + 1)), ROCKS[index], "rock health, floor %d" % (index + 1))
	for index in range(10):
		same(int(Guardians.health(index)), GUARDIAN_HEALTH[index], "guardian %d health" % (index + 1))
		same(int(Guardians.armour_of(index)), GUARDIAN_ARMOUR[index], "guardian %d armour" % (index + 1))
	# Four pickaxe levels to a bar, costing one to four of it.
	for level in range(1, 40):
		same(Upgrades.cost("pickaxe", level), {"item": (level - 1) / 4, "amount": 1 + (level - 1) % 4}, "pickaxe cost %d" % level)
	var session := Session.new()
	# With nothing else owned, the pickaxe level is the damage.
	for level in range(1, 41):
		same(int(session.strike_damage_at(level)), level, "damage at pickaxe %d" % level)
	for failure in failures:
		print(failure)
	print(JSON.stringify({"suite": "floor_baseline", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)
