extends RefCounted
## Shared rock layout data, without importing the Mining implementation.
const MineBalance=preload("res://content/balance/mine.gd")
const ID: String="lodes"
const SAVE_KEY: String="lodes"
const SLOT_COUNT: int=MineBalance.ROCKS_PER_SCREEN
