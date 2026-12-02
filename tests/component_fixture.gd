extends RefCounted
## Fixture-only owner setup through its serializer, never a production setter.
static func statistics(session, key: String, value: Variant) -> void:
	var saved: Dictionary=session.stats.encode()
	saved[key]=str(value) if key in ["ore","bars","cogs","marks","temper","best_temper","fastest"] else value
	session.stats.restore(saved,session.reforges)

static func chests(session, key: String, value: int) -> void:
	var saved: Dictionary=session.chests.encode()
	saved[key]=value if key=="coffers" else str(value)
	assert(session.chests.restore(saved),"invalid Chests fixture")

static func geodes(owner, updates: Dictionary) -> void:
	var saved: Dictionary=owner.encode()
	for key in updates:
		saved[key]=str(updates[key]) if key in ["rolls","found","opened"] else updates[key]
	# Some original opening-only fixtures set found without simulating rocks.
	# Keep the same pending rewards using a valid saved section.
	if int(saved.found)>int(saved.rolls): saved.rolls=saved.found
	owner.restore(saved)
	assert(owner.encode()==saved,"invalid Geodes fixture")

static func lodes(owner, updates: Dictionary) -> void:
	var saved: Dictionary=owner.encode()
	for key in updates: saved[key]=str(updates[key]) if key=="held" else updates[key]
	owner.restore(saved)
	assert(owner.encode()==saved,"invalid Lode fixture")
static func lode_level(owner, id: String, value: int) -> void:
	var levels: Dictionary=owner.view().levels
	levels[id]=value
	lodes(owner,{"levels":levels})

static func kegs(session, updates: Dictionary) -> void:
	var saved: Dictionary=session.kegs.encode()
	for key in updates: saved[key]=str(updates[key]) if key=="thrown" else updates[key]
	# Original lucky-wick stress fixtures hold more than save corruption limits;
	# prepare the same state through the existing job-grant public operation.
	var wanted: int=int(saved.stored)
	var base: Dictionary=saved.duplicate()
	if wanted>preload("res://core/saved.gd").LEVEL_MAX: base.stored=0
	session.kegs.restore(base,session.keg_effects())
	if wanted>preload("res://core/saved.gd").LEVEL_MAX: session.kegs.receive(wanted)
	assert(session.kegs.encode()==saved,"invalid Keg fixture")

static func veins(owner, updates: Dictionary) -> void:
	var saved: Dictionary=owner.encode()
	for key in updates:
		saved[key]=updates[key].map(func(value):return str(value)) if key=="held" else updates[key]
	owner.restore(saved)
	assert(owner.encode()==saved,"invalid Vein fixture")
static func vein_value(owner, key: String, index: int, value: Variant) -> void:
	var saved: Dictionary=owner.encode()
	saved[key][index]=str(value) if key=="held" else value
	owner.restore(saved)
	assert(owner.encode()==saved,"invalid Vein value fixture")
