extends SceneTree
const World=preload("res://simulation/world.gd")
const Content=preload("res://content/level.gd")
const Balance=preload("res://content/balance/progression.gd")
const Saved=preload("res://core/saved.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_level()
	check(owner.unlocked() and owner.total()==0 and owner.level()==1,"standalone starts unlocked")
	check(owner.gain(-1,5)==0 and owner.gain(0,5)==0,"negative and zero awards")
	owner.restore(Content.total_for(5)-1)
	check(owner.gain(9223372036854775807,5)==1 and owner.level()==5,"huge award clamps before addition")
	check(owner.gain(100,5)==0 and owner.gain(100,10)==100,"supplied earning limit changes synchronously")
	owner.restore(Content.total_for(40)+7)
	var before:int=owner.total()
	check(owner.gain(100,5)==0 and owner.total()==before,"grandfathered above-cap XP is retained")
	for invalid in [null,true,false,"1500",-1,1.5,Saved.HELD_MAX+1]:
		owner.restore(invalid)
		check(owner.total()==before,"invalid restore leaves existing total: "+str(invalid))
	owner.restore(1500.0)
	check(owner.total()==1500,"whole-number floating save accepted")
	owner.restore(Saved.HELD_MAX)
	check(owner.total()==Saved.HELD_MAX and owner.level()==Content.MAX_LEVEL,"corruption bound not earning cap")
	var restored=World.create_level()
	restored.restore(owner.encode())
	check(restored.encode()==owner.encode(),"numeric round trip")
	check(not owner.advance(12000) and owner.total()==Saved.HELD_MAX,"no independent XP clock")
	owner.reset()
	check(owner.total()==0 and owner.level()==1 and owner.reforge_policy()=="reset","Reforge reset")
	var base:int=Balance.level_cost_base
	var original:int=Content.total_for(8)
	Balance.level_cost_base=base+1
	check(Content.total_for(8)==original+7*Content.POINT,"balance override rebuilds totals")
	Balance.level_cost_base=base
	check(Content.total_for(8)==original,"restoring balance rebuilds totals")
	for level in range(2,Content.MAX_LEVEL+1):
		owner.restore(Content.total_for(level)-1)
		check(owner.level()==level-1,"before boundary "+str(level))
		owner.gain(1,Content.MAX_LEVEL)
		check(owner.level()==level,"at boundary "+str(level))
	for failure in failures:printerr(failure)
	print(JSON.stringify({"suite":"level_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
