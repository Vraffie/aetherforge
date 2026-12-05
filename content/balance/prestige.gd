extends RefCounted
# Reforge pay, Heirlooms and the Bench. The game only reads these. Tools may
# change single numbers for one run: set=prestige.name:value. Change a table by
# editing it here. Changing a number never takes anything owned.
#
# Prices and pay may change in a released game. A save keeps the Temper it paid:
# a lower price refunds the difference, a higher price takes nothing back.

# --- tunable: Reforge pay -----------------------------------------------------

# The current player level at which Reforge pays. Raise: Reforge comes later.
static var gate_level: int = 15
# Temper at the gate level. Raise: short runs pay more.
static var gate_pay: int = 8
# Temper at the anchor level; the same slope continues beyond it. Raise: higher levels pay more.
static var full_pay: int = 16
# Level at full_pay. Raise: reward grows more slowly per level, independently of floors.
static var pay_anchor_level: int = 30
# The same two for the first Reforge only. Raise: a bigger first reward.
static var first_gate_pay: int = 8
static var first_full_pay: int = 16
# Above the gate the pay doubles every pay_doubling_levels levels. "linear" keeps
# the old straight line to full_pay. The first Reforge stays on its straight line
# up to the anchor level and doubles from there.
static var pay_curve: String = "exponential"
static var pay_doubling_levels: int = 10

# --- tunable: Heirloom prices -------------------------------------------------

# Each level costs this percent of the level before. Raise: later levels cost
# much more.
static var heirloom_level_growth: int = 125
# Multiplies every Heirloom and Great Heirloom price. Raise: all of them are
# slower to buy. The Bench is not affected.
static var heirloom_price_scale: int = 1

# --- Heirlooms ----------------------------------------------------------------

# "per" is what one level adds, "max" the top level and "base" the price of the
# first level after unlocking. The names (keys) are saved, so keep them.
static var heirlooms: Dictionary = {
	"maul": {"title": "Founder's Maul", "effect": "+%d%% pickaxe damage", "per": 15, "max": 20, "base": 2},
	"compass": {"title": "Lode Compass", "effect": "+%d%% ore from every rock", "per": 10, "max": 20, "base": 2},
	"coal": {"title": "Banked Coal", "effect": "refining takes %d%% less time", "per": 4, "max": 10, "base": 3},
	"pulse": {"title": "Deep Pulse", "effect": "cleared floors refill %d%% sooner", "per": 10, "max": 5, "base": 4},
	"spring": {"title": "Coiled Mainspring", "effect": "Automatons hit %d%% harder", "per": 10, "max": 20, "base": 2},
	"ledger": {"title": "Brass Ledger", "effect": "+%d%% Cogs", "per": 10, "max": 20, "base": 2},
	"quench": {"title": "Quench Stone", "effect": "+%d%% Temper from Reforge", "per": 10, "max": 10, "base": 4},
}
# "unlock" is the price of the first level of a Great Heirloom.
static var great_heirlooms: Dictionary = {
	"anvil": {"title": "Colossus Anvil", "effect": "+%d%% Temper from Reforge", "per": 10, "max": 5, "unlock": 24, "base": 12},
	"wedge": {"title": "Siege Wedge", "effect": "guardian armour is %d lower", "per": 2, "max": 5, "unlock": 16, "base": 8},
	"dowser": {"title": "Seam Dowser", "effect": "+%d%% vein chance", "per": 10, "max": 5, "unlock": 12, "base": 6},
	"lantern": {"title": "Night Lantern", "effect": "+%d min of time away counted", "per": 30, "max": 2, "unlock": 20, "base": 30},
}

# --- Bench --------------------------------------------------------------------

# The cost of the next level is "base" times its number.
# Later Heirloom sets, each opened by a guardian rank. Inside a set every unlock
# costs twice the one before, any of them can be picked, and each level costs
# `growth` percent of the one before it, from `base`. All placeholders.
static var heirloom_tiers: Dictionary = {
	2: {"title": "Second casting", "gate_rank": 2, "unlock": 500, "base": 60, "growth": 130, "max": 15},
	3: {"title": "Third casting", "gate_rank": 4, "unlock": 4000, "base": 400, "growth": 130, "max": 15},
	4: {"title": "Fourth casting", "gate_rank": 6, "unlock": 30000, "base": 2500, "growth": 130, "max": 15},
}
# Keys are saved. Each set multiplies what it names on its own: `kind` is damage,
# ore, xp, crew or cogs. Kind "carve" is an action, not a percentage: with it
# switched on, the cheapest vein kind that can be carved is carved on its own every
# `every` ticks, less `per` ticks a level (20 ticks a second).
static var tier_heirlooms: Dictionary = {
	"sledge": {"tier": 2, "kind": "damage", "title": "Guildmaster's Sledge", "effect": "+%d%% pickaxe damage", "per": 10},
	"sluice": {"tier": 2, "kind": "ore", "title": "Sluice Pan", "effect": "+%d%% ore from rocks", "per": 10},
	"primer": {"tier": 2, "kind": "xp", "title": "Slate Primer", "effect": "+%d%% XP from rocks", "per": 5},
	"yoke": {"tier": 2, "kind": "crew", "title": "Brass Yoke", "effect": "+%d%% automaton damage", "per": 10},
	"ratchet": {"tier": 2, "kind": "cogs", "title": "Long Ratchet", "effect": "+%d%% Cogs", "per": 10},
	"chisel": {"tier": 2, "kind": "carve", "title": "Wandering Chisel", "effect": "carves your cheapest vein every %s s", "per": 24, "every": 600},
	"deeppick": {"tier": 3, "kind": "damage", "title": "Deepforged Pick", "effect": "+%d%% pickaxe damage", "per": 20},
	"lens": {"tier": 3, "kind": "ore", "title": "Seamfinder Lens", "effect": "+%d%% ore from rocks", "per": 20},
	"folio": {"tier": 3, "kind": "xp", "title": "Surveyor's Folio", "effect": "+%d%% XP from rocks", "per": 10},
	"whistle": {"tier": 3, "kind": "crew", "title": "Foreman's Whistle", "effect": "+%d%% automaton damage", "per": 20},
	"hob": {"tier": 3, "kind": "cogs", "title": "Gear Hob", "effect": "+%d%% Cogs", "per": 20},
	"keystone": {"tier": 4, "kind": "damage", "title": "Keystone Hammer", "effect": "+%d%% pickaxe damage", "per": 40},
	"motherpan": {"tier": 4, "kind": "ore", "title": "Mother Sieve", "effect": "+%d%% ore from rocks", "per": 40},
	"almanac": {"tier": 4, "kind": "xp", "title": "First Almanac", "effect": "+%d%% XP from rocks", "per": 20},
	"banner": {"tier": 4, "kind": "crew", "title": "Crew Banner", "effect": "+%d%% automaton damage", "per": 40},
	"orrery": {"tier": 4, "kind": "cogs", "title": "Cog Orrery", "effect": "+%d%% Cogs", "per": 40},
	"fuse": {"tier": 4, "kind": "throw", "title": "Patient Fuse", "effect": "throws a keg when the store is full, +%d%% keg damage", "per": 10},
}

static var bench: Dictionary = {
	"lessons": {"title": "Old Lessons", "effect": "+%d%% player XP", "per": 10, "max": 10, "base": 1},
	"scales": {"title": "Honest Scales", "effect": "+%d%% Gold from selling ore", "per": 10, "max": 10, "base": 1},
	"edge": {"title": "Kept Edge", "effect": "after a Reforge the pickaxe starts +%d higher", "per": 1, "max": 8, "base": 2},
	"breaker": {"title": "Gatebreaker", "effect": "+%d%% damage to guardians", "per": 10, "max": 10, "base": 2},
	"clockwork": {"title": "Clockwork Hammer", "effect": "unlocks automatic Reforge", "per": 1, "max": 1, "base": 10},
}

# --- Historical save bounds: frozen, not tunable ------------------------------
# What a version 5 save could earn per Reforge.
const LEGACY_BASE_PAY_CEILING: int = 16
# Initial target for level-based automatic Reforge; existing floor settings migrate numerically.
const LEGACY_AUTO_FLOOR_LOW: int = 15
const LEGACY_AUTO_FLOOR_HIGH: int = 30
const AUTO_LEVEL_DEFAULT: int = 20
