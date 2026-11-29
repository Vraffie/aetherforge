extends RefCounted
const Session = preload("res://domains/excavation_session.gd")
const MAX_OFFLINE_SECONDS: int = 3600

func encode(s, timestamp: int) -> String:
	return JSON.stringify({"version":1,"saved_at":str(timestamp),"floor":s.mining.floor_number,"nodes":s.mining.nodes,"ore":str(s.mining.ore),"bars":str(s.refinery.bars),"remaining":s.refinery.remaining,"damage":s.damage,"auto":s.auto_enabled,"auto_ticks":s.auto_ticks})

func bounded(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)

func counter(value: Variant) -> bool:
	return value is String and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value

func decode(raw: String) -> Dictionary:
	var d = JSON.parse_string(raw)
	if not d is Dictionary or d.get("version") != 1:
		return {}
	for key in ["ore","bars","saved_at"]:
		if not counter(d.get(key)):
			return {}
	if not bounded(d.get("floor"),1,10) or not bounded(d.get("damage"),1,20) or not bounded(d.get("remaining"),0,60) or not bounded(d.get("auto_ticks"),0,9) or typeof(d.get("auto")) != TYPE_BOOL:
		return {}
	var nodes = d.get("nodes")
	if not nodes is Array or nodes.size() != 20:
		return {}
	for hp in nodes:
		if not bounded(hp,0,8+(int(d.floor)-1)*2):
			return {}
	if int(d.remaining) > 0 and d.bars.to_int() == 9223372036854775807:
		return {}
	var s = Session.new()
	s.mining.floor_number = int(d.floor)
	for i in range(20):
		s.mining.nodes[i] = int(nodes[i])
	s.mining.ore = d.ore.to_int()
	s.refinery.bars = d.bars.to_int()
	s.refinery.remaining = int(d.remaining)
	s.damage = int(d.damage)
	s.auto_enabled = d.auto
	s.auto_ticks = int(d.auto_ticks)
	return {"session":s,"saved_at":d.saved_at.to_int()}

func catch_up(s, saved_at: int, now: int) -> int:
	var seconds := clampi(now-saved_at,0,MAX_OFFLINE_SECONDS)
	var ticks := seconds*20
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
