extends SceneTree
const Pacing = preload("res://tools/region_pacing.gd")
const Gates = preload("res://content/region_gates.gd")

func _initialize() -> void:
	var f: Array[String] = []
	var hours := Pacing.hours_by_region()
	var total := Pacing.total_hours()
	if hours.size() != Gates.REGIONS.size():
		f.append("one figure per region")
	if total < Pacing.PLAN_LOW or total > Pacing.PLAN_HIGH:
		f.append("total %.0f hours is outside the plan %.0f to %.0f" % [total, Pacing.PLAN_LOW, Pacing.PLAN_HIGH])
	for r in range(1, hours.size()):
		if hours[r] < 5.0 or hours[r] > 80.0:
			f.append("region %d takes %.0f hours" % [r, hours[r]])
		var h := Pacing.region_hours(r)
		if h.ore <= 0.0 or h.bastion <= 0.0:
			f.append("empty share in region %d" % r)
	# Pressure only ever slows a region, and relief must help.
	for r in range(1, 9):
		var mean := Pacing.mean_haul(r)
		if mean <= 1.0 - Gates.REGIONS[r].pressure / 100.0 or mean >= 1.0:
			f.append("mean haul at %d" % r)
	# The walls before regions 2, 4 and 8 show as a visible step.
	for r in [2, 4, 8]:
		if Pacing.region_hours(r).wall <= 0.0:
			f.append("wall missing at %d" % r)
	var line := []
	for h in hours:
		line.append("%.0f" % h)
	print("hours by region: ", ", ".join(line), " total %.0f" % total)
	for line_text in f.slice(0, 10):
		print(line_text)
	print(JSON.stringify({"suite": "region_pacing", "passed": f.is_empty()}))
	quit(0 if f.is_empty() else 1)
