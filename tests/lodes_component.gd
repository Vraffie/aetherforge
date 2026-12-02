extends SceneTree
const Lodes=preload("res://components/lodes/component.gd")
const Content=preload("res://content/lodes.gd")
const Drops=preload("res://content/balance/drops.gd")
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void:
	var owner=Lodes.new()
	check(not owner.unlocked() and owner.unlocked(8) and owner.actions()==(["buy_lode_upgrade"] as Array[String]),"existing research or held-stock gate without neighbor object")
	var initial:=owner.encode()
	check(owner.advance(1200) and owner.advance(1200,true) and not owner.advance(-1),"online/away deterministic step")
	check(owner.collect(77,0,0)==0 and owner.grade(77,0,0)==-1 and owner.encode()==initial,"missing or locked research tie produces nothing")
	check(owner.collect(77,-1,8)==0 and owner.collect(77,Content.SLOT_COUNT,8)==0 and owner.encode()==initial,"invalid slot never mutates")
	var saved:=owner.encode()
	saved.held="1000"
	saved.dry=Drops.lode_find_limit-1
	saved.since_best=Drops.lode_best_limit-1
	owner.restore(saved)
	check(owner.unlocked(),"held Lode retains visibility without research")
	var paid: int=owner.collect(77,0,8)
	check(paid==Drops.lode_grades[-1].yield and owner.count("held")==1000+paid and owner.count("dry")==0 and owner.count("since_best")==0,"both pity limits and old payout math")
	check(owner.buy("edge") and owner.level("edge")==1 and owner.cost("edge")==Drops.lode_upgrades.edge.base*2 and owner.bonus("edge")==Drops.lode_upgrades.edge.per,"same own-stock upgrade and effect")
	saved=owner.encode()
	var view:=owner.view()
	view.levels.edge=999
	view.broken[0]=999
	var encoded:=owner.encode()
	encoded.levels.edge=999
	encoded.broken[0]=999
	check(owner.encode()==saved,"nested views and serialization detach arrays and levels")
	var restored=Lodes.new()
	restored.restore(saved)
	check(restored.encode()==saved and restored.grade(77,0,8)==owner.grade(77,0,8),"save round-trip preserves next per-slot draw")
	restored.restore({"held":"7","broken":["bad"],"dry":-1,"levels":{"edge":100}})
	check(restored.count("held")==7 and restored.level("edge")==100 and restored.view().broken==owner.view().broken,"partial tolerant restore keeps valid grandfathered fields")
	var maximum=Lodes.new()
	saved=maximum.encode()
	saved.held="9223372036854775807"
	maximum.restore(saved)
	maximum.collect(77,0,100)
	check(maximum.count("held")==9223372036854775807,"income saturates without losing saved stock")
	check(owner.reforge_policy()=={"kept":["lodes"],"reset":[]},"stock, upgrades, per-slot draws and pity retained")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"lodes_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
