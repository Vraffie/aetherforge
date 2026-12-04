extends SceneTree
const ProgressionBalance = preload("res://content/balance/progression.gd")
# The venture engine: finds, slots, shards, bonuses, saving and its screens.
const Session = preload("res://domains/excavation_session.gd")
const Codec = preload("res://persistence/excavation_save.gd")
const Content = preload("res://content/ventures.gd")
const Ventures = preload("res://domains/ventures/ventures.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Screens = preload("res://domains/screens.gd")
const Work = preload("res://content/jobs.gd")
const RankTable = preload("res://content/ranks.gd")
const Ranks = preload("res://content/ranks.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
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
	_finds()
	_slots_and_shards()
	_effects()
	_saving()
	_job_tables()
	_stocks()
	_machines()
	_teams_and_trades()
	_kegs_and_growth()
	_job_saving()
	_rank_tables()
	_ranks()
	_spells_and_stars()
	_shells_and_study()
	_pages()
	print(JSON.stringify({"suite": "ventures", "passed": failed == 0, "checks": passed + failed, "failed": failed}))
	quit(0 if failed == 0 else 1)

func _tables() -> void:
	var seen: Dictionary = {}
	for group in Content.GROUPS:
		check(Content.SCREENS.has(group.screen) and Screens.IDS.has(group.screen), "%s has a screen" % group.id)
		check(group.percent > 0 and group.percent <= 100 and group.limit >= 1, "%s odds" % group.id)
		check(group.items.size() > 0 and group.items.size() <= 100, "%s size" % group.id)
		for source in group.sources:
			check(Content.SOURCES.has(source), "%s source %s" % [group.id, source])
		for entry in group.items:
			check(not seen.has(entry.id) and Content.EFFECTS.has(entry.effect) and entry.step > 0, "%s item" % entry.id)
			seen[entry.id] = true

func _group(id: String) -> Dictionary:
	for group in Content.GROUPS:
		if group.id == id:
			return group
	return {}

func _finds() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":5})
	var cards := _group("cards")
	var longest := 0
	var since := 0
	for i in range(3000):
		var before: int = s.ventures.finds_view().found.get("cards", 0)
		s.ventures.event(s, "rock")
		since += 1
		if s.ventures.finds_view().found.get("cards", 0) > before:
			longest = maxi(longest, since)
			since = 0
	check(longest > 0 and longest <= cards.limit, "a find is certain within the limit (%d)" % longest)
	check(cards.items.all(func(entry: Dictionary): return s.ventures.level(entry.id) == entry.max), "every card reaches its top")
	check(s.ventures.held("shards") > 0, "copies past the top pay shards")
	check(s.ventures.count("rock") == 3000, "events are counted")
	var first = Session.new()
	preload("res://tests/component_fixture.gd").prestige(first.prestige,{"heirloom_seed":5})
	first.ventures.event(first, "guardian")
	check(first.ventures.finds_view().owned.size() == 1, "a guardian gives a relic")
	for i in range(2):
		first.ventures.event(first, "guardian")
	check(first.ventures.finds_view().owned.size() == 3, "missing items come first")
	var twin = Session.new()
	preload("res://tests/component_fixture.gd").prestige(twin.prestige,{"heirloom_seed":5})
	for i in range(3):
		twin.ventures.event(twin, "guardian")
	check(twin.ventures.finds_view().owned == first.ventures.finds_view().owned, "the same seed finds the same")

func _slots_and_shards() -> void:
	var s = Session.new()
	var v = s.ventures
	check(not v.equip(s, "card_pickman"), "an unfound card cannot be equipped")
	for id in ["card_pickman", "card_hauler", "card_scholar", "relic_seal"]:
		preload("res://tests/component_fixture.gd").finds_value(v,"owned",id,1)
	check(v.equip(s, "card_pickman") and v.equip(s, "card_hauler"), "two slots fill")
	check(not v.equip(s, "card_scholar"), "no third card")
	check(not v.equip(s, "relic_seal"), "a passive item takes no slot")
	check(v.equip(s, "card_hauler") and v.equip(s, "card_scholar"), "taking one out frees its slot")
	check(not v.upgrade(s, "card_pickman"), "no shards, no level")
	v.give("shards", 6)
	check(v.upgrade(s, "card_pickman") and v.held("shards") == 4, "a level costs shards")
	check(v.upgrade(s, "card_pickman") and v.held("shards") == 0 and v.level("card_pickman") == 3, "the price grows")
	check(v.upgrade_price("card_pickman") == -1 and v.upgrade_price("card_tinker") == -1, "nothing sold past the top or unfound")

func _effects() -> void:
	var s = Session.new()
	var v = s.ventures
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":100})
	var strike: int = s.strike_damage()
	var ore: int = s.mining.ore_percent()
	preload("res://tests/component_fixture.gd").finds_value(v,"owned","card_pickman",2)
	preload("res://tests/component_fixture.gd").finds_value(v,"owned","relic_lantern",1)
	v.changed(s)
	check(s.strike_damage() == strike and s.mining.ore_percent() == ore * 104 / 100, "a card waits for its slot, a relic works at once")
	v.equip(s, "card_pickman")
	check(s.strike_damage() == strike * 110 / 100, "an equipped card adds damage")
	preload("res://tests/component_fixture.gd").finds_value(v,"owned","relic_whetheart",7)
	v.changed(s)
	check(s.strike_damage() == ((strike + 7) * 110 + 99) / 100, "the uncapped relic adds flat damage")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":6})
	var armour: int = s.guardians.armour()
	preload("res://tests/component_fixture.gd").finds_value(v,"owned","relic_seal",2)
	v.changed(s)
	check(s.guardians.armour() == armour - 2, "armour is cut")
	var refine: int = s.refinery.duration()
	preload("res://tests/component_fixture.gd").finds_value(v,"owned","artifact_ember",2)
	v.changed(s)
	check(s.refinery.duration() == refine * 100 / 110, "refining is faster")

func _saving() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":9})
	for i in range(500):
		s.ventures.event(s, "rock")
	s.ventures.event(s, "guardian")
	var card: String = ""
	for id in s.ventures.finds_view().owned:
		if id.begins_with("card_"):
			card = id
	check(s.ventures.equip(s, card), "a found card equips")
	s.ventures.give("shards", 3)
	var codec = Codec.new()
	var raw: String = codec.encode(s, 0)
	var back: Dictionary = Codec.new().decode(raw)
	check(not back.is_empty(), "the save reads")
	var v = back.session.ventures
	check(v.finds_view().owned == s.ventures.finds_view().owned and v.finds_view().equipped == s.ventures.finds_view().equipped and v.finds_view().dry == s.ventures.finds_view().dry and v.finds_view().tries == s.ventures.finds_view().tries and v.finds_view().found == s.ventures.finds_view().found and v.wallet_view() == s.ventures.wallet_view() and v.finds_view().counts == s.ventures.finds_view().counts and v.finds_view().history == s.ventures.finds_view().history, "everything comes back")
	check(back.session.strike_damage() == s.strike_damage() and back.session.mining.ore_percent() == s.mining.ore_percent(), "bonuses come back")
	var data: Dictionary = JSON.parse_string(raw)
	data.erase("ventures")
	var old: Dictionary = Codec.new().decode(JSON.stringify(data))
	check(not old.is_empty() and old.session.ventures.finds_view().owned.is_empty(), "an earlier save starts empty")
	data["ventures"] = {"owned": {"card_pickman": -1, "nothing": 1, "relic_seal": 2}, "equipped": ["card_pickman", 4, "relic_seal"], "wallet": {"shards": "-3"}, "dry": {"cards": -1}, "history": [3]}
	var odd: Dictionary = Codec.new().decode(JSON.stringify(data))
	check(not odd.is_empty(), "bad values never refuse a save")
	v = odd.session.ventures
	check(v.finds_view().owned == {"relic_seal": 2} and v.finds_view().equipped.is_empty() and v.held("shards") == 0 and v.finds_view().dry.is_empty() and v.finds_view().history.is_empty(), "bad values are dropped")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":0})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	var owned: Dictionary = s.ventures.finds_view().owned.duplicate()
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.ventures.finds_view().owned == owned, "a Reforge keeps collections")

func _job_tables() -> void:
	var sections: Dictionary = {}
	for section in Work.SECTIONS:
		check(Content.SCREENS.has(section.screen) and Screens.IDS.has(section.screen), "%s has a screen" % section.id)
		sections[section.id] = true
	var seen: Dictionary = {}
	for job in Work.JOBS:
		check(sections.has(job.section) and not seen.has(job.id) and job.ticks > 0, "%s job" % job.id)
		seen[job.id] = true
		check(job.kind == "work" or (job.kind == "stock" and job.store > 0), "%s kind" % job.id)
		for event in job.get("events", {}):
			check(Content.SOURCES.has(event), "%s event" % job.id)
		for effect in job.get("while", {}):
			check(Content.EFFECTS.has(effect), "%s effect" % job.id)
		for kind in job.get("cost", {}):
			check(kind == "ore" or Ventures.CURRENCIES.has(kind), "%s cost" % job.id)

func _run(s, ticks: int) -> void:
	while ticks > 0:
		var batch := mini(ticks, 1200)
		for i in range(batch):
			s.ventures.jobs.advance_tick(s)
		ticks -= batch

func _stocks() -> void:
	var s = Session.new()
	var jobs = s.ventures.jobs
	_run(s, 20000)
	check(jobs.state_view().ready.is_empty() and jobs.state_view().left.is_empty(), "nothing fills before its screen opens")
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 4)
	_run(s, 17999)
	check(jobs.state_view().ready.get("parcel", 0) == 0, "a parcel takes its time")
	_run(s, 1)
	check(jobs.state_view().ready.get("parcel", 0) == 1, "then it waits")
	_run(s, 18000 * 20)
	check(jobs.state_view().ready.parcel == 16 and not jobs.state_view().left.has("parcel"), "parcels stop at the store")
	var ore: int = s.mining.ores()[0]
	check(jobs.collect(s, "parcel") and s.mining.ores()[0] == ore + 960 and s.ventures.held("scrip") == 16, "all are collected at once")
	check(not jobs.collect(s, "parcel"), "nothing left to collect")
	_run(s, 1)
	check(jobs.state_view().left.has("parcel"), "it fills again")
	var away = Session.new()
	preload("res://tests/component_fixture.gd").statistics(away, "best_floor", 4)
	# Seconds away that play as 36000 ticks (2400 at 75%).
	Codec.new().catch_up(away, 100, 100 + 180000 / ProgressionBalance.offline_percent)
	check(away.ventures.jobs.state_view().ready.get("parcel", 0) == 2, "parcels fill while away")

func _machines() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 4)
	var jobs = s.ventures.jobs
	check(not jobs.start(s, "kiln"), "no ore, no start")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],1000)
	check(jobs.start(s, "kiln") and s.mining.ores()[0] == 920, "a start is paid")
	check(jobs.start(s, "kiln") and jobs.start(s, "kiln") and jobs.start(s, "kiln") and not jobs.start(s, "kiln"), "three may queue")
	check(s.mining.ores()[0] == 680 and jobs.state_view().queued.kiln == 3, "queued starts are paid at once")
	check(not jobs.toggle_repeat(s, "kiln"), "repeat is earned")
	_run(s, 3000 * 4)
	check(jobs.state_view().ready.kiln == 4 and jobs.state_view().runs.kiln == 4 and not jobs.state_view().left.has("kiln"), "the queue runs through")
	check(jobs.collect(s, "kiln") and s.ventures.held("fuel") == 4, "the kiln gives fuel")
	check(jobs.toggle_repeat(s, "kiln") and jobs.state_view().left.has("kiln") and s.mining.ores()[0] == 600, "repeat starts an idle machine")
	_run(s, 3000 * 30)
	check(jobs.state_view().ready.kiln == 8 and s.mining.ores()[0] < 80, "it repeats while it can be paid")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],80)
	_run(s, 1)
	check(jobs.state_view().left.has("kiln"), "and picks up when ore returns")
	check(jobs.toggle_repeat(s, "kiln") and not jobs.state_view().repeating.has("kiln"), "repeat turns off")
	check(not jobs.start(s, "forage") and not jobs.start(s, "parcel") and not jobs.start(s, "nothing"), "only open work starts")
	var damage: int = 0
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":100})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
	s.automata.buy_automaton()
	damage = s.automaton_damage(0)
	s.ventures.give("fuel", 3)
	check(jobs.start(s, "stoke") and s.automaton_damage(0) == (damage * 150 + 99) / 100, "fuel boosts automatons")
	_run(s, 6000)
	check(s.automaton_damage(0) == damage and jobs.state_view().ready.get("stoke", 0) == 0, "until it runs out")

func _teams_and_trades() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 7)
	var jobs = s.ventures.jobs
	check(not jobs.start(s, "forage"), "an expedition needs a companion")
	preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned","pet_moth",2)
	check(jobs.start(s, "forage") and not jobs.start(s, "forage"), "one team")
	s.ventures.give("scrip", 2)
	check(not jobs.start(s, "survey"), "a longer trip needs two")
	preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned","pet_mole",1)
	check(not jobs.start(s, "survey"), "the team is out")
	_run(s, 18000)
	var ore: int = s.mining.ores()[0]
	var scrip: int = s.ventures.held("scrip")
	check(jobs.collect(s, "forage") and s.mining.ores()[0] >= ore + 172 and s.ventures.count("expedition") == 1, "companion levels add to the pay")
	check(s.ventures.held("scrip") >= scrip + 1, "scrip arrives")
	check(jobs.start(s, "survey"), "the team is free")
	_run(s, 12000)
	check(jobs.state_view().ready.get("visitor", 0) >= 1, "a visitor passes")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],199)
	check(not jobs.can_trade(s, "visitor"), "a trade costs ore")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],200)
	scrip = s.ventures.held("scrip")
	check(jobs.trade(s, "visitor") and s.mining.ores()[0] == 0 and s.ventures.held("scrip") == scrip + 4 and s.ventures.count("visit") == 1, "ore buys scrip")
	for i in range(8):
		preload("res://tests/component_fixture.gd").job_value(s,"ready","visitor",1)
		jobs.collect(s, "visitor")
	check(s.ventures.owned_in("creatures") > 0, "visitors bring creatures")

func _kegs_and_growth() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 7)
	var jobs = s.ventures.jobs
	preload("res://tests/component_fixture.gd").job_value(s,"ready","assembler",5)
	preload("res://tests/component_fixture.gd").kegs(s, {"stored":2})
	check(jobs.collect(s, "assembler") and s.kegs.count("stored") == 3 and jobs.state_view().ready.assembler == 4, "kegs come only as far as they fit")
	check(not jobs.collect(s, "assembler"), "a full rack takes none")
	preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned","filling_rack",2)
	check(s.ventures.equip(s, "filling_rack") and s.kegs.capacity(s.keg_effects()) == 5, "a rack holds more")
	check(jobs.collect(s, "assembler") and s.kegs.count("stored") == 5, "and takes them")
	var back: Dictionary = Codec.new().decode(Codec.new().encode(s, 0))
	check(back.session.kegs.count("stored") == 5, "extra kegs survive a save")
	s.ventures.equip(s, "filling_rack")
	preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned","filling_slag",3)
	s.ventures.equip(s, "filling_slag")
	var bars: int = s.refinery.stock()[0]
	check(s.throw_keg() and s.refinery.stock()[0] == bars + 3 and s.ventures.count("keg") == 1, "a filling pays on the throw")
	preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned","pet_moth",1)
	for i in range(150):
		s.ventures.event(s, "rock")
	var before: int = s.ventures.level("pet_moth")
	s.ventures.equip(s, "pet_moth")
	preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned","pet_moth",1)
	preload("res://tests/component_fixture.gd").finds_field(s.ventures,"growth",{})
	for i in range(149):
		s.ventures.event(s, "rock")
	check(s.ventures.level("pet_moth") == 1 and before >= 1, "growing takes a while")
	s.ventures.event(s, "rock")
	check(s.ventures.level("pet_moth") >= 2, "an assigned companion grows")

func _job_saving() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 7)
	var jobs = s.ventures.jobs
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],5000)
	preload("res://tests/component_fixture.gd").job_value(s,"runs","kiln",3)
	check(jobs.start(s, "kiln") and jobs.start(s, "kiln") and jobs.toggle_repeat(s, "kiln"), "set work going")
	s.ventures.give("fuel", 3)
	jobs.start(s, "stoke")
	_run(s, 3100)
	var codec = Codec.new()
	var raw: String = codec.encode(s, 0)
	var back: Dictionary = Codec.new().decode(raw)
	check(not back.is_empty() and back.session.ventures.jobs.encode() == jobs.encode(), "work survives a save")
	check(back.session.ventures.bonus("swarm") == 50, "a running boost comes back")
	var data: Dictionary = JSON.parse_string(raw)
	data.ventures.jobs = {"left": {"kiln": -1, "nothing": 4}, "ready": {"parcel": -1}, "queued": {"parcel": -1}, "runs": {"kiln": 1}, "repeating": ["kiln", "parcel", 7]}
	var odd: Dictionary = Codec.new().decode(JSON.stringify(data))
	var other = odd.session.ventures.jobs
	check(not odd.is_empty() and other.state_view().left.is_empty() and other.state_view().ready.is_empty() and other.state_view().queued.is_empty() and other.state_view().repeating.is_empty(), "bad work is dropped")
	var one = Session.new()
	var many = Session.new()
	for each in [one, many]:
		preload("res://tests/component_fixture.gd").statistics(each, "best_floor", 7)
		preload("res://tests/component_fixture.gd").mining_path(each.mining,"ores",[0],5000)
		preload("res://tests/component_fixture.gd").job_value(each,"runs","cast",3)
		each.ventures.jobs.toggle_repeat(each, "cast")
	for i in range(30):
		one.advance(1200)
	for i in range(36000):
		many.advance(1)
	check(one.ventures.encode() == many.ventures.encode(), "batches and single ticks agree")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":0})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	var running: Dictionary = jobs.state_view().left.duplicate()
	check(Reforge.apply(s, Reforge.preview(s).revision) and jobs.state_view().left == running, "a Reforge keeps the work")

func _rank_tables() -> void:
	var sections: Dictionary = {}
	for section in RankTable.SECTIONS:
		check(Content.SCREENS.has(section.screen) and Screens.IDS.has(section.screen), "%s has a screen" % section.id)
		sections[section.id] = true
	var seen: Dictionary = {}
	for entry in RankTable.RANKS:
		check(sections.has(entry.section) and not seen.has(entry.id) and Content.EFFECTS.has(entry.effect), "%s rank" % entry.id)
		check(entry.step > 0 and entry.max > 0 and not entry.cost.is_empty(), "%s sizes" % entry.id)
		for kind in entry.cost:
			check(kind == "ore" or kind.begins_with("bar") or Ventures.CURRENCIES.has(kind), "%s cost" % entry.id)
		var need: Dictionary = entry.get("need", {})
		if need.has("rank"):
			check(seen.has(need.rank[0]), "%s needs an earlier rank" % entry.id)
		if need.has("shell"):
			check(Swarm.SHELLS.has(need.shell), "%s shell" % entry.id)
		seen[entry.id] = true
	for job in Work.JOBS:
		if job.has("rank"):
			check(not Ranks.rank(job.rank[0]).is_empty(), "%s trainer" % job.id)

func _ranks() -> void:
	var s = Session.new()
	var v = s.ventures
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],100000)
	check(not s.raise_rank("statue_miner"), "no screen yet")
	preload("res://tests/component_fixture.gd").finds_value(v,"owned","card_pickman",1)
	var before: int = s.strike_damage()
	var ore: int = s.mining.ores()[0]
	check(s.raise_rank("statue_miner") and v.bonus("damage") == 2 and s.mining.ores()[0] == ore - 150, "a statue level")
	check(s.raise_rank("statue_miner") and s.mining.ores()[0] == ore - 450, "each level costs more")
	v.give("shards", 100)
	check(not s.raise_rank("gild_miner") and v.ranks.missing(s.rank_frame(), Ranks.rank("gild_miner")) != "", "gilding waits")
	for i in range(8):
		s.raise_rank("statue_miner")
	check(v.ranks.level("statue_miner") == 10 and not s.raise_rank("statue_miner"), "statues have a top level")
	check(s.raise_rank("gild_miner") and s.strike_damage() >= before, "gilding opens")
	v.give("scrip", 100)
	check(s.raise_rank("monument_gate") and s.guardians.cut() == 3, "a monument cuts armour at once")
	preload("res://tests/component_fixture.gd").finds_value(v,"owned","fish_eel",1)
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 30)
	check(s.raise_rank("tribute_tide") and not s.raise_rank("tribute_tide"), "each tribute needs more fish")
	var codec = Codec.new()
	var raw: String = codec.encode(s, 0)
	var back: Dictionary = Codec.new().decode(raw)
	check(not back.is_empty() and back.session.ventures.ranks.levels_view() == v.ranks.levels_view(), "ranks survive a save")
	check(back.session.guardians.cut() == s.guardians.cut() and back.session.strike_damage() == s.strike_damage(), "and work after it")
	var data: Dictionary = JSON.parse_string(raw)
	data.ventures.ranks = {"statue_miner": -1, "nothing": 2, "monument_gate": "yes"}
	var odd: Dictionary = Codec.new().decode(JSON.stringify(data))
	check(not odd.is_empty() and odd.session.ventures.ranks.levels_view().is_empty(), "bad ranks are dropped")
	var levels: Dictionary = v.ranks.levels_view().duplicate()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":0})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	check(Reforge.apply(s, Reforge.preview(s).revision) and v.ranks.levels_view() == levels, "a Reforge keeps ranks")

func _spells_and_stars() -> void:
	var s = Session.new()
	var v = s.ventures
	var jobs = v.jobs
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 30)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],100000)
	v.give("reagent", 100)
	check(not jobs.start(s, "spell_edge"), "a spell needs the arcanist")
	check(s.raise_rank("arcanist") and jobs.start(s, "spell_edge") and v.bonus("damage") == 30, "casting")
	check(jobs.state_view().left["spell_edge"] == 6600, "training makes it last longer")
	check(s.raise_rank("arcanist") and not jobs.start(s, "spell_seam"), "one spell at a time")
	_run(s, 6600)
	check(v.bonus("damage") == 0 and jobs.state_view().cooling.has("spell_edge") and not jobs.start(s, "spell_edge"), "then it rests")
	check(jobs.start(s, "spell_seam") and v.temporary_ore() == 50, "another can be cast")
	var back: Dictionary = Codec.new().decode(Codec.new().encode(s, 0))
	check(not back.is_empty() and back.session.ventures.jobs.encode() == jobs.encode(), "a spell survives a save")
	_run(s, 18000)
	check(not jobs.state_view().cooling.has("spell_edge") and jobs.start(s, "spell_edge"), "rested")
	_run(s, 4 * 9000 + 10)
	check(jobs.state_view().ready["star"] == 4, "four stars wait")
	check(s.raise_rank("scope_mirror") and s.raise_rank("scope_mirror"), "a wider mirror")
	_run(s, 2 * 9000 + 10)
	check(jobs.state_view().ready["star"] == 6, "room for more")
	back = Codec.new().decode(Codec.new().encode(s, 0))
	check(not back.is_empty() and back.session.ventures.jobs.state_view().ready.get("star", 0) == 6, "the extra stars load")
	var caught: int = v.count("star")
	check(s.raise_rank("scope_clock"), "the clock")
	_run(s, 1)
	check(not jobs.state_view().ready.has("star") and v.count("star") == caught + 6, "stars collect themselves")

func _shells_and_study() -> void:
	var s = Session.new()
	var v = s.ventures
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 30)
	v.give("fuel", 100)
	check(not s.raise_rank("tune_breaker"), "needs the shell")
	preload("res://tests/component_fixture.gd").automata(s.automata,{"count":1})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"worn":["breaker"]})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"shells":["breaker"]})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":10})
	var plain: int = s.automaton_damage(0)
	check(s.raise_rank("tune_breaker") and s.automaton_damage(0) > plain, "plating adds to the shell")
	# The two newer shells change what their wearer brings back.
	var gains: Dictionary = {}
	for shell in ["", "scholar", "tinker"]:
		var each = Session.new()
		preload("res://tests/component_fixture.gd").mining(each.mining,{"damage":100})
		preload("res://tests/component_fixture.gd").automata(each.automata,{"count":1})
		preload("res://tests/component_fixture.gd").automata(each.automata,{"worn":[shell]})
		for i in range(200):
			if each.automata.swings() > 0:
				break
			each._advance_automata()
		gains[shell] = [each.xp.total(), each.automata.cogs() * 100 + each.automata.cog_fraction()]
	check(gains["scholar"][0] > gains[""][0] and gains["scholar"][1] == gains[""][1], "a scholar learns more")
	check(gains["tinker"][1] > gains[""][1] and gains["tinker"][0] == gains[""][0], "a tinker brings more Cogs")
	var points: int = SkillTree.available(s)
	v.give("fragments", 4)
	check(s.raise_rank("study_skill") and SkillTree.available(s) == points + 1, "study gives a skill point")
	check(SkillTree.buy(s, SkillTree.ROOT), "and it buys a skill")
	var back: Dictionary = Codec.new().decode(Codec.new().encode(s, 0))
	check(not back.is_empty() and back.session.skills.owned() == s.skills.owned(), "a studied skill loads")

# Every screen the engine draws describes itself, and its buttons name actions.
func _pages() -> void:
	var s = Session.new()
	for group in Content.GROUPS:
		for entry in group.items:
			preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned",entry.id,1)
	s.ventures.give("shards", 100)
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 30)
	for screen in Content.SCREENS:
		var data: Dictionary = s.ventures.view(s, screen)
		check(data.intro != "" and not data.sections.is_empty(), "%s has content" % screen)
		for section in data.sections:
			for row in section.rows:
				check(row.title != "" and row.text != "" and row.buttons.size() <= 3, "%s row" % screen)
				for button in row.buttons:
					check(preload("res://simulation/game.gd").ACTIONS.has(button.action), "%s action" % screen)
