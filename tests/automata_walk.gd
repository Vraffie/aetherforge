extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const Mine = preload("res://art/workshop_mine.gd")
var failures: Array[String] = []

func check(ok: bool, words: String) -> void:
	if not ok:
		failures.append(words)

func fixture(seed_value: int = 77):
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":seed_value})
	s.automata.buy_automaton()
	return s

func _initialize() -> void:
	var destinations := {}
	for seed_value in range(1,81):
		var sample = fixture(seed_value)
		sample.advance(1)
		destinations[sample.automata.routes()[0].target] = true
	check(destinations.size() == 10 and destinations.keys().max() < 10,"random targeting can reach every rock of the face, not a nearest/far-end subset")
	# Reach must not become a remote attack when only separated rocks remain.
	var isolated = fixture()
	preload("res://tests/component_fixture.gd").automata(isolated.automata,{"reach":3})
	preload("res://tests/component_fixture.gd").mining_edit(isolated.mining,"nodes","fill",[0])
	preload("res://tests/component_fixture.gd").mining_path(isolated.mining,"nodes",[0],1000000)
	preload("res://tests/component_fixture.gd").mining_path(isolated.mining,"nodes",[9],1000000)
	isolated.advance(1)
	var destination: int = isolated.automata.routes()[0].target
	var remote: int = 9 if destination == 0 else 0
	for tick in range(200):
		if isolated.automata.swings() > 0:
			break
		isolated.advance(1)
	check(isolated.mining.nodes()[destination] < 1000000,"the chosen rock is mined after arrival")
	check(isolated.mining.nodes()[remote] == 1000000,"Reach cannot mine across the floor")
	preload("res://tests/component_fixture.gd").mining_path(isolated.mining,"nodes",[destination],0)
	isolated.advance(1)
	check(isolated.automata.routes()[0].target == remote and isolated.automata.routes()[0].left > 0,"the remaining distant rock needs a new walk")
	check(isolated.mining.nodes()[remote] == 1000000,"retargeting itself deals no damage")
	var s = fixture()
	s.advance(7)
	check(s.automata.routes()[0].left > 0,"fixture is in transit")
	var codec := Save.new()
	var raw: String = codec.encode(s,100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty(),"a mid-walk save loads")
	if not loaded.is_empty():
		check(codec.encode(loaded.session,100)==raw,"destination, progress and RNG round-trip")
		for tick in range(1500):
			s.advance(1)
			loaded.session.advance(1)
		check(codec.encode(loaded.session,100)==codec.encode(s,100),"reload continues exactly, including later random choices")
	var walking = fixture()
	walking.advance(5)
	var route: Dictionary = walking.automata.routes()[0]
	var from := Swarm.route_point(route)
	preload("res://tests/component_fixture.gd").mining_path(walking.mining,"nodes",[route.target],0)
	walking.advance(1)
	var changed: Dictionary = walking.automata.routes()[0]
	check(changed.target != route.target and walking.mining.nodes()[changed.target]>0,"destroyed destination is replaced with a live rock")
	check(Vector2(changed.origin[0],changed.origin[1]).is_equal_approx(from),"retarget continues from mid-walk position")
	var view := Mine.new()
	view.size = Vector2(390,700)
	view.show_state(walking.mining.nodes(),walking.mining.node_health(),1)
	view.show_automata(walking.automata.worn(),walking.automata.targets(),walking.automata.swings(),walking.automata.routes())
	var start := view.automaton_position(0)
	view.route_elapsed = 0.05
	var next := view.automaton_position(0)
	check(start.distance_to(next)>0 and start.distance_to(next)<50,"the visible automaton takes a step rather than teleporting")
	view.reduced_motion = true
	check(view.automaton_position(0).is_equal_approx(next),"reduced motion retains essential travel")
	view.size = Vector2(1100,700)
	check(Rect2(Vector2.ZERO,view.size).has_point(view.automaton_position(0)),"resizing maps the route into the new layout")
	var Shapes := preload("res://art/shapes.gd")
	view.automata_worn.assign(["", "breaker", "hauler", "scholar", "tinker"])
	var figures: Array = range(5).map(view.crew_id)
	check(figures == ["automaton.plain","automaton.breaker","automaton.hauler","automaton.scholar","automaton.tinker"] and figures.all(Shapes.IDS.has),"the mine draws each automaton in the shell it wears")
	view.free()
	var old: Dictionary = JSON.parse_string(raw)
	old.automata.erase("work")
	var legacy: Dictionary = codec.decode(JSON.stringify(old))
	check(not legacy.is_empty() and legacy.session.automata.count()==1,"older saves keep owned automatons")
	for bad in [null,{}, {"floor":1,"rng":1,"routes":[{"target":999}]}, {"floor":1,"rng":1,"routes":"bad"}]:
		old.automata.work = bad
		check(not codec.decode(JSON.stringify(old)).is_empty(),"malformed optional movement data does not reject ownership")
	var whole = fixture()
	var parts = fixture()
	codec.catch_up(whole,0,120)
	var piece_codec := Save.new()
	var job := piece_codec.start_catch_up(parts,0,120)
	while not piece_codec.step_catch_up(parts,job,7):
		pass
	check(codec.encode(whole,120)==codec.encode(parts,120),"offline travel is identical in small and large chunks")
	_layers.call_deferred()

# The crew walk on their own layer: a step must not draw the still rocks again.
func _layers() -> void:
	var s = fixture()
	s.advance(5)
	var view := Mine.new()
	view.size = Vector2(390,700)
	root.add_child(view)
	view.set_process(false)
	view.show_state(s.mining.nodes(),s.mining.node_health(),1)
	view.show_automata(s.automata.worn(),s.automata.targets(),s.automata.swings(),s.automata.routes())
	for i in range(3):
		await process_frame
	var drawn := {"rocks": 0, "crew": 0}
	view.draw.connect(func(): drawn.rocks += 1)
	view.moving.draw.connect(func(): drawn.crew += 1)
	check(view.automaton_walking(0),"the fixture's automaton is walking")
	view._process(0.016)
	await process_frame
	await process_frame
	check(drawn.rocks == 0 and drawn.crew == 1,"a step draws the crew alone: %s" % drawn)
	var values: Array[float] = s.mining.nodes()
	values[view.shown()[0]] *= 0.5
	view.show_state(values,s.mining.node_health(),1)
	await process_frame
	await process_frame
	check(drawn.rocks == 1 and drawn.crew == 2,"a struck rock draws both layers: %s" % drawn)
	view._process(1.0)
	await process_frame
	await process_frame
	check(drawn.rocks == 2,"a shaken rock is drawn once more as it settles: %s" % drawn)
	view.free()
	for failure in failures:
		printerr(failure)
	print(JSON.stringify({"suite":"automata_walk","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
