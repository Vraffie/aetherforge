extends SceneTree
const Lit = preload("res://art/lit.gd")
const Palette = preload("res://art/palette.gd")
const Shapes = preload("res://art/shapes.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	var square := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	var values := Lit.shade(square)
	if values.size() != 4 or values[0] <= 0.0 or values[2] >= 0.0:
		failures.append("upper left should face the light and lower right away")
	var scaled := PackedVector2Array()
	for point in square:
		scaled.append(point * 40.0)
	if not is_equal_approx(Lit.shade(scaled)[0], values[0]):
		failures.append("shade depends on size")
	if Lit.shade(PackedVector2Array()).size() != 0:
		failures.append("empty polygon")
	var base := Color("#548c73")
	if Lit.tone(base, 1.0).get_luminance() <= base.get_luminance() or Lit.tone(base, -1.0).get_luminance() >= base.get_luminance():
		failures.append("tone direction")
	if Lit.tone(Color(1, 0, 0, 0.5), -1.0).a != 0.5:
		failures.append("alpha kept")
	for pair in [[Palette.TEAL, Palette.TEAL_DIM], [Palette.AMBER, Palette.AMBER_DIM], [Palette.VIOLET, Palette.VIOLET_DIM]]:
		if pair[0] == pair[1] or pair[1].get_luminance() >= pair[0].get_luminance():
			failures.append("dim colour must be darker than its base")
	for id in Shapes.IDS:
		for part in Shapes.parts(id, 3):
			if part.shade.size() != part.points.size():
				failures.append("shade size " + id)
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "lit_shading", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)
