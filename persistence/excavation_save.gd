extends RefCounted
const Session = preload("res://domains/excavation_session.gd")
const Grid = preload("res://domains/mining/grid.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const MAX_OFFLINE_SECONDS: int = 3600

func encode(s, timestamp: int) -> String:
	return JSON.stringify({"version":3,"levels":s.levels,"queued":str(s.refinery.queued),"auto_refine":s.auto_refine,"ore_fraction":s.mining.ore_fraction,"marks":str(s.bastion.marks),"power":s.bastion.power,"automation_unlocked":s.automation_unlocked,"saved_at":str(timestamp),"floor":s.mining.floor_number,"nodes":s.mining.nodes,"ore":str(s.mining.ore),"bars":str(s.refinery.bars),"remaining":s.refinery.remaining,"damage":s.damage,"auto":s.auto_enabled,"auto_ticks":s.auto_ticks,"chests":{"rocks":str(s.chests.rocks_broken),"caches":str(s.chests.caches_opened),"coffers":s.chests.coffers_opened},"deepest":s.mining.deepest,"repeat":s.mining.repeating,"defense":{"tier":s.bastion.tier,"workshop":s.bastion.workshop,"best":s.bastion.best}})

func bounded(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)

func counter(value: Variant) -> bool:
	return value is String and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value

func decode(raw: String) -> Dictionary:
	var d = JSON.parse_string(raw)
	if not d is Dictionary or not bounded(d.get("version"),1,3):
		return {}
	for key in ["ore","bars","saved_at"]:
		if not counter(d.get(key)):
			return {}
	# Versions 1 and 2 had ten floors, a pickaxe cap of 20 and softer deep rock.
	var current := int(d.version) == 3
	var floors: int = Grid.MAX_FLOOR if current else 10
	if not bounded(d.get("floor"),1,floors) or not bounded(d.get("damage"),1,Upgrades.TRACKS.pickaxe.max if current else 20) or not bounded(d.get("remaining"),0,60) or not bounded(d.get("auto_ticks"),0,9) or typeof(d.get("auto")) != TYPE_BOOL:
		return {}
	var nodes = d.get("nodes")
	if not nodes is Array or nodes.size() != 20:
		return {}
	var health: int = Grid.health_for(int(d.floor))
	for hp in nodes:
		if not bounded(hp,0,health if current else 8+(int(d.floor)-1)*2):
			return {}
	if int(d.remaining) > 0 and d.bars.to_int() == 9223372036854775807:
		return {}
	var s = Session.new()
	s.mining.floor_number = int(d.floor)
	for i in range(20):
		s.mining.nodes[i] = mini(int(nodes[i]), health)
	s.mining.ore = d.ore.to_int()
	s.refinery.bars = d.bars.to_int()
	s.refinery.remaining = int(d.remaining)
	s.damage = int(d.damage)
	if int(d.version) >= 2:
		if not counter(d.get("marks")) or not bounded(d.get("power"),1,20) or typeof(d.get("automation_unlocked")) != TYPE_BOOL:
			return {}
		s.bastion.marks = d.marks.to_int()
		s.bastion.power = int(d.power)
		s.automation_unlocked = d.automation_unlocked
	if d.has("chests"):
		var c = d.chests
		if not c is Dictionary or not counter(c.get("rocks")) or not counter(c.get("caches")):
			return {}
		var rocks: int = c.rocks.to_int()
		if c.caches.to_int() > rocks / s.chests.CACHE_ROCKS or not bounded(c.get("coffers"),0,mini(rocks / s.chests.COFFER_ROCKS, s.chests.MAX_COFFERS)):
			return {}
		s.chests.rocks_broken = rocks
		s.chests.caches_opened = c.caches.to_int()
		s.chests.coffers_opened = int(c.coffers)
	if current and not decode_forge(d, s):
		return {}
	s.apply_bonuses()
	# Optional so saves from before floor revisiting still load.
	if d.has("deepest") and not bounded(d.deepest,int(d.floor),floors):
		return {}
	s.mining.deepest = int(d.get("deepest", d.floor))
	if typeof(d.get("repeat", false)) != TYPE_BOOL:
		return {}
	s.mining.repeating = d.get("repeat", false)
	if d.has("defense") and not decode_defense(d.defense, s.bastion):
		return {}
	s.auto_enabled = d.auto and s.automation_unlocked
	s.auto_ticks = int(d.auto_ticks)
	return {"session":s,"saved_at":d.saved_at.to_int()}

func decode_forge(d: Dictionary, s) -> bool:
	var saved = d.get("levels")
	if not saved is Dictionary or not counter(d.get("queued")) or typeof(d.get("auto_refine")) != TYPE_BOOL or not bounded(d.get("ore_fraction"),0,99):
		return false
	for id in s.levels:
		if not bounded(saved.get(id),0,Upgrades.TRACKS[id].max):
			return false
		s.levels[id] = int(saved[id])
	var queued: int = d.queued.to_int()
	if queued > 0 and (s.refinery.remaining == 0 or queued >= 9223372036854775807 - s.refinery.bars):
		return false
	s.refinery.queued = queued
	s.auto_refine = d.auto_refine and s.levels.feeder > 0
	s.mining.ore_fraction = int(d.ore_fraction)
	return true

func decode_defense(saved: Variant, bastion) -> bool:
	if not saved is Dictionary or not saved.get("workshop") is Dictionary or not saved.get("best") is Array:
		return false
	if saved.best.size() != bastion.MAX_TIER:
		return false
	for i in range(bastion.MAX_TIER):
		if not bounded(saved.best[i],0,bastion.MAX_BEST):
			return false
		bastion.best[i] = int(saved.best[i])
	for stat in bastion.STATS:
		if not bounded(saved.workshop.get(stat),0,bastion.WORKSHOP_MAX):
			return false
		bastion.workshop[stat] = int(saved.workshop[stat])
	if not bounded(saved.get("tier"),1,bastion.unlocked_tier()):
		return false
	bastion.tier = int(saved.tier)
	return true

func catch_up(s, saved_at: int, now: int) -> int:
	var seconds := clampi(now-saved_at,0,MAX_OFFLINE_SECONDS)
	var ticks := seconds*10
	while ticks > 0:
		var batch := mini(ticks,1200)
		s.advance(batch)
		ticks -= batch
	return seconds

func read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length() > 65536:
		return {}
	return decode(f.get_as_text())

func load_slot(path: String) -> Dictionary:
	var data := read_valid(path)
	return read_valid(path+".bak") if data.is_empty() else data

func save_slot(path: String, s, timestamp: int) -> bool:
	var raw := encode(s,timestamp)
	if decode(raw).is_empty():
		return false
	var temp := path+".tmp"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(raw)
	f.flush()
	var error := f.get_error()
	f.close()
	if error != OK or read_valid(temp).is_empty():
		return false
	if not read_valid(path).is_empty():
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".bak")) != OK:
			return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path)) == OK
