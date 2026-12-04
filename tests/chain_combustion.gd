extends SceneTree
# Stage 4d: Combustion tuning in Jobs. Each level costs Banked fuel, Cinderite, Kilnsteel and from
# level 7 a later alloy, one at a time, up to 24 levels, for +1% automaton damage each. Neutral
# at level 0, refused until the chain gate is open, and the level is kept through a save.
const Session = preload("res://domains/excavation_session.gd")
const Codec = preload("res://persistence/excavation_save.gd")
const World = preload("res://simulation/world.gd")
const Jobs = preload("res://content/jobs.gd")
const Chains = preload("res://content/balance/chains.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Fixture = preload("res://tests/component_fixture.gd")
const CoordLarge = preload("res://core/large.gd")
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
	s.ventures.give("banked", 8)
	Fixture.forge_fill(s.refinery, 500)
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

func stock(s, id: String) -> int:
	return s.refinery.stock()[int(id.trim_prefix("bar"))]

func level(s) -> int:
	return s.ventures.held("combustion")

func install(s) -> bool:
	if not s.ventures.jobs.start(s, "combustion"):
		return false
	run(s, Chains.combustion_later_ticks)
	return s.ventures.jobs.collect(s, "combustion")

func _initialize() -> void:
	check(Chains.combustion_levels == 24 and Chains.combustion_percent == 1, "24 levels of one percent")
	check(Chains.combustion_first_ticks == 8 * 3600 * 20 and Chains.combustion_later_ticks == 4 * 3600 * 20, "eight hours then four")
	Chains.combustion_first_ticks = 1200
	Chains.combustion_later_ticks = 1200
	_gate()
	_costs()
	_track()
	_effect()
	_reload()
	for message in failures:
		printerr(message)
	print(JSON.stringify({"suite": "chain_combustion", "passed": failures.is_empty(), "failures": failures}))
	quit(0 if failures.is_empty() else 1)

func _amounts(level_number: int) -> Dictionary:
	var out := {}
	for line in Chains.combustion_inputs(level_number):
		out[line.id] = line.amount
	return out

func _gate() -> void:
	var open = stage()
	check("Combustion tuning" in titles(open) and open.ventures.jobs.can_start(open, "combustion"), "shows and starts once open")
	for missing in ["reforge", "great", "crew"]:
		var s = stage(missing != "reforge", missing != "great", missing != "crew")
		check(not ("Combustion tuning" in titles(s)) and not s.ventures.jobs.start(s, "combustion"), "nothing without %s" % missing)
		check(held(s, "banked") == 8, "no payment without %s" % missing)

func _costs() -> void:
	var one := _amounts(1)
	check(one == {"banked": 2, "bar0": 1, "bar10": 1}, "level 1 costs 2 banked, 1 Cinderite, 1 Kilnsteel")
	check(not _amounts(6).has("bar11") and _amounts(7).has("bar11") and _amounts(12).has("bar11"), "Gravebrass from level 7 to 12")
	check(_amounts(13).has("bar12") and not _amounts(13).has("bar11") and _amounts(18).has("bar12"), "Wyrmglass from 13 to 18")
	check(_amounts(19).has("bar13") and _amounts(24).has("bar13") and not _amounts(24).has("bar12"), "Crownmetal from 19 to 24")
	for n in range(1, Chains.combustion_levels + 1):
		check(_amounts(n).banked <= Chains.banked_tank, "level %d fuel fits the tank" % n)
		check(n == 1 or _amounts(n).bar0 >= _amounts(n - 1).bar0, "level %d never cheaper in Cinderite" % n)
	var s = stage()
	var before_fuel := held(s, "banked")
	check(s.ventures.jobs.start(s, "combustion"), "starts")
	check(held(s, "banked") == before_fuel - 2 and stock(s, "bar0") == 499 and stock(s, "bar10") == 499, "level 1 paid once")

func _track() -> void:
	var s = stage()
	check(level(s) == 0, "starts at level 0")
	for n in range(1, 8):
		s.ventures.give("banked", 8 - held(s, "banked"))
		check(install(s) and level(s) == n, "level %d installs" % n)
	var paid := 500 - stock(s, "bar0")
	check(paid == 1 + 1 + 1 + 2 + 2 + 2 + 3, "Cinderite paid by level: ceil(L/3) summed to 7 is %d" % paid)
	check(stock(s, "bar11") == 500 - 2, "Gravebrass paid only at level 7")
	var q = stage()
	check(q.ventures.jobs.start(q, "combustion") and not q.ventures.jobs.start(q, "combustion"), "one at a time")
	var top = stage()
	top.ventures.give("combustion", Chains.combustion_levels)
	check(not top.ventures.jobs.can_start(top, "combustion") and not top.ventures.jobs.start(top, "combustion"), "refused at 24")
	var thin = stage()
	Fixture.forge_stock(thin.refinery, 10, 0)
	check(not thin.ventures.jobs.start(thin, "combustion") and held(thin, "banked") == 8 and stock(thin, "bar0") == 500, "short Kilnsteel refuses and pays nothing")

func _effect() -> void:
	var s = stage()
	var base: float = s.automaton_damage(0)
	check(base > 0.0, "automatons hit")
	s.ventures.give("combustion", Chains.combustion_levels)
	var full: float = s.automaton_damage(0)
	# Damage rounds up to whole points, so a tiny base shows the step as a whole point.
	check(full > base and full <= base * 2.0, "level 24 hits harder (%f over %f)" % [full, base])
	var mid = stage()
	mid.ventures.give("combustion", 12)
	check(mid.automaton_damage(0) >= base and mid.automaton_damage(0) <= full, "level 12 sits between")
	check(CoordLarge.up(1000.0, 100 + Chains.combustion_percent * Chains.combustion_levels) == 1240.0, "the multiplier is +24% at 24")

func _reload() -> void:
	var s = stage()
	check(install(s), "one level")
	var back = codec.decode(codec.encode(s, 0)).get("session")
	check(back != null and level(back) == 1, "the level survives a save")
	check(back.ventures.jobs.start(back, "combustion"), "starting before a reload")
	var again = codec.decode(codec.encode(back, 0)).get("session")
	run(again, Chains.combustion_later_ticks)
	check(again.ventures.jobs.collect(again, "combustion") and level(again) == 2, "finishes after a reload")
