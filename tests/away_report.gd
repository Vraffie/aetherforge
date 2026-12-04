extends SceneTree
# The "While you were away" report: it lists everything the time away added.
const Session = preload("res://domains/excavation_session.gd")
const AwayView = preload("res://ui/away_view.gd")
const World = preload("res://simulation/world.gd")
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
	_chronicle()
	var view := AwayView.new(total, lines)
	root.add_child(view)
	check(view.get_child_count() > 0, "the report builds")
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "away_report", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# Each absence is written to the Chronicle: time away, time credited, the
# efficiency and the main gains, within the log's line limit.
func _chronicle() -> void:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],100)
	var codec = preload("res://persistence/excavation_save.gd").new()
	var count: int = s.ventures.goals.state_view().runs.size()
	codec.catch_up(s, 1000, 1000 + 2 * 3600)
	var runs: Array = s.ventures.goals.state_view().runs
	check(runs.size() == count + 1, "one entry for one absence: %s" % str(runs))
	var line: String = runs[-1] if not runs.is_empty() else ""
	check(line.begins_with("Away 2h00, 1h30 credited at 75%: +"), "time away, credited and the efficiency: " + line)
	check(line.contains(" Marks") and line.length() <= World.AWAY_LINE_LIMIT, "the idle Marks, within the limit: " + line)
	var kept = codec.decode(codec.encode(s, 1)).session
	check(kept.ventures.goals.state_view().runs[-1] == line, "kept in the save")
	codec.catch_up(s, 1000 + 2 * 3600, 1000 + 2 * 3600 + 30)
	check(s.ventures.goals.state_view().runs.size() == count + 1, "half a minute away leaves no entry")
	var job: Dictionary = {"away": 16 * 3600, "seconds": 12 * 3600, "percent": 75}
	var big: Dictionary = {"ore": 1.25e6, "bars": 3400.0, "cogs": 340.0, "marks": 1.5e9, "deepest": 4.0}
	var long: String = World.away_line(job, {}, big)
	check(long.begins_with("Away 16h00, 12h00 credited at 75%: +1.2m ore, +3.4k bars, +340 Cogs"), long)
	check(long.length() <= World.AWAY_LINE_LIMIT and not long.ends_with(","), "gains that do not fit are left out whole: " + long)
	check(World.away_line(job, big, big) == "Away 16h00, 12h00 credited at 75%: nothing gained", "nothing gained")
	var Goals = preload("res://domains/ventures/goals.gd")
	var saved: String = World.away_line({"away": 80, "seconds": 45, "percent": 75}, big, big)
	var shown: String = Goals._latest([saved], "")
	check(shown == "Away 1 min, under 1 min credited at 75%: nothing gained", "a short absence is shown in minutes: " + shown)
	check(Goals._latest([long], "") == long, "hours are shown as saved")

