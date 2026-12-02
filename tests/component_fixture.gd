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
