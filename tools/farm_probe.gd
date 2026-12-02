extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label: String,s,codec)->Dictionary:
	var raw: String=codec.encode(s,100)
	var views: Dictionary={"cultivation":s.ventures.view(s,"cultivation"),"provisions":s.ventures.view(s,"provisions")}
	return {"label":label,"sha256":raw.sha256_text(),"farm":JSON.parse_string(raw).ventures.farm,"view_sha256":JSON.stringify(JSON.parse_string(JSON.stringify(views))).sha256_text()}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("farm_replant",{"plot":0})
	game.act("provision_cancel",{"index":1})
	game.act("provision_craft",{"id":"hearth_pie"})
	for id in ["bellows_flask","waylight","arcane_curd","keg_charge"]:game.act("provision_use",{"id":id,"replace":false})
	out.append(record("actions-flasks",s,codec))
	game.step(120)
	game.act("provision_use",{"id":"hearth_pie","replace":true})
	game.act("provision_away",{"on":true})
	game.act("start_run")
	game.step(1200)
	out.append(record("effects-production",s,codec))
	var middle:Dictionary=codec.decode(codec.encode(s,100))
	if middle.is_empty():return []
	s=middle.session
	game=Game.new(s)
	game.act("provision_craft",{"id":"gatebreaker"})
	game.act("reforge",{"revision":Reforge.revision(s)})
	game.act("provision_cancel",{"index":0})
	out.append(record("reforged-cancel",s,codec))
	codec.catch_up(s,100,400)
	out.append(record("away",s,codec))
	return out
