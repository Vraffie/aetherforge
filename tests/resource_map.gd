extends SceneTree
const Catalog = preload("res://tools/resource_catalog.gd")
const DependencyMap = preload("res://tools/dependency_map.gd")
const Session = preload("res://domains/excavation_session.gd")
const Jobs = preload("res://content/jobs.gd")
const JobRules = preload("res://domains/ventures/jobs.gd")
const Farm = preload("res://content/farm.gd")
const Ranks = preload("res://content/ranks.gd")
const Materials = preload("res://content/materials.gd")
const Progression = preload("res://content/balance/progression.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
var failures: Array[String] = []
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void:
	var catalog := Catalog.new()
	var report := catalog.build()
	check(report.validation.is_empty(),"every mapped resource has a source/use; recipes only reference real resources: "+str(report.validation))
	check(report.dependencies.import_cycles.is_empty(),"production literal imports remain acyclic")
	check(_operation(report,"collect.parcel").outputs[0].selection=="deepest material at collection","ore rewards resolve at collection")
	check(_operation(report,"open.geode").output_mode=="one category","reward alternatives are explicit")
	for op in report.operations:
		var anchor: String = op.evidence
		var file: String = anchor.get_slice(":",0)
		for path in file.split(","):
			check(FileAccess.file_exists("res://"+path),"evidence file exists: "+path)
		if anchor.contains(":"):
			var code := FileAccess.get_file_as_string("res://"+file)
			for name in anchor.get_slice(":",1).split(","):
				check(code.contains(name),"evidence anchor exists: "+anchor)
	check(not report.dependencies.session_access.is_empty(),"the map exposes current Session coupling")
	check(DependencyMap.cycles({"a":["b"],"b":["a"],"c":[]}).size()==1,"dependency scanner detects cycles")
	check(report.findings.instantaneous_resource_cycles.is_empty(),"no instantaneous exchange cycle in declared edges")
	for tier in range(Materials.BARS):
		check(report.resources.has(Catalog.ore(tier)),"every ore is covered")
	for tier in range(Materials.ITEMS):
		check(report.resources.has(Catalog.stock(tier)) and report.resources.has("vein.%d" % tier),"every bar/alloy and vein is covered")
	for job in Jobs.JOBS:
		check(catalog._costs(job.get("cost",{})).size()==job.get("cost",{}).size(),"every job cost is resolved")
		for key in job.get("cost",{}):
			check(key=="ore" or (key.begins_with("bar") and key.trim_prefix("bar").is_valid_int() and key.trim_prefix("bar").to_int()>=0 and key.trim_prefix("bar").to_int()<Materials.ITEMS) or key in catalog.VentureRules.CURRENCIES,"audit must be updated if Jobs gains a new cost adapter")
		if not job.reward.is_empty():
			var produced: Dictionary = _operation(report,"produce."+job.id)
			check(produced.ticks==job.ticks and produced.outputs[0].one_of==["ready."+job.id],"job clock and ready output derived from live table")
	for crop in Farm.CROPS:
		var production := _operation(report,"grow."+crop.id)
		check(production.ticks==crop.ticks and production.outputs[0].amount==crop.yields,"crop clock/yield derived")
	for item in Farm.ITEMS:
		var production := _operation(report,"craft."+item.id)
		check(production.inputs.size()==item.crops.size()+item.get("cost",{}).size() and production.ticks==item.craft,"all farm recipe inputs derived")
	# Explicit rule contracts: verify the aliases and owners, not just the map.
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":4})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],7)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[1],4)
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,2)
	s.ventures.give("fuel",3)
	var costs := {"ore":4,"bar0":2,"fuel":3}
	check(JobRules.can_pay(s,costs),"deepest ore, specific bar and wallet costs accepted by actual engine")
	JobRules.pay(s,costs)
	check(s.mining.ores()[0]==7 and s.mining.ores()[1]==0 and s.refinery.stock()[0]==0 and s.ventures.held("fuel")==0,"actual payment debits declared owners and deepest alias")
	check(not JobRules.can_pay(s,{"cogs":1}),"Cogs are not currently supported as job inputs")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],0)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[1],Progression.refine_cost*2)
	check(s.refine_all()==2 and s.refinery.remaining()==Progression.refine_ticks,"Forge rule contract matches base cost/time")
	s.refinery.advance(Progression.refine_ticks)
	check(s.refinery.stock()[1]==2,"only the Forge batch converts this tested ore")
	check(Reforge.RESET.session.has("mining") and Reforge.RESET.session.has("refinery") and Reforge.RESET.session.has("market"),"reset owners match the map")
	check(Reforge.KEPT.session.has("ventures") and Reforge.KEPT.session.has("automata") and Reforge.KEPT.session.has("bastion"),"retained owners match the map")
	check(not JobRules.new().has_method("cancel"),"current Jobs has no cancellation API; audit must change if added")
	var bar_jobs: Array = []
	for job in Jobs.JOBS:
		if job.reward.has("bars"): bar_jobs.append(job.id)
	check(bar_jobs==["crate","foundry","survey"],"existing bar-paying job exceptions are explicitly inventoried")
	var study: Dictionary = Ranks.RANKS.filter(func(row):return row.id=="study_skill")[0]
	check(study.max* (study.max+1)/2*study.cost.fragments==60,"fragment lifetime sink is sixty")
	check(Swarm.MAX_COUNT==4,"current new ownership cap is four; feat_crew mismatch reported")
	var codec = preload("res://persistence/excavation_save.gd").new()
	check(codec.offline_limit(Session.new())==Progression.offline_seconds,"offline base cap contract")
	# Negative cases prove failures are not just a hand-written completeness claim.
	var bad_catalog := Catalog.new()
	bad_catalog.build(false)
	bad_catalog._op("invalid.recipe",[bad_catalog._one("nonexistent.resource")],[],0,false,"test")
	check(not bad_catalog.validate().is_empty(),"unknown recipe resource fails validation")
	var empty := Catalog.new()
	empty._resource("orphan","Orphan","test","kept","test")
	check(empty.validate().size()==2,"missing source and missing use both fail validation")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"resource_map","passed":failures.is_empty(),"resources":report.resources.size(),"operations":report.operations.size(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
func _operation(report: Dictionary, id: String) -> Dictionary:
	for row in report.operations:
		if row.id==id: return row
	return {}
