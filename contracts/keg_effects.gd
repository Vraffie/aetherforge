extends RefCounted
## Detached Lode effects consumed by Kegs. Missing providers mean no bonus.
static func make(satchel: int = 0, fuse: int = 0, powder: int = 0, spare: int = 0) -> Dictionary:
	return {"satchel":satchel,"fuse":fuse,"powder":powder,"spare":spare}
static func value(effects: Dictionary, key: String) -> int:
	var found: Variant=effects.get(key,0)
	return found if found is int else 0
