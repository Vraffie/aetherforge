extends SceneTree
const Probe=preload("res://tools/component_probe.gd")
func _initialize() -> void:
	var fixture: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/component-statistics-before.json"))
	var failures: Array[String]=[]
	for entry in fixture.cases:
		var actual: Array=JSON.parse_string(JSON.stringify(Probe.trace(entry.initial)))
		if actual!=entry.trace:
			failures.append(entry.name+": pre-extraction save/action/tick trace differs")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"component_equivalence","passed":failures.is_empty(),"baseline":fixture.baseline,"cases":fixture.cases.size(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
