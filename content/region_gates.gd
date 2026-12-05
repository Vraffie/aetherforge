extends RefCounted
## How depth opens the game, floors 1 to 250. Data and pure rules; the Regions owner
## (components/regions) and the Effigies screen read it, and every number is a placeholder. The design and its reasons are in docs/REGION_GATES.md.
## Replaces the flat one-reward-per-guardian table (content/unlock_track.gd).
##
## A region is thirty floors and ten guardians. It does five things: a Pressure that cuts the
## ore haul from the first floor, a Hazard from the sixteenth floor (the deep half), a Works list
## of eight goals, ten guardian rewards with fixed roles, and a Seal that opens the next region.
## Rewards are mostly new slots, caps, choices and systems; each also carries a small step.

const LAST_FLOOR: int = 250
const REGION_FLOORS: int = 30
const DEEP_FROM: int = 16  # the Hazard starts at this floor of a region
const WORKS_NEEDED: int = 6  # of 8, for the Seal
const QUARTERS: int = 4  # Pressure comes off in four equal parts

## The ten guardians of a region, by their place in it. `main` says what kind of reward it is.
## Region 0 (the Hollow) keeps content/ladder.gd for its ten. The Last Forge has three guardians
## and uses slots 0, 1 and 9 (its keystone is the last guardian of the game's floors).
const ROLES: Array[Dictionary] = [
	{"key": "opens", "main": "system", "text": "opens the region's system"},
	{"key": "slot", "main": "slot", "text": "adds a slot"},
	{"key": "relief", "main": "relief", "text": "takes off a quarter of the Pressure"},
	{"key": "method", "main": "choice", "text": "adds a method to choose between"},
	{"key": "relief", "main": "relief", "text": "takes off a quarter of the Pressure"},
	{"key": "ward", "main": "ward", "text": "answers the Hazard"},
	{"key": "bridge", "main": "bridge", "text": "a reward that needs a Bastion tier"},
	{"key": "cap", "main": "cap", "text": "raises a limit in another system"},
	{"key": "relief", "main": "relief", "text": "takes off a quarter of the Pressure"},
	{"key": "keystone", "main": "keystone", "text": "the region's keystone and the last quarter of the Pressure"},
]
const LAST_FORGE_SLOTS: Array[int] = [0, 3, 9]  # opens, method, keystone

## `pressure` is the percent the ore haul is cut by in the region's rocks until relieved.
## `tier` and `wave`: the Bastion record needed for the Seal. `slot`, `choice`, `ward`, `bridge`,
## `cap` and `system` say what each role gives here. `works` fills the Works templates.
const REGIONS: Array[Dictionary] = [
	{"key": "hollow", "name": "Hollow", "first": 1, "last": 30, "pressure": 0, "tier": 1, "wave": 20, "system": "The Reforge cycle", "hazard": "none", "ward": "", "slot": "", "choice": "", "bridge": "", "cap": ""},
	{"key": "ember", "name": "Emberdeep", "first": 31, "last": 60, "pressure": 20, "tier": 2, "wave": 30,
		"system": "Furnace Line: factories fed by Heat",
		"hazard": "Scald: every fifth rock vents and pauses automatic mining for two seconds",
		"slot": "a second Furnace Line", "choice": "a fuel to burn: slow and rich, or fast and lean",
		"ward": "Heat shield: vents no longer pause mining", "bridge": "Bastion cooling rings: a Bastion tier-2 reward for the Furnace Line",
		"cap": "Bastion workshop limit +2"},
	{"key": "reach", "name": "The Forgotten Reach", "first": 61, "last": 90, "pressure": 25, "tier": 3, "wave": 35,
		"system": "Expeditions and Crew: send crew out, bring finds back",
		"hazard": "Lost trail: veins thin by half until a trail is marked",
		"slot": "a second expedition party", "choice": "a route to take: near and safe, or far and rich",
		"ward": "Trail marks: veins no longer thin", "bridge": "Scout towers: a Bastion tier-3 reward that shows the next hazard",
		"cap": "Crew limit +2"},
	{"key": "resonant", "name": "Resonant Expanse", "first": 91, "last": 120, "pressure": 30, "tier": 4, "wave": 40,
		"system": "Anomalies: strange rocks to study and tune",
		"hazard": "Echo: a broken rock grows back once at a third of its health",
		"slot": "a second anomaly held at once", "choice": "a tuning: steady, or swinging between high and low",
		"ward": "Damper: echo rocks stay broken", "bridge": "Listening posts: a Bastion tier-4 reward that tunes anomalies",
		"cap": "Time away counted +2 hours"},
	{"key": "astral", "name": "Astral Vault", "first": 121, "last": 150, "pressure": 35, "tier": 5, "wave": 45,
		"system": "Observatory: charts that bend the run",
		"hazard": "Drift: rock health cycles through four phases every hundred strikes",
		"slot": "a second chart", "choice": "a sky to follow: a steady one, or one that flares",
		"ward": "Orrery: the phase is shown ahead", "bridge": "Star towers: a Bastion tier-5 reward that holds a chart over the walls",
		"cap": "Great Heirloom limit +2"},
	{"key": "rift", "name": "Aether Rift", "first": 151, "last": 180, "pressure": 40, "tier": 6, "wave": 50,
		"system": "Spellcraft: charges and spells built in the run",
		"hazard": "Surge: every eighth strike does nothing unless a charge is spent",
		"slot": "a second spell held", "choice": "a school: burst, or steady",
		"ward": "Earthing: surges are absorbed without a charge", "bridge": "Aether pylons: a Bastion tier-6 reward that feeds spells",
		"cap": "Spell charges +2"},
	{"key": "clockwork", "name": "Clockwork Dominion", "first": 181, "last": 210, "pressure": 45, "tier": 7, "wave": 55,
		"system": "Automation Line: orders for automatons that run on their own",
		"hazard": "Jam: an automaton idles when a rock breaks beside it",
		"slot": "a second order line", "choice": "a rule for orders: by nearest, or by richest",
		"ward": "Oil: jams clear on their own", "bridge": "Gear gates: a Bastion tier-7 reward that runs orders in battle",
		"cap": "Automaton count +2"},
	{"key": "origin", "name": "Origin", "first": 211, "last": 240, "pressure": 50, "tier": 8, "wave": 60,
		"system": "Reality Bench: rewrite one rule of the run",
		"hazard": "Unmake: a broken rock may restore itself once, whole",
		"slot": "a second rewritten rule", "choice": "a rule to rewrite: a cost, or a reward",
		"ward": "Anchor: restored rocks pay twice", "bridge": "Root walls: a Bastion tier-8 reward that rewrites a wave rule",
		"cap": "Preset slots +2"},
	{"key": "forge", "name": "The Last Forge", "first": 241, "last": 250, "pressure": 55, "tier": 9, "wave": 65,
		"system": "The Last Forge: every region's system joined in one line",
		"hazard": "The eight Hazards in turn, one for each block of five floors",
		"slot": "", "choice": "which Hazard to meet first",
		"ward": "", "bridge": "", "cap": ""},
]

## Rewards that are small steps, as a percent, by region. Every guardian also gives one.
const STEP_BY_REGION: Array[int] = [0, 4, 8, 12, 16, 20, 24, 28, 32]

## Works: eight goals in a region, in this order, quick and long alternating. `n` scales with the
## region. Two of them (3 and 7) need ore or bars from earlier regions, so the player goes back.
const WORKS: Array[Dictionary] = [
	{"key": "haul", "pace": "quick", "text": "Haul %s of the region's first ore", "pays": "mark"},
	{"key": "clear", "pace": "quick", "text": "Clear floor %s three times", "pays": "mark"},
	{"key": "return_bars", "pace": "long", "text": "Bring %s bars from the region before", "pays": "mark"},
	{"key": "bastion", "pace": "long", "text": "Reach wave %s at Bastion tier %s", "pays": "mark"},
	{"key": "deep", "pace": "quick", "text": "Reach floor %s in one run, with no Reforge", "pays": "mark"},
	{"key": "refine", "pace": "long", "text": "Refine %s bars of the region's alloy", "pays": "mark"},
	{"key": "return_ore", "pace": "long", "text": "Bring %s ore from two regions back", "pays": "cap"},
	{"key": "reforge", "pace": "long", "text": "Reforge twice from inside the region", "pays": "seal"},
]

## Run boons are rules, not percentages. A run picks one of three offered at the first floor of
## each subtheme, and holds one slot per region reached. They last until the next Reforge.
## `base` times the tier (the subtheme's place in its region, 1 to 6) fills `%d` in the text.
const FAMILIES: Array[Dictionary] = [
	{"region": 0, "key": "patient", "name": "Patient Pick", "text": "the third strike on one rock deals %d%% more", "base": 8},
	{"region": 0, "key": "cart", "name": "Overflow Cart", "text": "every tenth rock breaks %d%% richer", "base": 6},
	{"region": 0, "key": "lamp", "name": "Steady Lamp", "text": "the first rock after a guardian pays %d%% more cogs", "base": 10},
	{"region": 1, "key": "banked", "name": "Banked Coals", "text": "a vent stores %d%% of the heat for the next strike", "base": 9},
	{"region": 1, "key": "bellows", "name": "Bellows", "text": "a full row of broken rocks adds %d%% to the next row", "base": 7},
	{"region": 1, "key": "slag", "name": "Slag Skin", "text": "armour counts for %d%% less against you after a vent", "base": 8},
	{"region": 2, "key": "cairn", "name": "Cairn", "text": "a marked vein pays %d%% more", "base": 9},
	{"region": 2, "key": "pack", "name": "Light Pack", "text": "crew return %d%% sooner", "base": 7},
	{"region": 2, "key": "stray", "name": "Stray Find", "text": "a find has a %d%% chance of arriving twice", "base": 3},
	{"region": 3, "key": "tuned", "name": "Tuned Fork", "text": "an anomaly lasts %d%% longer", "base": 8},
	{"region": 3, "key": "mute", "name": "Mute", "text": "echo rocks regrow with %d%% less health", "base": 8},
	{"region": 3, "key": "chord", "name": "Chord", "text": "two anomalies together add %d%% to both", "base": 6},
	{"region": 4, "key": "phase", "name": "Phase Lock", "text": "the best phase lasts %d%% longer", "base": 7},
	{"region": 4, "key": "comet", "name": "Comet", "text": "a flare adds %d%% to the whole run for ten seconds", "base": 6},
	{"region": 4, "key": "lens", "name": "Lens", "text": "chart effects reach %d%% further", "base": 8},
	{"region": 5, "key": "reserve", "name": "Reserve", "text": "a charge spent is returned %d%% of the time", "base": 6},
	{"region": 5, "key": "ground", "name": "Ground Wire", "text": "surges cost %d%% less charge", "base": 9},
	{"region": 5, "key": "twin", "name": "Twin Cast", "text": "a spell repeats %d%% of the time", "base": 4},
	{"region": 6, "key": "ratchet", "name": "Ratchet", "text": "an order repeats at %d%% of its speed after it finishes", "base": 8},
	{"region": 6, "key": "bypass", "name": "Bypass", "text": "a jam clears %d%% faster", "base": 10},
	{"region": 6, "key": "spare", "name": "Spare Gear", "text": "an automaton breaks a rock for %d%% less cost", "base": 6},
	{"region": 7, "key": "revision", "name": "Revision", "text": "a rewritten rule gives %d%% more", "base": 6},
	{"region": 7, "key": "echo_of", "name": "First Draft", "text": "a restored rock keeps %d%% of its first pay", "base": 9},
	{"region": 7, "key": "margin", "name": "Margin", "text": "a cost you chose to pay returns %d%% of it", "base": 5},
	{"region": 8, "key": "all_hazards", "name": "Whole Forge", "text": "each Hazard you have answered pays %d%% more", "base": 5},
	{"region": 8, "key": "last_heat", "name": "Last Heat", "text": "the last ten floors give %d%% more of everything", "base": 6},
	{"region": 8, "key": "first_light", "name": "First Light", "text": "the first strike of the run deals %d%% of a guardian's health", "base": 1},
]

## Effigies and Colossi are pure buffs: no Work, Seal or guardian reward asks for one. They are
## opened by world: a region's nine Effigies and its Colossus appear when the player first enters
## that region (see effigies_open). A Effigy is upgraded twice after it is built: cast, then
## tempered, then hallowed. The rules are per world, not per Effigy: which Effigy a purchase
## builds or upgrades is picked at random, all Effigies of a world must be cast before
## any can be tempered, and all tempered before any can be hallowed. A tempered Effigy counts as an
## extran Effigy for any bonus that is "per Effigy owned". `effigy_percent` below is a cast
## Effigy in that region; tempered pays double that and hallowed triple. Hallowed also adds a
## third effect to each Effigy (a cap raise or a new option), so the last tier opens something.
const EFFIGY_KINDS: Array[Dictionary] = [
	{"key": "strike", "text": "strikes deal %d%% more"},
	{"key": "ore", "text": "ore hauls are %d%% bigger"},
	{"key": "xp", "text": "experience comes %d%% faster"},
	{"key": "cogs", "text": "cogs pay %d%% more"},
	{"key": "speed", "text": "automatic mining is %d%% faster"},
	{"key": "armour", "text": "armour counts for %d%% less against you"},
	{"key": "crew", "text": "crew return %d%% sooner"},
	{"key": "charge", "text": "charge refills %d%% faster"},
	{"key": "refine", "text": "Refine pays %d%% more"},
]
const EFFIGY_TIERS: Array[Dictionary] = [
	{"key": "cast", "mult": 1, "cost": 1.0, "needs": ""},
	{"key": "tempered", "mult": 2, "cost": 30.0, "needs": "every Effigy of the world cast"},
	{"key": "hallowed", "mult": 3, "cost": 1000.0, "needs": "every Effigy of the world tempered"},
]
## Worlds after the Hollow add six Effigies of their own, tied to that region's system, so the
## later worlds hold fifteen each. They use the same three tiers and the same world gate.
const WORLD_EFFIGIES: Array[Dictionary] = [
	{"region": 1, "key": "stoker", "name": "Stoker", "text": "Furnace Lines make %d%% more"},
	{"region": 1, "key": "vent", "name": "Ventwarden", "text": "vents stun you for %d%% less time"},
	{"region": 2, "key": "scout", "name": "Scout", "text": "expeditions bring back %d%% more finds"},
	{"region": 2, "key": "marker", "name": "Trailmarker", "text": "marked veins pay %d%% more"},
	{"region": 3, "key": "tuner", "name": "Tuner", "text": "anomalies last %d%% longer"},
	{"region": 3, "key": "damper", "name": "Damper", "text": "echo rocks regrow with %d%% less health"},
	{"region": 4, "key": "cartographer", "name": "Cartographer", "text": "charts reach %d%% further"},
	{"region": 4, "key": "flare", "name": "Flare-keeper", "text": "flares add %d%% more to the run"},
	{"region": 5, "key": "capacitor", "name": "Capacitor", "text": "the charge limit is %d%% higher"},
	{"region": 5, "key": "caster", "name": "Caster", "text": "spells repeat %d%% of the time"},
	{"region": 6, "key": "foreman", "name": "Foreman", "text": "orders finish %d%% faster"},
	{"region": 6, "key": "oiler", "name": "Oiler", "text": "jams clear %d%% faster"},
	{"region": 7, "key": "editor", "name": "Editor", "text": "rewritten rules give %d%% more"},
	{"region": 7, "key": "archivist", "name": "Archivist", "text": "restored rocks keep %d%% more of their pay"},
	{"region": 8, "key": "warden", "name": "Warden", "text": "each answered Hazard pays %d%% more"},
	{"region": 8, "key": "finisher", "name": "Finisher", "text": "the last ten floors give %d%% more"},
	{"region": 1, "key": "kiln", "name": "Kilnmaster", "text": "kilns refine %d%% faster"},
	{"region": 1, "key": "ember", "name": "Ember-bearer", "text": "heat is kept %d%% longer between rocks"},
	{"region": 1, "key": "smith", "name": "Smith", "text": "tools cost %d%% less ore to upgrade"},
	{"region": 1, "key": "quench", "name": "Quencher", "text": "a vent cools %d%% faster"},
	{"region": 2, "key": "pathfinder", "name": "Pathfinder", "text": "routes are %d%% shorter"},
	{"region": 2, "key": "packer", "name": "Packer", "text": "a party carries %d%% more"},
	{"region": 2, "key": "camp", "name": "Campkeeper", "text": "crew rest %d%% faster"},
	{"region": 2, "key": "lookout", "name": "Lookout", "text": "hazards are shown %d%% earlier"},
	{"region": 3, "key": "resonator", "name": "Resonator", "text": "anomalies add %d%% more when tuned"},
	{"region": 3, "key": "hush", "name": "Hush", "text": "echo rocks stay broken %d%% longer"},
	{"region": 3, "key": "chorister", "name": "Chorister", "text": "two anomalies add %d%% more together"},
	{"region": 3, "key": "seeker", "name": "Seeker", "text": "strange rocks appear %d%% more often"},
	{"region": 4, "key": "astronomer", "name": "Astronomer", "text": "charts bend the run %d%% harder"},
	{"region": 4, "key": "phaser", "name": "Phase-walker", "text": "the best phase lasts %d%% longer"},
	{"region": 4, "key": "orrery", "name": "Orrery-keeper", "text": "a second chart adds %d%% more"},
	{"region": 4, "key": "gazer", "name": "Gazer", "text": "drift costs you %d%% less"},
	{"region": 5, "key": "coil", "name": "Coil-winder", "text": "charge is kept %d%% longer"},
	{"region": 5, "key": "surger", "name": "Surge-rider", "text": "surges cost %d%% less charge"},
	{"region": 5, "key": "arcist", "name": "Arcist", "text": "a spell spent returns %d%% of the time"},
	{"region": 5, "key": "lineman", "name": "Lineman", "text": "charge flows %d%% farther to other systems"},
	{"region": 6, "key": "cogwright", "name": "Cogwright", "text": "automatons cost %d%% less to run"},
	{"region": 6, "key": "timer", "name": "Timekeeper", "text": "orders repeat at %d%% more speed"},
	{"region": 6, "key": "belt", "name": "Beltman", "text": "a jam is %d%% less likely"},
	{"region": 6, "key": "tuner_g", "name": "Gear-tuner", "text": "an automaton breaks a rock for %d%% less cost"},
	{"region": 7, "key": "scribe", "name": "Scribe", "text": "a rule rewritten twice pays %d%% more"},
	{"region": 7, "key": "margin", "name": "Margin-keeper", "text": "a cost chosen returns %d%% of it"},
	{"region": 7, "key": "proof", "name": "Proofreader", "text": "restored rocks cost %d%% less to restore"},
	{"region": 7, "key": "binder", "name": "Binder", "text": "kept rules last %d%% longer after Reforge"},
	{"region": 8, "key": "anvil", "name": "Anvil-bearer", "text": "strikes on guardians deal %d%% more"},
	{"region": 8, "key": "firstlight", "name": "Light-bearer", "text": "the first strike of a run deals %d%% more"},
	{"region": 8, "key": "heir", "name": "Heir", "text": "Marks from the run are %d%% richer"},
	{"region": 8, "key": "keeper", "name": "Keeper", "text": "every system gives %d%% more"},
]

## How many Effigies a region holds.
static func effigy_count(region: int) -> int:
	var n := EFFIGY_KINDS.size() if region == 0 else 0
	for w in WORLD_EFFIGIES:
		if w.region == region:
			n += 1
	return n

## Per region, one Colossus (a bigger, once-built buff) and the strength of its Effigies.
const MARKS: Array[Dictionary] = [
	{"region": 0, "colossus": "Gate arch", "colossus_text": "armour counts for %d%% less against you", "effigy_percent": 40, "colossus_percent": 60},
	{"region": 1, "colossus": "Great chimney", "colossus_text": "Refine pays %d%% more", "effigy_percent": 60, "colossus_percent": 90},
	{"region": 2, "colossus": "Lantern cairn", "colossus_text": "every find pays %d%% more", "effigy_percent": 80, "colossus_percent": 120},
	{"region": 3, "colossus": "Standing stone", "colossus_text": "tuned anomalies last %d%% longer", "effigy_percent": 100, "colossus_percent": 150},
	{"region": 4, "colossus": "Dome of charts", "colossus_text": "the best phase adds %d%% to the whole run", "effigy_percent": 120, "colossus_percent": 180},
	{"region": 5, "colossus": "Spire of surges", "colossus_text": "spells deal %d%% more", "effigy_percent": 140, "colossus_percent": 210},
	{"region": 6, "colossus": "Great escapement", "colossus_text": "orders repeat for %d%% more", "effigy_percent": 160, "colossus_percent": 240},
	{"region": 7, "colossus": "Tablet of rules", "colossus_text": "restored rocks pay %d%% more", "effigy_percent": 180, "colossus_percent": 270},
	{"region": 8, "colossus": "The Last Anvil", "colossus_text": "every Hazard answered adds %d%% to the whole run", "effigy_percent": 200, "colossus_percent": 300},
]

## The fifty subthemes, five floors each (see docs/WORLD_THEMES.md). `built` means the backdrop is drawn.
const SUBTHEMES: Array[Dictionary] = [
	{"key": "cold_intake", "name": "The Cold Intake", "region": 0, "first": 1, "last": 5, "built": true},
	{"key": "rootbound_gallery", "name": "The Rootbound Gallery", "region": 0, "first": 6, "last": 10, "built": true},
	{"key": "quench_channels", "name": "The Quench Channels", "region": 0, "first": 11, "last": 15, "built": true},
	{"key": "haulage_shaft", "name": "The Haulage Shaft", "region": 0, "first": 16, "last": 20, "built": true},
	{"key": "banked_furnaces", "name": "The Banked Furnaces", "region": 0, "first": 21, "last": 25, "built": true},
	{"key": "throne_approach", "name": "The Throne Approach", "region": 0, "first": 26, "last": 30, "built": true},
	{"key": "stoking_halls", "name": "The Stoking Halls", "region": 1, "first": 31, "last": 35, "built": false},
	{"key": "bellows_gallery", "name": "The Bellows Gallery", "region": 1, "first": 36, "last": 40, "built": false},
	{"key": "slag_runs", "name": "The Slag Runs", "region": 1, "first": 41, "last": 45, "built": false},
	{"key": "casting_floor", "name": "The Casting Floor", "region": 1, "first": 46, "last": 50, "built": false},
	{"key": "chimney_roots", "name": "The Chimney Roots", "region": 1, "first": 51, "last": 55, "built": false},
	{"key": "great_crucible", "name": "The Great Crucible", "region": 1, "first": 56, "last": 60, "built": false},
	{"key": "broken_gate", "name": "The Broken Gate", "region": 2, "first": 61, "last": 65, "built": false},
	{"key": "pennant_walk", "name": "The Pennant Walk", "region": 2, "first": 66, "last": 70, "built": false},
	{"key": "reliquary_shelves", "name": "The Reliquary Shelves", "region": 2, "first": 71, "last": 75, "built": false},
	{"key": "toppled_colossi", "name": "The Toppled Colossi", "region": 2, "first": 76, "last": 80, "built": false},
	{"key": "sealed_tombs", "name": "The Sealed Tombs", "region": 2, "first": 81, "last": 85, "built": false},
	{"key": "empty_treasury", "name": "The Empty Treasury", "region": 2, "first": 86, "last": 90, "built": false},
	{"key": "humming_flats", "name": "The Humming Flats", "region": 3, "first": 91, "last": 95, "built": false},
	{"key": "chime_galleries", "name": "The Chime Galleries", "region": 3, "first": 96, "last": 100, "built": false},
	{"key": "string_chasm", "name": "The String Chasm", "region": 3, "first": 101, "last": 105, "built": false},
	{"key": "echo_wells", "name": "The Echo Wells", "region": 3, "first": 106, "last": 110, "built": false},
	{"key": "shatterfield", "name": "The Shatterfield", "region": 3, "first": 111, "last": 115, "built": false},
	{"key": "choir_spire", "name": "The Choir Spire", "region": 3, "first": 116, "last": 120, "built": false},
	{"key": "skylight_shafts", "name": "The Skylight Shafts", "region": 4, "first": 121, "last": 125, "built": false},
	{"key": "chart_room", "name": "The Chart Room", "region": 4, "first": 126, "last": 130, "built": false},
	{"key": "orrery_hall", "name": "The Orrery Hall", "region": 4, "first": 131, "last": 135, "built": false},
	{"key": "fallen_stars", "name": "The Fallen Stars", "region": 4, "first": 136, "last": 140, "built": false},
	{"key": "lens_galleries", "name": "The Lens Galleries", "region": 4, "first": 141, "last": 145, "built": false},
	{"key": "keystone_dome", "name": "The Keystone Dome", "region": 4, "first": 146, "last": 150, "built": false},
	{"key": "first_tear", "name": "The First Tear", "region": 5, "first": 151, "last": 155, "built": false},
	{"key": "floating_shelves", "name": "The Floating Shelves", "region": 5, "first": 156, "last": 160, "built": false},
	{"key": "runestone_circle", "name": "The Runestone Circle", "region": 5, "first": 161, "last": 165, "built": false},
	{"key": "braided_currents", "name": "The Braided Currents", "region": 5, "first": 166, "last": 170, "built": false},
	{"key": "folded_halls", "name": "The Folded Halls", "region": 5, "first": 171, "last": 175, "built": false},
	{"key": "open_wound", "name": "The Open Wound", "region": 5, "first": 176, "last": 180, "built": false},
	{"key": "winding_gate", "name": "The Winding Gate", "region": 6, "first": 181, "last": 185, "built": false},
	{"key": "gear_galleries", "name": "The Gear Galleries", "region": 6, "first": 186, "last": 190, "built": false},
	{"key": "piston_banks", "name": "The Piston Banks", "region": 6, "first": 191, "last": 195, "built": false},
	{"key": "boiler_decks", "name": "The Boiler Decks", "region": 6, "first": 196, "last": 200, "built": false},
	{"key": "assembly_line", "name": "The Assembly Line", "region": 6, "first": 201, "last": 205, "built": false},
	{"key": "master_escapement", "name": "The Master Escapement", "region": 6, "first": 206, "last": 210, "built": false},
	{"key": "blank_stone", "name": "The Blank Stone", "region": 7, "first": 211, "last": 215, "built": false},
	{"key": "outline_halls", "name": "The Outline Halls", "region": 7, "first": 216, "last": 220, "built": false},
	{"key": "pattern_moulds", "name": "The Pattern Moulds", "region": 7, "first": 221, "last": 225, "built": false},
	{"key": "gathering", "name": "The Gathering", "region": 7, "first": 226, "last": 230, "built": false},
	{"key": "last_steps", "name": "The Last Steps", "region": 7, "first": 231, "last": 235, "built": false},
	{"key": "first_light", "name": "The First Light", "region": 7, "first": 236, "last": 240, "built": false},
	{"key": "anvil_plateaus", "name": "The Anvil Plateaus", "region": 8, "first": 241, "last": 245, "built": false},
	{"key": "feeding_channels", "name": "The Feeding Channels", "region": 8, "first": 246, "last": 250, "built": false},
]

# --- Places --------------------------------------------------------------------------------

## Effigies of a region are open once the player has reached it.
static func effigies_open(region: int, deepest_region: int) -> bool:
	return region >= 0 and region <= deepest_region

## Percent an Effigy gives: tier 0 cast, 1 tempered, 2 hallowed.
static func effigy_percent(region: int, tier: int) -> int:
	return MARKS[region].effigy_percent * EFFIGY_TIERS[tier].mult

## The Hollow shares the first ore scale with the second world, so its Effigies are priced one
## step down (a fifteenth) to keep every world dearer than the one before.
static func effigy_scale(region: int) -> float:
	return ore_scale(region) / (ORE_GROWTH if region == 0 else 1.0)

## Ore price of the nth purchase (0-based) of a tier in a world: a fortieth of the world's ore
## scale, growing 1.4 times per purchase, times the tier's cost factor.
static func effigy_cost(region: int, tier: int, nth: int) -> float:
	return effigy_scale(region) * 0.025 * pow(1.4, nth) * EFFIGY_TIERS[tier].cost

## Ore price of a world's whole Effigy set: every step of every tier, bought once.
static func effigy_set_cost(region: int) -> float:
	var total := 0.0
	for tier in range(EFFIGY_TIERS.size()):
		for nth in range(effigy_count(region)):
			total += effigy_cost(region, tier, nth)
	return total

## Ore price of a world's Colossus, built once: as much again as its whole Effigy set. It opens
## when the world is entered and gates nothing.
static func colossus_cost(region: int) -> float:
	return effigy_set_cost(region)

static func region_index_of_floor(floor_number: int) -> int:
	return clampi((floor_number - 1) / REGION_FLOORS, 0, REGIONS.size() - 1)

static func region_of_guardian(index: int) -> int:
	return mini(index / 10, REGIONS.size() - 1)

## The place of a guardian (0-based, one every third floor) inside its region, 0 to 9.
static func slot_of(index: int) -> int:
	return index % 10

static func floor_of_guardian(index: int) -> int:
	return (index + 1) * 3

static func is_deep(floor_number: int) -> bool:
	return region_index_of_floor(floor_number) > 0 and (floor_number - 1) % REGION_FLOORS + 1 >= DEEP_FROM

# --- Guardians -----------------------------------------------------------------------------

## The reward a guardian past the ladder gives: a role, what it gives here, and a small step.
## Empty for the Hollow's ten and for guardians past floor 250.
static func reward(index: int) -> Dictionary:
	var r := region_of_guardian(index)
	if r == 0 or floor_of_guardian(index) > LAST_FORGE_END:
		return {}
	var region: Dictionary = REGIONS[r]
	var slot := slot_of(index)
	if r == REGIONS.size() - 1:
		var at := index - r * 10
		if at >= LAST_FORGE_SLOTS.size():
			return {}
		slot = LAST_FORGE_SLOTS[at]
	var role: Dictionary = ROLES[slot]
	var gives := ""
	match role.main:
		"system": gives = region.system
		"slot": gives = region.slot
		"choice": gives = region.choice
		"ward": gives = region.ward
		"bridge": gives = region.bridge
		"cap": gives = region.cap
		"relief": gives = "a quarter of the Pressure comes off"
		"keystone": gives = "%s keystone: the system's capstone, a boon slot, the last quarter of the Pressure" % region.name
	if gives == "":
		gives = region.system if role.main == "system" else "the Last Forge joins the lines"
	return {"guardian": index, "floor": floor_of_guardian(index), "region": r, "slot": slot, "role": role.key, "main": role.main,
		"gives": gives, "step": STEP_BY_REGION[r]}

const LAST_FORGE_END: int = 249
const GUARDIANS: int = LAST_FORGE_END / 3  # guardians on the game's floors, the last on floor 249

## A region's guardian roles in order: the guardian (0-based) that grants each, its floor and
## what it gives. The Hollow's ten keep their ladder rewards, so they give the role's text.
static func roles(region_index: int) -> Array[Dictionary]:
	var slots: Array = LAST_FORGE_SLOTS if region_index == REGIONS.size() - 1 else range(ROLES.size())
	var out: Array[Dictionary] = []
	for n in range(slots.size()):
		var index: int = region_index * 10 + n
		var role: Dictionary = ROLES[slots[n]]
		var given: Dictionary = reward(index)
		out.append({"guardian": index, "floor": floor_of_guardian(index), "slot": slots[n], "key": role.key, "main": role.main,
			"gives": given.get("gives", role.text)})
	return out

## The Hazard of a deep floor by its short name, and "" on a floor without one.
static func hazard_name(floor_number: int) -> String:
	if not is_deep(floor_number):
		return ""
	var text: String = REGIONS[region_index_of_floor(floor_number)].hazard
	return text.get_slice(":", 0) if text.contains(":") else text

## A broken Seal's reward, "<region> Mastery": ore from that region's floors pays this percent for
## good (sections 1A and S5 of the plan). A sealed region has no Pressure left to cut it.
const MASTERY_PERCENT: int = 150

static func mastery_name(region_index: int) -> String:
	return "%s Mastery" % REGIONS[region_index].name

## Emberdeep's Hazard, Scald: every SCALD_EVERY-th rock broken on a deep floor vents and pauses
## automatic mining (the auto-strike and the automatons) for SCALD_TICKS ticks, until the
## region's ward guardian is beaten. The other Hazards come with their regions' stages.
const SCALD_EVERY: int = 5
const SCALD_TICKS: int = 40  # two seconds at 20 ticks a second

## The guardian (0-based) whose reward answers a region's Hazard, or -1 when it has none.
static func ward_guardian(region_index: int) -> int:
	for entry in roles(region_index):
		if entry.main == "ward":
			return entry.guardian
	return -1

## True on a deep Emberdeep floor while its ward guardian is still unbeaten.
static func scalds(floor_number: int, beaten: int) -> bool:
	var region := region_index_of_floor(floor_number)
	return region == 1 and is_deep(floor_number) and beaten <= ward_guardian(region)

## Quarters of a region's Pressure taken off after beating this many of the game's guardians.
static func quarters_off(region_index: int, beaten: int) -> int:
	if region_index == 0:
		return QUARTERS
	var quarters := 0
	var first := region_index * 10
	for g in range(first, mini(first + 10, beaten)):
		var entry := reward(g)
		if not entry.is_empty() and (entry.main == "relief" or entry.main == "keystone"):
			quarters += 1
	return mini(quarters, QUARTERS)

## The percent the ore haul is cut by in this region, given guardians beaten and a Works count.
## Works that pay "seal" or "cap" do not change it; only the guardians relieve the Pressure.
static func pressure_percent(region_index: int, beaten: int) -> float:
	var full: int = REGIONS[region_index].pressure
	var left := QUARTERS - quarters_off(region_index, beaten)
	return full * float(left) / float(QUARTERS)

# --- Works and the Seal ----------------------------------------------------------------------

## The ore a region measures its Works in: about a thousand in Emberdeep, growing by ORE_GROWTH a
## region, so the last Works of the Origin region ask for trillions. Income must grow the same way.
const ORE_BASE: float = 1000.0
const ORE_GROWTH: float = 15.0

static func ore_scale(region_index: int) -> float:
	return ORE_BASE * pow(ORE_GROWTH, maxi(region_index - 1, 0))

## 1.2 million, 3.4 billion and so on, for text.
static func short_number(value: float) -> String:
	var names := ["", " thousand", " million", " billion", " trillion", " quadrillion"]
	var tier := 0
	while value >= 1000.0 and tier < names.size() - 1:
		value /= 1000.0
		tier += 1
	return ("%d" % int(value) if tier == 0 else "%.1f" % value) + names[tier]

## The eight goals of a region, as readable text. Numbers are placeholders that grow with the region.
static func works(region_index: int) -> Array[Dictionary]:
	var region: Dictionary = REGIONS[region_index]
	var out: Array[Dictionary] = []
	for i in range(WORKS.size()):
		var w: Dictionary = WORKS[i]
		var text := ""
		match w.key:
			"clear": text = w.text % str(int(work_target(region_index, w.key)))
			"bastion": text = w.text % [str(region.wave), str(region.tier)]
			"deep": text = w.text % str(int(work_target(region_index, w.key)))
			"reforge": text = w.text
			_: text = w.text % short_number(work_target(region_index, w.key))
		out.append({"id": "%s.work.%d" % [region.key, i + 1], "region": region_index, "key": w.key, "pace": w.pace, "text": text, "pays": w.pays})
	return out

## The number a Work asks for: an amount of ore or bars, a floor, a wave, or a count of Reforges.
## Ore and bars count from the moment the region opened. `clear` is the floor to clear, three times.
static func work_target(region_index: int, key: String) -> float:
	var region: Dictionary = REGIONS[region_index]
	var place := 0
	for i in range(WORKS.size()):
		if WORKS[i].key == key:
			place = i + 1
	match key:
		"clear": return region.first + 4
		"deep": return region.first + DEEP_FROM
		"bastion": return region.wave
		"reforge": return 2
		"return_bars": return ore_scale(region_index - 1) * place
		"return_ore": return ore_scale(region_index - 2) * place
	return ore_scale(region_index) * place

## Whether the next region is open: the last guardian beaten, enough Works, and the Bastion record.
static func seal_ready(region_index: int, beaten: int, works_done: int, bastion_tier: int, bastion_wave: int) -> bool:
	var region: Dictionary = REGIONS[region_index]
	var guardians_needed: int = mini((region_index + 1) * 10, 83)
	return beaten >= guardians_needed and works_done >= WORKS_NEEDED and (bastion_tier > region.tier or (bastion_tier == region.tier and bastion_wave >= region.wave))

## Why the next region is still shut, in the order the player should meet them. Empty when open.
static func seal_needs(region_index: int, beaten: int, works_done: int, bastion_tier: int, bastion_wave: int) -> Array[String]:
	var region: Dictionary = REGIONS[region_index]
	var needs: Array[String] = []
	var guardians_needed: int = mini((region_index + 1) * 10, 83)
	if beaten < guardians_needed:
		needs.append("%d more guardians" % (guardians_needed - beaten))
	if works_done < WORKS_NEEDED:
		needs.append("%d more Works" % (WORKS_NEEDED - works_done))
	if not (bastion_tier > region.tier or (bastion_tier == region.tier and bastion_wave >= region.wave)):
		needs.append("wave %d at Bastion tier %d" % [region.wave, region.tier])
	return needs

# --- Boons ---------------------------------------------------------------------------------

## Boons a run may hold: one for the Hollow, one more for each region reached.
static func boon_slots(deepest_floor: int) -> int:
	var slots := 0
	for region in REGIONS:
		if deepest_floor >= region.first:
			slots += 1
	return slots

## The place of a subtheme inside its region, 1 to 6 (1 to 2 in the Last Forge).
static func tier_of_subtheme(index: int) -> int:
	var sub: Dictionary = SUBTHEMES[index]
	return (sub.first - REGIONS[sub.region].first) / 5 + 1

## The three boons offered at a subtheme: its region's three families, at the subtheme's tier.
static func offers(index: int) -> Array[Dictionary]:
	var sub: Dictionary = SUBTHEMES[index]
	var tier := tier_of_subtheme(index)
	var out: Array[Dictionary] = []
	for family in FAMILIES:
		if family.region == sub.region:
			out.append({"id": "boon.%s.%d" % [family.key, tier], "family": family.key, "name": family.name, "tier": tier,
				"amount": family.base * tier, "text": family.text % (family.base * tier), "subtheme": sub.key})
	return out
