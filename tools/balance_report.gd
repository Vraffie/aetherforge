extends SceneTree
## godot --headless --path . --script res://tools/balance_report.gd -- <runs> [<runs after>]
## One pacing log gives a report against content/balance/targets.gd; two give a comparison.

const BalanceMath = preload("res://tools/balance_math.gd")

func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	var summaries: Array = []
	for path in paths:
		var records := BalanceMath.parse(FileAccess.get_file_as_string(path))
		if records.is_empty():
			printerr("no pacing records in " + path)
			quit(1)
			return
		summaries.append(BalanceMath.summarise(records))
	if summaries.size() == 1:
		print(BalanceMath.report(summaries[0]))
	elif summaries.size() == 2:
		print(BalanceMath.compare(summaries[0], summaries[1]))
	else:
		printerr("give one pacing log, or two to compare")
		quit(1)
		return
	quit()
