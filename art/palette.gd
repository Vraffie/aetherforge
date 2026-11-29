extends RefCounted
# Shared colours: dark navy ground, teal energy, amber heat, violet resonance.
const VOID := Color("#0a0f1c")
const NAVY := Color("#101827")
const SLATE := Color("#1b2740")
const EDGE := Color("#33466b")
const STONE := Color("#3a4663")
const STONE_LIGHT := Color("#55648a")
const TEAL := Color("#3fe0c5")
const TEAL_DIM := Color("#1c6f6a")
const AMBER := Color("#ffb347")
const AMBER_DIM := Color("#8a5620")
const VIOLET := Color("#a98bff")
const VIOLET_DIM := Color("#4b3a82")
const DANGER := Color("#ff6b7a")
const TEXT := Color("#e6edf7")
const TEXT_DIM := Color("#8796b3")

# One colour per material, in the order of content/materials.gd. Colour is never the
# only cue: floors, costs and the Forge page always name the material too.
const ORES: Array[Color] = [Color("#ff9d47"), Color("#8fcf6a"), Color("#e8a07a"), Color("#b9c6e8"), Color("#d9603f"), Color("#5f8dff"), Color("#e9e2c8"), Color("#ff5f6d"), Color("#a98bff"), Color("#ffd447")]
const ALLOYS: Array[Color] = [Color("#7fd4ff"), Color("#c9a227"), Color("#4fe0b5"), Color("#ff8fd8")]

static func material(item: int) -> Color:
	return ORES[item] if item < ORES.size() else ALLOYS[item - ORES.size()]
