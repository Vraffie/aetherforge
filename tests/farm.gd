extends SceneTree
const ProgressionBalance = preload("res://content/balance/progression.gd")
# Cultivation and provisions: plots, the bench, every effect, how long items
# last, stacking, time away, Reforge, saving and determinism.
const Session = preload("res://domains/excavation_session.gd")
const Codec = preload("res://persistence/excavation_save.gd")
const Content = preload("res://content/farm.gd")
const Farm = preload("res://domains/ventures/farm.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Materials = preload("res://content/materials.gd")
const Large = preload("res://core/large.gd")
var passed: int = 0
var failed: int = 0

func check(ok: bool, name: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: " + name)

func _initialize() -> void:
	_tables()
	_loop()
	_upgrades()
	_cancel()
	_durations()
	_stacking()
	_ore_effects()
	_strike_effects()
	_rock_effects()
	_machine_effects()
	_guardian_tonic()
	_bastion_draught()
	_flasks()
	_away()
	_reforge()
	_saving()
	_bad_saves()
	_determinism()
	print(JSON.stringify({"suite": "farm", "passed": failed == 0, "checks": passed, "failed": failed}))
	quit(0 if failed == 0 else 1)

# A session that has reached `floor_number` and stands on it, with plenty of ore
# of that floor and bars of every kind.
func _deep(floor_number: int) -> Variant:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":Guardians.passed_by(floor_number)})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":floor_number})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":floor_number})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"repeating":true})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[Materials.tier_of(floor_number)],100000)
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,1000)
	s.apply_bonuses()
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[s.mining.node_health()])
	return s

func _ore(s) -> int:
	return s.mining.ores()[Materials.tier_of(s.mining.deepest())]

func _give(s, id: String, amount: int = 1) -> void:
	preload("res://tests/component_fixture.gd").farm_value(s.ventures.farm,"held",id,s.ventures.farm.item_held(id) + amount)

func _tables() -> void:
	var seen := {}
	for entry in Content.CROPS:
		check(not seen.has(entry.id) and entry.ticks > 0 and entry.yields > 0 and entry.ore > 0 and entry.floor >= 7 and entry.floor <= 30, "%s crop" % entry.id)
		seen[entry.id] = true
	var slots: Array = Content.SLOTS.map(func(slot: Dictionary) -> String: return slot.id)
	for entry in Content.ITEMS:
		check(not seen.has(entry.id) and slots.has(entry.slot) and entry.craft > 0 and entry.floor >= 7 and entry.floor <= 30, "%s item" % entry.id)
		seen[entry.id] = true
		for id in entry.crops:
			check(not Farm.crop(id).is_empty() and Farm.crop(id).floor <= entry.floor, "%s needs a crop open by then" % entry.id)
		for kind in entry.cost:
			check(kind == "ore" or (kind.begins_with("bar") and kind.trim_prefix("bar").to_int() < Materials.BARS), "%s cost" % entry.id)
		if entry.slot == "flask":
			check(Content.FLASKS.has(entry.instant), "%s flask" % entry.id)
		else:
			check(Content.CLOCKS.has(entry.clock) and entry.ticks > 0 and not entry.effects.is_empty(), "%s lasts" % entry.id)
			for key in entry.effects:
				check(Content.EFFECTS.has(key), "%s effect %s" % [entry.id, key])
		check(Farm.effect_text(entry) != "", "%s has words" % entry.id)

# A fresh player at floor 7 plants, harvests, crafts and eats a ration.
func _loop() -> void:
	var s = Session.new()
	var farm = s.ventures.farm
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],1000)
	check(not s.farm_plant(0, "embercap"), "closed before floor 7")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":7})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":Guardians.passed_by(7)})
	var tier: int = Materials.tier_of(7)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[tier],100)
	check(not s.farm_plant(0, "ironroot"), "ironroot waits for floor 10")
	check(not s.farm_plant(1, "embercap"), "only one plot to start")
	check(s.farm_plant(0, "embercap") and s.mining.ores()[tier] == 80, "planting costs ore of the deepest floor")
	check(not s.farm_plant(0, "embercap"), "one crop a plot")
	check(not s.farm_harvest(0), "not ripe yet")
	for i in range(2):
		s.advance(1200)
	s.advance(1199)
	check(not farm.ripe(0), "one tick short")
	s.advance(1)
	check(farm.ripe(0) and not s.farm_uproot(0), "ripe after exactly its ticks, and kept")
	check(s.farm_replant(0) and farm.crop_held("embercap") == 2 and s.mining.ores()[tier] == 60, "harvest and replant")
	s.advance(1200)
	check(s.farm_uproot(0) and farm.state_view().plots[0].is_empty() and s.mining.ores()[tier] == 60, "uprooting returns nothing")
	check(s.farm_plant(0, "embercap"), "planted again")
	for i in range(3):
		s.advance(1200)
	check(s.farm_harvest(0) and farm.crop_held("embercap") == 4, "second harvest")
	check(not s.provision_craft("embercap_ration"), "a ration needs 50 ore")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[tier],50)
	check(s.provision_craft("embercap_ration") and farm.crop_held("embercap") == 0 and s.mining.ores()[tier] == 0 and farm.state_view().queue.size() == 1, "crafting takes crops and ore")
	check(not s.provision_use("embercap_ration", false), "not made yet")
	s.advance(1199)
	check(farm.item_held("embercap_ration") == 0, "one tick short on the bench")
	s.advance(1)
	check(farm.item_held("embercap_ration") == 1 and farm.state_view().queue.is_empty(), "made")
	var base: int = s.mining.ore_percent()
	check(s.provision_use("embercap_ration", false) and farm.item_held("embercap_ration") == 0, "eaten")
	check(s.mining.ore_percent() == base * 130 / 100 and s.ventures.temporary_ore() == 30, "the ration adds ore")
	var screens: Dictionary = s.ventures.view(s, "provisions")
	check(not screens.sections.is_empty() and farm.banner("excavation").contains("Embercap ration"), "the provisions page and banner show it")
	check(farm.banner("bastion") == "", "a ration does not matter in the Bastion")
	check(not s.ventures.view(s, "cultivation").sections.is_empty(), "the cultivation page")

func _upgrades() -> void:
	var s = _deep(10)
	var farm = s.ventures.farm
	check(farm.plot_count(s) == 1 and farm.bench_room(s) == 1, "one plot and one burner")
	var bars: int = s.refinery.stock()[0]
	check(s.raise_rank("farm_plots") and farm.plot_count(s) == 2 and s.refinery.stock()[0] == bars - 15, "a plot is bought with bars")
	check(s.raise_rank("farm_plots") and s.refinery.stock()[0] == bars - 45, "the next costs twice")
	check(s.raise_rank("farm_burner") and farm.bench_room(s) == 2, "a second burner")
	check(s.raise_rank("farm_lamps") and farm.growth(s) == 110, "lamps")
	check(s.farm_plant(0, "embercap"), "planted under lamps")
	s.advance(1200)
	s.advance(1200)
	s.advance(872)
	check(not farm.ripe(0), "lamps: 3272 ticks is short")
	s.advance(1)
	check(farm.ripe(0), "lamps: 10% faster, rounded up")
	preload("res://tests/component_fixture.gd").farm_value(farm,"crops","embercap",20)
	check(s.provision_craft("embercap_ration") and s.provision_craft("embercap_ration") and not s.provision_craft("embercap_ration"), "two places on the bench")
	s.advance(1200)
	check(farm.item_held("embercap_ration") == 1 and farm.state_view().queue.size() == 1, "the bench works one at a time")
	preload("res://tests/component_fixture.gd").farm_value(farm,"held","embercap_ration",Content.ITEM_LIMIT - 1)
	check(not s.provision_craft("embercap_ration"), "the item limit counts the bench")

func _cancel() -> void:
	var s = _deep(10)
	var farm = s.ventures.farm
	preload("res://tests/component_fixture.gd").farm(farm,{"crops":{"ironroot": 5, "embercap": 5}})
	var bars: int = s.refinery.stock()[1]
	check(s.provision_craft("gatebreaker") and s.refinery.stock()[1] == bars - 5 and farm.crop_held("ironroot") == 3, "paid")
	s.advance(100)
	check(not s.provision_cancel(1) and not s.provision_cancel(-1), "no such place")
	check(s.provision_cancel(0) and s.refinery.stock()[1] == bars and farm.crop_held("ironroot") == 5 and farm.crop_held("embercap") == 5, "cancel returns all of it")
	var ore: int = _ore(s)
	preload("res://tests/component_fixture.gd").farm_value(farm,"crops","embercap",4)
	check(s.provision_craft("embercap_ration") and s.provision_cancel(0) and _ore(s) == ore and farm.crop_held("embercap") == 4, "ore comes back too")

# An item works for exactly its ticks, on its own clock.
func _durations() -> void:
	var s = _deep(10)
	var farm = s.ventures.farm
	var base: int = s.mining.ore_percent()
	_give(s, "embercap_ration")
	s.provision_use("embercap_ration", false)
	var boosted: int = 0
	for i in range(6100):
		if s.mining.ore_percent() > base:
			boosted += 1
		s.advance(1)
	check(boosted == 6000 and not farm.state_view().slots.has("meal") and s.mining.ore_percent() == base, "a ration works 6000 ticks")
	_give(s, "embercap_ration")
	s.provision_use("embercap_ration", false)
	s.advance(1200)
	s.advance(1200)
	s.advance(1200)
	s.advance(1200)
	s.advance(1199)
	check(farm.state_view().slots.meal.left == 1 and s.mining.ore_percent() > base, "expiry inside a batch: one tick left")
	s.advance(1200)
	check(not farm.state_view().slots.has("meal") and s.mining.ore_percent() == base, "and gone within the next")

func _stacking() -> void:
	var s = _deep(22)
	var farm = s.ventures.farm
	_give(s, "embercap_ration", 3)
	check(s.provision_use("embercap_ration", false) and s.provision_use("embercap_ration", false) and farm.state_view().slots.meal.left == 12000, "the same item twice adds its time")
	check(farm.use_refusal(s, "embercap_ration") != "" and not s.provision_use("embercap_ration", false), "not a third time")
	check(s.ventures.temporary_ore() == 30, "time adds, strength does not")
	s.advance(1200)
	s.advance(1200)
	s.advance(1200)
	s.advance(1200)
	s.advance(1200)
	check(s.provision_use("embercap_ration", false) and farm.state_view().slots.meal.left == 12000, "again once one portion is left")
	_give(s, "cave_loaf")
	check(farm.replaces("cave_loaf") == "embercap_ration" and not s.provision_use("cave_loaf", false) and farm.item_held("cave_loaf") == 1, "replacing must be asked for")
	check(s.provision_use("cave_loaf", true) and farm.state_view().slots.meal.id == "cave_loaf" and farm.state_view().slots.meal.left == 4800 and s.ventures.temporary_ore() == 0, "replaced; the ration's time is lost")
	_give(s, "ironsap")
	check(farm.replaces("ironsap") == "" and s.provision_use("ironsap", false) and farm.effect("reach") == 1 and farm.effect("damage") == 30, "a meal and a tonic work together")
	# Spells and meals share one capped multiplier.
	preload("res://tests/component_fixture.gd").job_value(s,"left","spell_seam",9000)
	_give(s, "hearth_pie")
	s.provision_use("hearth_pie", true)
	check(s.ventures.jobs.running_bonus("ore") == 50 and s.ventures.temporary_ore() == Content.TEMPORARY_ORE_CAP, "spell and meal are capped together")
	check(farm.state_view().eaten == 1 and s.ventures.bonus("ore") >= 1, "a pie leaves a little for good")
	preload("res://tests/component_fixture.gd").farm(farm,{"eaten":Content.PERMANENT_CAP})
	_give(s, "hearth_pie")
	preload("res://tests/component_fixture.gd").farm_nested(farm,"slots","meal","left",1)
	s.provision_use("hearth_pie", false)
	check(farm.state_view().eaten == Content.PERMANENT_CAP, "up to the cap")

func _ore_effects() -> void:
	var plain = _deep(19)
	var s = _deep(19)
	_give(s, "glimmer_cake")
	s.provision_use("glimmer_cake", false)
	check(s.veins.count("charm") == plain.veins.count("charm") + 50, "the cake adds vein chance")
	var farm = s.ventures.farm
	preload("res://tests/component_fixture.gd").farm(farm,{"gleam_floor":s.mining.floor_number()})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"ore_percent":100})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"ore_fraction":0})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":1000000})
	var before: int = _ore(s)
	s.strike(0)
	check(_ore(s) - before == 2, "a gleaming floor gives double")
	# Respawns roll for gleam while the cake works.
	for i in range(30):
		for index in range(s.mining.nodes().size()):
			preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[index],0)
		s.advance(s.respawn_delay())
	check(farm.state_view().rolls.get("gleam", 0) == 30, "every respawn rolls once")
	var scholar = _deep(13)
	var bare = _deep(13)
	_give(scholar, "scholar_stew")
	scholar.provision_use("scholar_stew", false)
	preload("res://tests/component_fixture.gd").mining(scholar.mining,{"damage":1000000})
	preload("res://tests/component_fixture.gd").mining(bare.mining,{"damage":1000000})
	scholar.strike(0)
	bare.strike(0)
	check(bare.xp.total() > 0 and scholar.xp.total() == 2 * bare.xp.total(), "scholar stew doubles rock XP")

func _strike_effects() -> void:
	var s = _deep(30)
	var bare = _deep(30)
	_give(s, "ironsap")
	s.provision_use("ironsap", false)
	check(s.strike_damage() == Large.up(bare.strike_damage(), 130), "ironsap adds 30% damage once")
	check(s.automaton_damage(-1) >= bare.automaton_damage(-1), "automatons inherit it")
	check(s.keg_damage() >= bare.keg_damage(), "kegs inherit it")
	var loaf = _deep(30)
	_give(loaf, "cave_loaf")
	loaf.provision_use("cave_loaf", false)
	preload("res://tests/component_fixture.gd").mining(loaf.mining,{"damage":10})
	var full: float = loaf.mining.nodes()[0]
	var hit: float = loaf.strike_damage()
	loaf.strike(0)
	check(loaf.mining.nodes()[0] == full - hit and loaf.mining.nodes()[1] == full - floorf(hit / 2.0) and loaf.mining.nodes()[2] == full, "reach: one more rock at half")
	var keen = _deep(30)
	_give(keen, "keen_drops")
	keen.provision_use("keen_drops", false)
	var d: float = keen.strike_damage()
	var crits: int = 0
	for i in range(1000):
		var index: int = i % keen.mining.nodes().size()
		preload("res://tests/component_fixture.gd").mining_path(keen.mining,"nodes",[index],1000000)
		keen.strike(index)
		var dealt: float = 1000000 - keen.mining.nodes()[index]
		check(dealt == d or dealt == Large.down(d, Content.CRIT_PERCENT), "a strike or a crit")
		if dealt > d:
			crits += 1
	check(crits > 100 and crits < 200 and keen.ventures.farm.state_view().rolls.crit == 1000, "about 15%% crits (%d)" % crits)
	check(not bare.ventures.farm.state_view().rolls.has("crit"), "no draws without the tonic")
	var deep = _deep(30)
	_give(deep, "deepsteel")
	deep.provision_use("deepsteel", false)
	check(deep.strike_damage() == Large.up(bare.strike_damage(), 200) and deep.ventures.farm.effect("crit") == 10, "deepsteel")

func _rock_effects() -> void:
	var s = _deep(13)
	_give(s, "moss_pottage")
	s.provision_use("moss_pottage", false)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"ore_percent":100})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":1000000})
	var rich: int = 0
	for i in range(400):
		preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[1])
		preload("res://tests/component_fixture.gd").mining(s.mining,{"ore_fraction":0})
		var before: int = _ore(s)
		s.strike(0)
		var got: int = _ore(s) - before
		check(got == 1 or got == 3, "plain or triple")
		if got == 3:
			rich += 1
	check(rich > 60 and rich < 140 and s.ventures.farm.state_view().rolls.rich == 400, "about 25%% rich rocks (%d)" % rich)
	# Hits that do not break a rock draw nothing.
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":1})
	s.apply_bonuses()
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[1000000])
	s.strike(0)
	check(s.ventures.farm.state_view().rolls.rich == 400, "rich only rolls on a break")

func _machine_effects() -> void:
	# Deepbrew: automatic mining and automatons swing 20% more often.
	var counts: Array = []
	for brew in [false, true]:
		var s = _deep(30)
		preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
		preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_enabled":true})
		preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000000})
		s.automata.buy_automaton()
		if brew:
			_give(s, "deepbrew")
			s.provision_use("deepbrew", false)
		preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[100000000])
		var total: int = 0
		for index in range(s.mining.nodes().size()):
			total += s.mining.nodes()[index]
		s.advance(1000)
		var left: int = 0
		for index in range(s.mining.nodes().size()):
			left += s.mining.nodes()[index]
		counts.append([total - left, s.automata.swings()])
	check(counts[1][1] * 100 >= counts[0][1] * 115, "automatons swing about 20%% more (%s)" % [counts])
	check(counts[1][0] > counts[0][0], "more is dug")
	# Reach also gives automatons one more rock.
	var loaf = _deep(30)
	preload("res://tests/component_fixture.gd").automata(loaf.automata,{"cogs":100000000})
	loaf.automata.buy_automaton()
	_give(loaf, "cave_loaf")
	loaf.provision_use("cave_loaf", false)
	preload("res://tests/component_fixture.gd").mining_edit(loaf.mining,"nodes","fill",[100000000])
	loaf.advance(1)
	loaf.advance(loaf.automata.routes()[0].total + loaf.automaton_interval() - 1)
	check(loaf.automata.targets().size() == 1 and loaf.automata.targets()[0].size() == loaf.automata.rocks_per_swing() + 1, "automatons reach one more rock")
	# Blast salts: double keg damage and refill.
	var salts = _deep(13)
	var bare = _deep(13)
	_give(salts, "blast_salts")
	salts.provision_use("blast_salts", false)
	check(salts.keg_damage() == bare.keg_damage() * 2, "kegs hit twice as hard")
	preload("res://tests/component_fixture.gd").kegs(salts, {"stored":0})
	preload("res://tests/component_fixture.gd").kegs(bare, {"stored":0})
	salts.advance(1200)
	bare.advance(1200)
	salts.advance(1200)
	bare.advance(1200)
	salts.advance(1200)
	bare.advance(1200)
	check(salts.kegs.count("stored") == 2 and bare.kegs.count("stored") == 1, "and refill twice as fast")
	# Quickening: the Forge, research and kegs run twice; guardians and jobs once.
	var quick = _deep(25)
	var slow = _deep(25)
	for s in [quick, slow]:
		preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],1000)
		s.refine_all()
		preload("res://tests/component_fixture.gd").kegs(s, {"stored":0})
	_give(quick, "quickening")
	quick.provision_use("quickening", false)
	var full: int = slow.refinery.remaining()
	quick.advance(20)
	slow.advance(20)
	check(full > 40 and full - quick.refinery.remaining() == 40 and full - slow.refinery.remaining() == 20, "haste: the Forge runs twice")
	check(quick.kegs.count("progress") == 40 and slow.kegs.count("progress") == 20, "haste: kegs too")
	preload("res://tests/component_fixture.gd").farm_nested(quick.ventures.farm,"slots","tonic","left",10)
	preload("res://tests/component_fixture.gd").guardians(quick.guardians,{"beaten":0})
	preload("res://tests/component_fixture.gd").mining(quick.mining,{"damage":1000})
	check(quick.challenge_guardian(), "a fight under haste")
	var fight: int = quick.guardians.fight()
	quick.advance(5)
	check(fight - quick.guardians.fight() == 5, "haste: guardians once a tick")
	quick.advance(10)
	check(not quick.ventures.farm.state_view().slots.has("tonic"), "quickening ends")

func _guardian_tonic() -> void:
	var s = _deep(10)
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":0})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":1000}) # Enough to get through its armour.
	s.apply_bonuses()
	var bare: int = s.guardians.blow(s)
	_give(s, "gatebreaker")
	s.provision_use("gatebreaker", false)
	check(s.guardians.blow(s) == (bare * 140 + 99) / 100, "gatebreaker: 40% harder blows")
	s.advance(500)
	check(s.ventures.farm.state_view().slots.tonic.left == 1200, "it waits outside fights")
	check(s.ventures.farm.banner("guardians").contains("Gatebreaker"), "shown on the guardian page")
	if s.challenge_guardian():
		var fought: int = 0
		for i in range(300):
			if s.guardians.fight() > 0:
				fought += 1
			s.advance(1)
		var left: int = s.ventures.farm.state_view().slots.tonic.left if s.ventures.farm.state_view().slots.has("tonic") else 0
		check(left == 1200 - fought, "used up only by fight ticks (%d fought)" % fought)
	else:
		check(false, "a guardian fight starts")

func _bastion_draught() -> void:
	var s = _deep(10)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"draught":25})
	check(s.bastion.damage_taken(100) == 100 * 100 / (100 + s.bastion.armor()) * 75 / 100 and s.bastion.damage_taken(1) == 1, "the draught softens hits, at least 1")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"draught":0})
	_give(s, "bulwark")
	check(s.provision_use("bulwark", false), "drunk")
	check(s.start_run(), "a run")
	var farm = s.ventures.farm
	s.advance(300)
	check(farm.state_view().slots.tonic.left == 3600, "session time does not use it")
	s.advance_bastion(4)
	check(farm.state_view().slots.tonic.left == 3596 and s.bastion.draught() == 0, "four combat ticks, and the value is cleared after")
	s.bastion.pause()
	s.advance_bastion(4)
	check(farm.state_view().slots.tonic.left == 3596, "paused: nothing used")
	s.bastion.resume()
	preload("res://tests/component_fixture.gd").farm_nested(farm,"slots","tonic","left",3)
	var clock: int = s.bastion.clock()
	s.advance_bastion(8)
	check(not farm.state_view().slots.has("tonic") and s.bastion.clock() - clock == 8, "ends inside a step, the rest still fought")
	check(farm.banner("bastion") == "", "gone from the Bastion banner")

func _flasks() -> void:
	var s = _deep(16)
	var farm = s.ventures.farm
	_give(s, "bellows_flask")
	check(farm.use_refusal(s, "bellows_flask") != "" and not s.provision_use("bellows_flask", false), "no Forge batch: nothing to do")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],1000)
	s.refine_all()
	var left: int = s.refinery.remaining()
	check(s.provision_use("bellows_flask", false) and s.refinery.remaining() == maxi(0, left - 3600) and farm.item_held("bellows_flask") == 0, "the bellows flask")
	_give(s, "keg_charge")
	preload("res://tests/component_fixture.gd").kegs(s, {"stored":0})
	check(s.provision_use("keg_charge", false) and s.kegs.count("stored") == s.kegs.capacity(s.keg_effects()), "a keg charge fills the rack")
	_give(s, "keg_charge")
	check(not s.provision_use("keg_charge", false), "not when full")
	_give(s, "arcane_curd")
	preload("res://tests/component_fixture.gd").job_value(s,"cooling","spell_seam",1000)
	check(s.provision_use("arcane_curd", false) and not s.ventures.jobs.state_view().cooling.has("spell_seam"), "arcane curd rests spells")
	check(farm.state_view().slots.is_empty(), "flasks take no slot")

# Away: by default nothing works and nothing is used; opt in for meals only.
func _away() -> void:
	var s = _deep(10)
	var farm = s.ventures.farm
	var codec = Codec.new()
	var base: int = s.mining.ore_percent()
	_give(s, "embercap_ration")
	_give(s, "bulwark")
	s.provision_use("embercap_ration", false)
	s.provision_use("bulwark", false)
	s.farm_plant(0, "embercap")
	preload("res://tests/component_fixture.gd").farm_value(farm,"crops","embercap",4)
	s.provision_craft("embercap_ration")
	farm.set_away(s, true)
	check(s.mining.ore_percent() == base and farm.effect("ore") == 0, "away: no ration bonus")
	farm.set_away(s, false)
	check(s.mining.ore_percent() > base, "back: bonus again")
	# Seconds away that play as 3000 ticks at offline_percent (200 at 75).
	var gap: int = 15000 / ProgressionBalance.offline_percent
	check(codec.catch_up(s, 0, gap) == gap * ProgressionBalance.offline_percent / 100, "3000 ticks away")
	check(farm.state_view().slots.meal.left == 6000 and farm.state_view().slots.tonic.left == 3600 and not farm.state_view().away, "default: kept")
	check(farm.state_view().plots[0].left == 600 * Farm.GROWTH and farm.item_held("embercap_ration") == 1, "crops grow and the bench works away")
	check(s.mining.ore_percent() > base, "working again after")
	check(codec.catch_up(s, 0, gap) == 0, "the same time is not credited twice")
	check(s.provision_away(true) and not s.provision_away(true), "opt in")
	codec.catch_up(s, gap, 2 * gap)
	check(farm.state_view().slots.meal.left == 3000 and farm.state_view().slots.tonic.left == 3600, "opted in: the meal is used, the draught waits")
	var limit: int = Codec.offline_limit(s)
	check(codec.catch_up(s, 2 * gap, 2 * gap + limit + 5000) == limit * ProgressionBalance.offline_percent / 100 and not farm.state_view().slots.has("meal"), "capped, and a meal can run out away")
	check(s.mining.ore_percent() == base, "nothing left")
	var closed = Session.new()
	check(not closed.provision_away(true), "closed before floor 7")

func _reforge() -> void:
	var s = _deep(20)
	var farm = s.ventures.farm
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],100)
	s.raise_rank("farm_burner")
	s.farm_plant(0, "embercap")
	s.advance(100)
	preload("res://tests/component_fixture.gd").farm(farm,{"crops":{"ironroot": 4, "embercap": 6}})
	var bars: int = s.refinery.stock()[1]
	check(s.provision_craft("gatebreaker") and s.provision_craft("gatebreaker"), "two crafting")
	_give(s, "embercap_ration")
	s.provision_use("embercap_ration", false)
	_give(s, "ironsap", 2)
	var before: Dictionary = farm.encode()
	s.xp.restore(preload("res://domains/player_level.gd").total_for(20))
	var offer: Dictionary = Reforge.preview(s)
	check(offer.available and Reforge.apply(s, offer.revision), "Reforge")
	check(farm == s.ventures.farm and JSON.stringify(farm.encode()) == JSON.stringify(before), "all farm state kept, timers not refreshed")
	check(s.mining.ore_percent() > 100 or s.ventures.temporary_ore() == 30, "the ration still works")
	check(s.refinery.stock()[1] == 0 and s.provision_cancel(1) and s.refinery.stock()[1] == 0 and farm.crop_held("ironroot") == 2, "old-cycle cancel: crops back, bars not")
	check(not s.provision_cancel(1), "and only once")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,1,5)
	check(s.provision_craft("gatebreaker") and s.provision_cancel(1) and s.refinery.stock()[1] == 5, "a new-cycle craft refunds in full")
	check(bars > 0, "bars were paid")

func _saving() -> void:
	var s = _deep(19)
	var farm = s.ventures.farm
	s.raise_rank("farm_plots")
	s.raise_rank("farm_burner")
	s.farm_plant(0, "embercap")
	s.farm_plant(1, "rimecap")
	s.advance(77)
	preload("res://tests/component_fixture.gd").farm(farm,{"crops":{"embercap": 30, "ironroot": 10, "lampmoss": 10, "rimecap": 5}})
	s.provision_craft("embercap_ration")
	s.provision_craft("keen_drops")
	s.advance(33)
	_give(s, "glimmer_cake", 2)
	_give(s, "deepsteel")
	s.provision_use("glimmer_cake", false)
	s.provision_use("deepsteel", false)
	s.provision_away(true)
	preload("res://tests/component_fixture.gd").farm(farm,{"eaten":3})
	s.ventures.changed(s)
	s.strike(0)
	s.advance(41)
	var codec = Codec.new()
	var back: Dictionary = codec.decode(codec.encode(s, 0))
	check(not back.is_empty(), "the save loads")
	var t = back.session
	check(JSON.stringify(t.ventures.farm.encode()) == JSON.stringify(farm.encode()), "the farm round trips")
	check(t.mining.ore_percent() == s.mining.ore_percent() and t.veins.count("charm") == s.veins.count("charm") and t.strike_damage() == s.strike_damage(), "effects apply after loading")
	check(t.ventures.bonus("ore") == s.ventures.bonus("ore"), "eaten pies apply after loading")
	t.advance(1000)
	s.advance(1000)
	check(codec.encode(t, 0) == codec.encode(s, 0), "and carry on the same")
	# An older save has no farm.
	var old: Dictionary = JSON.parse_string(codec.encode(Session.new(), 0))
	old.ventures.erase("farm")
	var older: Dictionary = codec.decode(JSON.stringify(old))
	check(not older.is_empty() and older.session.ventures.farm.state_view().plots[0].is_empty(), "a save without a farm loads")

func _bad_saves() -> void:
	var junk: Array = [null, 4, "x", [], {"plots": "x", "crops": [], "held": 3, "queue": {}, "slots": [], "rolls": 5, "carry": "x"}]
	for value in junk:
		var farm = preload("res://simulation/world.gd").create_farm()
		farm.restore(value)
		check(farm.state_view().crops.is_empty() and farm.state_view().queue.is_empty() and farm.state_view().slots.is_empty() and farm.state_view().plots[0].is_empty(), "junk %s" % [value])
	var farm = preload("res://simulation/world.gd").create_farm()
	farm.restore({
		"plots": [{"crop": "embercap", "left": -1}, {"crop": "nothing", "left": 5}, {"crop": "embercap", "left": 1.5}, {"crop": "lampmoss", "left": 50.5}, {"crop": "ironroot", "left": 7}],
		"crops": {"embercap": -1, "ironroot": -2, "lampmoss": 3.5, "rimecap": 4, "weed": 9},
		"held": {"embercap_ration": -1, "ironsap": 2, "nothing": 1},
		"queue": [{"id": "ironsap", "left": 0, "cycle": 0, "tier": 0}, {"id": "ironsap", "left": 5, "cycle": 0, "tier": -1}, {"id": "nothing", "left": 5, "cycle": 0, "tier": 0}, {"id": "ironsap", "left": 5, "cycle": 2, "tier": 1}],
		"slots": {"meal": {"id": "ironsap", "left": 5}, "tonic": {"id": "ironsap", "left": -1}, "flask": {"id": "keg_charge", "left": 1}},
		"use_away": "yes", "eaten": -1, "rolls": {"crit": "-3", "rich": "12", "gleam": 4}, "gleam_floor": -1, "carry": {"speed": -1, "keg": 50},
	})
	check(farm.state_view().plots[0].is_empty() and farm.state_view().plots[1].is_empty() and farm.state_view().plots[2].is_empty() and farm.state_view().plots[3].is_empty(), "bad plots are dropped (and only 4 kept)")
	check(farm.state_view().crops == {"rimecap": 4}, "bad crops are dropped")
	check(farm.state_view().held == {"ironsap": 2}, "bad items are dropped")
	check(farm.state_view().queue == [{"id": "ironsap", "left": 5, "cycle": 2, "tier": 1}], "bad bench work is dropped")
	check(farm.state_view().slots.is_empty() and farm.effect("damage") == 0, "a wrong slot or too much time is dropped")
	check(not farm.state_view().use_away and farm.state_view().eaten == 0 and farm.state_view().rolls == {"rich": 12} and farm.state_view().gleam_floor == 0 and farm.state_view().carry == {"keg": 50}, "bad flags and counters are dropped")

# Splitting the same time differently changes nothing.
func _determinism() -> void:
	var saves: Array = []
	for split in [[1200], [1], [7, 13, 600, 1, 1199]]:
		var s = _deep(25)
		preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
		preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_enabled":true})
		preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000000})
		s.automata.buy_automaton()
		preload("res://tests/component_fixture.gd").farm(s.ventures.farm,{"crops":{"embercap": 40, "rimecap": 4, "ironroot": 6, "lampmoss": 6}})
		s.provision_craft("embercap_ration")
		s.farm_plant(0, "embercap")
		for id in ["moss_pottage", "keen_drops"]:
			_give(s, id)
			s.provision_use(id, false)
		var left: int = 24000
		var step: int = 0
		while left > 0:
			var ticks: int = mini(left, split[step % split.size()])
			s.advance(ticks)
			left -= ticks
			step += 1
		saves.append(Codec.new().encode(s, 0))
	check(saves[0] == saves[1] and saves[1] == saves[2], "the same game however time is split")
