extends SceneTree
const Gates = preload("res://content/region_gates.gd")
const EffigyArt = preload("res://art/effigy_art.gd")
const Effigies = preload("res://content/region_effigies.gd")

func _initialize() -> void:
	var f: Array[String] = []
	# Regions tile floors 1 to 250 with no gap, and the Hollow has no Pressure.
	var next := 1
	for r in range(Gates.REGIONS.size()):
		var region: Dictionary = Gates.REGIONS[r]
		if region.first != next or region.last < region.first:
			f.append("region range %s" % region.key)
		next = region.last + 1
		if r > 0 and region.pressure <= Gates.REGIONS[r - 1].pressure:
			f.append("pressure should rise at %s" % region.key)
		if r > 1 and region.tier != Gates.REGIONS[r - 1].tier + 1:
			f.append("tier steps at %s" % region.key)
	if next != Gates.LAST_FLOOR + 1 or Gates.REGIONS[0].pressure != 0:
		f.append("regions end at %d" % (next - 1))
	# Effigies and Colossi: one pair per region, strength rising, and never a gate.
	if Gates.MARKS.size() != Gates.REGIONS.size():
		f.append("one effigy and colossus per region")
	for i in range(Gates.MARKS.size()):
		var m: Dictionary = Gates.MARKS[i]
		if m.region != i or m.colossus_percent <= m.effigy_percent:
			f.append("marks at region %d" % i)
		if i > 0 and (m.effigy_percent <= Gates.MARKS[i - 1].effigy_percent or m.colossus_percent <= Gates.MARKS[i - 1].colossus_percent):
			f.append("marks should rise at region %d" % i)
	for w in Gates.WORKS:
		if "effigy" in w.text.to_lower() or "colossus" in w.text.to_lower():
			f.append("a Work must not ask for effigies or colossi: %s" % w.key)
	if Gates.EFFIGY_KINDS.size() != 9 or Gates.EFFIGY_TIERS.size() != 3:
		f.append("nine effigies in three tiers")
	if Gates.effigies_open(3, 2) or not Gates.effigies_open(3, 3) or Gates.effigy_percent(1, 2) != 180:
		f.append("effigy world gate or percent")
	if Gates.effigy_count(0) != 9 or Gates.effigy_count(1) != 6 or Gates.effigy_count(8) != 6:
		f.append("effigy counts per world")
	for w in Gates.WORLD_EFFIGIES:
		if w.region < 1 or w.region > 8:
			f.append("world effigy region %s" % w.key)
	if Gates.effigy_cost(1, 1, 0) <= Gates.effigy_cost(1, 0, 8) or Gates.effigy_cost(1, 2, 0) <= Gates.effigy_cost(1, 1, 8):
		f.append("effigy costs rise by tier")
	for r in range(Gates.REGIONS.size()):
		if Gates.colossus_cost(r) <= Gates.effigy_cost(r, 2, Gates.effigy_count(r) - 1):
			f.append("colossus costs more than any one effigy step %d" % r)
		if r > 0 and Gates.colossus_cost(r) <= Gates.colossus_cost(r - 1):
			f.append("colossus cost rises by world %d" % r)
	var names := {}
	for r in range(Gates.REGIONS.size()):
		var list := Effigies.effigies(r)
		if list.size() != Gates.effigy_count(r):
			f.append("effigy list size at region %d" % r)
		for i in range(list.size()):
			if names.has(list[i].name):
				f.append("duplicate effigy name %s" % list[i].name)
			names[list[i].name] = true
			if Effigies.effects(r, i, 0).size() != 2 or Effigies.effects(r, i, 1).size() != 2 or Effigies.effects(r, i, 2).size() != 3:
				f.append("effigy effects %s" % list[i].name)
	# Art: within a region no two Effigies have the same shape, and each tier changes the build.
	var shown: Array = []
	for r in range(Gates.REGIONS.size()):
		var seen := {}
		for e in Effigies.effigies(r):
			shown.append(e.key)
			var outline := []
			for part in EffigyArt.parts(e.key, r, 0):
				outline.append(part.points)
			var look := str(outline).hash()
			if seen.has(look):
				f.append("two effigies look alike: %s and %s" % [e.key, seen[look]])
			seen[look] = e.key
			var cast := EffigyArt.parts(e.key, r, 0).size()
			var tempered := EffigyArt.parts(e.key, r, 1).size()
			if cast == 0 or tempered <= cast or EffigyArt.parts(e.key, r, 2).size() <= tempered:
				f.append("effigy art tiers %s" % e.key)
	if shown.size() != EffigyArt.order().size():
		f.append("art keys differ from the shown effigies")
	var colossus_seen := {}
	for r in range(Gates.REGIONS.size()):
		if EffigyArt.colossus_parts(r).is_empty():
			f.append("colossus art %d" % r)
		var shapes := []
		for part in EffigyArt.colossus_parts(r):
			shapes.append(part.points)
		var sig := str(shapes).hash()
		if colossus_seen.has(sig):
			f.append("colossus art %d repeats another" % r)
		colossus_seen[sig] = true
	for w in Gates.WORLD_EFFIGIES:
		if not Effigies.WORLD_EXTRAS.has(w.key):
			f.append("world effigy extras %s" % w.key)
	# Guardians 10 to 82: every one has a reward, floors in order, relief adds to four quarters.
	var floors := 0
	for g in range(10, 83):
		var e := Gates.reward(g)
		if e.is_empty() or e.gives == "" or e.floor <= floors or e.floor > Gates.LAST_FLOOR:
			f.append("reward at guardian %d" % g)
			continue
		floors = e.floor
	for g in range(0, 10):
		if not Gates.reward(g).is_empty():
			f.append("hollow guardian %d belongs to the ladder" % g)
	if not Gates.reward(83).is_empty():
		f.append("no reward past floor 250")
	if Gates.reward(82).main != "keystone" or Gates.reward(80).main != "system":
		f.append("last forge roles")
	for r in range(1, 8):
		if Gates.quarters_off(r, r * 10 + 10) != Gates.QUARTERS:
			f.append("quarters off at region %d" % r)
		if Gates.pressure_percent(r, r * 10) != float(Gates.REGIONS[r].pressure):
			f.append("pressure on entry %d" % r)
		if Gates.pressure_percent(r, r * 10 + 10) != 0.0:
			f.append("pressure left at %d" % r)
		var main_count := {}
		for g in range(r * 10, r * 10 + 10):
			var m: String = Gates.reward(g).main
			main_count[m] = int(main_count.get(m, 0)) + 1
		if main_count.get("relief", 0) != 3 or main_count.get("keystone", 0) != 1:
			f.append("roles of region %d" % r)
		for key in ["system", "slot", "choice", "ward", "bridge", "cap", "hazard"]:
			if str(Gates.REGIONS[r][key]) == "":
				f.append("%s missing in region %d" % [key, r])
	# Works: eight per region, unique ids, two that send the player back.
	var ids := {}
	for r in range(1, Gates.REGIONS.size()):
		var w := Gates.works(r)
		var back := 0
		if w.size() != 8:
			f.append("works count in %d" % r)
		for e in w:
			if ids.has(e.id) or e.text == "":
				f.append("work %s" % e.id)
			ids[e.id] = true
			if e.key.begins_with("return"):
				back += 1
		if back != 2:
			f.append("returns in %d" % r)
	# Numbers grow into the trillions by the Origin region and read cleanly.
	if Gates.ore_scale(1) != 1000.0 or Gates.ore_scale(7) < 1.0e10 or Gates.ore_scale(8) * 7.0 < 1.0e12:
		f.append("ore scale")
	if Gates.short_number(2500000.0) != "2.5 million" or Gates.short_number(950.0) != "950" or Gates.short_number(3.0e12) != "3.0 trillion":
		f.append("short numbers")
	# Seal: each of the three needs holds the door shut.
	var r := 1
	var rec: Dictionary = Gates.REGIONS[r]
	if not Gates.seal_ready(r, 20, 6, rec.tier, rec.wave):
		f.append("seal should open")
	if Gates.seal_ready(r, 19, 6, rec.tier, rec.wave) or Gates.seal_ready(r, 20, 5, rec.tier, rec.wave) or Gates.seal_ready(r, 20, 6, rec.tier, rec.wave - 1):
		f.append("seal opened early")
	if Gates.seal_needs(r, 0, 0, 1, 1).size() != 3 or not Gates.seal_needs(r, 20, 8, 9, 1).is_empty():
		f.append("seal needs")
	# Boons: slots grow with depth; each subtheme offers three at its tier.
	if Gates.boon_slots(1) != 1 or Gates.boon_slots(250) != 9 or Gates.boon_slots(31) != 2:
		f.append("boon slots")
	if Gates.SUBTHEMES.size() != 50:
		f.append("subthemes %d" % Gates.SUBTHEMES.size())
	var seen := {}
	var first := 1
	for i in range(Gates.SUBTHEMES.size()):
		var sub: Dictionary = Gates.SUBTHEMES[i]
		if sub.first != first or sub.region != Gates.region_index_of_floor(sub.first):
			f.append("subtheme %s range" % sub.key)
		first = sub.last + 1
		var o := Gates.offers(i)
		if o.size() != 3:
			f.append("offers at %s: %d" % [sub.key, o.size()])
		for b in o:
			if seen.has(b.id) or b.amount <= 0:
				f.append("boon %s" % b.id)
			seen[b.id] = true
	if first != Gates.LAST_FLOOR + 1:
		f.append("subthemes end at %d" % (first - 1))
	# Hump: deep half only, never in the Hollow.
	if Gates.is_deep(15) or Gates.is_deep(45) or not Gates.is_deep(46) or Gates.is_deep(30) or not Gates.is_deep(60):
		f.append("deep floors")
	for line in f.slice(0, 10):
		print(line)
	print(JSON.stringify({"suite": "region_gates", "passed": f.is_empty()}))
	quit(0 if f.is_empty() else 1)
