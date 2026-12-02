extends RefCounted
# Which screens are open, and what opens each locked one. It is worked out from
# what the game already keeps, and a screen never locks again. Research, the
# Market and Veins open on the guardian ladder. The goals are placeholders. The
# numbers are in content/balance/unlocks.gd.
const Reforge = preload("res://domains/prestige/reforge.gd")
const Research = preload("res://domains/research/research.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const UnlocksBalance = preload("res://content/balance/unlocks.gd")

static func _beat(index: int) -> String:
	var name: String = Ladder.title(index) if index < Ladder.RUNGS.size() else "guardian"
	return "Beat the %s on floor %d" % [name, Guardians.floor_of(index)]

# The goal of a screen that opens by depth. A floor just past a guardian is
# reached by beating it.
static func _depth(screen: String) -> String:
	var floor_number: int = UnlocksBalance.screen_floors[screen]
	var gate := floor_number - 1
	if gate > 0 and gate % Guardians.floor_of(0) == 0:
		return "Beat the guardian on floor %d" % gate
	return "Reach floor %d" % floor_number

static func open(s, id: String) -> bool:
	match id:
		# Reforge resets the pickaxe and the deepest floor, so it counts too.
		"collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum": return s.ventures.screen_open(s, id)
		"challenges", "records": return s.guardians.beaten >= UnlocksBalance.challenge_guardians
		"mastery": return s.guardians.beaten >= UnlocksBalance.mastery_guardians
		"tactics": return s.bastion.cleared_waves >= UnlocksBalance.tactics_waves or not s.tactics.cards.is_empty() or not s.tactics.modules.is_empty()
		"automatons": return s.damage > 1 or s.reforges > 0 or s.automata.count > 0
		"skills": return s.chests.coffers_earned() > 0 or not s.skills.is_empty()
		"veins": return s.veins.unlocked(Ladder.has(s,id))
		"market", "research": return Ladder.has(s, id)
		"lodes": return s.lodes.unlocked(s.lode_percent())
		# Temper and Heirlooms also come from saves that predate the Reforge count.
		"reforge": return s.automation_unlocked or s.player_level() >= PrestigeBalance.gate_level or s.best_level() >= PrestigeBalance.gate_level or s.best_floor() >= UnlocksBalance.LEGACY_REFORGE_SCREEN_FLOOR or s.reforges > 0 or s.temper > 0 or not s.heirlooms.is_empty()
	return true

# What the player still has to do, or "" for an open screen.
static func goal(s, id: String) -> String:
	if open(s, id):
		return ""
	match id:
		"market", "research", "veins": return Ladder.goal(s, id)
		"lodes": return "Research %s" % Research.find("lodes").title if Ladder.has(s, "research.lodes") else Ladder.goal(s, "research.lodes")
		"collections": return "Find a collectible by breaking rocks"
		"supplies", "exploration", "cultivation", "provisions", "arcanum": return _depth(id)
		"companions": return "Find a companion by breaking rocks"
		"challenges", "records": return _beat(UnlocksBalance.challenge_guardians - 1)
		"mastery": return _beat(UnlocksBalance.mastery_guardians - 1)
		"tactics": return "Clear %d Bastion waves (%d/%d)" % [UnlocksBalance.tactics_waves, s.bastion.cleared_waves, UnlocksBalance.tactics_waves]
		"automatons": return "Upgrade your pickaxe"
		"skills": return "Break %d rocks (%d/%d)" % [s.chests.coffer_total(1), s.chests.count("rocks"), s.chests.coffer_total(1)]
		"reforge": return "Research automatic mining, or reach player level %d" % PrestigeBalance.gate_level
	return ""
