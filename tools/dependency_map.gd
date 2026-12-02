extends RefCounted
## Static evidence, not a claim that aliases/reflection are fully understood.
const ROOTS: Array[String] = ["components","contracts","core","content","domains","simulation","persistence","ui","art"]
const FIELDS: Dictionary = {"mining":"mining","refinery":"forge","automata":"automata","bastion":"bastion","tactics":"tactics","research":"research","market":"market","guardians":"guardians","chests":"chests","geodes":"geodes","lodes":"lodes","kegs":"kegs","veins":"veins","ventures":"ventures","stats":"statistics","skills":"skills","bench":"prestige","temper":"prestige","heirlooms":"prestige","great_heirlooms":"prestige","reforges":"prestige","xp":"level","levels":"mining","guide":"guide"}

static func _files(path: String, out: Array) -> void:
	for name in DirAccess.get_files_at(path):
		if name.ends_with(".gd"): out.append(path.path_join(name))
	for name in DirAccess.get_directories_at(path): _files(path.path_join(name),out)

static func _owner(file: String) -> String:
	if file=="domains/excavation_session.gd": return "composition"
	if file.begins_with("ui/"): return "ui"
	if file.begins_with("persistence/"): return "persistence"
	if file.begins_with("simulation/"): return "simulation"
	if file.begins_with("domains/industry/"): return "forge"
	if file.begins_with("domains/automata/"): return "automata"
	if file.begins_with("domains/prestige/"): return "prestige"
	if file.begins_with("domains/ventures/"): return file.get_file().trim_suffix(".gd")
	if file.begins_with("domains/mining/"):
		var name := file.get_file().trim_suffix(".gd")
		return name if name in ["guardians","kegs","lodes","veins"] else "mining"
	if file.begins_with("domains/vault/"): return file.get_file().trim_suffix(".gd")
	if file.begins_with("domains/bastion/"): return "tactics" if file.ends_with("tactics.gd") else "bastion"
	if file.begins_with("domains/"): return file.get_base_dir().get_file() if file.get_base_dir()!="domains" else file.get_file().trim_suffix(".gd")
	return file.get_slice("/",0)

static func build() -> Dictionary:
	var files: Array = []
	for root in ROOTS: _files("res://"+root,files)
	files.sort()
	var graph := {}
	var imports: Array = []
	var access: Array = []
	var import_pattern := RegEx.create_from_string('(?:preload|load)\\(\\s*["\']res://([^"\']+\\.gd)["\']|extends\\s+["\']res://([^"\']+\\.gd)["\']')
	var field_pattern := RegEx.create_from_string('\\b(?:s|session|model)\\.(\\w+)(?:\\.\\w+)*')
	for path in files:
		var file: String = path.trim_prefix("res://")
		graph[file]=[]
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for index in range(lines.size()):
			var line: String = lines[index].strip_edges()
			if line.begins_with("#"): continue
			for hit in import_pattern.search_all(line):
				var target: String = hit.get_string(1) if hit.get_string(1)!="" else hit.get_string(2)
				graph[file].append(target)
				imports.append({"file":file,"line":index+1,"target":target,"owner":_owner(file),"target_owner":_owner(target)})
			for hit in field_pattern.search_all(line):
				var field: String = hit.get_string(1)
				if not FIELDS.has(field): continue
				var kind := "read/call"
				if RegEx.create_from_string('(?:\\+=|-=|\\*=|/=|(?<![=!<>])=(?!=))').search(line): kind="possible write; inspect full line"
				access.append({"file":file,"line":index+1,"owner":_owner(file),"target_owner":FIELDS[field],"expression":hit.get_string(),"kind":kind,"source":line})
	return {"imports":imports,"import_cycles":cycles(graph),"session_access":access,"coverage":"Literal preload/load/extends .gd imports and s/session/model.field accesses in production GDScript. Conservative assignment classification; aliases, call side effects and dynamic paths require manual review.","runtime_cycles":[["composition","jobs","ventures","composition"],["composition","farm","jobs","forge/kegs","composition"],["composition","guardians","composition"],["composition","ventures","goals","composition"],["composition","bastion","tactics","bastion"]]}

# Strongly connected sets: every reported member can reach every other member.
static func _reach(node: String, graph: Dictionary, seen: Dictionary) -> void:
	for next in graph.get(node,[]):
		if not seen.has(next):
			seen[next]=true
			_reach(next,graph,seen)
static func cycles(graph: Dictionary) -> Array:
	var reach := {}
	for node in graph:
		var seen := {}
		_reach(node,graph,seen)
		reach[node]=seen
	var groups: Array = []
	var used := {}
	for node in graph:
		if used.has(node) or not reach[node].has(node): continue
		var members: Array = []
		for other in graph:
			if reach[node].has(other) and reach[other].has(node):
				members.append(other)
				used[other]=true
		groups.append(members)
	return groups
