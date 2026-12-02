extends RefCounted
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const Screens = preload("res://domains/screens.gd")
const Session = preload("res://domains/excavation_session.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Grid = preload("res://domains/mining/grid.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Large = preload("res://core/large.gd")
const Saved = preload("res://core/saved.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Materials = preload("res://content/materials.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Envelope = preload("res://persistence/save_envelope.gd")
const RunCodec = preload("res://domains/bastion/run_codec.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
# The largest save this build writes or reads. Kept under what the newer-version
# check reads, so that an older build leaves a newer save alone.
const MAX_BYTES: int = 262144
const NEWER_BYTES: int = 1048576
const LATER_LEVELS: Array[String] = ["swing", "sweep", "aim", "impact", "study", "grease", "salvage"] # Not in earlier saves.
const HEAT_MAX: int = 10000 # Most Heat a version 5 save could hold.
const BACKUPS: int = 5
const VERSION: int = 7 # The save version written here. 7 stores rock health as text.
const FEEDER_REFUND: int = 8 # Bars of the first material.
const BEST_TIERS_MAX: int = 100 # Most Bastion tier records a save may hold.
const SNAPSHOT_TICKS: int = 12000 # Play kept between the older backups: ten minutes.

var revision: int = 0 # Counts the saves of the open game.

# A codec follows one open game. All save sources share its offline time cursor.
var accounted_until: int = 0

func encode(s, timestamp: int) -> String:
	return JSON.stringify({"version":VERSION,"crit":{"rolls":str(s.crit.rolls),"dry":s.crit.dry},"guided_start":{"step":s.guide.step,"paused":s.guide.paused},"pins":s.pins,"stats":s.stats.encode(),"geodes":s.geodes.encode(),"veins":s.veins.encode(),"ventures":s.ventures.encode(),"tactics":s.tactics.encode(),"research":s.research.encode(),"market":s.market.encode(),"guardians":s.guardians.encode(),"lodes":s.lodes.encode(),"kegs":s.kegs.encode(),"bench":s.bench.encode(),"access":s.access,"fresh":s.fresh,"temper":s.temper,"heirlooms":s.heirlooms,"great_heirlooms":s.great_heirlooms,"heirloom_seed":s.heirloom_seed,"reforges":str(s.reforges),"tree":s.skills,"automata":encode_automata(s.automata),"levels":s.levels.merged({"feeder":0}),"xp":s.xp,"auto_refine":false,"ore_fraction":s.mining.ore_fraction,"marks":str(s.bastion.marks),"power":s.bastion.power,"automation_unlocked":s.automation_unlocked,"saved_at":str(timestamp),"floor":s.mining.floor_number,"nodes":s.mining.nodes.map(Large.to_text),"ores":counters(s.mining.ores),"stock":counters(s.refinery.stock),"batch":counters(s.refinery.batch),"remaining":s.refinery.remaining,"damage":s.damage,"auto":s.auto_enabled,"auto_ticks":s.auto_ticks,"chests":{"rocks":str(s.chests.rocks_broken),"caches":str(s.chests.caches_opened),"coffers":s.chests.coffers_opened},"deepest":s.mining.deepest,"repeat":s.mining.repeating,"respawn_ticks":mini(s.respawn_ticks,s.respawn_delay()-1),"defense":{"tier":s.bastion.tier,"workshop":s.bastion.workshop,"best":s.bastion.best},"bastion_runtime":RunCodec.encode(s.bastion)})

func bounded(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)

func counter(value: Variant) -> bool:
	return value is String and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value

func counters(values: Array[int]) -> Array:
	return values.map(func(value: int) -> String: return str(value))

# Fills `into` from a saved list of the same length.
func decode_counters(saved: Variant, into: Array[int]) -> bool:
	if not saved is Array or saved.size() != into.size():
		return false
	for i in range(into.size()):
		if not counter(saved[i]):
			return false
		into[i] = saved[i].to_int()
	return true

func decode(raw: String) -> Dictionary:
	var json := JSON.new() # Unlike parse_string, this does not log broken files as errors.
	if json.parse(raw) != OK:
		return {}
	var d = json.data
	if not d is Dictionary or not bounded(d.get("version"),1,VERSION):
		return {}
	if not counter(d.get("saved_at")):
		return {}
	# Versions 1 and 2 had ten floors, a pickaxe cap of 20 and softer deep rock.
	var current := int(d.version) >= 3
	var floors: int = Grid.MAX_FLOOR if current else 10
	var remaining := Saved.cut(d.get("remaining"),0,ProgressionBalance.refine_ticks)
	var auto_ticks := Saved.cut(d.get("auto_ticks"),0,MineBalance.strike_ticks-1)
	var held := Saved.level(d.get("damage"),1) if current else bounded(d.get("damage"),1,20)
	if not bounded(d.get("floor"),1,floors) or not held or remaining < 0 or auto_ticks < 0 or typeof(d.get("auto")) != TYPE_BOOL:
		return {}
	var nodes = d.get("nodes")
	if not nodes is Array or nodes.size() != 20:
		return {}
	var health := Grid.health_for(int(d.floor))
	# Since version 7 rock health is text, because it grows past what JSON numbers keep exact.
	var left: Array[float] = []
	for hp in nodes:
		var value := -1.0
		# A rock left healthier than the floor now allows is cut to the floor's health.
		if int(d.version) >= 7:
			value = minf(Large.from_text(hp), health) # Unreadable text stays below zero.
		elif bounded(hp,0,Saved.HELD_MAX if current else 8+(int(d.floor)-1)*2):
			value = minf(float(int(hp)), health)
		if value < 0:
			return {}
		left.append(value)
	var s = Session.new()
	s.mining.floor_number = int(d.floor)
	s.mining.nodes.assign(left)
	s.refinery.remaining = remaining
	if int(d.version) >= 4:
		if not decode_counters(d.get("ores"),s.mining.ores) or not decode_counters(d.get("stock"),s.refinery.stock) or not decode_counters(d.get("batch"),s.refinery.batch):
			return {}
	elif not decode_single_material(d,s):
		return {}
	# A running batch holds bars, an idle forge holds none, and every bar must fit.
	if (s.refinery.remaining > 0) != (s.refinery.batch_size() > 0):
		return {}
	for tier in range(Materials.BARS):
		if s.refinery.batch[tier] > 9223372036854775807 - s.refinery.stock[tier]:
			return {}
	s.damage = int(d.damage)
	if int(d.version) >= 2:
		if not counter(d.get("marks")) or not Saved.level(d.get("power"),1) or typeof(d.get("automation_unlocked")) != TYPE_BOOL:
			return {}
		s.bastion.marks = d.marks.to_int()
		s.bastion.power = int(d.power)
		s.automation_unlocked = d.automation_unlocked
	if d.has("chests"):
		var c = d.chests
		if not c is Dictionary or not counter(c.get("rocks")) or not counter(c.get("caches")):
			return {}
		var rocks: int = c.rocks.to_int()
		s.chests.rocks_broken = rocks
		# More may be open than these rocks now earn, if chests came to cost more.
		if c.caches.to_int() > rocks or not bounded(c.get("coffers"),0,mini(Saved.LEVEL_MAX, rocks)):
			return {}
		s.chests.caches_opened = c.caches.to_int()
		s.chests.coffers_opened = int(c.coffers)
	if current and not decode_forge(d, s):
		return {}
	# Before the skills, which skill study helps to pay for.
	s.ventures.restore(d.get("ventures"))
	if int(d.version) >= 5 and not (decode_reforge(d, s) and decode_skills(d, s) and decode_automata(d, s.automata)):
		return {}
	s.research.restore(d.get("research"), s.reforges) # Before the bonuses it feeds.
	s.market.restore(d.get("market"))
	s.apply_bonuses()
	# Optional so saves from before the refill countdown was kept still load.
	var respawn := Saved.cut(d.get("respawn_ticks", 0),0,s.respawn_delay()-1)
	if respawn < 0:
		return {}
	s.respawn_ticks = respawn
	# Optional so saves from before floor revisiting still load.
	if d.has("deepest") and not bounded(d.deepest,int(d.floor),floors):
		return {}
	s.mining.deepest = int(d.get("deepest", d.floor))
	if typeof(d.get("repeat", false)) != TYPE_BOOL:
		return {}
	s.mining.repeating = d.get("repeat", false)
	if d.has("defense") and not decode_defense(d.defense, s.bastion):
		return {}
	# A bad run does not cost the rest of the save. The caller decides what to do.
	var run_problem: String = RunCodec.restore(d.get("bastion_runtime"), s.bastion)
	s.auto_enabled = d.auto and s.automation_unlocked
	s.auto_ticks = auto_ticks
	# Existing players and unknown tutorial formats get an unobtrusive opt-in.
	var guide = d.get("guided_start")
	if guide is Dictionary and bounded(guide.get("step"), 0, s.guide.DONE) and typeof(guide.get("paused")) == TYPE_BOOL:
		s.guide.step = int(guide.step)
		s.guide.paused = guide.paused
	else:
		s.guide.paused = true
	# Optional, and never a reason to refuse a save.
	var xp: Variant = d.get("xp")
	if bounded(xp,0,Saved.HELD_MAX):
		s.xp = int(xp)
	s.pins = Screens.restore(d.get("pins"))
	s.geodes.restore(d.get("geodes"))
	s.stats.restore(d.get("stats"), s.reforges)
	# After the floors reached are known. It sets the deepest floor the dig may reach.
	# Version 6 dropped damage it could not read. From version 7 that rejects the save.
	if not s.guardians.restore(d.get("guardians"), s.best_floor()) and int(d.version) >= 7:
		return {}
	s.lodes.restore(d.get("lodes"))
	s.veins.restore(d.get("veins"))
	# After the Lode upgrades and fillings that size them.
	s.kegs.extra = s.ventures.bonus("keg_store")
	s.kegs.restore(d.get("kegs"), s.lodes)
	s.tactics.restore(d.get("tactics"))
	# A save without the list is from before the guardian ladder. Last, since it
	# reads what the save reached.
	s.access = Ladder.restore(d.access) if d.has("access") else Ladder.earned_before(s)
	s.fresh = Screens.known(d.get("fresh"))
	s.apply_bonuses()
	s.stats.settle(s.statistics_frame())
	var out := {"version":int(d.version),"session":s,"saved_at":d.saved_at.to_int()}
	if run_problem != "":
		out["run_problem"] = run_problem
	return out

# A file on disk is the game state in an envelope. Files from before the envelope
# hold the bare state.
func decode_file(raw: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(raw) != OK or not json.data is Dictionary:
		return {}
	if not json.data.has(Envelope.KEY):
		var bare := decode(raw)
		if not bare.is_empty():
			bare["revision"] = 0
		return bare
	var opened := Envelope.unpack(json.data)
	if opened.is_empty():
		return {}
	var loaded := decode(opened.state)
	if loaded.is_empty():
		return {}
	loaded.session.sim_ticks = opened.sim_ticks
	loaded.session.offline_ticks = opened.offline_ticks
	loaded["revision"] = opened.revision
	return loaded

# Before version 4 there was one ore and one bar; both become the first material.
func decode_single_material(d: Dictionary, s) -> bool:
	if not counter(d.get("ore")) or not counter(d.get("bars")):
		return false
	s.mining.ores[0] = d.ore.to_int()
	s.refinery.stock[0] = d.bars.to_int()
	var queued := 0
	if int(d.version) == 3:
		if not counter(d.get("queued")):
			return false
		queued = d.queued.to_int()
	if s.refinery.remaining == 0:
		return queued == 0
	if queued >= 9223372036854775807 - s.refinery.stock[0]:
		return false
	s.refinery.batch[0] = 1 + queued
	return true

# The critical hit counts. Saves from before them, and unreadable ones, start at none.
func _decode_crit(saved: Variant, s) -> void:
	if not saved is Dictionary:
		return
	var drawn: Variant = saved.get("rolls")
	var dry := Saved.cut(saved.get("dry"), 0, Saved.LEVEL_MAX)
	if drawn is String and drawn.length() <= 18 and drawn.is_valid_int() and drawn.to_int() >= 0 and dry >= 0:
		s.crit = {"rolls": drawn.to_int(), "dry": dry}

func decode_forge(d: Dictionary, s) -> bool:
	var saved = d.get("levels")
	if not saved is Dictionary or not bounded(d.get("ore_fraction"),0,99):
		return false
	for id in s.levels:
		if not Saved.level(saved.get(id)):
			if id in LATER_LEVELS:
				continue
			return false
		s.levels[id] = int(saved[id])
	_decode_crit(d.get("crit"), s)
	# Auto-feed has been removed; bars come only from the Forge. Whoever bought it
	# gets the price back. It is saved as unbought, so this happens once.
	if bounded(saved.get("feeder"),1,1):
		s.refinery.add(0, clampi(FEEDER_REFUND, 0, s.refinery.LIMIT - s.refinery.stock[0] - s.refinery.batch[0]))
	s.mining.ore_fraction = int(d.ore_fraction)
	return true

# Optional, so older saves still load. The first skill tree was saved under
# "skills"; that key is no longer read, so every point spent in it is free again.
func decode_skills(d: Dictionary, s) -> bool:
	var owned: Variant = d.get("tree", [])
	if not SkillTree.sound(owned):
		return false
	# More spent than earned means a price or a source of points changed. The tree
	# is then left empty, so every point is free to spend again.
	if SkillTree.spent(owned) <= SkillTree.earned(s):
		s.skills.assign(owned)
	return true

func encode_automata(a) -> Dictionary:
	return {"cogs":str(a.cogs),"fraction":a.cog_fraction,"count":a.count,"power":a.power,"speed":a.speed,"reach":a.reach,"shells":a.shells,"worn":a.worn,"ticks":a.ticks,"work":a.encode_work()}

# Missing in saves from before automatons.
func decode_automata(d: Dictionary, a) -> bool:
	if not d.has("automata"):
		return true
	var saved: Variant = d.automata
	if not saved is Dictionary or not counter(saved.get("cogs")) or not bounded(saved.get("fraction"),0,99) or not Saved.level(saved.get("count")):
		return false
	var ticks := Saved.cut(saved.get("ticks"),0,AutomataBalance.swing_ticks-1)
	if ticks < 0:
		return false
	for id in AutomataBalance.tracks:
		if not Saved.level(saved.get(id)):
			return false
	var shells: Variant = saved.get("shells")
	var worn: Variant = saved.get("worn")
	if not shells is Array or not worn is Array or worn.size() != int(saved.count):
		return false
	var owned: Dictionary = {}
	for id in shells:
		if typeof(id) != TYPE_STRING or not Swarm.SHELLS.has(id) or owned.has(id):
			return false
		owned[id] = false # Not worn yet.
	for id in worn:
		if typeof(id) != TYPE_STRING or (id != "" and owned.get(id, true)):
			return false
		if id != "":
			owned[id] = true
	# Upgrades and shells need an automaton.
	if int(saved.count) == 0 and (not shells.is_empty() or int(saved.power)+int(saved.speed)+int(saved.reach) > 0):
		return false
	a.cogs = int(saved.cogs)
	a.cog_fraction = int(saved.fraction)
	a.count = int(saved.count)
	a.power = int(saved.power)
	a.speed = int(saved.speed)
	a.reach = int(saved.reach)
	a.ticks = ticks
	a.shells.assign(shells)
	a.worn.assign(worn)
	a.restore_work(saved.get("work"),Grid.MAX_FLOOR,Grid.NODE_COUNT)
	return true

# Held and spent Temper must fit the maximum saved-level payment and historical
# floor-era ceiling. This is a conservative ownership check, not an earning ledger.
# Version 5 paid Heat instead; it becomes the same amount of unspent Temper.
func decode_reforge(d: Dictionary, s) -> bool:
	if not counter(d.get("reforges")):
		return false
	var count: int = d.reforges.to_int()
	if count > Reforge.COUNT_MAX:
		return false
	var held: Variant = d.get("temper")
	var most: int = maxi(Reforge.most_per_reforge(), PrestigeBalance.LEGACY_BONUSED_PAY_CEILING)
	var owned: Dictionary = {}
	if int(d.version) == 5:
		held = d.get("heat")
		if not bounded(held,0,HEAT_MAX):
			return false
		most = PrestigeBalance.LEGACY_BASE_PAY_CEILING
	else:
		var saved: Variant = d.get("heirlooms")
		if not bounded(held,0,Reforge.TEMPER_MAX) or not Heirlooms.valid(saved) or not bounded(d.get("heirloom_seed"),0,Heirlooms.SEED_MAX):
			return false
		for id in saved:
			owned[id] = int(saved[id])
		s.heirloom_seed = int(d.heirloom_seed)
		s.bench.restore(d.get("bench")) # Its Temper counts as spent.
	var earned: int = int(held) + Heirlooms.spent(owned) + s.bench.spent()
	# Optional. What is wrong in it, or could not have been paid for, is left out.
	var saved_great: Variant = d.get("great_heirlooms", {}) if int(d.version) > 5 else {}
	var great := Heirlooms.restore_great(saved_great)
	var dropped: bool = not saved_great is Dictionary or great.size() != saved_great.size()
	if earned + Heirlooms.great_spent(great) > count * most:
		great = {}
		dropped = true
	earned += Heirlooms.great_spent(great)
	# Temper that went into something left out cannot be counted.
	if (earned < mini(count, HEAT_MAX) and not dropped) or earned > count * most:
		return false
	s.reforges = count
	s.temper = int(held)
	s.heirlooms = owned
	s.great_heirlooms = great
	return true

func decode_defense(saved: Variant, bastion) -> bool:
	if not saved is Dictionary or not saved.get("workshop") is Dictionary or not saved.get("best") is Array:
		return false
	# A record per tier. A shorter list is from a game with fewer tiers, and records
	# of tiers no longer offered are kept.
	if saved.best.is_empty() or saved.best.size() > BEST_TIERS_MAX:
		return false
	if saved.best.size() > bastion.best.size():
		bastion.best.resize(saved.best.size())
	for i in range(saved.best.size()):
		if not bounded(saved.best[i],0,bastion.MAX_BEST):
			return false
		bastion.best[i] = int(saved.best[i])
	for stat in bastion.STATS:
		if not Saved.level(saved.workshop.get(stat)):
			return false
		bastion.workshop[stat] = int(saved.workshop[stat])
	if not bounded(saved.get("tier"),1,bastion.best.size()):
		return false
	bastion.tier = int(saved.tier)
	return true

# Research raises it by whole hours and the Night Lantern by minutes, up to the
# cap. What finishes while away counts from the next time away.
static func offline_limit(s) -> int:
	return mini(ProgressionBalance.offline_seconds_most, ProgressionBalance.offline_seconds + 3600 * s.research.bonus("offline") + 60 * Heirlooms.great_bonus(s.great_heirlooms, "lantern"))

# All of it at once.
func catch_up(s, saved_at: int, now: int) -> int:
	var job := start_catch_up(s, saved_at, now)
	step_catch_up(s, job, job.left)
	return job.seconds

# In steps: start once, then step until it returns true. The session is only half
# caught up in between, so it must not be saved or played until then.
func start_catch_up(s, saved_at: int, now: int) -> Dictionary:
	var start := maxi(accounted_until, saved_at)
	accounted_until = maxi(start, now)
	var seconds := clampi(accounted_until - start, 0, offline_limit(s))
	# Provisions rest while away unless meals are allowed to work then.
	s.ventures.farm.set_away(s, true)
	return {"seconds": seconds, "left": seconds*10, "done": false}

# Works through up to `ticks` more. The result is the same however it is cut up.
func step_catch_up(s, job: Dictionary, ticks: int) -> bool:
	if job.done:
		return true
	var wanted := mini(ticks, job.left)
	while wanted > 0:
		var batch := mini(wanted,1200)
		s.advance(batch)
		wanted -= batch
		job.left -= batch
	if job.left == 0:
		s.ventures.farm.set_away(s, false)
		s.offline_ticks += job.seconds*10
		job.done = true
	return job.done

func read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length() > MAX_BYTES:
		return {}
	return decode_file(f.get_as_text())

func is_newer(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path,FileAccess.READ)
	# A newer build may allow larger files than this one reads.
	if f == null or f.get_length() > NEWER_BYTES:
		return false
	var json := JSON.new()
	return json.parse(f.get_as_text()) == OK and json.data is Dictionary and Envelope.is_newer(json.data)

func load_slot(path: String) -> Dictionary:
	var data := read_valid(path)
	return read_valid(path+".bak") if data.is_empty() else data

# Opens the newest readable save. `slot` is the file the game writes; `older`
# files are only read. If only its Bastion run is unusable, nothing is renamed,
# saving is off and `recovery` holds what `recover` needs. A file in the slot that cannot be read is renamed, never
# deleted, so that saving cannot write over it. If a newer build wrote any of the
# slot's files, nothing is loaded or renamed and saving is off. Returns what was
# loaded, whether the slot is safe to write, and what the player should be told.
func open_slots(slot: String, older: Array[String], timestamp: int) -> Dictionary:
	var loaded: Dictionary = {}
	var found := -1 # Which of the slot's files was loaded: 0 is the slot itself.
	var rejected: Array[int] = []
	var can_save := true
	var files := slot_files(slot)
	if files.any(is_newer):
		revision = 0
		accounted_until = timestamp
		return {"loaded":{},"can_save":false,"notice":"This save is from a newer version of the game. Update the game to continue. Saving is off."}
	for i in range(files.size()):
		if not FileAccess.file_exists(files[i]):
			continue
		var data := read_valid(files[i])
		if loaded.is_empty() and data.has("run_problem"):
			revision = int(data.get("revision", 0))
			accounted_until = int(data.saved_at)
			return {"loaded":data,"can_save":false,"notice":"","recovery":{"problem":data.run_problem,"file":i,"backup":_clean_file(files, i + 1)}}
		if data.is_empty():
			rejected.append(i)
			if not set_aside(files[i],timestamp):
				can_save = false
		elif loaded.is_empty():
			loaded = data
			found = i
	var from_older := false
	for path in older:
		if loaded.is_empty():
			loaded = load_slot(path)
			from_older = not loaded.is_empty()
	revision = int(loaded.get("revision", 0))
	var notice := ""
	if not rejected.is_empty():
		notice = "Your latest save could not be read. " if rejected.has(0) else "A backup could not be read. "
		if loaded.is_empty():
			notice += "A new game was started. "
		elif from_older:
			notice += "An older save was loaded. "
		elif found == 1:
			notice += "The backup was loaded. "
		elif found > 1:
			notice += "An earlier backup was loaded. "
		notice += "The unreadable file was kept under a new name." if can_save else "It could not be moved, so saving is off."
	accounted_until = timestamp if loaded.is_empty() else int(loaded.saved_at)
	return {"loaded":loaded,"can_save":can_save,"notice":notice}

# The first file from `start` on that loads whole, or -1.
func _clean_file(files: Array[String], start: int) -> int:
	for i in range(start, files.size()):
		var data := read_valid(files[i])
		if not data.is_empty() and not data.has("run_problem"):
			return i
	return -1

# Settles a save whose run could not be used: either the whole backup is loaded,
# or the rest of the save goes on without the run. The files that could not be
# used are kept under new names. Returns the same shape as `open_slots`.
func recover(slot: String, recovery: Dictionary, use_backup: bool, timestamp: int) -> Dictionary:
	var files := slot_files(slot)
	var chosen: int = recovery.backup if use_backup else recovery.file
	if chosen < 0:
		return {}
	var loaded := read_valid(files[chosen])
	if loaded.is_empty():
		return {}
	var kept := true
	for i in range(files.size()):
		var data := read_valid(files[i])
		if data.has("run_problem"):
			kept = set_aside(files[i], timestamp) and kept
	loaded.erase("run_problem")
	revision = int(loaded.get("revision", 0))
	accounted_until = int(loaded.saved_at)
	var notice := "The backup was loaded. " if use_backup else "Continuing without the Bastion run. "
	notice += "The unreadable file was kept under a new name." if kept else "It could not be moved, so saving is off."
	return {"loaded":loaded,"can_save":kept,"notice":notice}

# The slot, then its backups from newest to oldest.
func slot_files(slot: String) -> Array[String]:
	var files: Array[String] = [slot, slot+".bak"]
	for n in range(2, BACKUPS+1):
		files.append("%s.bak%d" % [slot, n])
	return files

func copy_file(from: String, to: String) -> bool:
	return DirAccess.copy_absolute(ProjectSettings.globalize_path(from),ProjectSettings.globalize_path(to)) == OK

func move_file(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from),ProjectSettings.globalize_path(to)) == OK

# .bak is always the previous save. The older backups are spaced by play time, so
# that saving every few seconds does not push all of them past a recent mistake.
# This runs before .bak is replaced. A failure here does not stop the save.
func keep_history(slot: String) -> void:
	var files := slot_files(slot)
	var newest := read_valid(files[1])
	if newest.is_empty():
		return
	var kept := read_valid(files[2])
	if not kept.is_empty() and absi(newest.session.sim_ticks - kept.session.sim_ticks) < SNAPSHOT_TICKS:
		return
	# Copy first, so that a failed copy does not cost the oldest backup.
	var staged := files[2]+".tmp"
	if not copy_file(files[1], staged):
		return
	for i in range(BACKUPS, 2, -1):
		if FileAccess.file_exists(files[i-1]) and not move_file(files[i-1], files[i]):
			return
	move_file(staged, files[2])

# Before the first write over a save from an older version, keeps a copy that is
# never rotated out. After a backup was loaded, the old save is in .bak. False
# only when there is a save to keep and it could not be copied.
func keep_old_version(slot: String) -> bool:
	for path in [slot, slot+".bak"]:
		var data := read_valid(path)
		if data.is_empty():
			continue
		if data.version >= VERSION:
			return true
		var target := "%s.v%d-backup" % [slot, data.version]
		var extra := 1
		while FileAccess.file_exists(target):
			if FileAccess.get_file_as_bytes(target) == FileAccess.get_file_as_bytes(path):
				return true
			extra += 1
			target = "%s.v%d-backup.%d" % [slot, data.version, extra]
		return copy_file(path, target)
	return true

func set_aside(path: String, timestamp: int) -> bool:
	var target := "%s.rejected.%d" % [path,timestamp]
	var extra := 1
	while FileAccess.file_exists(target):
		target = "%s.rejected.%d.%d" % [path,timestamp,extra]
		extra += 1
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(target)) == OK

func _whole_save(data: Dictionary) -> bool:
	return not data.is_empty() and not data.has("run_problem")

func save_slot(path: String, s, timestamp: int) -> bool:
	accounted_until = maxi(accounted_until, timestamp)
	var raw := encode(s,accounted_until)
	if not _whole_save(decode(raw)):
		return false
	var sealed := Envelope.pack(raw, revision+1, s.sim_ticks, s.offline_ticks)
	if sealed.to_utf8_buffer().size() > MAX_BYTES:
		return false
	var temp := path+".tmp"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(sealed)
	f.flush()
	var error := f.get_error()
	f.close()
	if error != OK or not _whole_save(read_valid(temp)):
		return false
	if not keep_old_version(path):
		return false
	if not read_valid(path).is_empty():
		keep_history(path)
		if not copy_file(path, path+".bak"):
			return false
	if not move_file(temp, path):
		return false
	revision += 1
	return true
