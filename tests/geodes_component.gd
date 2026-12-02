extends SceneTree
const Geodes=preload("res://components/geodes/component.gd")
const Drops=preload("res://content/balance/drops.gd")
const Content=preload("res://content/geodes.gd")
const Chance=preload("res://core/chance.gd")
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void:
	var owner=Geodes.new()
	check(owner.unlocked() and owner.actions()==(["open_geode"] as Array[String]),"standalone availability and existing action")
	var initial:=owner.encode()
	check(owner.advance(1200) and owner.advance(1200,true) and not owner.advance(-1),"online/away step contract")
	check(owner.encode()==initial and owner.open(17).is_empty(),"missing mining neighbor creates no geodes")
	var rocks: Array[int]=[]
	for rock in range(1,512):
		if owner.record_rock(17): rocks.append(rock)
	check(rocks==[87,169,269,344,444,511],"shared draw preserves saved deterministic sequence")
	var saved:=owner.encode()
	var other=Geodes.new()
	other.restore(saved)
	check(other.encode()==saved and other.open(17)==owner.open(17),"save round-trip keeps next result")
	var view:=owner.view()
	view.found=999
	var encoded:=owner.encode()
	encoded.found="999"
	check(owner.count("found")==6,"views and serializers detach state")
	var pity=Geodes.new()
	pity.restore({"rolls":str(Drops.geode_find_limit),"found":"0","opened":"0","dry":Drops.geode_find_limit-1,"since_best":0})
	check(pity.record_rock(17) and pity.count("dry")==0,"find pity survives primitive notifications")
	pity.restore({"rolls":str(Drops.geode_best_limit),"found":str(Drops.geode_best_limit),"opened":str(Drops.geode_best_limit-1),"dry":0,"since_best":Drops.geode_best_limit-1})
	check(pity.open(17)[0]==Drops.geode_grades.size()-1 and pity.count("since_best")==0,"grade pity survives reload")
	var before:=pity.encode()
	for invalid in [null,[],"bad",{"rolls":"5","found":"6","opened":"0","dry":0,"since_best":0},{"rolls":"05","found":"0","opened":"0","dry":0,"since_best":0}]:
		pity.restore(invalid)
		check(pity.encode()==before,"malformed optional section preserves owner state")
	var maximum=Geodes.new()
	maximum.restore({"rolls":"9223372036854775807","found":"0","opened":"0","dry":0,"since_best":0})
	before=maximum.encode()
	check(not maximum.record_rock(17) and maximum.encode()==before,"maximum saved attempt count does not overflow")
	var sum:=0.0
	for percent in Content.long_run_percents(): sum+=percent
	check(absf(sum-100.0)<0.0001 and Chance.average_wait(Drops.geode_find_percent,Drops.geode_find_limit)>0,"displayed odds remain available without owner")
	check(owner.reforge_policy()=={"kept":["geodes"],"reset":[]},"stock and pity are retained")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"geodes_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
