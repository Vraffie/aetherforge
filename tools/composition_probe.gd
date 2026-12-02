extends RefCounted
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Unlocks=preload("res://domains/unlocks.gd")
const Ladder=preload("res://domains/mining/ladder.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,codec,s)->Dictionary:
	var effects:Dictionary={}
	for id in ["ore","damage","refine","armour","cogs","keg_store","skill_points","swarm","breaker","hauler"]:effects[id]=s.ventures.bonus(id)
	var gates:Dictionary={}
	for id in preload("res://content/screens.gd").IDS:gates[id]=[Unlocks.open(s,id),Unlocks.goal(s,id)]
	return {"label":label,"state":codec.encode(s,100).sha256_text(),"effects":effects,"gates":gates,"old_access":Ladder.earned_before(s),"damage":s.strike_damage(),"crew_damage":s.automaton_damage(0),"temporary_ore":s.ventures.temporary_ore(),"completion":s.completion_areas()}
static func trace(initial:String)->Array:
	var codec=Save.new();var loaded:Dictionary=codec.decode_file(initial)
	if loaded.is_empty():return [{"refused":true}]
	var s=loaded.session;var game=Game.new(s)
	var out:Array=[record("loaded",codec,s)]
	game.step(137)
	out.append(record("advanced",codec,s))
	s.ventures.changed(s)
	out.append(record("effects-rebuilt",codec,s))
	game.act("open_all")
	game.act("refine_all")
	game.act("fill_contract")
	out.append(record("actions",codec,s))
	var job:Dictionary=codec.start_catch_up(s,100,160)
	while not codec.step_catch_up(s,job,137):pass
	out.append(record("away",codec,s))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",codec,s))
	var reloaded:Dictionary=codec.decode(codec.encode(s,100))
	out.append(record("reloaded",codec,reloaded.session))
	return out
