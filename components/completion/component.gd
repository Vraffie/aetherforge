extends RefCounted
## Derived projection only: no persistent stocks, time steps or mutable cache.
const Content=preload("res://content/completion.gd")
const Grid=Content.Grid
const Guardians=Content.Guardians
const Upgrades=Content.Upgrades
const Research=Content.Research
const SkillTree=Content.SkillTree
const Swarm=Content.Swarm
const AutomataBalance=Content.AutomataBalance
const Bastion=Content.Bastion
const Heirlooms=Content.Heirlooms
const Bench=Content.Bench
const Goals=Content.Goals
const Venture=Content.Venture
const DropBalance=Content.DropBalance
const PrestigeBalance=Content.PrestigeBalance
const WORKSHOP=Content.WORKSHOP
func areas(facts:Dictionary={}) -> Array[Dictionary]:
	var progress:Dictionary=facts.get("goals",{})
	var out: Array[Dictionary] = []
	Content._area(out, "floors", "Deepest floor", facts.get("best_floor",0), Grid.MAX_FLOOR)
	Content._area(out, "guardians", "Guardians beaten", facts.get("guardians",0), Guardians.COUNT)
	Content._area(out, "research", "Research finished", facts.get("research",0), Research.PROJECTS.size())
	Content._area(out, "skills", "Skills learned", facts.get("skills",0), SkillTree.SKILLS.size())
	var workshop := 0
	var workshop_top := 0
	for id in WORKSHOP:
		# The deepest floor sets how far these can go, so count to that limit.
		var top := Upgrades.cap(id, Grid.MAX_FLOOR, SkillTree.PATTERNS_LEVELS)
		workshop_top += top
		workshop += mini(facts.get("workshop",{}).get(id, 0), top)
	Content._area(out, "workshop", "Workshop levels", workshop, workshop_top)
	var crew: int = facts.get("automata",{}).get("count",0) + facts.get("automata",{}).get("power",0) + facts.get("automata",{}).get("speed",0) + facts.get("automata",{}).get("reach",0) + facts.get("automata",{}).get("shells",0)
	var crew_top: int = Swarm.MAX_COUNT + Swarm.SHELLS.size()
	for id in AutomataBalance.tracks:
		crew_top += AutomataBalance.tracks[id].max
	Content._area(out, "automatons", "Automatons, upgrades and shells", crew, crew_top)
	Content._area(out, "lode", "Lode upgrades", Content._levels(facts.get("lode",{}), DropBalance.lode_upgrades), Content._tops(DropBalance.lode_upgrades))
	Content._area(out, "bastion", "Bastion tiers open", facts.get("bastion",0), Content.bastion_tiers)
	Content._area(out, "heirlooms", "Heirloom levels", Content._levels(facts.get("heirlooms",{}), PrestigeBalance.heirlooms), Content._tops(PrestigeBalance.heirlooms))
	Content._area(out, "great", "Great Heirloom levels", Content._levels(facts.get("great",{}), PrestigeBalance.great_heirlooms), Content._tops(PrestigeBalance.great_heirlooms))
	Content._area(out, "bench", "Bench levels", Content._levels(facts.get("bench",{}), PrestigeBalance.bench), Content._tops(PrestigeBalance.bench))
	var found := 0
	var items := 0
	var topped := 0
	var tops := 0
	for group in Venture.GROUPS:
		for entry in group.items:
			items += 1
			found += int(facts.get("finds",{}).get(entry.id,0) > 0)
			if entry.max > 0: # An item without a top level cannot be finished.
				tops += 1
				topped += int(facts.get("finds",{}).get(entry.id,0) >= entry.max)
	Content._area(out, "finds", "Collectibles found", found, items)
	Content._area(out, "finds_top", "Collectibles at top level", topped, tops)
	Content._area(out, "trials", "Trials passed", progress.get("passed",0), Goals.TRIALS.size())
	var mastered := 0
	var all_steps := 0
	for track in Goals.MASTERY:
		mastered += progress.get("steps",{}).get(track.id, 0)
		all_steps += track.steps.size()
	Content._area(out, "mastery", "Mastery steps", mastered, all_steps)
	Content._area(out, "achievements", "Achievements", progress.get("feats",0), Goals.ACHIEVEMENTS.size())
	Content._area(out, "seasons", "Season rewards", progress.get("honours",0), Goals.SEASONS.size())
	return out

func percent(facts:Dictionary={})->int:return Content.tenths(areas(facts))
func encode()->Dictionary:return {}
func restore(_saved:Variant)->bool:return true
func unlocked()->bool:return true
func reforge_policy()->String:return "derived-from-kept"
