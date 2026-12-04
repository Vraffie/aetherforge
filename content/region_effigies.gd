extends RefCounted
## Every Effigy of every world, with all its effects. Data and pure rules; only the Effigies screen
## reads it so far, and every number is a placeholder. The rules (tiers, order, price) are in content/region_gates.gd
## and docs/REGION_GATES.md.
##
## Each Effigy has a main effect (a percent that grows with the world and the tier) and a second
## effect (a count that grows with the tier). A hallowed Effigy adds a third effect: an option,
## not a number. No Effigy is repeated: the Hollow has the nine kinds, each later world has
## its own six. A world opens its Effigies, but their effects apply in every world.
const Gates = preload("res://content/region_gates.gd")

const SHORT: Array[String] = ["Hollow", "Ember", "Reach", "Resonant", "Astral", "Rift", "Clockwork", "Origin", "Forge"]

## The nine kinds of the Hollow. `second` takes the count; `ten` means the count is shown times ten (a percent).
const KINDS: Array[Dictionary] = [
	{"key": "strike", "noun": "Delver", "second": "tool level limit +%d", "third": "a fourth boon offered at each subtheme"},
	{"key": "ore", "noun": "Hauler", "second": "bag size +%d%%", "ten": true, "third": "ore pairs sometimes drop a second pair"},
	{"key": "xp", "noun": "Reader", "second": "rank limit +%d", "third": "one free skill respec each Reforge"},
	{"key": "cogs", "noun": "Tinker", "second": "bench limit +%d", "third": "a second setting on the Bench"},
	{"key": "speed", "noun": "Driver", "second": "time away counted +%d hours", "third": "automatic mining keeps going in menus"},
	{"key": "armour", "noun": "Bulwark", "second": "Bastion defence limit +%d", "third": "the first hit of each wave is turned aside"},
	{"key": "crew", "noun": "Marshal", "second": "crew limit +%d", "third": "a crew member may hold two jobs"},
	{"key": "charge", "noun": "Spark", "second": "charge limit +%d", "third": "a charge spent on a rock returns once a minute"},
	{"key": "refine", "noun": "Alloyer", "second": "Reforge keeps +%d%% of cogs", "ten": true, "third": "Refine may be run on two ores at once"},
]

## The kinds' main effects are in Gates.EFFIGY_KINDS (same order).
## World Effigies: the main effect is in Gates.WORLD_EFFIGIES (same order of key); these add the rest.
const WORLD_EXTRAS: Dictionary = {
	"stoker": ["Furnace Line limit +%d", "a Furnace Line may burn two fuels"],
	"vent": ["vent warning time +%d seconds", "one vent per row is harmless"],
	"kiln": ["kiln queue +%d", "kilns keep running in a Reforge"],
	"ember": ["heat store +%d", "heat survives one vent"],
	"smith": ["tool tier limit +%d", "one tool is made twice as sturdy"],
	"quench": ["cooling rings +%d", "a quenched rock pays double once"],
	"scout": ["party size +%d", "a party may take a second route"],
	"marker": ["marked veins held +%d", "a marked vein never thins"],
	"pathfinder": ["route length shown +%d", "one route may be repeated at no cost"],
	"packer": ["party load +%d", "a party may carry a find of any size"],
	"camp": ["camp slots +%d", "crew resting at camp still work"],
	"lookout": ["hazard warning floors +%d", "the next Hazard is named in advance"],
	"tuner": ["anomalies held +%d", "an anomaly keeps its tuning after it fades"],
	"damper": ["echo rocks dampened +%d", "one echo rock a row never regrows"],
	"resonator": ["tuning steps +%d", "a tuned anomaly may be set to swing"],
	"hush": ["quiet floors +%d", "echo rocks are silent for the first strike"],
	"chorister": ["paired anomalies +%d", "three anomalies may be held together"],
	"seeker": ["anomaly slots +%d", "one anomaly is chosen, not found"],
	"cartographer": ["charts held +%d", "a chart may be redrawn once a run"],
	"flare": ["flares per run +%d", "a flare may be saved for a guardian"],
	"astronomer": ["sky slots +%d", "two skies may be followed at once"],
	"phaser": ["phase length shown +%d", "the next phase may be skipped once"],
	"orrery": ["chart slots +%d", "a spare chart is kept after Reforge"],
	"gazer": ["drift steps +%d", "drift may be paused for ten strikes"],
	"capacitor": ["charge store +%d", "charge is kept through a Reforge"],
	"caster": ["spell slots +%d", "a spell may be cast on a rock in advance"],
	"coil": ["coils +%d", "a coil may feed another system"],
	"surger": ["surge limit +%d", "one surge a run costs no charge"],
	"arcist": ["spell levels +%d", "a spent spell may be cast again at half cost"],
	"lineman": ["charge lines +%d", "charge may be sent to the Bastion"],
	"foreman": ["order slots +%d", "an order may be set to repeat forever"],
	"oiler": ["oil reserve +%d", "one jam is cleared before it starts"],
	"cogwright": ["automatons +%d", "an automaton may be built for another's cost"],
	"timer": ["order speed steps +%d", "orders run at full speed in menus"],
	"belt": ["belt length +%d", "a belt may carry two orders"],
	"tuner_g": ["gear steps +%d", "one gear a run never wears"],
	"editor": ["rewrites held +%d", "a rule may be rewritten twice for one cost"],
	"archivist": ["restores held +%d", "a restored rock may be restored again"],
	"scribe": ["rule slots +%d", "a rule is kept after Reforge"],
	"margin": ["costs chosen +%d", "a chosen cost may be paid in cogs"],
	"proof": ["proof steps +%d", "one restore a run is free"],
	"binder": ["bound rules +%d", "a bound rule may be changed once"],
	"warden": ["hazards answered at once +%d", "one Hazard a run is answered for free"],
	"finisher": ["finishing floors +%d", "the last floor of a region pays twice"],
	"anvil": ["guardian strikes +%d", "the first guardian strike each wave is a crit"],
	"firstlight": ["first strikes +%d", "the first strike of a run may be saved"],
	"heir": ["Marks kept +%d", "one Mark upgrade is kept through a Reforge"],
	"keeper": ["every limit +%d", "one system is kept at full for a run"],
}

## All Effigies of a world, in order: the nine kinds (Hollow only), then the world's own six. Each: name, main text
## (with %d), second text (with %d), third text, and whether the second count is shown times ten.
static func effigies(region: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(Gates.EFFIGY_KINDS.size() if region == 0 else 0):
		var kind: Dictionary = KINDS[i]
		out.append({"key": "%s_%d" % [kind.key, region], "name": "%s %s" % [SHORT[region], kind.noun],
			"main": Gates.EFFIGY_KINDS[i].text, "second": kind.second, "third": kind.third, "ten": kind.get("ten", false)})
	for w in Gates.WORLD_EFFIGIES:
		if w.region == region:
			var x: Array = WORLD_EXTRAS[w.key]
			out.append({"key": w.key, "name": w.name, "main": w.text, "second": x[0], "third": x[1], "ten": false})
	return out

## The count in a second effect: grows with the tier and the world.
static func second_count(region: int, tier: int, ten: bool) -> int:
	var n := (tier + 1) * (1 + region / 2)
	return n * 10 if ten else n

## The effect lines of one Effigy at a tier (0 cast, 1 tempered, 2 hallowed).
static func effects(region: int, index: int, tier: int) -> Array[String]:
	var s: Dictionary = effigies(region)[index]
	var lines: Array[String] = [s.main % Gates.effigy_percent(region, tier), s.second % second_count(region, tier, s.ten)]
	if tier >= 2:
		lines.append(s.third)
	return lines
