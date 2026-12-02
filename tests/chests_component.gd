extends SceneTree
const Chests=preload("res://components/chests/component.gd")
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void:
	var owner=Chests.new()
	check(owner.unlocked() and owner.actions()==(["open_cache","open_coffer"] as Array[String]),"standalone availability and existing actions")
	var initial:=owner.encode()
	check(owner.advance(1200) and owner.advance(1200,true) and not owner.advance(-1),"deterministic online/away step")
	check(owner.encode()==initial and owner.open_cache().is_empty() and owner.open_coffer()=="","missing mining neighbor creates no rewards")
	for rock in range(60): owner.record_rock()
	check(owner.count("rocks")==60 and owner.caches_ready()==3 and owner.coffers_ready()==1,"explicit rock notifications earn original rewards")
	var supply: Array=owner.open_cache()
	check(supply==["ore",5] and owner.open_cache()==["bars",1] and owner.open_cache()==["marks",5],"original fixed supply sequence")
	supply[0]="changed"
	check(owner.open_coffer()=="keen" and owner.rank("keen")==1 and owner.count("coffers")==1,"sigil progression without sibling state")
	var saved:=owner.encode()
	var snapshot:=owner.view()
	snapshot.rocks=999
	var encoded:=owner.encode()
	encoded.rocks="999"
	check(owner.encode()==saved,"detached public views and save section")
	var restored=Chests.new()
	check(restored.restore(saved) and restored.encode()==saved,"standalone section round-trip")
	for invalid in [null,[],"bad",{"rocks":"19","caches":"20","coffers":0},{"rocks":"59","caches":"0","coffers":60},{"rocks":"659","caches":"0","coffers":-1},{"rocks":"999999","caches":"0","coffers":1.5},{"rocks":"-1","caches":"0","coffers":0},{"rocks":"01","caches":"0","coffers":0}]:
		check(not restored.restore(invalid) and restored.encode()==saved,"invalid restoration is atomic and preserves original rejection")
	check(restored.restore({"rocks":"12000","caches":"11000","coffers":10000}) and restored.count("coffers")==10000 and restored.coffers_ready()==0,"grandfathered counts survive current limits")
	check(restored.rank("keen")==3,"grandfathered counts preserve capped effects")
	check(restored.restore({"rocks":"9223372036854775807","caches":"0","coffers":0}),"maximum original rock count loads")
	restored.record_rock()
	check(restored.count("rocks")==9223372036854775807,"rock notifications saturate without wrap")
	check(owner.reforge_policy()=={"kept":["chests"],"reset":[]},"stocks and sigils survive Reforge")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"chests_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
