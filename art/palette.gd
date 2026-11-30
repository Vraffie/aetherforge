extends RefCounted
# Warm Basalt design kit. Canonical semantic tokens; aliases preserve existing views.
const EMBER := Color("#d96b27")
const LOCKED := Color("#4a453f")
const VOID := Color("#121110")
const NAVY := Color("#1b1917")
const SLATE := Color("#24211e")
const EDGE := Color("#38332e")
const STONE := Color("#302c27")
const STONE_LIGHT := Color("#4a453f")
const TEAL := Color("#4e8c75")
const TEAL_DIM := Color("#4e8c75")
const AMBER := Color("#b88a4d")
const AMBER_DIM := Color("#b88a4d")
const VIOLET := Color("#7e6aa8")
const VIOLET_DIM := Color("#7e6aa8")
const DANGER := Color("#a84a3e")
const TEXT := Color("#e4dfd7")
const TEXT_DIM := Color("#8f887f")

# One colour per material, in the order of content/materials.gd. Colour is never the
# only cue: floors, costs and the Forge page always name the material too.
const ORES: Array[Color] = [Color("#ff9d47"), Color("#8fcf6a"), Color("#e8a07a"), Color("#b9c6e8"), Color("#d9603f"), Color("#5f8dff"), Color("#e9e2c8"), Color("#ff5f6d"), Color("#7e6aa8"), Color("#ffd447")]
const ALLOYS: Array[Color] = [Color("#7fd4ff"), Color("#c9a227"), Color("#4fe0b5"), Color("#ff8fd8")]

static func material(item: int) -> Color:
	return ORES[item] if item < ORES.size() else ALLOYS[item - ORES.size()]
