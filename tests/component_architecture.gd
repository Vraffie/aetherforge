extends SceneTree
## Strict for extracted owners; legacy systems are not claimed migrated.
const Dependencies=preload("res://tools/dependency_map.gd")
const OWNERS: Dictionary={
	"components/persistence/component.gd":["content/persistence.gd","content/save_envelope.gd","contracts/save_context.gd"],
	"components/completion/component.gd":["content/completion.gd"],
	"components/preferences/component.gd":["content/preferences.gd"],
	"components/clock/component.gd":[],
	"components/prestige/component.gd":["content/reforge.gd","content/heirlooms.gd","content/bench.gd","content/balance/prestige.gd","content/balance/automata.gd","content/balance/unlocks.gd","core/saved.gd","contracts/prestige_context.gd"],
	"components/bench/component.gd":["content/bench.gd","contracts/currency_port.gd","core/saved.gd","content/balance/prestige.gd"],
	"components/mining/component.gd":["content/materials.gd","content/mine.gd","content/mining_upgrades.gd","content/mining_swing.gd","content/balance/upgrades.gd","core/large.gd","core/saved.gd","contracts/mining_context.gd","content/balance/mine.gd","content/region_gates.gd"],
	"components/guardians/component.gd":["content/mine.gd","content/guardians.gd","contracts/guardian_frame.gd","content/materials.gd","core/large.gd","core/saved.gd","content/balance/guardians.gd","content/region_gates.gd"],
	"components/tactics/component.gd":["content/tactics.gd","core/chance.gd","core/saved.gd","contracts/tactics_context.gd","content/balance/unlocks.gd"],
	"components/bastion/component.gd":["components/bastion/model.gd","components/bastion/run_codec.gd","content/bastion.gd","core/saved.gd","content/balance/mine.gd"],
	"components/forge/component.gd":["content/materials.gd","content/balance/progression.gd","content/forge.gd","core/saved.gd"],
	"components/automata/component.gd":["content/automata.gd","content/mine.gd","content/balance/automata.gd","core/rng.gd","core/saved.gd"],
	"components/navigation/component.gd":["content/screens.gd","content/ladder.gd"],
	"components/guide/component.gd":["content/guide.gd","core/saved.gd"],
	"components/skills/component.gd":["content/skills.gd"],
	"components/level/component.gd":["content/level.gd","core/saved.gd"],
	"components/research/component.gd":["content/research.gd","core/saved.gd","contracts/research_context.gd"],
	"components/market/component.gd":["content/market.gd","content/materials.gd","core/saved.gd","content/balance/progression.gd","contracts/market_context.gd"],
	"components/farm/component.gd":["content/farm.gd","core/chance.gd","content/materials.gd","core/saved.gd","contracts/farm_context.gd","contracts/resource_ledger.gd","contracts/resource_lane.gd"],
	"components/jobs/component.gd":["content/jobs.gd","core/saved.gd","contracts/job_context.gd"],
	"components/goals/component.gd":["content/goals.gd","core/saved.gd","core/large.gd","contracts/goals_frame.gd","contracts/currency_port.gd"],
	"components/statistics/component.gd":["core/saved.gd","content/statistics.gd","contracts/statistics_frame.gd"],
	"components/ranks/component.gd":["core/saved.gd","content/ranks.gd","contracts/job_costs.gd","contracts/rank_frame.gd"],
	"components/finds/component.gd":["core/saved.gd","core/chance.gd","contracts/currency_port.gd","content/finds.gd","content/balance/unlocks.gd"],
	"components/wallet/component.gd":["content/wallet.gd"],
	"components/regions/component.gd":["core/saved.gd","content/region_gates.gd"],
	"components/veins/component.gd":["core/saved.gd","content/materials.gd","content/veins.gd","content/balance/drops.gd","contracts/stock_payment.gd"],
	"components/kegs/component.gd":["core/saved.gd","core/chance.gd","core/large.gd","contracts/keg_effects.gd","content/kegs.gd","content/balance/drops.gd"],
	"components/lodes/component.gd":["core/saved.gd","core/chance.gd","content/lodes.gd","content/balance/drops.gd"],
	"components/geodes/component.gd":["core/saved.gd","core/chance.gd","content/geodes.gd","content/balance/drops.gd"],
	"components/chests/component.gd":["core/saved.gd","content/chests.gd","content/balance/drops.gd"],
}
const SUPPORT: Dictionary={
	"content/session.gd":["content/forge.gd"],"content/unlocks.gd":["content/reforge.gd","content/research.gd","content/ladder.gd","content/guardians.gd","content/balance/prestige.gd","content/balance/unlocks.gd"],
	"content/persistence.gd":["content/bastion.gd"],"content/save_envelope.gd":[],"contracts/save_context.gd":[],"components/persistence/testing.gd":[],
	"content/completion.gd":["content/mine.gd", "content/guardians.gd", "content/mining_upgrades.gd", "content/research.gd", "content/skills.gd", "content/automata.gd", "content/balance/automata.gd", "content/bastion.gd", "content/heirlooms.gd", "content/bench.gd", "content/goals.gd", "content/ventures.gd", "content/balance/drops.gd", "content/balance/prestige.gd"],
	"content/preferences.gd":[],
	"components/clock/testing.gd":[],
	"components/prestige/testing.gd":[],"contracts/prestige_context.gd":[],"content/heirlooms.gd":["core/saved.gd","content/balance/prestige.gd"],"content/reforge.gd":["content/level.gd","content/heirlooms.gd","content/bench.gd","content/balance/automata.gd","content/balance/prestige.gd"],
	"components/bench/testing.gd":[],"content/bench.gd":["content/balance/prestige.gd","content/level.gd"],
	"components/mining/testing.gd":[],"content/mining_upgrades.gd":["content/materials.gd","content/balance/upgrades.gd"],"content/mining_swing.gd":["core/chance.gd","content/balance/mine.gd"],"contracts/mining_context.gd":[],
	"content/mine.gd":["content/balance/mine.gd","content/farm.gd","core/large.gd","content/region_gates.gd"],"content/guardians.gd":["content/mine.gd","content/materials.gd","content/balance/guardians.gd","core/large.gd"],"contracts/guardian_frame.gd":[],
	"content/tactics.gd":[],"contracts/tactics_context.gd":["content/bastion.gd"],
	"components/bastion/model.gd":["content/bastion.gd"],"components/bastion/run_codec.gd":["content/bastion_run.gd","components/bastion/model.gd","content/tactics.gd"],"components/bastion/testing.gd":[],
	"content/bastion.gd":["content/tactics.gd"],"content/bastion_run.gd":[],
	"content/forge.gd":[],"contracts/ore_stock.gd":["contracts/stock_payment.gd"],
	"content/automata.gd":["content/balance/automata.gd"],
	"content/screens.gd":[],"content/ladder.gd":["content/guardian_roster.gd","content/region_gates.gd"],"content/guardian_roster.gd":[],"content/region_gates.gd":[],
	"content/guide.gd":["content/balance/drops.gd","content/balance/prestige.gd"],"contracts/guide_frame.gd":[],
	"content/skills.gd":[],
	"content/level.gd":["content/balance/progression.gd"],
	"content/research.gd":[],"contracts/research_context.gd":[],
	"content/market.gd":[],"contracts/market_context.gd":["contracts/stock_payment.gd"],
	"content/farm.gd":["content/jobs.gd","content/balance/chains.gd"],"contracts/farm_context.gd":["contracts/job_costs.gd","contracts/resource_ledger.gd"],
	"content/jobs.gd":["content/ranks.gd","content/balance/chains.gd"],"contracts/job_context.gd":["contracts/job_costs.gd","contracts/job_rewards.gd"],"contracts/job_rewards.gd":[],
	"content/goals.gd":["content/ventures.gd"],"contracts/goals_frame.gd":[],
	"content/statistics.gd":[],"content/chests.gd":[],"content/kegs.gd":[],"content/wallet.gd":[],
	"content/geodes.gd":["content/balance/drops.gd","core/chance.gd"],
	"content/lodes.gd":["content/balance/mine.gd"],
	"content/veins.gd":["content/materials.gd","content/balance/drops.gd"],
	"content/finds.gd":["content/ventures.gd"],
	"content/ranks.gd":["content/ventures.gd"],
	"contracts/rank_frame.gd":[],"contracts/job_costs.gd":[],"contracts/resource_lane.gd":[],"contracts/resource_ledger.gd":["contracts/resource_lane.gd"],
	"contracts/statistics_frame.gd":[],"contracts/keg_effects.gd":[],"contracts/stock_payment.gd":[],"contracts/currency_port.gd":[],
	"core/chance.gd":[],
}
const RAW_FIELDS: String="ore|bars|cogs|marks|temper|best_floor|best_level|best_temper|fastest|cycle_known|cycle|_state|_unstarted"
var failures: Array[String]=[]
static func _access_code(source: String) -> String:
	# Ignore literals/comments for field checks; keep the original for imports.
	return RegEx.create_from_string("\"\"\"[\\s\\S]*?\"\"\"|'''[\\s\\S]*?'''|\"(?:\\\\.|[^\"\\\\])*\"|'(?:\\\\.|[^'\\\\])*'|#[^\\n]*").sub(source," ",true)
static func violations(file: String, code: String) -> Array[String]:
	var out: Array[String]=[]
	var access: String=_access_code(code)
	if file=="domains/excavation_session.gd":
		var lines:PackedStringArray=code.split("\n")
		for i in lines.size():
			if not lines[i].begins_with("func "):continue
			var body:Array[String]=[]
			var j:int=i+1
			while j<lines.size() and (lines[j].begins_with("\t") or lines[j].strip_edges()==""):
				if lines[j].strip_edges()!="":body.append(lines[j].strip_edges())
				j+=1
			if body.size()!=1 or not RegEx.create_from_string('^(?:return )?World\\.\\w+\\(self(?:,[^\\n]*)?\\)$').search(body[0]):out.append(file+": Session contains orchestration outside World")

	if OWNERS.has(file) or SUPPORT.has(file):
		var allowed: Array=OWNERS.get(file,SUPPORT.get(file,[]))
		var literal:=RegEx.create_from_string('(?:preload|load)\\(\\s*["\']res://([^"\']+)["\']|extends\\s+["\']res://([^"\']+)["\']')
		for hit in literal.search_all(code):
			var path: String=hit.get_string(1) if hit.get_string(1)!="" else hit.get_string(2)
			if path not in allowed: out.append(file+": forbidden import "+path)
		if RegEx.create_from_string('\\b(?:s|session)\\.').search(access): out.append(file+": Session-shaped dependency")
		if RegEx.create_from_string('\\b(?:preload|load)\\(\\s*[^\\s"\']').search(code): out.append(file+": dynamic script dependency")
	if not file.begins_with("tests/") and not file=="components/persistence/testing.gd" and code.contains('res://components/persistence/testing.gd'):out.append(file+": Persistence testing import")

	if file!="components/statistics/component.gd":
		if RegEx.create_from_string('\\bstats\\.(?:'+RAW_FIELDS+')\\b').search(access): out.append(file+": Statistics state access")
		if RegEx.create_from_string('\\bstats\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Statistics state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*\\w+\\.stats\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+RAW_FIELDS+')\\b').search(access): out.append(file+": aliased Statistics state access")
	if not file=="components/chests/component.gd":
		if RegEx.create_from_string('\\bchests\\.(?:rocks_broken|caches_opened|coffers_opened|_rocks_broken|_caches_opened|_coffers_opened)\\b').search(access): out.append(file+": Chests state access")
		if RegEx.create_from_string('\\bchests\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Chests state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*\\w+\\.chests\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:rocks_broken|caches_opened|coffers_opened|_rocks_broken|_caches_opened|_coffers_opened)\\b').search(access): out.append(file+": aliased Chests state access")
	if not file=="components/geodes/component.gd":
		var raw: String="rolls|dry|found|opened|since_best|_rolls|_dry|_found|_opened|_since_best"
		if RegEx.create_from_string('\\bgeodes\\.(?:'+raw+')\\b').search(access): out.append(file+": Geodes state access")
		if RegEx.create_from_string('\\bgeodes\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Geodes state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*\\w+\\.geodes\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Geodes state access")
	if not file=="components/lodes/component.gd":
		var raw: String="held|broken|dry|since_best|levels|_held|_broken|_dry|_since_best|_levels"
		if RegEx.create_from_string('\\blodes\\.(?:'+raw+')\\b').search(access): out.append(file+": Lode state access")
		if RegEx.create_from_string('\\blodes\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Lode state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*\\w+\\.lodes\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Lode state access")
	if not file=="components/kegs/component.gd":
		var raw: String="stored|progress|thrown|extra|_stored|_progress|_thrown|_extra"
		if RegEx.create_from_string('\\bkegs\\.(?:'+raw+')\\b').search(access): out.append(file+": Keg state access")
		if RegEx.create_from_string('\\bkegs\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Keg state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*\\w+\\.kegs\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Keg state access")
	if not file=="components/veins/component.gd":
		var raw: String="rolls|found|since|dry|surveyed|held|carved|seen|fraction|charm|_rolls|_found|_since|_dry|_surveyed|_held|_carved|_seen|_fraction|_charm|_news"
		if RegEx.create_from_string('\\bveins\\.(?:'+raw+')\\b').search(access): out.append(file+": Vein state access")
		if RegEx.create_from_string('\\bveins\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Vein state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*\\w+\\.veins\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Vein state access")
	if file!="components/wallet/component.gd":
		if RegEx.create_from_string('\\b(?:wallet|_wallet)\\._state\\b').search(access): out.append(file+": Wallet state access")
		if RegEx.create_from_string('\\b(?:wallet|_wallet)\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Wallet state access")
	if file!="domains/ventures/ventures.gd" and RegEx.create_from_string('\\bventures\\.(?:wallet|_wallet)\\b').search(access): out.append(file+": venture Wallet bypass")
	if file!="components/finds/component.gd":
		var raw: String="owned|equipped|tries|dry|found|counts|history|growth|_owned|_equipped|_tries|_dry|_found|_counts|_history|_growth|_totals"
		if RegEx.create_from_string('\\b(?:finds|_finds)\\.(?:'+raw+')\\b').search(access): out.append(file+": Finds state access")
		if RegEx.create_from_string('\\b(?:finds|_finds)\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Finds state access")
		if file!="content/finds.gd" and RegEx.create_from_string('\\bventures\\.(?:owned|equipped|tries|dry|found|counts|history|growth)\\b').search(access): out.append(file+": legacy Finds state bypass")
	if file!="components/ranks/component.gd":
		if RegEx.create_from_string('\\branks\\.(?:levels|_levels)\\b').search(access): out.append(file+": Rank state access")
		if RegEx.create_from_string('\\branks\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Rank state access")
	if file!="components/goals/component.gd":
		var raw: String="passed|run|bases|turns|steps|feats|progress|filled|seasons|honours|contracts|logged_run|runs|_passed|_run|_bases|_turns|_steps|_feats|_progress|_filled|_seasons|_honours|_contracts|_logged_run|_runs|_totals"
		if RegEx.create_from_string('\\bgoals\\.(?:'+raw+')\\b').search(access): out.append(file+": Goals state access")
		if RegEx.create_from_string('\\bgoals\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Goals state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.goals\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Goals state access")
	if file!="components/jobs/component.gd":
		var raw: String="left|ready|queued|runs|repeating|cooling|_left|_ready|_queued|_runs|_repeating|_cooling"
		if RegEx.create_from_string('\\bjobs\\.(?:'+raw+')\\b').search(access): out.append(file+": Jobs state access")
		if RegEx.create_from_string('\\bjobs\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Jobs state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.jobs\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Jobs state access")
	if file!="components/farm/component.gd":
		var raw: String="plots|crops|held|queue|slots|use_away|away|eaten|rolls|gleam_floor|carry|_plots|_crops|_held|_queue|_slots|_use_away|_away|_eaten|_rolls|_gleam_floor|_carry|_now"
		if RegEx.create_from_string('\\bfarm\\.(?:'+raw+')\\b').search(access): out.append(file+": Farm state access")
		if RegEx.create_from_string('\\bfarm\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Farm state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.farm\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Farm state access")
	if file!="components/market/component.gd":
		var raw: String="gold|gear|contracts|wanted|_gold|_gear|_contracts|_wanted"
		if RegEx.create_from_string('\\bmarket\\.(?:'+raw+')\\b').search(access): out.append(file+": Market state access")
		if RegEx.create_from_string('\\bmarket\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Market state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.market\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Market state access")
	if file!="components/research/component.gd":
		var raw: String="done|queue|progress|_done|_queue|_progress"
		if RegEx.create_from_string('\\bresearch\\.(?:'+raw+')\\b').search(access): out.append(file+": Research state access")
		if RegEx.create_from_string('\\bresearch\\.(?:get|set|set_deferred|get_indexed)\\(').search(access): out.append(file+": reflective Research state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.research\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access): out.append(file+": aliased Research state access")
	if file!="components/level/component.gd":
		if RegEx.create_from_string('\\bxp\\.(?:_total|get|set|set_deferred|get_indexed)\\b').search(access):out.append(file+": Level state bypass")
		if RegEx.create_from_string('\\b(?:s|session|model|state)\\.xp\\s*=(?!=)').search(access):out.append(file+": Level provider replacement")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.xp\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:_total|get|set|set_deferred|get_indexed)\\b').search(access):out.append(file+": aliased Level state access")
	if file!="components/skills/component.gd":
		if RegEx.create_from_string('\\bskills\\.(?:_owned|append|assign|clear|erase|push_back|pop_back|get|set|set_deferred|get_indexed)\\b').search(access):out.append(file+": Skills state bypass")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.skills\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:_owned|append|assign|clear|erase|get|set)\\b').search(access):out.append(file+": aliased Skills state access")
	if file!="components/guide/component.gd":
		if RegEx.create_from_string('\\bguide\\.(?:_step|_paused|get|set|set_deferred|get_indexed)\\b|\\bguide\\.(?:step|paused)\\s*=(?!=)').search(access):out.append(file+": Guide state bypass")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.guide\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:_step|_paused|get|set)\\b').search(access):out.append(file+": aliased Guide state access")
	if file!="components/navigation/component.gd":
		if RegEx.create_from_string('\\bnavigation\\.(?:_pins|_access|_fresh|get|set|set_deferred|get_indexed)\\b').search(access):out.append(file+": Navigation state bypass")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.navigation\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:_pins|_access|_fresh|get|set)\\b').search(access):out.append(file+": aliased Navigation state access")
	if RegEx.create_from_string('\\b(?:s|session|model)\\.(?:pins|access|fresh)\\b').search(access):out.append(file+": legacy Navigation state bypass")
	if file!="components/automata/component.gd":
		var raw:String="_cogs|_cog_fraction|_count|_power|_speed|_reach|_shells|_worn|_ticks|_targets|_swings|_work_floor|_target_state|_routes"
		var fields:String="cogs|cog_fraction|count|power|speed|reach|shells|worn|ticks|targets|swings|work_floor|target_state|routes"
		if RegEx.create_from_string('\\bautomata\\.(?:'+fields+')\\b(?!\\s*\\()').search(access):out.append(file+": legacy Automaton field access")
		if RegEx.create_from_string('\\bautomata\\.(?:'+raw+'|get|set|set_deferred|get_indexed)\\b').search(access):out.append(file+": Automaton state bypass")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.automata\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+'|get|set)\\b').search(access):out.append(file+": aliased Automaton state access")
	if file!="components/forge/component.gd":
		var raw:String="_stock|_batch|_remaining|_duration|_cost"
		if RegEx.create_from_string('\\brefinery\\.(?:'+raw+'|get|set|set_deferred|get_indexed)\\b').search(access):out.append(file+": Forge state bypass")
		if RegEx.create_from_string('\\brefinery\\.(?:stock|batch|remaining|duration|cost)\\b(?!\\s*\\()').search(access):out.append(file+": legacy Forge state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.refinery\\b').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+'|get|set)\\b').search(access):out.append(file+": aliased Forge state access")
	if not file.begins_with("components/bastion/"):
		var private_import:=RegEx.create_from_string('(?:preload|load)\\(\\s*["\']res://components/bastion/(?:model|run_codec|testing)\\.gd["\']')
		if private_import.search(code):out.append(file+": private Bastion package import")
		if RegEx.create_from_string('\\bbastion\\.(?:_model|_Model|_Codec|get|set|set_deferred|get_indexed)\\b').search(access):out.append(file+": Bastion private state bypass")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.bastion\\b(?=\\s*$)').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:_model|_Model|_Codec|get|set)\\b').search(access):out.append(file+": aliased Bastion private access")
		if RegEx.create_from_string('\\bbastion\\.(?:marks|power|ward|draught|tier|workshop|best|speed|run_serial|cleared_waves|pending_bars|summary|loadout|status|running|run_seed|rules|kit|mode|start_tick|base_ticks|paid_wave|run_bars|wave|health|shield|charge|run_levels|enemies|kills|run_marks|elapsed|clock|spawned|next_id|reload|mend_progress|timers|perks|offer|aim|last_shot|fallen)\\b(?!\\s*\\()').search(access):out.append(file+": legacy Bastion state access")
	if file!="components/bastion/testing.gd" and RegEx.create_from_string('(?:preload|load)\\(\\s*["\']res://components/bastion/testing\\.gd["\']').search(code):out.append(file+": production Bastion test harness import")
	if file!="components/tactics/component.gd":
		var raw:String="_cards|_modules|_research|_loadout|_presets|_rolls|_dry|_history|_hound_waves|_seals|_seal_waves|_provider"
		if file!="domains/bastion/tactics.gd" and RegEx.create_from_string('\\btactics\\.(?:'+raw+'|get|set)\\b').search(access):out.append(file+": Tactics state bypass")
		if RegEx.create_from_string('\\btactics\\.(?:cards|modules|research|loadout|presets|rolls|dry|history|hound_waves|seals|seal_waves)\\b(?!\\s*\\()').search(access):out.append(file+": legacy Tactics state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.tactics\\b(?=\\s*$)').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+'|get|set)\\b').search(access):out.append(file+": aliased Tactics state access")
	if file!="components/guardians/component.gd":
		var raw:String="_beaten|_dealt|_fight|_cooldown|_swing|_cut|_provider"
		if file!="domains/mining/guardians.gd" and RegEx.create_from_string('\\bguardians\\.(?:'+raw+'|get|set)\\b').search(access):out.append(file+": Guardians state bypass")
		if RegEx.create_from_string('\\bguardians\\.(?:beaten|dealt|fight|cooldown|swing|cut)\\b(?!\\s*\\()').search(access):out.append(file+": legacy Guardians state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.guardians\\b(?=\\s*$)').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+'|get|set)\\b').search(access):out.append(file+": aliased Guardians state access")
	if not file.begins_with("components/mining/"):
		if RegEx.create_from_string('(?:preload|load)\\(\\s*["\']res://components/mining/testing\\.gd["\']').search(code):out.append(file+": production Mining test harness import")
		var raw:String="_floor_number|_deepest|_repeating|_ceiling|_ores|_ore_percent|_ore_fraction|_nodes|_damage|_levels|_crit|_automation_unlocked|_auto_enabled|_auto_ticks|_respawn_ticks|get|set"
		if RegEx.create_from_string('\\bmining\\.(?:'+raw+')\\b').search(access):out.append(file+": Mining private state bypass")
		if RegEx.create_from_string('\\bmining\\.(?:floor_number|deepest|repeating|ceiling|ores|ore_percent|ore_fraction|nodes|damage|levels|crit|automation_unlocked|auto_enabled|auto_ticks|respawn_ticks)\\b(?!\\s*\\()').search(access):out.append(file+": legacy Mining state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.mining\\b(?=\\s*$)').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access):out.append(file+": aliased Mining private access")
	if not file.begins_with("components/bench/"):
		if RegEx.create_from_string('(?:preload|load)\\(\\s*["\']res://components/bench/testing\\.gd["\']').search(code):out.append(file+": production Bench harness import")
		if RegEx.create_from_string('\\bbench\\.(?:_levels|_auto_on|_auto_floor|_auto_level|_auto_wait|_since|get|set)\\b').search(access):out.append(file+": Bench state bypass")
		if RegEx.create_from_string('\\bbench\\.(?:levels|auto_on|auto_floor|auto_level|auto_wait|since)\\b(?!\\s*\\()').search(access):out.append(file+": legacy Bench access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.bench\\b(?=\\s*$)').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:_levels|_auto_on|_auto_floor|_auto_level|_auto_wait|_since|get|set)\\b').search(access):out.append(file+": aliased Bench state access")
	if not file.begins_with("components/prestige/"):
		if RegEx.create_from_string('(?:preload|load)\\(\\s*["\']res://components/prestige/testing\\.gd["\']').search(code):out.append(file+": production Prestige harness import")
		var raw:String="_temper|_reforges|_heirlooms|_great_heirlooms|_heirloom_seed|get|set"
		if RegEx.create_from_string('\\bprestige\\.(?:'+raw+')\\b').search(access):out.append(file+": Prestige state bypass")
		if RegEx.create_from_string('\\bprestige\\.(?:temper|reforges|heirlooms|great_heirlooms|heirloom_seed)\\b(?!\\s*\\()').search(access):out.append(file+": legacy Prestige state access")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.prestige\\b(?=\\s*$)').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:'+raw+')\\b').search(access):out.append(file+": aliased Prestige bypass")
	if not file.begins_with("components/clock/"):
		if RegEx.create_from_string('(?:preload|load)\\(\\s*["\']res://components/clock/testing\\.gd["\']').search(code):out.append(file+": production Clock harness import")
		if RegEx.create_from_string('\\bclock\\.(?:_ticks|_offline|get|set)\\b').search(access):out.append(file+": Clock state bypass")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.clock\\b(?=\\s*$)').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:_ticks|_offline|get|set)\\b').search(access):out.append(file+": aliased Clock bypass")
	if file not in ["components/persistence/component.gd","components/persistence/testing.gd"]:
		if RegEx.create_from_string('\\.(?:_revision|_accounted_until)\\b').search(access):out.append(file+": private Persistence metadata")
		if RegEx.create_from_string('\\b(?:codec|persistence)\\.(?:get|set|set_deferred|get_indexed)\\(').search(access):out.append(file+": reflective Persistence metadata")
		for hit in RegEx.create_from_string('(?m)\\bvar\\s+(\\w+)[^=\\n]*=\\s*[^\\n]+\\.(?:codec|persistence)\\b(?=\\s*$)').search_all(access):
			if RegEx.create_from_string('\\b'+hit.get_string(1)+'\\.(?:get|set|set_deferred|get_indexed)\\(').search(access):out.append(file+": aliased Persistence metadata")

	if file=="components/persistence/component.gd" or file=="contracts/save_context.gd":
		if RegEx.create_from_string('\\.session\\b').search(access):out.append(file+": opaque save payload traversal")

	return out
func _initialize() -> void:
	var graph:=Dependencies.build()
	if not graph.import_cycles.is_empty(): failures.append("circular production imports: "+str(graph.import_cycles))
	var files: Array=[]
	for folder in Dependencies.ROOTS: Dependencies._files("res://"+folder,files)
	for path in files:
		var file: String=path.trim_prefix("res://")
		if file.begins_with("components/") and not OWNERS.has(file) and not SUPPORT.has(file): failures.append("owner missing dependency allowlist: "+file)
		if file.begins_with("contracts/") and not SUPPORT.has(file): failures.append("contract missing dependency allowlist: "+file)
		failures.append_array(violations(file,FileAccess.get_file_as_string(path)))
	var architecture:String=FileAccess.get_file_as_string("res://docs/ARCHITECTURE.md")
	for owner in OWNERS:
		if not architecture.contains("`"+owner+"`"):failures.append("owner missing documented dependency row: "+owner)
		for dependency in OWNERS[owner]:
			if not architecture.contains("`"+dependency+"`"):failures.append("undocumented allowed owner dependency: "+dependency)

	for edge in graph.imports:
		if OWNERS.has(edge.target) and edge.file!="simulation/world.gd": failures.append("component constructor import outside composition: "+edge.file)
	if violations("components/statistics/component.gd",'const Other=preload("res://domains/mining/grid.gd")').is_empty(): failures.append("forbidden import negative fixture missed")
	if violations("components/statistics/component.gd",'func x(session): return session.mining.nodes').is_empty(): failures.append("Session dependency negative fixture missed")
	if violations("ui/example.gd",'var mirror=s.stats\nmirror.ore=1').is_empty(): failures.append("aliased state negative fixture missed")
	if violations("ui/example.gd",'s.stats.get("ore")').is_empty(): failures.append("reflection negative fixture missed")
	if violations("ui/example.gd",'var vault=s.chests\nvault.rocks_broken=1').is_empty(): failures.append("Chests alias negative fixture missed")
	if violations("ui/example.gd",'var vault=s.geodes\nvault.found=1').is_empty(): failures.append("Geodes alias negative fixture missed")
	if violations("ui/example.gd",'var ore=s.lodes\nore.levels.clear()').is_empty(): failures.append("Lode alias negative fixture missed")
	if violations("ui/example.gd",'var rack=s.kegs\nrack.stored=3').is_empty(): failures.append("Keg alias negative fixture missed")
	if violations("ui/example.gd",'var seam=s.veins\nseam.held[0]=1').is_empty(): failures.append("Vein alias negative fixture missed")
	if violations("ui/example.gd",'s.ventures.wallet["fuel"]=1').is_empty(): failures.append("Wallet bypass negative fixture missed")
	if violations("ui/example.gd",'s.ventures.owned.clear()').is_empty(): failures.append("Finds bypass negative fixture missed")
	if violations("content/finds.gd",'const Hidden=preload("res://domains/mining/grid.gd")').is_empty(): failures.append("support-module import bypass missed")
	if violations("ui/example.gd",'s.ventures.ranks.levels.clear()').is_empty(): failures.append("Rank state bypass missed")
	if not violations("components/ranks/component.gd",'const explanation="Costs %s. session.mining.nodes"').is_empty(): failures.append("text mistaken for state access")
	if violations("ui/example.gd",'var goals=s.ventures.goals\ngoals.run.clear()').is_empty(): failures.append("Goals state bypass missed")
	if violations("ui/example.gd",'var work=s.ventures.jobs\nwork.left.clear()').is_empty(): failures.append("Jobs state bypass missed")
	if violations("ui/example.gd",'var plants=s.ventures.farm\nplants.crops.clear()').is_empty(): failures.append("Farm state bypass missed")
	if violations("ui/example.gd",'var shop=s.market\nshop.gold=1').is_empty(): failures.append("Market state bypass missed")
	if violations("ui/example.gd",'var study=s.research\nstudy.done.clear()').is_empty(): failures.append("Research state bypass missed")
	if violations("ui/example.gd",'var progression=s.xp\nprogression._total=1').is_empty():failures.append("Level alias bypass missed")
	if violations("ui/example.gd",'s.xp=42').is_empty():failures.append("Level provider replacement missed")
	if violations("ui/example.gd",'var tree=s.skills\ntree._owned.append("spark")').is_empty():failures.append("Skills alias bypass missed")
	if violations("ui/example.gd",'var guidance=s.guide\nguidance._step=3').is_empty():failures.append("Guide alias bypass missed")
	if violations("ui/example.gd",'var nav=s.navigation\nnav._pins.clear()').is_empty():failures.append("Navigation alias bypass missed")
	if violations("ui/example.gd",'var crew=s.automata\ncrew._cogs=1').is_empty():failures.append("Automaton alias bypass missed")
	if violations("ui/example.gd",'var forge=s.refinery\nforge._stock.clear()').is_empty():failures.append("Forge alias bypass missed")
	if violations("ui/example.gd",'const Test=preload("res://components/bastion/testing.gd")').is_empty():failures.append("Bastion production harness import missed")
	if violations("components/forge/component.gd",'const Private=preload("res://components/bastion/model.gd")').is_empty():failures.append("Bastion sibling private import missed")
	if violations("ui/example.gd",'var planning=s.tactics\nplanning._cards.clear()').is_empty():failures.append("Tactics alias bypass missed")
	if violations("ui/example.gd",'var gate=s.guardians\ngate._beaten=10').is_empty():failures.append("Guardians alias bypass missed")
	if violations("ui/example.gd",'const Test=preload("res://components/mining/testing.gd")').is_empty():failures.append("Mining production harness import missed")
	if violations("ui/example.gd",'var rocks=s.mining\nrocks._nodes.clear()').is_empty():failures.append("Mining alias bypass missed")
	if violations("ui/example.gd",'const Test=preload("res://components/bench/testing.gd")').is_empty():failures.append("Bench harness bypass missed")
	if violations("ui/example.gd",'var workshop=s.bench\nworkshop._levels.clear()').is_empty():failures.append("Bench alias bypass missed")
	if violations("ui/example.gd",'var relics=s.prestige\nrelics._heirlooms.clear()').is_empty():failures.append("Prestige alias bypass missed")
	if violations("ui/example.gd",'const Test=preload("res://components/prestige/testing.gd")').is_empty():failures.append("Prestige harness bypass missed")
	if violations("ui/example.gd",'var time=s.clock\ntime._ticks=99').is_empty():failures.append("Clock alias bypass missed")
	if violations("ui/example.gd",'const Test=preload("res://components/clock/testing.gd")').is_empty():failures.append("Clock harness bypass missed")
	if violations("ui/example.gd",'codec._accounted_until=99').is_empty():failures.append("Persistence private metadata bypass missed")
	if violations("ui/example.gd",'const Test=preload("res://components/persistence/testing.gd")').is_empty():failures.append("Persistence harness bypass missed")
	if violations("components/persistence/component.gd",'return record.session.clock.total()').is_empty():failures.append("opaque save traversal bypass missed")

	if violations("ui/example.gd",'var save=main.codec\nsave.set("_revision",7)').is_empty():failures.append("Persistence reflective alias bypass missed")

	if violations("ui/example.gd",'var port=main.persistence\nport.set("_revision",7)').is_empty():failures.append("Persistence named-provider reflective alias bypass missed")

	if violations("domains/excavation_session.gd",'func x():\n\tclock.advance(1)\n\treturn World.step(self)').is_empty():failures.append("Session orchestration bypass missed")
	if not violations("domains/excavation_session.gd",'func x():\n\treturn World.step(self)').is_empty():failures.append("Session forwarding fixture rejected")

	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"component_architecture","passed":failures.is_empty(),"owners":OWNERS.size(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
