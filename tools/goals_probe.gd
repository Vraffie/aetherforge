extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
const Content=preload("res://content/goals.gd")
static func record(label: String,s,codec)->Dictionary:
	var raw: String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"goals":JSON.parse_string(raw).ventures.goals}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("goal_claim",{"id":"task:task_quarry"})
	game.act("goal_claim",{"id":"event:event_rush"})
	game.act("goal_claim",{"id":"mastery:"+Content.MASTERY[0].id})
	game.act("goal_claim",{"id":"feat:"+Content.ACHIEVEMENTS[0].id})
	out.append(record("claimed",s,codec))
	for slot in range(20): game.act("strike",{"index":slot})
	game.act("start_run")
	game.step(1200)
	out.append(record("trial-combat",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out
