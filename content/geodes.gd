extends RefCounted
## Original reward categories and displayed odds; no owner dependency.
const DropBalance=preload("res://content/balance/drops.gd")
const Chance=preload("res://core/chance.gd")
const ID: String="geodes"
const SAVE_KEY: String="geodes"
const KINDS: Array[String]=["bars","cogs","xp"]
static func long_run_percents() -> Array[float]:
	var best: Dictionary = DropBalance.geode_grades[-1]
	var best_share := 1.0 / Chance.average_wait(best.percent, DropBalance.geode_best_limit)
	var out: Array[float] = []
	for index in range(DropBalance.geode_grades.size() - 1):
		out.append((1.0 - best_share) * DropBalance.geode_grades[index].percent / (100 - best.percent) * 100.0)
	out.append(best_share * 100.0)
	return out
