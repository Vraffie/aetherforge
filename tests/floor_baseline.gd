extends SceneTree
## Floors 1-30 as they were before the mine grew past them (docs/FLOORS_250.md).
## A change here changes the Hollow for existing players. Rock health was raised
## to 220% on the owner's order to slow the mine; guardians did not change.
## On 2026-12-04 rock growth went from 16% to 25% a floor and guardian armour
## from one point per 340 health to one per 2,400 (docs/GAME_DESIGN.md).
const Grid = preload("res://domains/mining/grid.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Session = preload("res://domains/excavation_session.gd")

const ROCKS: Array = [18, 22, 29, 36, 44, 55, 69, 86, 106, 132, 165, 207, 258, 322, 401, 502, 627, 784, 979, 1224, 1527, 1910, 2387, 2984, 3729, 4660, 5824, 7280, 9100, 11374]
const GUARDIAN_HEALTH: Array = [195, 375, 720, 1410, 2730, 5340, 10410, 20340, 39705, 77550]
const GUARDIAN_ARMOUR: Array = [0, 0, 0, 1, 1, 2, 4, 8, 17, 32]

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
