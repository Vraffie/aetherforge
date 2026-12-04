extends SceneTree
# Stage 4a: the Mossbinder stock. It is made on the Farm bench from Lampmoss and Cinderite,
# only once a Reforge, Great Heirlooms and an owned crew are all there. Until then the game
# shows no new control and refuses the craft.
const Session = preload("res://domains/excavation_session.gd")
const Codec = preload("res://persistence/excavation_save.gd")
const World = preload("res://simulation/world.gd")
const Content = preload("res://content/farm.gd")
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
func stage(reforged: bool = true, great: bool = true, crew: bool = true, moss: int = 6, cinderite: int = 100) -> Variant:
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
	Fixture.mining_path(s.mining, "ores", [0], cinderite)
	Fixture.automata(s.automata, {"cogs": 5, "count": 1 if crew else 0})
	Fixture.farm(s.ventures.farm, {"crops": {"lampmoss": moss}})
	return s

# Session.advance takes at most 1200 ticks at a time.
func run(s, ticks: int) -> void:
	while ticks > 0:
		var step := mini(ticks, 1200)
		check(s.advance(step), "the clock runs")
		ticks -= step

func held(s) -> int:
	return s.ventures.farm.item_held("mossbinder")

func titles(s) -> Array:
	var out: Array = []
	for section in s.ventures.farm.view(s, "venture"):
		out.append(section.title)
	return out

func queue(s) -> Array:
	return s.ventures.farm.state_view().queue

func _initialize() -> void:
	_gate()
	_craft()
	_cap()
	_reload()
	for message in failures:
		printerr(message)
	print(JSON.stringify({"suite": "chain_mossbinder", "passed": failures.is_empty(), "failures": failures}))
	quit(0 if failures.is_empty() else 1)

func _gate() -> void:
	var open = stage()
	check(World.chain_open(open), "reforge, Great Heirlooms and a crew open the chain")
	check("Materials" in titles(open), "the Materials section shows once open")
	for missing in ["reforge", "great", "crew"]:
		var s = stage(missing != "reforge", missing != "great", missing != "crew")
		check(not World.chain_open(s), "no %s keeps the chain closed" % missing)
		check(not ("Materials" in titles(s)), "no new control without %s" % missing)
		check(not s.provision_craft("mossbinder"), "no craft without %s" % missing)
	var fresh = Session.new()
	check(not ("Materials" in titles(fresh)) and not fresh.provision_craft("mossbinder"), "a new game shows and allows nothing")

func _craft() -> void:
	var s = stage()
	var ore: int = s.mining.ores()[0]
	check(s.provision_craft("mossbinder"), "the first craft starts")
	check(s.ventures.farm.crop_held("lampmoss") == 6 - Chains.binder_lampmoss and s.mining.ores()[0] == ore - Chains.binder_cinderite, "Lampmoss and Cinderite are paid once")
	check(queue(s).size() == 1 and queue(s)[0].left == Chains.binder_ticks, "one run takes the set time")
	check(held(s) == 0, "nothing is made before the run ends")
	run(s, Chains.binder_ticks - 1)
	check(held(s) == 0 and queue(s).size() == 1, "one tick short, nothing yet")
	run(s, 1)
	check(held(s) == Chains.binder_yield and queue(s).is_empty(), "the run yields its whole stock")
	check(s.ventures.farm.use_refusal(s, "mossbinder") != "", "a Mossbinder cannot be used alone")
	var poor = stage(true, true, true, 1, 100)
	check(not poor.provision_craft("mossbinder"), "short Lampmoss changes nothing")
	var thin = stage(true, true, true, 6, Chains.binder_cinderite - 1)
	check(not thin.provision_craft("mossbinder") and thin.mining.ores()[0] == Chains.binder_cinderite - 1, "short Cinderite changes nothing")

func _cap() -> void:
	var s = stage(true, true, true, 60, 1000)
	var runs := 0
	while s.provision_craft("mossbinder") and runs < 20:
		runs += 1
		run(s, Chains.binder_ticks)
	check(held(s) <= Content.ITEM_LIMIT and held(s) + Chains.binder_yield > Content.ITEM_LIMIT, "the stock fills to its limit and then refuses")
	check(runs == Content.ITEM_LIMIT / Chains.binder_yield, "the run count matches the yield")

func _reload() -> void:
	var s = stage()
	check(s.provision_craft("mossbinder"), "crafting before a reload")
	var back = codec.decode(codec.encode(s, 0)).get("session")
	check(back != null and queue(back).size() == 1 and queue(back)[0].has("paid"), "the queue and its receipt survive a save")
	var crop: int = back.ventures.farm.crop_held("lampmoss")
	check(back.provision_cancel(0) and back.ventures.farm.crop_held("lampmoss") == crop + Chains.binder_lampmoss, "cancel returns the Lampmoss")
	var done = codec.decode(codec.encode(s, 0)).get("session")
	run(done, Chains.binder_ticks)
	check(held(done) == Chains.binder_yield, "the saved run finishes after a reload")
	var again = codec.decode(codec.encode(done, 0)).get("session")
	check(held(again) == Chains.binder_yield, "the stock survives a save")
