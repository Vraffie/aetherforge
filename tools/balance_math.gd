extends RefCounted
## Turns the campaign lines of tools/pacing.gd into run lengths and verdicts.

const Targets = preload("res://content/balance/targets.gd")

## The campaign records among the lines of a pacing log. Other lines are skipped.
static func parse(text: String) -> Array:
	var records: Array = []
	for line in text.split("\n"):
		if not line.begins_with("{"):
			continue
		var record: Variant = JSON.parse_string(line)
		if record is Dictionary and record.has("policy") and record.has("cycles"):
			records.append(record)
	return records

## policy -> one entry per run: mean minutes, how many seeds got that far, how many
## of those reached the target floor, and each blocking cause's share of the time.
static func summarise(records: Array) -> Dictionary:
	var seeds := {}
	var sums := {}
	for record in records:
		var policy: String = record.policy
		seeds[policy] = seeds.get(policy, 0) + 1
		if not sums.has(policy):
			sums[policy] = []
		var runs: Array = sums[policy]
		for index in range(record.cycles.size()):
			var cycle: Dictionary = record.cycles[index]
			if index == runs.size():
				runs.append({"seconds": 0.0, "finished": 0, "reached": 0, "causes": {}})
			var run: Dictionary = runs[index]
			run.seconds += float(cycle.seconds)
			run.finished += 1
			if int(cycle.deepest) >= Targets.target_floor:
				run.reached += 1
			for cause in cycle.blocked_seconds:
				run.causes[cause] = run.causes.get(cause, 0.0) + float(cycle.blocked_seconds[cause])
	var result := {}
	for policy in sums:
		var rows: Array = []
		for run in sums[policy]:
			var shares := {}
			var held := 0.0
			for cause in run.causes:
				held += run.causes[cause]
			for cause in run.causes:
				shares[cause] = run.causes[cause] / maxf(held, 1.0)
			rows.append({"minutes": run.seconds / run.finished / 60.0, "seeds": seeds[policy], "finished": run.finished, "reached": run.reached, "shares": shares})
		result[policy] = rows
	return result

## "PASS", "OUT: reason" or "" when no target applies to this run.
static func verdict(policy: String, rows: Array, index: int) -> String:
	var run: Dictionary = rows[index]
	var judged_first: bool = index == 0 and policy in Targets.first_run_policies
	var judged_ratio: bool = index > 0 and policy in Targets.ratio_policies
	if not judged_first and not judged_ratio:
		return ""
	if run.reached < run.seeds:
		return "OUT: only %d of %d seeds reached floor %d" % [run.reached, run.seeds, Targets.target_floor]
	if judged_first:
		var inside: bool = run.minutes >= Targets.first_run_min and run.minutes <= Targets.first_run_max
		return "PASS" if inside else "OUT: wants %.0f-%.0f min" % [Targets.first_run_min, Targets.first_run_max]
	var ratio: float = run.minutes / rows[index - 1].minutes
	var fits: bool = ratio >= Targets.next_run_min and ratio <= Targets.next_run_max
	return "PASS" if fits else "OUT: wants %.2f-%.2f" % [Targets.next_run_min, Targets.next_run_max]

static func report(summary: Dictionary) -> String:
	var lines: Array[String] = []
	for policy in summary:
		var rows: Array = summary[policy]
		lines.append("## %s" % policy)
		lines.append("| Run | Minutes | Of the run before | Seeds at floor %d | Verdict | Time split |" % Targets.target_floor)
		lines.append("|---|---|---|---|---|---|")
		for index in range(rows.size()):
			var run: Dictionary = rows[index]
			var ratio: String = "-" if index == 0 else "%.2f" % (run.minutes / rows[index - 1].minutes)
			lines.append("| %d | %.1f | %s | %d/%d | %s | %s |" % [index + 1, run.minutes, ratio, run.reached, run.seeds, verdict(policy, rows, index), _split(run.shares)])
		lines.append("")
	return "\n".join(lines)

static func compare(before: Dictionary, after: Dictionary) -> String:
	var lines: Array[String] = []
	for policy in before:
		if not after.has(policy):
			continue
		lines.append("## %s" % policy)
		lines.append("| Run | Before, min | After, min | Change | Verdict after |")
		lines.append("|---|---|---|---|---|")
		for index in range(mini(before[policy].size(), after[policy].size())):
			var old: float = before[policy][index].minutes
			var new: float = after[policy][index].minutes
			lines.append("| %d | %.1f | %.1f | %+.0f%% | %s |" % [index + 1, old, new, (new / old - 1.0) * 100.0, verdict(policy, after[policy], index)])
		if before[policy].size() != after[policy].size():
			lines.append("Runs finished differ: %d before, %d after." % [before[policy].size(), after[policy].size()])
		lines.append("")
	return "\n".join(lines)

# The largest causes first.
static func _split(shares: Dictionary) -> String:
	var causes: Array = shares.keys()
	causes.sort_custom(func(a, b): return shares[a] > shares[b] if shares[a] != shares[b] else a < b)
	var parts: Array[String] = []
	for cause in causes:
		parts.append("%s %.0f%%" % [cause, shares[cause] * 100.0])
	return ", ".join(parts)
