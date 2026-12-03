extends RefCounted
## Device-only defaults and file budget, separate from game snapshots.
const PATH: String = "user://preferences.json"
const MAX_BYTES: int = 4096
const DEFAULTS: Dictionary = {"reduced_motion": false, "notation": "standard", "effects": "low"}
