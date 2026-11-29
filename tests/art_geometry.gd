extends SceneTree
const Shapes = preload("res://art/shapes.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	for id in Shapes.IDS:
		for variant in range(0, 1020, 17):
			var parts: Array = Shapes.parts(id, variant)
			if parts.is_empty():
				failures.append("missing " + id)
			for part in parts:
				if part.points.size() < 3 or Geometry2D.triangulate_polygon(part.points).is_empty():
					failures.append("bad polygon %s %d" % [id, variant])
				for point in part.points:
					if not point.is_finite() or point.length() > 1.2:
						failures.append("out of bounds %s %d" % [id, variant])
	if not Shapes.parts("no.such.art").is_empty():
		failures.append("unknown id produced art")
	var first: PackedVector2Array = Shapes.parts("ore.rock", 5)[0].points.duplicate()
	Shapes._cache.clear()
	seed(12345)
	if Shapes.parts("ore.rock", 5)[0].points != first:
		failures.append("not deterministic")
	if Shapes.parts("ore.rock", 6)[0].points == first:
		failures.append("variants identical")
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "art_geometry", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)
