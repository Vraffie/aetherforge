extends RefCounted
# Workshop palette: charcoal ground, mineral green, brass heat, violet resonance.
const VOID := Color("#101412")
const NAVY := Color("#191f1b")
const SLATE := Color("#28312b")
const EDGE := Color("#414d43")
const STONE := Color("#424b44")
const STONE_LIGHT := Color("#657268")
const TEAL := Color("#8fc9b1")
const TEAL_DIM := Color("#426b58")
const AMBER := Color("#e5b875")
const AMBER_DIM := Color("#78542e")
const VIOLET := Color("#b5a1ca")
const VIOLET_DIM := Color("#61516d")
const DANGER := Color("#ed9b89")
const TEXT := Color("#eeeae0")
const TEXT_DIM := Color("#a5afa5")

# One colour per material, in the order of content/materials.gd. Colour is never the
# only cue: floors, costs and the Forge page always name the material too.
const ORES: Array[Color] = [Color("#ff9d47"), Color("#8fcf6a"), Color("#e8a07a"), Color("#b9c6e8"), Color("#d9603f"), Color("#5f8dff"), Color("#e9e2c8"), Color("#ff5f6d"), Color("#b5a1ca"), Color("#ffd447")]
const ALLOYS: Array[Color] = [Color("#7fd4ff"), Color("#c9a227"), Color("#4fe0b5"), Color("#ff8fd8")]

static func material(item: int) -> Color:
	return ORES[item] if item < ORES.size() else ALLOYS[item - ORES.size()]
