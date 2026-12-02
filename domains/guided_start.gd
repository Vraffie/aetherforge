extends RefCounted
# Approximate active-play windows. Steps advance on progress, never on a timer.
const DropBalance = preload("res://content/balance/drops.gd")
enum { ORE, BAR, PICK, HELPER, WAVE, CACHE, DRILL, PREVIEW, DONE }
const TITLES := ["Mine five ore", "Refine a bar", "Upgrade your pickaxe", "Claim a mining helper", "Defend the forge", "Open a Salvage Cache", "Research automatic mining", "Plan your first Reforge"]
const MINUTES := ["0–1", "1–2", "2–3", "3–4", "4–6", "6–8", "8–13", "13–15"]
var step: int = ORE
var paused: bool = false

func destination(s) -> String:
	match step:
		HELPER: return "Automatons"
		WAVE: return "Bastion"
		DRILL: return "Excavation" if s.bastion.marks >= 10 or s.automation_unlocked else "Bastion"
		PREVIEW: return "Reforge"
	return "Excavation"

func instruction(s) -> String:
	match step:
		ORE: return "Hold a rock until it breaks, then move to the next. Rocks broken: %d/5." % mini(5, s.chests.count("rocks"))
		BAR: return "In Excavation, open Tools and tap Refine all, or use the Forge. Five Cinderite ore make one bar in three seconds."
		PICK: return "Under Upgrades, buy Pickaxe for one Cinderite bar. Each hit now does more damage."
		HELPER: return "Claim your free automaton. It keeps mining while you defend the forge."
		WAVE: return "Start a tier 1 run and survive wave 1. Cleared waves pay Marks. The run continues when you change tabs."
		CACHE: return "Break %d rocks in total, then open Excavation → Finds → Salvage Cache to collect the supplies. Rocks: %d/%d." % [DropBalance.cache_rocks, mini(DropBalance.cache_rocks, s.chests.count("rocks")), DropBalance.cache_rocks]
		DRILL:
			if s.automation_unlocked:
				return "Switch on Auto mine in the Excavation Tools drawer to start the automatic pickaxe."
			if s.bastion.marks >= 10:
				return "In Excavation → Tools, spend 10 Marks on Automatic mining, then switch on Auto mine."
			return "Earn 10 Marks from cleared waves. Start another run if the core falls. Save your Marks for mining research (%d/10)." % s.bastion.marks
		PREVIEW: return "Read what Reforge resets and keeps. At player level %d your first Temper can buy the Founder’s Maul. Finish the guide whenever you’re ready." % preload("res://content/balance/prestige.gd").gate_level
	return ""

func _met(s) -> bool:
	match step:
		ORE: return s.chests.count("rocks") >= 5
		BAR: return s.refinery.stock[0] > 0 or s.damage > 1
		PICK: return s.damage > 1
		HELPER: return s.automata.count > 0
		WAVE: return s.bastion.best[0] >= 1
		CACHE: return s.chests.count("caches") > 0
		DRILL: return s.automation_unlocked and s.auto_enabled
	return false

func update(s) -> bool:
	var before := step
	while not paused and _met(s):
		step += 1
	return before != step
