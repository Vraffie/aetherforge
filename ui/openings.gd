extends RefCounted
# The words for what "Open all" gave. Takes the totals from the session's
# open_all and changes nothing.
const Materials = preload("res://content/materials.gd")
const Geodes = preload("res://domains/vault/geodes.gd")
const DropBalance = preload("res://content/balance/drops.gd")

static func many(count: int, word: String) -> String:
	return "%d %s%s" % [count, word, "" if count == 1 else "s"]

# "Opened 3 caches, 1 coffer and 2 geodes"
static func opened(total: Dictionary) -> String:
	var parts: Array[String] = []
	for kind in [["caches", "cache"], ["coffers", "coffer"], ["geodes", "geode"]]:
		if total[kind[0]] > 0:
			parts.append(many(total[kind[0]], kind[1]))
	if parts.size() < 2:
		return "Opened " + "".join(parts)
	var last: String = parts.pop_back()
	return "Opened %s and %s" % [", ".join(parts), last]

# Everything received, one line for each group, and what is still waiting.
static func summary(total: Dictionary, waiting: int) -> String:
	var lines: Array[String] = [opened(total) + "."]
	var got: Array[String] = []
	if total.ore > 0:
		got.append("%d %s ore" % [total.ore, Materials.ORES[total.tier]])
	if total.bars > 0:
		got.append("%d %s" % [total.bars, Materials.item_name(total.tier, total.bars)])
	if total.marks > 0:
		got.append(many(total.marks, "Mark"))
	if total.cogs > 0:
		got.append(many(total.cogs, "Cog"))
	if total.xp > 0:
		got.append("%d XP" % total.xp)
	if total.points > 0:
		got.append(many(total.points, "skill point"))
	if not got.is_empty():
		lines.append("Received: %s." % ", ".join(got))
	var sigils: Array[String] = []
	for sigil in total.sigils:
		sigils.append("%s rank %d" % [sigil.capitalize(), total.sigils[sigil]])
	if not sigils.is_empty():
		lines.append("Sigils: %s." % ", ".join(sigils))
	var grades: Array[String] = []
	for grade in range(total.grades.size()):
		if total.grades[grade] > 0:
			grades.append("%d %s" % [total.grades[grade], DropBalance.geode_grades[grade].title])
	if not grades.is_empty():
		lines.append("Geode grades: %s." % ", ".join(grades))
	if waiting > 0:
		lines.append("%d still waiting. Open all again for the rest." % waiting)
	return "\n".join(lines)
