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
const World=preload("res://simulation/world.gd")
const CatchUp=preload("res://simulation/catch_up.gd")
const Content=preload("res://content/persistence.gd")
const MAX_BYTES=Content.MAX_BYTES
const NEWER_BYTES=Content.NEWER_BYTES
const LATER_LEVELS=Content.LATER_LEVELS
const HEAT_MAX=Content.HEAT_MAX
const BACKUPS=Content.BACKUPS
const VERSION=Content.VERSION
const FEEDER_REFUND=Content.FEEDER_REFUND
const BEST_TIERS_MAX=Content.BEST_TIERS_MAX
const SNAPSHOT_TICKS=Content.SNAPSHOT_TICKS

var _provider=World.create_persistence()
func provider():return _provider
func revision()->int:return _provider.revision()
func accounted_until()->int:return _provider.accounted_until()
func account_until(timestamp:int)->void:_provider.account_until(timestamp)
func _context(source=null):return World.save_context(func():return Session.new(),source,copy_file,move_file,func(s,wanted,most,engine):return CatchUp.advance(World,s,wanted,most,engine))

func encode(s, timestamp: int) -> String:
	return _provider.encode(_context(s),timestamp)

func bounded(value: Variant, low: int, high: int) -> bool:
	return Content.bounded(value,low,high)

func counter(value: Variant) -> bool:
	return Content.counter(value)

func counters(values: Array[int]) -> Array:
	return Content.counters(values)

func decode_counters(saved: Variant, into: Array[int]) -> bool:
	return Content.decode_counters(saved,into)

func decode(raw: String) -> Dictionary:
	return _provider.decode(_context(null),raw)

func decode_file(raw: String) -> Dictionary:
	return _provider.decode_file(_context(null),raw)

func decode_single_material(d: Dictionary, s) -> bool:
	return World.save_decode_single_material(d,s)

func _decode_crit(saved:Variant,s)->void:
	World.save__decode_crit(saved,s)

func decode_forge(d: Dictionary, s) -> bool:
	return World.save_decode_forge(d,s)

func decode_skills(d: Dictionary, s) -> bool:
	return World.save_decode_skills(d,s)

func encode_automata(a) -> Dictionary:
	return World.save_encode_automata(a)

func decode_automata(d: Dictionary, a) -> bool:
	return World.save_decode_automata(d,a)

func decode_reforge(d:Dictionary,s)->bool:
	return World.save_decode_reforge(d,s)

func decode_defense(saved:Variant,bastion)->bool:
	return World.save_decode_defense(saved,bastion)

static func offline_limit(s) -> int:
	return World.save_offline_limit(s)

func catch_up(s, saved_at: int, now: int) -> int:
	return _provider.catch_up(_context(s),saved_at,now)

func start_catch_up(s, saved_at: int, now: int) -> Dictionary:
	return _provider.start_catch_up(_context(s),saved_at,now)

func step_catch_up(s, job: Dictionary, ticks: int) -> bool:
	return _provider.step_catch_up(_context(s),job,ticks)

func read_valid(path: String) -> Dictionary:
	return _provider.read_valid(_context(null),path)

func is_newer(path: String) -> bool:
	return _provider.is_newer(path)

func load_slot(path: String) -> Dictionary:
	return _provider.load_slot(_context(null),path)

func open_slots(slot: String, older: Array[String], timestamp: int) -> Dictionary:
	return _provider.open_slots(_context(null),slot,older,timestamp)

func _clean_file(files: Array[String], start: int) -> int:
	return _provider._clean_file(_context(null),files,start)

func recover(slot: String, recovery: Dictionary, use_backup: bool, timestamp: int) -> Dictionary:
	return _provider.recover(_context(null),slot,recovery,use_backup,timestamp)

func slot_files(slot: String) -> Array[String]:
	return _provider.slot_files(slot)

func copy_file(from: String, to: String) -> bool:
	return _provider.copy_file(from,to)

func move_file(from: String, to: String) -> bool:
	return _provider.move_file(from,to)

func keep_history(slot: String) -> void:
	_provider.keep_history(_context(null),slot)

func keep_old_version(slot: String) -> bool:
	return _provider.keep_old_version(_context(null),slot)

func set_aside(path: String, timestamp: int) -> bool:
	return _provider.set_aside(path,timestamp)

func _whole_save(data: Dictionary) -> bool:
	return _provider._whole_save(data)

func save_slot(path: String, s, timestamp: int) -> bool:
	return _provider.save_slot(_context(s),path,timestamp)
