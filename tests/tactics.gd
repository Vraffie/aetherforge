extends SceneTree
# Bastion tactics: threats and their counters, targeting, the loadout a run
# copies when it starts, finds from waves, research, presets, saving and the screen.
const Game = preload("res://simulation/game.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const BastionOwner=preload("res://components/bastion/component.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const RunCodec = preload("res://domains/bastion/run_codec.gd")
const Content = preload("res://content/tactics.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const Tactics = preload("res://domains/bastion/tactics.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_threats()
	_counters()
	_targeting()
	_old_runs_unchanged()
	_snapshot()
	_saved_runs()
	_finds()
	_choices()
	_saving()
	_screen()
	_perks()
	_lab()
	_powers()
	_helpers()
	_bosses()
	_raids()
	_builds()
	_upper_tiers()
	_table_sanity()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "tactics", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func kinds_of(wave: int, ruleset: String) -> Dictionary:
	var out := {}
	for tier in range(1, 4):
		for index in range(Bastion.enemy_count(wave)):
			var kind := Bastion.enemy_kind(wave, index, tier, ruleset)
			out[kind] = out.get(kind, 0) + 1
	return out

func _threats() -> void:
	check(kinds_of(10, "f3").keys() == ["normal", "elite"], "no threats before wave 11: %s" % kinds_of(10, "f3"))
	var late := kinds_of(60, "f3")
	for kind in ["skitter", "carapace", "veiler", "normal"]:
		check(late.get(kind, 0) > 0, "%s appear by wave 60" % kind)
	check(kinds_of(61, "f2").keys() == ["normal"], "runs under the older rules meet none")
	check(kinds_of(60, "f6").get("gunner", 0) > 0 and kinds_of(60, "f5").get("gunner", 0) == 0, "gunners join under the f6 rules only")
	var v := field({}, [["vampire", 1000, Bastion.CORE_DISTANCE]])
	preload("res://tests/component_fixture.gd").bastion_path(v,"enemies",[0,"hp"],500)
	preload("res://tests/component_fixture.gd").bastion_phase(v,"_move_and_strike",[])
	check(v.enemies()[0].hp == 700, "a vampire heals with its strike")
	check(kinds_of(80, "f6").get("vampire", 0) > 0 and kinds_of(80, "f5").get("vampire", 0) == 0, "vampires join under f6 only")
	var r := field({}, [["ray", 1000, 400]])
	preload("res://tests/component_fixture.gd").bastion_phase(r,"_move_and_strike",[])
	check(r.enemies()[0].cooldown == Bastion.KINDS.ray.rate - 1, "a ray strikes again after its short rate")
	check(kinds_of(90, "f6").get("ray", 0) > 0 and kinds_of(90, "f5").get("ray", 0) == 0, "rays join under f6 only")
	var g := field({}, [["gunner", 1000, 745]])
	preload("res://tests/component_fixture.gd").bastion_phase(g,"_move_and_strike",[])
	check(g.enemies()[0].distance == Bastion.KINDS.gunner.stand, "a gunner stops at its stand")
	var full: int = g.health()
	preload("res://tests/component_fixture.gd").bastion_phase(g,"_move_and_strike",[])
	check(g.health() + g.shield() < full + g.max_shield() and g.enemies()[0].distance == Bastion.KINDS.gunner.stand, "and shoots from there")
	# A marksman joins from tier 11 only, so tiers 1-10 roll exactly as before.
	var marksmen := 0
	for tier in range(1, Bastion.MAX_TIER + 1):
		for wave in [12, 30, 60, 120]:
			for index in range(Bastion.enemy_count(wave)):
				if Bastion.enemy_kind(wave, index, tier, "f6") == "marksman":
					check(tier >= 11, "a marksman on tier %d" % tier)
					marksmen += 1
	check(marksmen > 0, "marksmen join on tiers 11-20")
	var m := field({}, [["marksman", 1000, Bastion.KINDS.marksman.stand + 3]])
	preload("res://tests/component_fixture.gd").bastion_phase(m,"_move_and_strike",[])
	check(m.enemies()[0].distance == Bastion.KINDS.marksman.stand and Bastion.KINDS.marksman.stand < Bastion.RANGE, "a marksman stops inside the starting range")
	full = m.health() + m.shield()
	preload("res://tests/component_fixture.gd").bastion_phase(m,"_move_and_strike",[])
	check(m.health() + m.shield() < full and m.enemies()[0].cooldown == Bastion.KINDS.marksman.rate - 1, "and fires a slow shot from there")
	var k := field({"knock": 25}, [["marksman", 100000, Bastion.KINDS.marksman.stand]])
	shot(k)
	check(k.enemies()[0].distance > Bastion.KINDS.marksman.stand, "knockback pushes a marksman off its post")
	full = k.health() + k.shield()
	preload("res://tests/component_fixture.gd").bastion_phase(k,"_move_and_strike",[])
	check(k.health() + k.shield() == full, "and it walks back before it can fire")
	check(Bastion.enemy_kind(25, Bastion.enemy_count(25) - 1, 1, "f3") == "boss", "boss waves keep their boss")
	for threat in Bastion.THREATS + Bastion.THREATS_F6:
		check(Bastion.KINDS.has(threat[0]), "%s is a kind" % threat[0])

# A run with one wave of hand-placed enemies and nothing else arriving.
func field(effects: Dictionary, enemies: Array, targeting: String = "closest") -> BastionOwner:
	var b := preload("res://simulation/world.gd").create_bastion()
	preload("res://tests/component_fixture.gd").bastion(b,{"loadout":{"targeting": targeting, "effects": effects}})
	b.start()
	preload("res://tests/component_fixture.gd").bastion(b,{"spawned":Bastion.enemy_count(1)})
	var id := 0
	for e in enemies:
		preload("res://tests/component_fixture.gd").bastion_edit(b,"enemies","append",[{"id": id, "kind": e[0], "hp": e[1], "max_hp": e[1], "damage": 1, "distance": e[2], "step": 0, "angle": 0.0, "cooldown": 0, "wave": 1, "index": id}])
		id += 1
	preload("res://tests/component_fixture.gd").bastion(b,{"reload":Bastion.CHARGE_UNIT - 1})
	return b

func shot(b: BastionOwner) -> void:
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_fire",[])

func _counters() -> void:
	var b := field({}, [["carapace", 1000, 400]])
	var damage := b.weapon_damage()
	shot(b)
	check(b.enemies()[0].hp == 1000 - damage / 2, "a carapace stops half of a hit")
	b = field({"pierce": 100}, [["carapace", 1000, 400]])
	shot(b)
	check(b.enemies()[0].hp == 1000 - damage, "Piercing rounds go through it")
	b = field({}, [["normal", 1000, 400], ["veiler", 1000, 600]])
	shot(b)
	check(b.enemies()[0].hp == 1000 - damage * 85 / 100, "a Veiler shields the others")
	b = field({}, [["normal", 1000, 400], ["veiler", 1000, 600]], "farthest")
	shot(b)
	check(b.enemies()[1].hp == 1000 - damage, "farthest-first reaches the Veiler at full damage")
	b = field({"scatter": 50}, [["normal", 1000, 400], ["normal", 1000, 500]])
	shot(b)
	check(b.enemies()[1].hp < 1000, "Scatter shot hits a second enemy")
	b = field({}, [["normal", 1000, 400], ["normal", 1000, 500]])
	shot(b)
	check(b.enemies()[1].hp == 1000, "without it, one enemy is hit")
	# A Veiler waits out its own wave, then closes in.
	b = field({}, [["veiler", 1000, 610]])
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	check(b.enemies()[0].distance == 600, "a Veiler holds back")
	preload("res://tests/component_fixture.gd").bastion(b,{"wave":2})
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	check(b.enemies()[0].distance < 600, "and closes in after its wave")
	# Defensive effects.
	b = field({"health": 50, "shield": 30}, [])
	check(b.max_health() == 150 and b.shield() == Bastion.SHIELD + 30, "health and shield effects")

func _targeting() -> void:
	var picks := {"closest": 0, "farthest": 2, "weakest": 1, "toughest": 2}
	for targeting in picks:
		var b := field({}, [["normal", 500, 300], ["normal", 50, 400], ["normal", 900, 650], ["normal", 5000, 900]], targeting)
		check(preload("res://tests/component_fixture.gd").bastion_phase(b,"_pick",[-1]) == picks[targeting], "%s picks enemy %d, not %d" % [targeting, picks[targeting], preload("res://tests/component_fixture.gd").bastion_phase(b,"_pick",[-1])])
	var b := field({"range": 300}, [["normal", 500, 900]])
	check(preload("res://tests/component_fixture.gd").bastion_phase(b,"_pick",[-1]) == 0, "range reaches further")
	var s := Session.new()
	var game = Game.new(s)
	check(game.act("tactics", {"op": "target", "id": "weakest"}).ok and s.tactics.loadout().targeting == "weakest", "targeting is chosen")
	check(not game.act("tactics", {"op": "target", "id": "weakest"}).ok and not game.act("tactics", {"op": "target", "id": "nowhere"}).ok, "the same or an unknown targeting is refused")
	check(s.start_run() and s.bastion.kit().targeting == "weakest", "a run starts with it")
	check(game.act("tactics", {"op": "target", "id": "toughest"}).ok and s.bastion.kit().targeting == "toughest", "and it changes a run that is going")

# With nothing equipped and before the first threat, a run is the run it was.
func _old_runs_unchanged() -> void:
	var a := preload("res://simulation/world.gd").create_bastion()
	var b := preload("res://simulation/world.gd").create_bastion()
	for run in [a, b]:
		preload("res://tests/component_fixture.gd").bastion_path(run,"workshop",["force"],6)
		preload("res://tests/component_fixture.gd").bastion_path(run,"workshop",["bulwark"],6)
		run.start(5, 0)
	preload("res://tests/component_fixture.gd").bastion(b,{"rules":"f2"})
	a.advance(5400)
	b.advance(5400)
	check(a.wave() == b.wave() and a.kills() == b.kills() and a.health() == b.health() and a.charge() == b.charge() and a.enemies() == b.enemies(), "an empty loadout plays as before up to wave %d" % a.wave())

func _snapshot() -> void:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").tactics(s.tactics,{"cards":{"overcharge": 2}})
	preload("res://tests/component_fixture.gd").tactics_path(s.tactics,"loadout",["cards"],["overcharge"])
	var game = Game.new(s)
	check(game.act("start_run").ok, "a run starts")
	check(s.bastion.kit().effects == {"damage": 30, "health": -20}, "it copied the loadout: %s" % s.bastion.kit())
	var before := s.bastion.weapon_damage()
	check(game.act("tactics", {"op": "card", "id": "overcharge"}).ok and s.tactics.loadout().cards.is_empty(), "the loadout changes during a run")
	check(s.bastion.weapon_damage() == before and s.bastion.kit().effects.has("damage"), "but the run keeps its copy")
	check(s.bastion.retire() and s.start_run() and s.bastion.kit().effects.is_empty(), "the next run takes the new loadout")
	check(s.bastion.retire() and s.bastion.fx("damage") == 0, "effects end with the run")

func reload(s: Session) -> Session:
	var out: Session = Save.new().decode(Save.new().encode(s, 0)).session
	return out

func _saved_runs() -> void:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["force"],10)
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["bulwark"],10)
	preload("res://tests/component_fixture.gd").tactics(s.tactics,{"cards":{"entrench": 3}})
	preload("res://tests/component_fixture.gd").tactics(s.tactics,{"loadout":Tactics.blank().merged({"targeting": "toughest", "cards": ["entrench"]}, true)})
	s.start_run()
	s.advance_bastion(4000)
	var copy := reload(s)
	check(copy.bastion.kit() == s.bastion.kit() and copy.bastion.shield() == s.bastion.shield() and copy.bastion.health() == s.bastion.health(), "a saved run keeps its loadout")
	check(copy.bastion.max_health() == s.bastion.max_health() and s.bastion.max_health() > Bastion.max_health_for(10), "and its raised core")
	copy.bastion.resume()
	preload("res://tests/component_fixture.gd").tactics(copy.tactics,{"loadout":Content.BUILDS.damage.duplicate(true)})
	s.advance_bastion(3000)
	copy.advance_bastion(3000)
	check(copy.bastion.kills() == s.bastion.kills() and copy.bastion.health() == s.bastion.health() and copy.bastion.enemies() == s.bastion.enemies(), "and goes on exactly as if never saved")
	var state: Dictionary = JSON.parse_string(Save.new().encode(s, 0))
	state.bastion_runtime.run.kit.effects["warp"] = 5
	check(Save.new().decode(JSON.stringify(state)).get("run_problem") == RunCodec.UNSUPPORTED, "an effect this build lacks is unsupported")
	state = JSON.parse_string(Save.new().encode(s, 0))
	state.bastion_runtime.run.kit.targeting = 7
	check(Save.new().decode(JSON.stringify(state)).get("run_problem") == RunCodec.DAMAGED, "a broken loadout is damaged")
	state = JSON.parse_string(Save.new().encode(s, 0))
	state.bastion_runtime.run.erase("kit")
	state.bastion_runtime.run.rules = "f2"
	state.bastion_runtime.run.health = str(mini(s.bastion.health(), Bastion.max_health_for(10)))
	state.bastion_runtime.run.shield = mini(s.bastion.shield(), Bastion.SHIELD)
	var old: Dictionary = Save.new().decode(JSON.stringify(state))
	check(not old.has("run_problem") and old.session.bastion.kit() == Bastion.NO_KIT and old.session.bastion.rules() == "f2", "a run saved before loadouts resumes with none")
	check(not JSON.stringify(RunCodec.encode(old.session.bastion)).contains("kit"), "and saves as it was")

func _finds() -> void:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":3})
	for wave in range(1, Content.DROPS.cards.limit + 1):
		s.tactics.wave_cleared(s, wave)
	check(not s.tactics.cards().is_empty(), "a card within %d waves" % Content.DROPS.cards.limit)
	check(not s.tactics.modules().is_empty() or s.tactics.dry().modules == 2, "modules roll on elite waves only")
	for wave in range(1, 1500):
		s.tactics.wave_cleared(s, wave)
	check(s.tactics.cards().size() == Content.CARDS.size(), "every card turns up: %s" % s.tactics.cards())
	check(s.tactics.modules().size() == Content.MODULES.size(), "every module turns up: %s" % [s.tactics.modules()])
	var marks: int = s.bastion.marks()
	for wave in range(1, 2000):
		s.tactics.wave_cleared(s, wave)
	check(s.tactics.cards().values().max() <= Content.CARD_MAX and s.bastion.marks() > marks, "copies past the top pay Marks")
	var again := Session.new()
	preload("res://tests/component_fixture.gd").prestige(again.prestige,{"heirloom_seed":3})
	for wave in range(1, 400):
		again.tactics.wave_cleared(again, wave)
	var first := Session.new()
	preload("res://tests/component_fixture.gd").prestige(first.prestige,{"heirloom_seed":3})
	for wave in range(1, 400):
		first.tactics.wave_cleared(first, wave)
	check(again.tactics.encode() == first.tactics.encode(), "finds are seeded")
	# Played waves find cards through the session.
	var played := Session.new()
	preload("res://tests/component_fixture.gd").bastion_path(played.bastion,"workshop",["force"],12)
	preload("res://tests/component_fixture.gd").bastion_path(played.bastion,"workshop",["bulwark"],12)
	played.start_run()
	for i in range(30):
		played.advance_bastion(1200)
	check(played.bastion.paid_wave() >= 10 and (played.tactics.rolls().cards == played.bastion.paid_wave()), "each cleared wave rolls once (%d waves)" % played.bastion.paid_wave())

func _lab() -> void:
	var s := Session.new()
	var game = Game.new(s)
	preload("res://tests/component_fixture.gd").bastion(s.bastion, {"marks": 5000, "best": [25, 25, 25, 25, 25, 25, 25, 25, 25, 25]})
	check(game.act("tactics", {"op": "research", "id": "lab_hull"}).ok and s.bastion.marks() == 5000 - Content.research("lab_hull").marks, "a study costs Marks")
	check(s.tactics.research().is_empty(), "and is not done at once")
	check(not game.act("tactics", {"op": "research", "id": "lab_hull"}).ok, "a queued study is not queued twice")
	check(game.act("tactics", {"op": "research", "id": "lab_ledger"}).ok, "a second waits in the queue")
	var saved: Dictionary = s.tactics.encode()
	check(saved.lab.queue == ["lab_hull", "lab_ledger"] and saved.lab.left == Content.research("lab_hull").ticks, "the queue is saved")
	var again := Session.new()
	again.tactics.restore(saved)
	check(again.tactics.encode().lab == saved.lab, "and restored")
	preload("res://tests/component_fixture.gd").mining(again.mining, {"deepest": PrestigeBalance.gate_level})
	again.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion(again.bastion, {"best": [25, 25, 25, 25, 25, 25, 25, 25, 25, 25]})
	check(Reforge.apply(again, Reforge.preview(again).revision) and again.tactics.encode().lab == saved.lab and again.tactics.research().is_empty(), "a Reforge keeps the Lab queue and the time left")
	s.advance(1200)
	check(s.tactics.encode().lab.left == Content.research("lab_hull").ticks - 1200 and s.tactics.research().is_empty(), "time runs the first study")
	for i in range(2):
		s.advance(1200)
	check(s.tactics.research() == ["lab_hull"] and s.tactics.encode().lab.queue == ["lab_ledger"], "it finishes and the next starts")
	check(s.tactics.kit(s).effects.get("health", 0) == 10, "a finished study gives its effect")
	for i in range(5):
		s.advance(1200)
	check(s.tactics.research() == ["lab_hull", "lab_ledger"] and not s.tactics.encode().has("lab"), "both finish and the queue empties")
	var odd := Session.new()
	odd.tactics.restore({"research": ["lab_hull"], "lab": {"queue": ["lab_hull", "lab_ledger"], "left": 5}})
	check(odd.tactics.encode().lab == {"queue": ["lab_ledger"], "left": Content.research("lab_ledger").ticks}, "a save that queues a finished study drops it, and the next study starts from the top")
	var headless := Session.new()
	headless.tactics.restore({"lab": {"queue": [5, "lab_hull"], "left": 5}})
	check(headless.tactics.encode().lab == {"queue": ["lab_hull"], "left": Content.research("lab_hull").ticks}, "a queue headed by something other than a name drops it")
	for i in range(ceili(Content.research("lab_ledger").ticks / 1200.0)):
		odd.advance(1200)
	check(odd.tactics.research() == ["lab_hull", "lab_ledger"], "and no study is counted twice")

func _choices() -> void:
	var s := Session.new()
	var game = Game.new(s)
	check(not game.act("tactics", {"op": "card", "id": "pierce"}).ok, "a card not found cannot be equipped")
	preload("res://tests/component_fixture.gd").tactics(s.tactics,{"cards":{"pierce": 1, "tithe": 2}})
	check(game.act("tactics", {"op": "card", "id": "pierce"}).ok, "a found card is equipped")
	check(not game.act("tactics", {"op": "card", "id": "tithe"}).ok, "one slot at first")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":1000})
	check(not game.act("tactics", {"op": "research", "id": "slot3"}).ok, "the third slot needs an opened tier")
	check(game.act("tactics", {"op": "research", "id": "slot2"}).ok and s.bastion.marks() == 1000 - Content.research("slot2").marks, "research costs Marks")
	check(not game.act("tactics", {"op": "research", "id": "slot2"}).ok, "and is bought once")
	check(game.act("tactics", {"op": "card", "id": "tithe"}).ok and s.tactics.kit(s).effects.has("marks"), "a second slot")
	preload("res://tests/component_fixture.gd").tactics_edit(s.tactics,"modules","assign",[["breech", "capacitor"]])
	check(game.act("tactics", {"op": "module", "id": "breech"}).ok, "a module in an open socket")
	check(not game.act("tactics", {"op": "module", "id": "capacitor"}).ok, "a socket of a closed ring is refused")
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],Bastion.TIER_UNLOCK_WAVE)
	check(game.act("tactics", {"op": "module", "id": "capacitor"}).ok, "the middle ring opens with tier 2")
	check(game.act("tactics", {"op": "save", "id": "1"}).ok and s.tactics.presets()[0] == s.tactics.loadout(), "a preset is saved")
	check(game.act("tactics", {"op": "card", "id": "pierce"}).ok and game.act("tactics", {"op": "target", "id": "farthest"}).ok, "the loadout changes")
	check(game.act("tactics", {"op": "load", "id": "1"}).ok and s.tactics.loadout().cards == ["pierce", "tithe"] and s.tactics.loadout().targeting == "closest", "and the preset brings it back")
	check(not game.act("tactics", {"op": "load", "id": "1"}).ok and not game.act("tactics", {"op": "load", "id": "2"}).ok and not game.act("tactics", {"op": "save", "id": "9"}).ok, "an unchanged, empty or unknown preset is refused")
	preload("res://tests/component_fixture.gd").tactics_edit(s.tactics,"cards","erase",["tithe"])
	check(s.tactics.kit(s).effects.get("marks", 0) == 0, "a card no longer held is left out")

func _saving() -> void:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").tactics(s.tactics,{"cards":{"pierce": 2}})
	preload("res://tests/component_fixture.gd").tactics_edit(s.tactics,"modules","assign",[["breech"]])
	preload("res://tests/component_fixture.gd").tactics_edit(s.tactics,"research","assign",[["slot2"]])
	preload("res://tests/component_fixture.gd").tactics(s.tactics,{"loadout":Tactics.blank().merged({"targeting": "weakest", "cards": ["pierce"], "modules": {"weapon": "breech"}}, true)})
	preload("res://tests/component_fixture.gd").tactics_path(s.tactics,"presets",[2],s.tactics.loadout().duplicate(true))
	preload("res://tests/component_fixture.gd").tactics_path(s.tactics,"rolls",["cards"],41)
	preload("res://tests/component_fixture.gd").tactics_path(s.tactics,"dry",["cards"],7)
	preload("res://tests/component_fixture.gd").tactics_edit(s.tactics,"history","assign",[["Found Piercing rounds (level 2)"]])
	var copy := reload(s)
	check(copy.tactics.encode() == s.tactics.encode(), "tactics are saved: %s" % copy.tactics.encode())
	var state: Dictionary = JSON.parse_string(Save.new().encode(s, 0))
	state.tactics = {"cards": {"pierce": -1, "nothing": 1, "tithe": 1}, "modules": ["breech", 4, "nothing"], "research": "slot2", "loadout": {"targeting": "sideways", "cards": ["pierce", "pierce"], "modules": {"core": "breech"}}, "presets": [7, {}, {"cards": ["tithe"]}], "rolls": {"cards": -3}, "dry": {"cards": -1}, "history": [1, "ok"]}
	var odd: Dictionary = Save.new().decode(JSON.stringify(state))
	check(odd.has("session"), "an odd tactics block never refuses a save")
	var t = odd.session.tactics
	check(t.cards() == {"tithe": 1} and t.modules() == ["breech"] and t.research().is_empty() and t.loadout() == Tactics.blank().merged({"cards": ["pierce"]}, true), "and keeps what reads soundly")
	check(t.presets()[0].is_empty() and t.presets()[2].cards == ["tithe"] and t.rolls().cards == 0 and t.dry().cards == 0 and t.history() == ["ok"], "the rest starts over")
	state.erase("tactics")
	check(Save.new().decode(JSON.stringify(state)).session.tactics.encode() == Session.new().tactics.encode(), "a save from before tactics has none")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.tactics.cards() == {"pierce": 2} and s.tactics.research() == ["slot2"], "a Reforge keeps tactics")

func _screen() -> void:
	var s := Session.new()
	check(not Unlocks.open(s, "tactics") and Unlocks.goal(s, "tactics").contains("0/10"), "the screen opens after ten waves")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"cleared_waves":10})
	check(Unlocks.open(s, "tactics"), "and then it is open")
	preload("res://tests/component_fixture.gd").tactics(s.tactics,{"cards":{"pierce": 1}})
	var data: Dictionary = s.tactics.view(s)
	check(data.sections.size() >= 5, "the screen has its sections")
	var actions := 0
	for section in data.sections:
		for row in section.rows:
			for button in row.buttons:
				check(button.action == "tactics" and button.args.has("op") and button.args.has("id"), "every button is a tactics action")
				if button.enabled:
					actions += 1
	check(actions >= 5, "and some are ready to use")
	s.start_run()
	check(JSON.stringify(s.tactics.view(s)).contains("This run"), "a run shows what it carries")

# Each build pays off somewhere: Marks for economy, boss walls for damage, long
# runs for survival. None is best at everything. Runs buy their cheapest upgrade.
func probe(build: String, tier: int, workshop: int, power: int) -> Dictionary:
	var b := preload("res://simulation/world.gd").create_bastion()
	preload("res://tests/component_fixture.gd").bastion(b,{"tier":tier})
	preload("res://tests/component_fixture.gd").bastion(b,{"power":power})
	# The pins compare builds on the original six stats; the later stats have their own tests.
	var stats: Array = b.STATS.filter(func(stat: String) -> bool: return not b.LATER_STATS.has(stat))
	for stat in stats:
		preload("res://tests/component_fixture.gd").bastion_path(b,"workshop",[stat],workshop)
	if build != "":
		b.equip_build(build)
	b.start(77, 0)
	for second in range(4000):
		if not b.running():
			break
		for round_number in range(100):
			var best := ""
			for stat in stats:
				if b.can_upgrade(stat) and (best == "" or b.run_cost(stat) < b.run_cost(best)):
					best = stat
			if best == "":
				break
			b.upgrade(best)
		b.advance(20)
	return {"wave": b.paid_wave(), "marks": b.run_marks()}

func _builds() -> void:
	var low := {}
	var high := {}
	for build in ["", "economy", "damage", "survival"]:
		low[build] = probe(build, 1, 20, 1)
		# Under "f7" a run at tier 5, workshop 9 gets past the wave 25 boss on survival
		# alone, so the wall is probed where only damage gets past it.
		high[build] = probe(build, 4, 7, 20)
	var text := "%s / %s" % [low, high]
	check(low.economy.marks > low[""].marks and low.economy.marks > low.damage.marks and low.economy.marks > low.survival.marks, "economy earns the most Marks: " + text)
	check(low.survival.wave > low.damage.wave and low.survival.wave > low[""].wave and low.survival.wave > low.economy.wave, "survival lasts longest in a long run: " + text)
	check(high.damage.wave > high.survival.wave and high.damage.wave > high[""].wave and high.damage.wave > high.economy.wave, "damage breaks a boss wall: " + text)

# Tiers 11-20 at their workshop cap: a run until wave 25 or a loss, with optional effects.
func upper_probe(tier: int, effects: Dictionary, power: int) -> Dictionary:
	var b := preload("res://simulation/world.gd").create_bastion()
	var fixture = preload("res://tests/component_fixture.gd")
	fixture.bastion(b,{"tier":tier})
	fixture.bastion(b,{"power":power})
	for stat in b.STATS:
		fixture.bastion_path(b,"workshop",[stat],Bastion.workshop_max_for(tier))
	if not effects.is_empty():
		fixture.bastion(b,{"loadout":{"targeting": "farthest", "effects": effects}})
	b.start(77, 0)
	for second in range(3000):
		if not b.running() or b.paid_wave() >= Bastion.TIER_UNLOCK_WAVE:
			break
		for round_number in range(100):
			var best := ""
			for stat in b.STATS:
				if b.can_upgrade(stat) and (best == "" or b.run_cost(stat) < b.run_cost(best)):
					best = stat
			if best == "":
				break
			b.upgrade(best)
		b.advance(20)
	return {"wave": b.paid_wave(), "harm": b.report().get("taken.marksman", 0)}

# Tier 11 has a counter to its marksmen, and each tier 11-20 has a path to wave 25.
func _upper_tiers() -> void:
	var plain := upper_probe(11, {}, 1)
	var counter := upper_probe(11, {"knock": 25, "range": 200}, 1)
	check(counter.wave >= Bastion.TIER_UNLOCK_WAVE and counter.harm < plain.harm, "range and knockback clear tier 11 wave 25 and blunt the marksmen: %s / %s" % [counter, plain])
	for tier in range(11, Bastion.MAX_TIER + 1):
		var top := upper_probe(tier, {}, preload("res://content/balance/mine.gd").power_max)
		check(top.wave >= Bastion.TIER_UNLOCK_WAVE, "a maximum-stat probe clears wave 25 on tier %d: %s" % [tier, top])

# A run that reaches wave 11 of tier 1 with ease.
func strong() -> Session:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":9})
	for stat in ["force", "bulwark", "plating", "mend"]:
		preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",[stat],16)
	return s

func _perks() -> void:
	var s := strong()
	var game = Game.new(s)
	s.start_run()
	while s.bastion.paid_wave() < 9:
		s.advance_bastion(200)
	check(s.bastion.offer().is_empty(), "no perk before wave 10")
	while s.bastion.paid_wave() < 10:
		s.advance_bastion(20)
	var offer: Array[String] = s.bastion.offer().duplicate()
	check(offer.size() == Bastion.PERK_CHOICES and offer[0] != offer[1] and offer[1] != offer[2], "three perks are offered: %s" % [offer])
	var other := strong()
	other.start_run()
	while other.bastion.paid_wave() < 10:
		other.advance_bastion(20)
	check(other.bastion.offer() == offer, "the offer is seeded by the run")
	var copy := reload(s)
	check(copy.bastion.offer() == offer, "a saved run keeps its offer")
	check(not game.act("tactics", {"op": "perk", "id": "nothing"}).ok, "only an offered perk is taken")
	var gained: Dictionary = Content.perk(offer[0]).effects
	var effect: String = gained.keys()[0]
	var before: int = s.bastion.kit().effects.get(effect, 0)
	check(game.act("tactics", {"op": "perk", "id": offer[0]}).ok and s.bastion.kit().effects[effect] == before + gained[effect], "a taken perk joins the run")
	check(s.bastion.offer().is_empty() and s.bastion.perks() == [offer[0]], "and the offer is used up")
	copy = reload(s)
	check(copy.bastion.perks() == s.bastion.perks() and copy.bastion.kit() == s.bastion.kit(), "a saved run keeps its perks")
	var state: Dictionary = JSON.parse_string(Save.new().encode(s, 0))
	state.bastion_runtime.run.perks = ["nothing"]
	check(Save.new().decode(JSON.stringify(state)).get("run_problem") == RunCodec.DAMAGED, "an unknown perk is damaged")
	state = JSON.parse_string(Save.new().encode(s, 0))
	state.bastion_runtime.run.timers = {"power": 99999}
	check(Save.new().decode(JSON.stringify(state)).get("run_problem") == RunCodec.DAMAGED, "a timer out of range is damaged")
	check(s.bastion.retire() and s.start_run() and s.bastion.perks().is_empty() and s.bastion.kit().effects.get(effect, 0) == 0, "perks end with the run")
	var old := strong()
	old.start_run()
	preload("res://tests/component_fixture.gd").bastion(old.bastion,{"rules":"f2"})
	while old.bastion.paid_wave() < 10:
		old.advance_bastion(20)
	check(old.bastion.offer().is_empty(), "runs under older rules offer none")

func _powers() -> void:
	var s := Session.new()
	var game = Game.new(s)
	check(not game.act("tactics", {"op": "power", "id": "shockwave"}).ok, "a power is earned first")
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],25)
	check(game.act("tactics", {"op": "power", "id": "shockwave"}).ok and s.tactics.kit(s).effects.get("shockwave") == 1, "then carried")
	check(not game.act("tactics", {"op": "power", "id": "overdrive"}).ok, "Overdrive needs more waves")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"cleared_waves":300})
	check(game.act("tactics", {"op": "power", "id": "overdrive"}).ok and s.tactics.kit(s).effects.has("shockwave") and s.tactics.kit(s).effects.has("overdrive"), "powers share the slots")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"cleared_waves":600})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],40)
	check(game.act("tactics", {"op": "power", "id": "deathwave"}).ok and not game.act("tactics", {"op": "power", "id": "goldcore"}).ok, "three slots, no more")
	check(game.act("tactics", {"op": "power", "id": "shockwave"}).ok and game.act("tactics", {"op": "power", "id": "goldcore"}).ok, "a freed slot takes another")
	check(Content.powers_of({"power": "shockwave"}) == ["shockwave"], "a save from before slots still loads")
	var crowd := []
	for i in range(Bastion.SHOCK_CROWD):
		crowd.append(["normal", 1000, 200 + i * 10])
	crowd.append(["normal", 1000, 800])
	var b := field({"shockwave": 1}, crowd)
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_powers",[])
	check(b.enemies()[0].distance == Bastion.SHOCK_BACK and b.enemies()[5].distance == 800 and b.timers().power == Bastion.TIMERS.power, "a Shockwave throws the crowd back")
	b = field({"shockwave": 1}, crowd.slice(1))
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_powers",[])
	check(b.enemies()[0].distance == 210, "a smaller crowd stays")
	b = field({"overdrive": 1}, [])
	var rate := b.reload_rate()
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_powers",[])
	check(b.reload_rate() == rate * 2, "Overdrive doubles the fire rate")
	for i in range(Bastion.TIMERS.burst):
		preload("res://tests/component_fixture.gd").bastion_phase(b,"_powers",[])
	check(b.reload_rate() == rate, "for a while")
	b = field({"deathwave": 1}, [["normal", 1000, 500], ["normal", 1000, 700]])
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_powers",[])
	check(b.enemies().size() == 2 and b.enemies()[0].hp < b.enemies()[0].max_hp and b.timers().deathwave == Bastion.TIMERS.deathwave, "a Death wave hurts everything")
	b = field({"blackhole": 1}, [["normal", 1000, 500], ["normal", 1000, 700]])
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_powers",[])
	check(b.enemies()[0].distance == 600 and b.enemies()[1].distance == 600, "a Black hole packs the field")
	b = field({"laststand": 1}, [["normal", 1000, Bastion.CORE_DISTANCE]])
	preload("res://tests/component_fixture.gd").bastion_path(b,"enemies",[0,"damage"],1000000)
	preload("res://tests/component_fixture.gd").bastion(b,{"health":b.max_health()})
	preload("res://tests/component_fixture.gd").bastion(b,{"shield":0})
	preload("res://tests/component_fixture.gd").bastion_path(b,"enemies",[0,"damage"],b.max_health() * 75 / 100 * (100 + b.armor()) / 100)
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	check(b.has_active_run() and b.shield() >= b.max_health() / 4 and b.timers().stand == 1, "Last stand raises a shield: %d" % b.shield())
	var before := b.shield()
	preload("res://tests/component_fixture.gd").bastion(b,{"health":5})
	preload("res://tests/component_fixture.gd").bastion(b,{"shield":0})
	preload("res://tests/component_fixture.gd").bastion_path(b,"enemies",[0,"cooldown"],0)
	preload("res://tests/component_fixture.gd").bastion_path(b,"enemies",[0,"damage"],1)
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	check(b.shield() == 0, "once a wave")

func _helpers() -> void:
	var s := Session.new()
	var game = Game.new(s)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":5000})
	check(not game.act("tactics", {"op": "drone", "id": "spark"}).ok and not game.act("tactics", {"op": "research", "id": "bay"}).ok, "drones need research and tier 2")
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],25)
	for id in ["bay", "spark"]:
		check(game.act("tactics", {"op": "research", "id": id}).ok, "%s is researched" % id)
	check(game.act("tactics", {"op": "drone", "id": "spark"}).ok and not game.act("tactics", {"op": "drone", "id": "tender"}).ok, "a researched drone is launched")
	check(game.act("tactics", {"op": "hound", "id": "hound"}).ok, "the hound comes with the first boss")
	var effects: Dictionary = s.tactics.kit(s).effects
	check(effects.get("drone_shot") == 40 and effects.get("hound") == 1, "both join the next run: %s" % effects)
	var b := field({"drone_shot": 50}, [["normal", 1000, 300], ["normal", 100, 500]])
	preload("res://tests/component_fixture.gd").bastion(b,{"reload":0})
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_helpers",[])
	check(b.enemies()[1].hp == 100 - b.weapon_damage() / 2 and b.timers().drone == Bastion.DRONE_SHOT_TICKS, "the Spark drone shoots the weakest")
	b = field({"orbs": 100}, [["normal", 1000, 150], ["normal", 1000, 500]])
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_helpers",[])
	check(b.enemies()[0].hp < 1000 and b.enemies()[1].hp == 1000 and b.timers().drone == preload("res://content/bastion.gd").ORB_TICKS, "an orb hits only what is close")
	b = field({"wall": 2}, [["normal", 1000, Bastion.CORE_DISTANCE], ["normal", 1000, Bastion.CORE_DISTANCE], ["normal", 1000, Bastion.CORE_DISTANCE]])
	var whole := b.health() + b.shield()
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	check(b.health() + b.shield() < whole and b.timers().wall == 2, "the wall takes two strikes, the third lands")
	b = field({"drone_mend": 10}, [])
	preload("res://tests/component_fixture.gd").bastion(b,{"health":10})
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_helpers",[])
	check(b.health() == 10 + b.max_health() / 10, "the Tender drone repairs")
	b = field({"hound": 2}, [["normal", 1000, Bastion.CORE_DISTANCE]])
	preload("res://tests/component_fixture.gd").bastion(b,{"shield":0})
	var full := b.health()
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	check(b.health() == full and b.timers().hound == 200, "the hound catches a strike")
	preload("res://tests/component_fixture.gd").bastion_path(b,"enemies",[0,"cooldown"],0)
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	check(b.health() < full, "but not the next one at once")
	s.start_run()
	for wave in range(1, 51):
		s.tactics.wave_cleared(s, wave)
	check(s.tactics.hound_level() == 2 and reload(s).tactics.hound_waves() == 50, "the hound levels with waves and is saved")

func _bosses() -> void:
	check(Bastion.enemy_kind(50, Bastion.enemy_count(50) - 1, 1, "f3") == "titan" and Bastion.enemy_kind(75, Bastion.enemy_count(75) - 1, 1, "f3") == "siege", "bosses take turns")
	check(Bastion.enemy_kind(50, Bastion.enemy_count(50) - 1, 1, "f2") == "boss", "but not under older rules")
	var b := field({}, [["brood", 1, 400]])
	var ids: int = b.next_id()
	preload("res://tests/component_fixture.gd").bastion(b,{"next_id":1})
	shot(b)
	check(b.enemies().size() == 2 and b.enemies()[0].kind == "skitter" and b.kills() == 1 and b.next_id() == 3, "a brood carrier breaks into skitters")
	b = field({}, [["siege", 1000, Bastion.CORE_DISTANCE]])
	preload("res://tests/component_fixture.gd").bastion_path(b,"enemies",[0,"damage"],5)
	var shield := b.shield()
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_move_and_strike",[])
	check(b.shield() == shield and b.health() < b.max_health(), "a Siege engine strikes past the shield")
	b = field({}, [["titan", 1000, 400]])
	var damage := b.weapon_damage()
	shot(b)
	check(b.enemies()[0].hp == 1000 - damage / 2, "a Titan wears a carapace")

func _raids() -> void:
	var s := strong()
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"power":20})
	var game = Game.new(s)
	check(not game.act("tactics", {"op": "raid", "id": "1"}).ok, "a raid needs a seal and a tier past wave 25")
	for wave in range(1, Content.RAID_WAVES + 1):
		s.tactics.wave_cleared(s, wave)
	check(s.tactics.seals() == 1, "a seal every %d waves" % Content.RAID_WAVES)
	check(not game.act("tactics", {"op": "raid", "id": "1"}).ok and s.tactics.seals() == 1, "the tier must be past its waves")
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],30)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"cleared_waves":30})
	check(game.act("tactics", {"op": "raid", "id": "1"}).ok and s.tactics.seals() == 0 and s.bastion.mode() == "raid" and s.bastion.wave() == Bastion.RAID_FIRST, "a raid starts at wave %d" % Bastion.RAID_FIRST)
	check(not game.act("tactics", {"op": "raid", "id": "1"}).ok, "one at a time")
	s.advance_bastion(200)
	var elites: int = s.bastion.enemies().filter(func(e: Dictionary) -> bool: return e.kind == "elite").size()
	check(elites > 0, "a raid brings elites")
	var copy := reload(s)
	check(copy.bastion.mode() == "raid" and copy.bastion.wave() == s.bastion.wave(), "a saved raid resumes as a raid")
	var cards: int = 0
	for level in s.tactics.cards().values():
		cards += level
	var modules: int = s.tactics.modules().size()
	var marks: int = s.bastion.marks()
	for i in range(60):
		if not s.bastion.has_active_run():
			break
		s.advance_bastion(1200)
	check(s.bastion.summary().get("reason") == Bastion.RAIDED and s.bastion.summary().wave == Bastion.RAID_LAST, "clearing wave %d wins the raid: %s" % [Bastion.RAID_LAST, s.bastion.summary()])
	var after: int = 0
	for level in s.tactics.cards().values():
		after += level
	check(after > cards and s.tactics.modules().size() > modules and s.bastion.marks() >= marks + Content.RAID_MARKS, "and pays a card, a module and Marks")
	check(reload(s).bastion.summary().reason == Bastion.RAIDED, "the won raid is remembered")
	check(s.start_run() and s.bastion.mode() == "tier" and s.bastion.wave() == 1, "the next run is a normal one")


# Every card, module and perk names known effects, stays inside their bounds
# at the first card level (kit_for clamps the higher ones), and has an id of its own.
func _table_sanity() -> void:
	check(Content.CARDS.size() == 17 and Content.MODULES.size() == 18 and Content.PERKS.size() == 18, "table sizes: %d cards, %d modules, %d perks" % [Content.CARDS.size(), Content.MODULES.size(), Content.PERKS.size()])
	for group in [["card", Content.CARDS], ["module", Content.MODULES], ["perk", Content.PERKS]]:
		var seen := {}
		for entry in group[1]:
			check(not seen.has(entry.id), "%s id %s is unique" % [group[0], entry.id])
			seen[entry.id] = true
			check(entry.title != "", "%s %s has a title" % [group[0], entry.id])
			var effects := {}
			if group[0] == "card":
				effects = Content.card_effects(entry.id, 1)
			else:
				effects = entry.effects
			check(not effects.is_empty(), "%s %s does something" % [group[0], entry.id])
			for effect in effects:
				check(Content.EFFECTS.has(effect), "%s %s uses the known effect %s" % [group[0], entry.id, effect])
				if Content.EFFECTS.has(effect):
					var bounds: Dictionary = Content.EFFECTS[effect]
					check(effects[effect] >= bounds.low and effects[effect] <= bounds.high, "%s %s keeps %s within its bounds" % [group[0], entry.id, effect])
					if group[0] != "card":
						check(effects[effect] != 0 and (bounds.low < 0 or effects[effect] > 0), "%s %s has no wasted %s" % [group[0], entry.id, effect])
	for entry in Content.MODULES:
		check(Content.SOCKETS.has(entry.socket), "module %s fits a socket" % entry.id)
