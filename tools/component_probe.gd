extends RefCounted
## Deterministic whole-save trace for extraction equivalence. No file or clock IO.
const Save = preload("res://persistence/excavation_save.gd")
const Game = preload("res://simulation/game.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
static func _record(label: String, s, codec) -> Dictionary:
	var state: String=codec.encode(s,100)
	return {"label":label,"sha256":state.sha256_text(),"stats":JSON.parse_string(state).stats,"ticks":s.clock.total(),"away":s.clock.away()}
static func trace(initial: String) -> Array:
	var codec=Save.new()
	var decoded: Dictionary=codec.decode_file(initial)
	if decoded.is_empty(): return []
	var s=decoded.session
	var game=Game.new(s)
	var out: Array=[_record("loaded",s,codec)]
	game.step(7)
	game.act("refine_all")
	game.step(60)
	game.act("make_alloy",{"alloy":0,"limit":3})
	game.act("open_cache")
	game.act("strike",{"index":1})
	out.append(_record("production",s,codec))
	game.act("start_run")
	game.step(1200)
	out.append(_record("combat",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(_record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(_record("away",s,codec))
	return out
