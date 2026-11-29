extends SceneTree
const Registry = preload("res://content/registry.gd")
const Scheduler = preload("res://simulation/scheduler.gd")

func _initialize() -> void:
	var r = Registry.new()
	var ok: bool = r.load_entries([{"id":"bar","requires":["ore"]},{"id":"ore"}])
	ok = ok and not r.load_entries([{"id":"a","requires":["b"]},{"id":"b","requires":["a"]}])
	ok = ok and not r.load_entries([{"id":"a"},{"id":"a"}])
	ok = ok and not r.load_entries([{"id":"a","requires":["missing"]}]) and r.entries.size() == 2
	var s = Scheduler.new()
	ok = ok and s.schedule(10,2,"late") and s.schedule(5,0,"early") and s.schedule(10,1,"first") and s.schedule(10,1,"second")
	var events: Array[Dictionary] = s.drain_until(10)
	ok = ok and events.size() == 4
	if events.size() == 4:
		ok = ok and events[0].kind == "early" and events[1].kind == "first" and events[2].kind == "second" and events[3].kind == "late"
	ok = ok and not s.schedule(9,0,"past")
	print(JSON.stringify({"suite":"registry_scheduler","passed":ok}))
	quit(0 if ok else 1)
