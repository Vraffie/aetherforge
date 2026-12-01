extends SceneTree
## The maths behind tools/balance.sh report, on made-up pacing lines.

const BalanceMath = preload("res://tools/balance_math.gd")
const Targets = preload("res://content/balance/targets.gd")

var failures: Array[String] = []

func same(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		failures.append("%s: got %s, want %s" % [what, got, want])

func record(policy: String, minutes: Array, deepest: int) -> String:
	var cycles: Array = []
	for value in minutes:
		cycles.append({"seconds": int(value * 60), "deepest": deepest, "blocked_seconds": {"rocks": 30, "guardian fight": 10}})
	return JSON.stringify({"policy": policy, "seed": 1, "cycles": cycles})

func _initialize() -> void:
	var full := Targets.target_floor
	var first: float = (Targets.first_run_min + Targets.first_run_max) / 2.0
	var ratio: float = (Targets.next_run_min + Targets.next_run_max) / 2.0
	var text := "\n".join(["engine banner", "{\"other\": 1}", record("handoff", [first - 1.0, (first - 1.0) * ratio], full), record("handoff", [first + 1.0, (first + 1.0) * ratio, 1.0], full), ""])
	var records := BalanceMath.parse(text)
	same(records.size(), 2, "other lines are skipped")
	var summary := BalanceMath.summarise(records)
	var rows: Array = summary.handoff
	same(rows.size(), 3, "runs")
	same(snappedf(rows[0].minutes, 0.1), snappedf(first, 0.1), "mean of the seeds")
	same(rows[2].finished, 1, "a seed that stopped early is not counted")
	same(snappedf(rows[0].shares["rocks"], 0.01), 0.75, "time split")
	same(BalanceMath.verdict("handoff", rows, 0), "PASS", "first run inside")
	same(BalanceMath.verdict("handoff", rows, 1), "PASS", "ratio inside")
	same(BalanceMath.verdict("handoff", rows, 2).begins_with("OUT: only 1 of 2"), true, "missing seed fails")
	var fast: Array = BalanceMath.summarise(BalanceMath.parse(record("handoff", [Targets.first_run_min / 2.0, Targets.first_run_min / 8.0], full))).handoff
	same(BalanceMath.verdict("handoff", fast, 0).begins_with("OUT: wants"), true, "first run too fast")
	same(BalanceMath.verdict("handoff", fast, 1).begins_with("OUT: wants"), true, "ratio too steep")
	var short: Array = BalanceMath.summarise(BalanceMath.parse(record("handoff", [first], full - 1))).handoff
	same(BalanceMath.verdict("handoff", short, 0).begins_with("OUT: only 0 of 1"), true, "a short run is not a pass")
	var tapping: Array = BalanceMath.summarise(BalanceMath.parse(record("active", [first, first / 10.0], full))).active
	same(BalanceMath.verdict("active", tapping, 1), "", "the tapping player's ratios are only reported")
	same(BalanceMath.report(summary).contains("## handoff"), true, "report")
	same(BalanceMath.compare(summary, summary).contains("+0%"), true, "comparison")
	print(JSON.stringify({"suite": "balance_report", "passed": failures.is_empty(), "failures": failures}))
	quit(0 if failures.is_empty() else 1)
