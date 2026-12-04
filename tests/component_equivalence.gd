extends SceneTree
const Probe=preload("res://tools/component_probe.gd")
func _initialize() -> void:
	# These traces compare behavior across the component split, so they keep the
	# pay curve they were recorded with. tests/reforge_curve.gd covers today's.
	preload("res://content/balance/prestige.gd").pay_curve="linear"
	# The same for the difficulty curve before 2026-12-04; tests/floor_baseline.gd covers today's.
	preload("res://content/balance/mine.gd").rock_growth=1.16
	preload("res://content/balance/guardians.gd").armour_share=340
	preload("res://content/balance/guardians.gd").rank_health_growth=4
	# And when the Bastion had ten tiers; tests/completion.gd covers all twenty.
	preload("res://content/completion.gd").bastion_tiers=10
	# Likewise they were recorded when automatons could pick any rock of the floor.
	# tests/automata_walk.gd covers the faces.
	preload("res://content/mine.gd").face_count=preload("res://content/mine.gd").NODE_COUNT
	var fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-statistics-before.json"))
	var failures: Array[String]=[]
	var chests_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-chests-before.json"))
	for entry in chests_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/chests_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Chests save/action/Reforge/away trace differs")
	var geodes_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-geodes-before.json"))
	for entry in geodes_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/geodes_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Geodes save/action/Reforge/away trace differs")
	var lodes_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-lodes-before.json"))
	for entry in lodes_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/lodes_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Lode save/action/Reforge/away trace differs")
	var kegs_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-kegs-before.json"))
	for entry in kegs_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/kegs_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Keg save/action/Reforge/away trace differs")
	var veins_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-veins-before.json"))
	for entry in veins_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/veins_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Vein save/action/Reforge/away trace differs")
	var wallet_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-wallet-before.json"))
	for entry in wallet_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/wallet_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Wallet save/action/Reforge/away trace differs")
	var finds_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-finds-before.json"))
	for entry in finds_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/finds_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Finds save/action/Reforge/away trace differs")
	var ranks_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-ranks-before.json"))
	for entry in ranks_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/ranks_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Rank save/action/Reforge/away trace differs")
	var goals_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-goals-before.json"))
	for entry in goals_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/goals_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Goals save/action/Reforge/away trace differs")
	var jobs_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-jobs-before.json"))
	for entry in jobs_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/jobs_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Jobs save/action/Reforge/away/view trace differs")
	var farm_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-farm-before.json"))
	for entry in farm_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/farm_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Farm save/action/Reforge/away/view trace differs")
	var market_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-market-before.json"))
	for entry in market_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/market_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Market save/action/Reforge/away/quote trace differs")
	var research_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-research-before.json"))
	for entry in research_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/research_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Research save/action/Reforge/away trace differs")
	var level_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-level-before.json"))
	for entry in level_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/level_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Level save/action/Reforge/away trace differs")
	var skills_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-skills-before.json"))
	for entry in skills_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/skills_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Skills save/action/Reforge/away trace differs")
	var guide_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-guide-before.json"))
	for entry in guide_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/guide_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Guide save/action/Reforge/away trace differs")
	var navigation_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-navigation-before.json"))
	for entry in navigation_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/navigation_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Navigation save/action/Reforge/away trace differs")
	var automata_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-automata-before.json"))
	for entry in automata_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/automata_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Automaton save/action/Reforge/away trace differs")
	var forge_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-forge-before.json"))
	for entry in forge_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/forge_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Forge save/action/Reforge/away trace differs")
	var bastion_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-bastion-before.json"))
	for entry in bastion_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/bastion_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Bastion save/combat/Reforge/away trace differs")
	var tactics_fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-tactics-before.json"))
	for entry in tactics_fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(preload("res://tools/tactics_probe.gd").trace(entry.initial)))
		if actual!=entry.trace: failures.append(entry.name+": pre-Tactics save/action/drop/view trace differs")
	for entry in fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(Probe.trace(entry.initial)))
		if actual!=entry.trace:
			failures.append(entry.name+": pre-extraction save/action/tick trace differs")
	var guardians_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-guardians-before.json"))
	for entry in guardians_fixture.cases:
		var actual:Array=JSON.parse_string(JSON.stringify(preload("res://tools/guardians_probe.gd").trace(entry.initial)))
		if actual!=entry.trace:failures.append(entry.name+": pre-Guardians save/combat trace differs")
	var mining_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-mining-before.json"))
	for entry in mining_fixture.cases:
		var actual:Array=JSON.parse_string(JSON.stringify(preload("res://tools/mining_probe.gd").trace(entry.initial)))
		if actual!=entry.trace:failures.append(entry.name+": pre-Mining save/strike/upgrade trace differs")
	var bench_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-bench-before.json"))
	for entry in bench_fixture.cases:
		var actual:Array=JSON.parse_string(JSON.stringify(preload("res://tools/bench_probe.gd").trace(entry.initial)))
		if actual!=entry.trace:failures.append(entry.name+": pre-Bench save/settings/Reforge trace differs")
	var prestige_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-prestige-before.json"))
	for entry in prestige_fixture.cases:
		var actual:Array=JSON.parse_string(JSON.stringify(preload("res://tools/prestige_probe.gd").trace(entry.initial)))
		if actual!=entry.trace:failures.append(entry.name+": pre-Prestige pay/purchase/reset/save trace differs")
	var clock_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-clock-before.json"))
	for entry in clock_fixture.cases:
		var actual:Array=JSON.parse_string(JSON.stringify(preload("res://tools/clock_probe.gd").trace(entry.initial)))
		if actual!=entry.trace:failures.append(entry.name+": pre-Clock envelope/partial-away/reset trace differs")
	var preferences_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-preferences-before.json"))
	for entry in preferences_fixture.cases:
		var actual:Dictionary=preload("res://tools/preferences_probe.gd").trace(entry.initial,entry.values)
		if actual!=entry.trace:failures.append(entry.name+": pre-Preferences file behavior differs")

	var completion_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-completion-before.json"))
	for entry in completion_fixture.cases:
		var actual:Array=JSON.parse_string(JSON.stringify(preload("res://tools/completion_probe.gd").trace(entry.initial)))
		if actual!=entry.trace:failures.append(entry.name+": pre-Completion projection differs")

	var persistence_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-persistence-before.json"))
	for entry in persistence_fixture.cases:
		var actual:Array=JSON.parse_string(JSON.stringify(preload("res://tools/persistence_probe.gd").trace(entry.initial,entry.mode)))
		if actual!=entry.trace:failures.append(entry.name+": pre-Persistence IO/recovery behavior differs")

	var composition_fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-composition-before.json"))
	for entry in composition_fixture.cases:
		var actual:Array=JSON.parse_string(JSON.stringify(preload("res://tools/composition_probe.gd").trace(entry.initial)))
		if actual!=entry.trace:failures.append(entry.name+": pre-final composition behavior differs")

	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"component_equivalence","passed":failures.is_empty(),"baseline":fixture.baseline,"cases":fixture.cases.size()+chests_fixture.cases.size()+geodes_fixture.cases.size()+lodes_fixture.cases.size()+kegs_fixture.cases.size()+veins_fixture.cases.size()+wallet_fixture.cases.size()+finds_fixture.cases.size()+ranks_fixture.cases.size()+goals_fixture.cases.size()+jobs_fixture.cases.size()+farm_fixture.cases.size()+market_fixture.cases.size()+research_fixture.cases.size()+level_fixture.cases.size()+skills_fixture.cases.size()+guide_fixture.cases.size()+navigation_fixture.cases.size()+automata_fixture.cases.size()+forge_fixture.cases.size()+bastion_fixture.cases.size()+tactics_fixture.cases.size()+guardians_fixture.cases.size()+mining_fixture.cases.size()+bench_fixture.cases.size()+prestige_fixture.cases.size()+clock_fixture.cases.size()+completion_fixture.cases.size()+persistence_fixture.cases.size()+composition_fixture.cases.size(),"device_file_cases":preferences_fixture.cases.size(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
