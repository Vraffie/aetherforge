extends SceneTree
## Every ore has a distinct geometric identity, independently of colour.
const Shapes = preload("res://art/shapes.gd")
const Materials = preload("res://content/materials.gd")
var failures: Array[String] = []

func _check(ok: bool, words: String) -> void:
	if not ok:
		failures.append(words)

func _signature(parts: Array) -> String:
	var polygons: Array = []
	for part in parts:
		polygons.append(Array(part.points))
	return var_to_str(polygons)

func _geometry(id: String, parts: Array) -> void:
	_check(not parts.is_empty(),id+" has artwork")
	for part in parts:
		_check(not Geometry2D.triangulate_polygon(part.points).is_empty(),id+" triangulates")
		for point in part.points:
			_check(point.is_finite() and point.length()<=1.2,id+" fits its hit target")

func _initialize() -> void:
	var silhouettes := {}
	for tier in range(Materials.ORES.size()):
		var id: String = Shapes.OreShapes.id_for(tier)
		_check(id in Shapes.IDS,id+" is registered")
		for variant in range(20):
			var parts := Shapes.parts(id,variant)
			_geometry(id,parts)
			var outline := var_to_str(parts[0].points)
			if variant==0:
				_check(not silhouettes.has(outline),id+" has its own silhouette")
				silhouettes[outline] = id
			else:
				_check(parts[0].fill==Shapes.parts(id,0)[0].fill,id+" keeps its stone between specimens")
				_check(outline!=var_to_str(Shapes.parts(id,variant-1)[0].points),id+" neighbouring specimens differ in shape")
		var forms := {}
		for variant in range(20):
			forms[var_to_str(Shapes.parts(id,variant)[0].points)] = true
		_check(forms.size()==Shapes.OreShapes.FORMS.size()+1,id+" takes every shape")
		# Two specimens in the same shape of stone still lay their mineral differently.
		var again := Shapes.OreShapes.FORMS.size()+2
		_check(var_to_str(Shapes.parts(id,1)[0].points)==var_to_str(Shapes.parts(id,again)[0].points),id+" repeats its stone shapes")
		_check(Shapes.parts(id,1)[4].points!=Shapes.parts(id,again)[4].points,id+" lays its mineral differently in a repeated stone")
	# Exercise many identities past ten, without adding fictional game materials.
	var studies := {}
	for i in range(256):
		var id := "ore.study.material-%03d" % i
		var parts := Shapes.parts(id)
		_geometry(id,parts)
		var signature := _signature(parts)
		_check(not studies.has(signature),id+" does not recycle another ore's geometry")
		studies[signature] = true
		var silhouette := var_to_str(parts[0].points)
		_check(not silhouettes.has(silhouette),id+" has a distinct outline beyond the first ten")
		silhouettes[silhouette] = id
	var before := _signature(Shapes.parts("ore.study.material-211"))
	Shapes._cache.clear()
	seed(123456)
	_check(before==_signature(Shapes.parts("ore.study.material-211")),"identity does not depend on cache or gameplay RNG")
	var mine = load("res://art/workshop_mine.gd").new()
	mine.size = Vector2(390,700)
	var hp: Array[float] = []
	hp.resize(20)
	hp.fill(50.0)
	for floor_number in range(1,31):
		mine.show_state(hp,50.0,floor_number)
		for i in range(20):
			hp.fill(50.0)
			if i >= 10:
				for k in range(10):
					hp[k] = 0.0
			mine.show_state(hp,50.0,floor_number)
			_check(mine.rock_at(mine.rock_position(i))==i,"ore art preserves mining hit targets on floor %d" % floor_number)
	mine.free()
	for failure in failures.slice(0,20):
		printerr(failure)
	print(JSON.stringify({"suite":"ore_art","passed":failures.is_empty(),"failures":failures.size(),"materials":Materials.ORES.size(),"additional_identities":studies.size()}))
	quit(0 if failures.is_empty() else 1)
