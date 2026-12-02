extends RefCounted
## Test-only legacy clock setup, without changing production restore acceptance.
static func patch(owner,updates:Dictionary)->void:
	for key in updates:
		assert(key in ["sim_ticks","offline_ticks"])
		owner.set("_ticks" if key=="sim_ticks" else "_offline",updates[key])
