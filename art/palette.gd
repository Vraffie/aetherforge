extends RefCounted
# Swiss industrial workshop. Canonical semantic tokens; aliases preserve existing views.
const EMBER := Color("#d46a28")
const LOCKED := Color("#4f4a44")
const VOID := Color("#111010")
const BACKDROP := Color("2b2723") # Behind menu pages. VOID stays for outlines and slots.
const NAVY := Color("#181715")
const SLATE := Color("#211f1c")
const FUNDING := Color("#26231f")
const RAISED := Color("#3a352e") # The face of a button or tile standing above chrome.
const EDGE := Color("#2e2b28")
const STONE := Color("#302c27")
const STONE_LIGHT := Color("#4f4a44")
const TEAL := Color("#548c73")
const TEAL_DIM := Color("#35614f") # Shaded side of TEAL.
const AMBER := Color("#c29a5b")
const AMBER_DIM := Color("#8a6a3a") # Shaded side of AMBER.
const VIOLET := Color("#8770b5")
const VIOLET_DIM := Color("#5d4c82") # Shaded side of VIOLET.
const DANGER := Color("#a64b42")
const TEXT := Color("#e6e1d8")
const TEXT_DIM := Color("#a8a094") # 5.9:1 on STONE; the old #8e877d gave 4.3:1.

# One colour per material, in the order of content/materials.gd. Colour is never the
# only cue: floors, costs and the Forge page always name the material too.
const ORES: Array[Color] = [Color("#ff9d47"), Color("#8fcf6a"), Color("#e8a07a"), Color("#b9c6e8"), Color("#d9603f"), Color("#5f8dff"), Color("#e9e2c8"), Color("#ff5f6d"), Color("#8770b5"), Color("#ffd447")]
# One colour for each group of ten guardians below the mine, in the order of the
# themes in art/guardian_element.gd. Art only: no such worlds exist yet.
const GUARDIAN_THEMES: Array[Color] = [Color("#8fd8e8"), Color("#a9c93e"), Color("#a79bff"), Color("#3fb8a9"), Color("#e27aa6"), Color("#b5a69a"), Color("#e8dfae"), Color("#58d6c0")]
const ALLOYS: Array[Color] = [Color("#7fd4ff"), Color("#c9a227"), Color("#4fe0b5"), Color("#ff8fd8")]

static func material(item: int) -> Color:
	return ORES[item] if item < ORES.size() else ALLOYS[item - ORES.size()]
