extends SceneTree
# The "While you were away" report: it lists everything the time away added.
const Session = preload("res://domains/excavation_session.gd")
const AwayView = preload("res://ui/away_view.gd")
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],100)
	var before: Dictionary = AwayView.snapshot(s)
	check(AwayView.gains(before, before).is_empty(), "nothing changed, nothing listed")
	var codec = preload("res://persistence/excavation_save.gd").new()
	codec.catch_up(s, 1000, 1000 + 3600)
	var lines: Array[String] = AwayView.gains(before, AwayView.snapshot(s))
	check(lines.any(func(line): return line.ends_with("Marks")), "idle Marks are listed: %s" % str(lines))
	check(lines.any(func(line): return line.ends_with("ore")) or lines.any(func(line): return line.ends_with("Rocks broken")) or lines.size() >= 1, "the list is not empty")
	for line in lines:
		check(line.begins_with("+"), "each line is a gain: " + line)
	var worse: Dictionary = AwayView.snapshot(s)
	worse["Gold"] = int(worse["Gold"]) - 5
	check(not AwayView.gains(AwayView.snapshot(s), worse).any(func(line): return line.ends_with("Gold")), "a loss is not listed")
	var total: Dictionary = AwayView.add_job({}, {"away": 20 * 3600, "counted": 16 * 3600, "seconds": 12 * 3600, "percent": 75})
	check(AwayView.describe(total) == "20 h 00 min away, 12 h 00 min credited (75% of the first 16 h 00 min).", "the cap is named: " + AwayView.describe(total))
	check(AwayView.describe(AwayView.add_job({}, {"away": 3600, "counted": 3600, "seconds": 2700, "percent": 75})) == "1 h 00 min away, 0 h 45 min credited (75%).", "time away and credited")
	var view := AwayView.new(total, lines)
	root.add_child(view)
	check(view.get_child_count() > 0, "the report builds")
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "away_report", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)
