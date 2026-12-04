extends SceneTree
# Stage 4b: the Vent jacket install in Jobs. It takes stocked Mossbinder and Cogs, the first
# install is slow and every later one faster, and it is hidden and refused until a Reforge,
# Great Heirlooms and an owned crew are all there.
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
func stage(reforged: bool = true, great: bool = true, crew: bool = true, binder: int = 8, cogs: int = 1000) -> Variant:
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
	Fixture.automata(s.automata, {"cogs": cogs, "count": 1 if crew else 0})
	Fixture.farm(s.ventures.farm, {"held": {"mossbinder": binder}})
	return s

func run(s, ticks: int) -> void:
	while ticks > 0:
		var step := mini(ticks, 1200)
		check(s.advance(step), "the clock runs")
		ticks -= step

func jackets(s) -> int:
	return s.ventures.held("jackets")

func binder_held(s) -> int:
	return s.ventures.farm.item_held("mossbinder")

func titles(s) -> Array:
	var out: Array = []
	for section in s.ventures.jobs.view(s, "supplies"):
		for row in section.rows:
			out.append(row.title)
	return out

func left(s) -> int:
	return s.ventures.jobs.state_view().left.get("jackets", 0)

func _initialize() -> void:
	# The shipped clocks are eight and four hours; the runs below use short ones to stay quick.
	check(Chains.jacket_first_ticks == 8 * 3600 * 20 and Chains.jacket_later_ticks == 4 * 3600 * 20, "eight hours then four")
	Chains.jacket_first_ticks = 2400
	Chains.jacket_later_ticks = 1200
	_gate()
	_clocks()
	_pay()
	_reload()
	for message in failures:
		printerr(message)
	print(JSON.stringify({"suite": "chain_jackets", "passed": failures.is_empty(), "failures": failures}))
	quit(0 if failures.is_empty() else 1)

func _gate() -> void:
	var open = stage()
	check(World.chain_open(open) and "Vent jacket install" in titles(open), "the install shows once open")
	check(open.ventures.jobs.can_start(open, "jackets"), "and can start")
	for missing in ["reforge", "great", "crew"]:
		var s = stage(missing != "reforge", missing != "great", missing != "crew")
		check(not ("Vent jacket install" in titles(s)), "no row without %s" % missing)
		check(not s.ventures.jobs.start(s, "jackets") and binder_held(s) == 8, "no start, no payment without %s" % missing)
	var fresh = Session.new()
	check(not ("Vent jacket install" in titles(fresh)) and not fresh.ventures.jobs.start(fresh, "jackets"), "a new game shows and allows nothing")

func _clocks() -> void:
	var s = stage()
	check(s.ventures.jobs.start(s, "jackets") and left(s) == Chains.jacket_first_ticks, "the first install takes the long clock")
	run(s, Chains.jacket_first_ticks - 1)
	check(jackets(s) == 0 and s.ventures.jobs.collectable(s, "jackets") == 0, "one tick short, nothing yet")
	run(s, 1)
	check(s.ventures.jobs.collectable(s, "jackets") == 1 and s.ventures.jobs.collect(s, "jackets") and jackets(s) == Chains.jacket_yield, "the install yields its jackets on collect")
	check(s.ventures.jobs.start(s, "jackets") and left(s) == Chains.jacket_later_ticks, "later installs take the short clock")
	check(s.ventures.jobs.start(s, "jackets") and not s.ventures.jobs.start(s, "jackets"), "one more may queue, no more")
	run(s, Chains.jacket_later_ticks)
	check(left(s) == Chains.jacket_later_ticks, "a queued install also takes the short clock")

func _pay() -> void:
	var s = stage()
	var cogs: int = s.automata.cogs()
	check(s.ventures.jobs.start(s, "jackets"), "start pays")
	check(binder_held(s) == 8 - Chains.jacket_binder and s.automata.cogs() == cogs - Chains.jacket_cogs, "Mossbinder and Cogs are paid once")
	var thin = stage(true, true, true, Chains.jacket_binder - 1, 1000)
	check(not thin.ventures.jobs.start(thin, "jackets") and thin.automata.cogs() == 1000 and binder_held(thin) == Chains.jacket_binder - 1, "short Mossbinder changes nothing")
	var poor = stage(true, true, true, 8, Chains.jacket_cogs - 1)
	check(not poor.ventures.jobs.start(poor, "jackets") and binder_held(poor) == 8, "short Cogs change nothing")

func _reload() -> void:
	var s = stage()
	check(s.ventures.jobs.start(s, "jackets"), "starting before a reload")
	var back = codec.decode(codec.encode(s, 0)).get("session")
	check(back != null and left(back) == Chains.jacket_first_ticks, "the running install survives a save")
	run(back, Chains.jacket_first_ticks)
	check(back.ventures.jobs.collect(back, "jackets") and jackets(back) == 1, "it finishes after a reload")
	var again = codec.decode(codec.encode(back, 0)).get("session")
	check(jackets(again) == 1, "the jackets survive a save")
	check(again.ventures.jobs.start(again, "jackets") and left(again) == Chains.jacket_later_ticks, "the run count survives, so the next install is short")
