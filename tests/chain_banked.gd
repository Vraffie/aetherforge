extends SceneTree
# Stage 4c: Banked fuel in Jobs. One basic fuel, one Mossbinder and one jacket make one Banked
# fuel; the Automatons tank holds eight, counting runs still to collect, and a run that would
# not fit never starts. Hidden and refused until the chain gate is open.
const Session = preload("res://domains/excavation_session.gd")
const Codec = preload("res://persistence/excavation_save.gd")
const World = preload("res://simulation/world.gd")
const Jobs = preload("res://content/jobs.gd")
const Chains = preload("res://content/balance/chains.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Fixture = preload("res://tests/component_fixture.gd")
const FLOOR: int = 30
var failures: Array[String] = []
var codec := Codec.new()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

# A late session, reforged for real so every system agrees. Each gate piece can be left out.
func stage(reforged: bool = true, great: bool = true, crew: bool = true, binder: int = 20, fuel: int = 20, jacket: int = 20) -> Variant:
	var s = Session.new()
	Fixture.prestige(s.prestige, {"heirloom_seed": 77})
	Fixture.guardians(s.guardians, {"beaten": Guardians.passed_by(FLOOR) if great else 1})
	Fixture.mining(s.mining, {"deepest": FLOOR})
	Fixture.mining(s.mining, {"floor_number": FLOOR})
	s.apply_bonuses()
	if reforged:
		Fixture.bastion_path(s.bastion, "best", [0], 100)
		s.xp.restore(PlayerLevel.total_for(20))
		var offer: Dictionary = Reforge.preview(s)
		check(offer.available and Reforge.apply(s, offer.revision), "a real Reforge")
		Fixture.guardians(s.guardians, {"beaten": Guardians.passed_by(FLOOR) if great else 1})
	Fixture.mining(s.mining, {"deepest": FLOOR})
	Fixture.automata(s.automata, {"cogs": 1000, "count": 1 if crew else 0})
	s.ventures.give("fuel", fuel)
	s.ventures.give("jackets", jacket)
	Fixture.farm(s.ventures.farm, {"held": {"mossbinder": binder}})
	return s

func run(s, ticks: int) -> void:
	while ticks > 0:
		var step := mini(ticks, 1200)
		check(s.advance(step), "the clock runs")
		ticks -= step

func held(s, id: String) -> int:
	return s.ventures.held(id)

func binder_held(s) -> int:
	return s.ventures.farm.item_held("mossbinder")

func titles(s) -> Array:
	var out: Array = []
	for section in s.ventures.jobs.view(s, "supplies"):
		for row in section.rows:
			out.append(row.title)
	return out

func make(s) -> bool:
	run(s, Chains.banked_ticks)
	return s.ventures.jobs.collect(s, "banked")

func _initialize() -> void:
	check(Chains.banked_ticks == 2 * 3600 * 20 and Chains.banked_tank == 8, "two hours, tank of eight")
	Chains.banked_ticks = 1200
	_gate()
	_pay()
	_tank()
	_reload()
	for message in failures:
		printerr(message)
	print(JSON.stringify({"suite": "chain_banked", "passed": failures.is_empty(), "failures": failures}))
	quit(0 if failures.is_empty() else 1)

func _gate() -> void:
	var open = stage()
	check("Banked fuel" in titles(open) and open.ventures.jobs.can_start(open, "banked"), "shows and starts once open")
	for missing in ["reforge", "great", "crew"]:
		var s = stage(missing != "reforge", missing != "great", missing != "crew")
		check(not ("Banked fuel" in titles(s)) and not s.ventures.jobs.start(s, "banked"), "nothing without %s" % missing)
		check(held(s, "fuel") == 20 and held(s, "jackets") == 20, "no payment without %s" % missing)

func _pay() -> void:
	var s = stage()
	check(s.ventures.jobs.start(s, "banked"), "start pays")
	check(held(s, "fuel") == 20 - Chains.banked_fuel and held(s, "jackets") == 20 - Chains.banked_jackets and binder_held(s) == 20 - Chains.banked_binder, "all three inputs paid once")
	check(make(s) and held(s, "banked") == Chains.banked_yield, "collect yields Banked fuel")
	for lack in ["fuel", "binder", "jacket"]:
		var thin = stage(true, true, true, 0 if lack == "binder" else 5, 0 if lack == "fuel" else 5, 0 if lack == "jacket" else 5)
		check(not thin.ventures.jobs.start(thin, "banked"), "short %s refuses" % lack)
		check(held(thin, "fuel") == (0 if lack == "fuel" else 5) and held(thin, "jackets") == (0 if lack == "jacket" else 5) and binder_held(thin) == (0 if lack == "binder" else 5), "short %s changes nothing" % lack)

func _tank() -> void:
	var s = stage()
	for i in range(Chains.banked_tank):
		check(s.ventures.jobs.start(s, "banked") and make(s), "run %d fits" % i)
	check(held(s, "banked") == Chains.banked_tank, "the tank fills")
	check(not s.ventures.jobs.start(s, "banked") and held(s, "fuel") == 20 - Chains.banked_tank, "a full tank refuses and pays nothing")
	var q = stage()
	check(q.ventures.jobs.start(q, "banked") and q.ventures.jobs.start(q, "banked"), "a run and one queued fit the empty tank")
	check(held(q, "banked") == 0 and q.ventures.jobs.state_view().left.get("banked", 0) > 0, "runs in flight are counted, not held")
	var tight = stage()
	tight.ventures.give("banked", Chains.banked_tank - 1)
	check(tight.ventures.jobs.start(tight, "banked") and not tight.ventures.jobs.can_start(tight, "banked"), "one slot left takes one run")
	check(make(tight) and held(tight, "banked") == Chains.banked_tank, "and it lands")
	var over = stage()
	over.ventures.give("banked", Chains.banked_tank + 3)
	check(not over.ventures.jobs.start(over, "banked") and held(over, "banked") == Chains.banked_tank + 3, "held fuel above the tank is never taken away")

func _reload() -> void:
	var s = stage()
	check(s.ventures.jobs.start(s, "banked"), "starting before a reload")
	var back = codec.decode(codec.encode(s, 0)).get("session")
	check(back != null, "saves")
	run(back, Chains.banked_ticks)
	check(back.ventures.jobs.collect(back, "banked") and held(back, "banked") == 1, "finishes after a reload")
	var again = codec.decode(codec.encode(back, 0)).get("session")
	check(held(again, "banked") == 1, "Banked fuel survives a save")
