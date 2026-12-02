extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
const Content=preload("res://content/tactics.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"tactics":JSON.parse_string(raw).tactics,"view":s.tactics.view(s)}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return [{"refused":true}]
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	for pair in [["target","weakest"],["card","pierce"],["save","1"],["research","slot2"],["load","1"]]:game.act("tactics",{"op":pair[0],"id":pair[1]})
	s.tactics.wave_cleared(s,10)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"mode":"raid"})
	s.tactics.wave_cleared(s,25)
	out.append(record("actions-drops",s,codec))
	game.step(61)
	s=codec.decode(codec.encode(s,100)).session
	game=Game.new(s)
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out
