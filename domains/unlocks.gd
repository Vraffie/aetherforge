extends RefCounted
# Which screens are open, and what opens each locked one. It is worked out from
# what the game already keeps, and a screen never locks again. Research, the
# Market and Veins open on the guardian ladder. The goals are placeholders.
const Reforge = preload("res://domains/prestige/reforge.gd")
const Research = preload("res://domains/research/research.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const MASTERY_GATES: int = 3
const TACTICS_WAVES: int = 10

static func _beat(index: int) -> String:
	return "Beat the %s on floor %d" % [Ladder.title(index), Guardians.floor_of(index)]

static func open(s, id: String) -> bool:
	match id:
		# Reforge resets the pickaxe and the deepest floor, so it counts too.
		"collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum": return s.ventures.screen_open(s, id)
		"challenges", "records": return s.guardians.beaten >= 1
		"mastery": return s.guardians.beaten >= MASTERY_GATES
		"tactics": return s.bastion.cleared_waves >= TACTICS_WAVES or not s.tactics.cards.is_empty() or not s.tactics.modules.is_empty()
		"automatons": return s.damage > 1 or s.reforges > 0 or s.automata.count > 0
		"skills": return s.chests.coffers_earned() > 0 or not s.skills.is_empty()
		"market", "research", "veins": return Ladder.has(s, id)
		"lodes": return s.lode_percent() > 0 or s.lodes.held > 0
		# Temper and Heirlooms also come from saves that predate the Reforge count.
		"reforge": return s.automation_unlocked or s.mining.deepest >= PrestigeBalance.gate_floor or s.reforges > 0 or s.temper > 0 or not s.heirlooms.is_empty()
	return true

# What the player still has to do, or "" for an open screen.
static func goal(s, id: String) -> String:
	if open(s, id):
		return ""
	match id:
		"market", "research", "veins": return Ladder.goal(s, id)
		"lodes": return "Research %s" % Research.find("lodes").title if Ladder.has(s, "research.lodes") else Ladder.goal(s, "research.lodes")
		"collections": return "Find a collectible by breaking rocks"
		"supplies": return "Beat the guardian on floor 3"
		"companions": return "Find a companion by breaking rocks"
		"exploration", "cultivation", "provisions": return "Beat the guardian on floor 6"
		"arcanum": return "Beat the guardian on floor 9"
		"challenges", "records": return _beat(0)
		"mastery": return _beat(MASTERY_GATES - 1)
		"tactics": return "Clear %d Bastion waves (%d/%d)" % [TACTICS_WAVES, s.bastion.cleared_waves, TACTICS_WAVES]
		"automatons": return "Upgrade your pickaxe"
		"skills": return "Break %d rocks (%d/%d)" % [s.chests.coffer_total(1), s.chests.rocks_broken, s.chests.coffer_total(1)]
		"reforge": return "Research automatic mining, or reach floor %d" % PrestigeBalance.gate_floor
	return ""
