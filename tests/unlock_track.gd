extends SceneTree
const Track = preload("res://content/unlock_track.gd")
const Guardians = preload("res://content/guardians.gd")
const Ladder = preload("res://content/ladder.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	# Permanent: guardians 11 to 83, one each, in floor order, none past floor 250.
	if Track.PERMANENT.size() != 73:
		failures.append("permanent count %d" % Track.PERMANENT.size())
	var ids: Dictionary = {}
	for i in range(Track.PERMANENT.size()):
		var entry: Dictionary = Track.PERMANENT[i]
		if entry.guardian != Ladder.RUNGS.size() + i:
			failures.append("guardian order at %d" % i)
		if entry.floor != Guardians.floor_of(entry.guardian) or entry.floor > Track.LAST_FLOOR:
			failures.append("floor of %s" % entry.id)
		if not Track.KINDS.has(entry.kind) or entry.amount <= 0 or entry.title == "" or entry.text == "":
			failures.append("fields of %s" % entry.id)
		if ids.has(entry.id) or Ladder.rung_of(entry.id) > 0:
			failures.append("duplicate id %s" % entry.id)
		ids[entry.id] = true
	if Track.PERMANENT[-1].floor != 249 or Track.PERMANENT[-1].kind != "keystone":
		failures.append("the last guardian should hold a keystone")
	# Temporary: one boon per subtheme, covering floors 1 to 250 with no gap.
	var next := 1
	var last_amount := {}
	for boon in Track.BOONS:
		if boon.first != next or boon.last < boon.first or boon.last > Track.LAST_FLOOR:
			failures.append("subtheme range %s" % boon.id)
		next = boon.last + 1
		if ids.has(boon.id) or ids.has(boon.backdrop):
			failures.append("duplicate %s" % boon.id)
		ids[boon.id] = true
		ids[boon.backdrop] = true
		if boon.amount <= 0 or boon.title == "":
			failures.append("fields of %s" % boon.id)
		if last_amount.get(boon.region, 0) >= boon.amount and boon.region == last_amount.get("r", -1):
			failures.append("boons should grow inside a region: %s" % boon.id)
		last_amount[boon.region] = boon.amount
		last_amount["r"] = boon.region
	if next != Track.LAST_FLOOR + 1 or Track.BOONS.size() != 50:
		failures.append("subthemes end at %d with %d boons" % [next - 1, Track.BOONS.size()])
	# Regions tile the floors; the helpers agree with the tables.
	var from := 1
	for region in Track.REGIONS:
		if region.first != from:
			failures.append("region gap at %s" % region.name)
		from = region.last + 1
	if from != Track.LAST_FLOOR + 1:
		failures.append("regions end early")
	if Track.boon_slots(1) != 1 or Track.boon_slots(250) != 9 or Track.boons_open(250).size() != 50 or Track.boons_open(0).size() != 0:
		failures.append("boon helpers")
	if Track.permanent_after(10).size() != 0 or Track.permanent_after(83).size() != 73:
		failures.append("permanent_after")
	if Track.guardian_for("forge.region_keystone") != 82 or Track.guardian_for("nope") != -1:
		failures.append("guardian_for")
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "unlock_track", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)
