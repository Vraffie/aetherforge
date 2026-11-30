extends RefCounted
# Which screens are open, and what opens each locked one. It is worked out from
# what the game already keeps, so nothing is saved, and a screen never locks again.
# The goals follow the order of the guided start. They are placeholders.
const Reforge = preload("res://domains/prestige/reforge.gd")
const Research = preload("res://domains/research/research.gd")
const RESEARCH_FLOOR: int = 4 # The first floor of the second material.
const MARKET_FLOOR: int = 5
const VEINS_FLOOR: int = 4

static func open(s, id: String) -> bool:
	match id:
		# Reforge resets the pickaxe and the deepest floor, so it counts too.
		"automatons": return s.damage > 1 or s.reforges > 0 or s.automata.count > 0
		"skills": return s.chests.coffers_earned() > 0 or not s.skills.is_empty()
		"market": return s.best_floor() >= MARKET_FLOOR or s.reforges > 0
		"research": return s.best_floor() >= RESEARCH_FLOOR or s.reforges > 0
		"lodes": return s.lode_percent() > 0 or s.lodes.held > 0
		"veins": return s.best_floor() >= VEINS_FLOOR or s.reforges > 0
		# Temper and Heirlooms also come from saves that predate the Reforge count.
		"reforge": return s.automation_unlocked or s.mining.deepest >= Reforge.GATE_FLOOR or s.reforges > 0 or s.temper > 0 or not s.heirlooms.is_empty()
	return true

# What the player still has to do, or "" for an open screen.
static func goal(s, id: String) -> String:
	if open(s, id):
		return ""
	match id:
		"market": return "Reach floor %d" % MARKET_FLOOR
		"research": return "Reach floor %d" % RESEARCH_FLOOR
		"lodes": return "Research %s" % Research.find("lodes").title
		"veins": return "Reach floor %d" % VEINS_FLOOR
		"automatons": return "Upgrade your pickaxe"
		"skills": return "Break %d rocks (%d/%d)" % [s.chests.coffer_total(1), s.chests.rocks_broken, s.chests.coffer_total(1)]
		"reforge": return "Research automatic mining, or reach floor %d" % Reforge.GATE_FLOOR
	return ""
