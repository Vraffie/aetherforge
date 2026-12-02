extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Level = preload("res://domains/player_level.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const Game = preload("res://simulation/game.gd")
const Page = preload("res://ui/reforge_page.gd")
var failures: Array[String] = []
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func at_level(s, value: int) -> void:
	s.xp.restore(Level.total_for(value))
func _initialize() -> void:
	for pair in [[1,0],[14,0],[15,8],[20,10],[25,13],[30,16],[40,21],[55,29],[100,53]]:
		check(Reforge.base_gain(pair[0])==pair[1] and Reforge.base_gain(pair[0],true)==pair[1],"approved pay at level %d" % pair[0])
	var s=Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	at_level(s,14)
	var codec=Save.new()
	var before: String=codec.encode(s,100)
	check(not Reforge.preview(s).available and not Reforge.apply(s,Reforge.revision(s)),"floor 30 cannot replace the level gate")
	check(codec.encode(s,100)==before,"refused Reforge is unchanged")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":1})
	at_level(s,15)
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],0)
	check(not Reforge.preview(s).available,"first Bastion wave still required")
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	var offer: Dictionary=Reforge.preview(s)
	check(offer.available and offer.temper_gain==8,"level 15 can Reforge on floor 1")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
	check(Reforge.preview(s).temper_gain==8 and Reforge.revision(s)==offer.revision,"floor movement cannot change reward or its confirmation")
	at_level(s,16)
	check(not Reforge.apply(s,offer.revision),"leveling invalidates old confirmation even on a pay plateau")
	at_level(s,30)
	var page=Page.new()
	page.show_state(s)
	check(page.offer_label.text.contains("player level, 30") and page.offer_label.text.contains("Level 32 would pay 17"),"preview explains level and next reward")
	at_level(s,55)
	page.show_state(s)
	check(page.offer_label.text.contains("Current level limit: 55"),"hypothetical next payout explains current level cap")
	page.free()
	check(Reforge.next_level(55,{}, {})==57 and Reforge.next_level(100,{}, {})==0,"next reward continues beyond current guardian cap")
	check(Reforge.temper_for(55,{"quench":10},{"anvil":5})==73 and Reforge.most_per_reforge()==133,"bonuses and maximum saved-level payout")
	# A fixture captured with the unchanged floor-era implementation, not a real save.
	var raw=FileAccess.get_file_as_string("res://tests/fixtures/reforge-floor-era.json")
	var envelope: Dictionary=JSON.parse_string(raw)
	var original: Dictionary=JSON.parse_string(envelope.state)
	var loaded: Dictionary=codec.decode_file(raw)
	check(not loaded.is_empty(),"floor-era envelope loads")
	if not loaded.is_empty():
		var kept=loaded.session
		var after: Dictionary=JSON.parse_string(codec.encode(kept,100))
		_existing(original,after,"state")
		check(kept.bench.auto_level()==25 and kept.bench.auto_floor()==25 and kept.bench.auto_on(),"legacy target initializes level while retaining original floor payload")
		check(kept.set_auto_reforge(true,40,60),"level target can be changed")
		var updated: Dictionary=JSON.parse_string(codec.encode(kept,100))
		check(updated.bench.floor==25 and updated.bench.level==40,"new target does not overwrite the legacy saved setting")
		check(codec.decode(JSON.stringify(updated)).session.bench.auto_level()==40,"new level setting round-trips")
		for bad in [null,"wrong",-1,1.5,{},[]]:
			updated.bench.level=bad
			var tolerant: Dictionary=codec.decode(JSON.stringify(updated))
			check(not tolerant.is_empty() and tolerant.session.bench.auto_level()==25,"malformed optional target falls back without losing ownership")
		# Old version-5 Heat uses its historical bound and retains the balance.
		var heat:=original.duplicate(true)
		heat.version=5
		heat.reforges="5"
		heat.heat=50
		heat.nodes=heat.nodes.map(func(value):return float(value))
		heat.erase("heirlooms")
		heat.erase("great_heirlooms")
		heat.erase("bench")
		var old_heat: Dictionary=codec.decode(JSON.stringify(heat))
		check(not old_heat.is_empty() and old_heat.session.temper==50,"version-5 Heat is preserved")
	var high=Session.new()
	preload("res://tests/component_fixture.gd").mining(high.mining,{"deepest":30})
	preload("res://tests/component_fixture.gd").guardians(high.guardians,{"beaten":10})
	preload("res://tests/component_fixture.gd").bastion_path(high.bastion,"best",[0],1)
	at_level(high,100)
	check(Reforge.apply(high,Reforge.revision(high)) and high.temper==53,"a retained level-100 run earns the new payout")
	var high_raw: String=codec.encode(high,100)
	var high_loaded: Dictionary=codec.decode(high_raw)
	check(not high_loaded.is_empty() and codec.encode(high_loaded.session,100)==high_raw,"new earnings above the old save ceiling round-trip")
	# Automatic triggers use current level, and still wait for both time and target.
	var automatic=Session.new()
	automatic.reforges=1
	automatic.temper=10
	preload("res://tests/component_fixture.gd").bench(automatic.bench,{"levels":{"clockwork":1}})
	preload("res://tests/component_fixture.gd").guardians(automatic.guardians,{"beaten":10})
	preload("res://tests/component_fixture.gd").mining(automatic.mining,{"deepest":30})
	var game=Game.new(automatic)
	check(game.act("set_auto_reforge",{"on":true,"level":20,"minutes":5}).ok,"level target is set through Game.act")
	automatic.sim_ticks=automatic.bench.since()+5*Bench.MINUTE_TICKS
	at_level(automatic,19)
	check(game.step(1).is_empty(),"deep floor and elapsed wait cannot bypass target level")
	at_level(automatic,20)
	var result: Dictionary=game.step(1)
	check(result.get("ok",false) and automatic.reforges==2 and automatic.player_level()==1,"automatic level trigger pays and resets XP")
	check(automatic.bench.auto_level()==20,"level target is kept")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"level_reforge","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
func _existing(old: Variant, current: Variant, path: String) -> void:
	if old is Dictionary:
		for key in old:
			check(current is Dictionary and current.has(key),"saved field remains: "+path+"."+key)
			if current is Dictionary and current.has(key): _existing(old[key],current[key],path+"."+key)
	else: check(old==current,"saved value remains: "+path)
