extends RefCounted
# The numbers in the conditions that open screens; domains/unlocks.gd holds the
# conditions. The Reforge screen uses gate_level in prestige.gd, and which
# guardian opens what is in domains/mining/ladder.gd. The game only reads these.
# Tools may change single numbers for one run: set=unlocks.name:value. Change a
# table by editing it here.
#
# NOT YET SAFE TO RAISE in a released game: every number here. A save does not
# keep which screens it has opened, so a higher number can close an open screen
# again. That ends when saves keep that list.

# --- tunable ------------------------------------------------------------------

# The deepest floor, in any cycle, that opens a screen. Companions opens with the
# first companion, Collections with its first find. Raise: the screen opens later.
static var screen_floors: Dictionary = {"supplies": 4, "exploration": 7, "arcanum": 10, "cultivation": 7, "provisions": 7}
# Guardians to beat for Challenges and Records. Raise: they open later.
static var challenge_guardians: int = 1
# Guardians to beat for Mastery. Raise: it opens later.
static var mastery_guardians: int = 3
# Bastion waves to clear for Tactics. Raise: it opens later.
static var tactics_waves: int = 10

# Preserve visibility already earned by floor-era saves; unrelated to the new level gate.
const LEGACY_REFORGE_SCREEN_FLOOR: int = 15
