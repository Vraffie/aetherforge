extends RefCounted
## Save IO, recovery and UTC budget owner. Aggregate dispatch is a transient port.
const Content=preload("res://content/persistence.gd")
const Envelope=preload("res://content/save_envelope.gd")
const Context=preload("res://contracts/save_context.gd")
const MAX_BYTES=Content.MAX_BYTES
const NEWER_BYTES=Content.NEWER_BYTES
const BACKUPS=Content.BACKUPS
const VERSION=Content.VERSION
const SNAPSHOT_TICKS=Content.SNAPSHOT_TICKS

var _revision:int=0
var _accounted_until:int=0
func revision()->int:return _revision
func accounted_until()->int:return _accounted_until
func account_until(timestamp:int)->void:_accounted_until=maxi(_accounted_until,timestamp)
func metadata()->Dictionary:return {"revision":str(_revision),"accounted_until":str(_accounted_until)}
func restore_metadata(saved:Variant)->bool:
	if saved==null:return true
	if not saved is Dictionary or not Content.counter(saved.get("revision")) or not Content.counter(saved.get("accounted_until")):return false
	_revision=saved.revision.to_int();_accounted_until=saved.accounted_until.to_int()
	return true
func unlocked()->bool:return true
func reforge_policy()->String:return "kept"

func encode(ctx:Context,timestamp:int)->String:
	return JSON.stringify(ctx.snapshot(timestamp))

func decode(ctx:Context,raw: String) -> Dictionary:
	var json := JSON.new() # Unlike parse_string, this does not log broken files as errors.
	if json.parse(raw) != OK:
		return {}
	var d = json.data
	if not d is Dictionary or not Content.bounded(d.get("version"),1,VERSION):
		return {}
	if not Content.counter(d.get("saved_at")):
		return {}
	return ctx.restore_state(d)

func decode_file(ctx:Context,raw: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(raw) != OK or not json.data is Dictionary:
		return {}
	if not json.data.has(Envelope.KEY):
		var bare := decode(ctx,raw)
		if not bare.is_empty():
			bare["revision"] = 0
		return bare
	var opened := Envelope.unpack(json.data)
	if opened.is_empty():
		return {}
	var loaded := decode(ctx,opened.state)
	if loaded.is_empty():
		return {}
	if not ctx.restore_clock(loaded,opened.sim_ticks,opened.offline_ticks):return {}
	loaded["revision"] = opened.revision
	return loaded

# Before version 4 there was one ore and one bar; both become the first material.

# Catch-up ticks played one by one at most; a longer absence uses the coarse
# engine when the context has one.
const FINE_TICKS: int = 12000

# Marks the last finished catch-up paid for the closed-app time.
var idle_marks_last: int = 0
const TICKS_PER_SECOND: int = 20

func catch_up(ctx:Context, saved_at: int, now: int) -> int:
	var job := start_catch_up(ctx, saved_at, now)
	step_catch_up(ctx, job, job.left)
	return job.seconds

# In steps: start once, then step until it returns true. The session is only half
# caught up in between, so it must not be saved or played until then.

func start_catch_up(ctx:Context, saved_at: int, now: int) -> Dictionary:
	if not ctx.ready():return {"seconds":0,"ticks":0,"away":0,"counted":0,"percent":100,"left":0,"done":true}
	var start := maxi(_accounted_until, saved_at)
	_accounted_until = maxi(start, now)
	var away := _accounted_until - start
	var reading: Dictionary = ctx.clock()
	var counted := clampi(away, 0, int(reading.get("limit",0)))
	var percent := clampi(int(reading.get("percent",100)), 1, 100)
	# Only part of the counted time is played out, at the game's twenty ticks a
	# second: "seconds" is the play time credited, "ticks" the same in ticks.
	var ticks := counted * TICKS_PER_SECOND * percent / 100
	# Provisions rest while away unless meals are allowed to work then.
	ctx.away(true)
	var job := {"seconds": ticks / TICKS_PER_SECOND, "ticks": ticks, "away": away, "counted": counted, "percent": percent, "left": ticks, "done": false}
	# What is held now, for the Chronicle entry when the absence is played out.
	if ctx.has("holdings"):
		job.before = ctx.holdings()
	# Short absences are played tick by tick; longer ones in coarse steps.
	if job.left > FINE_TICKS:
		job.engine = {}
	return job

# Works through up to `ticks` more. Without the coarse engine the result is the
# same however it is cut up; with it, nearly the same.

func step_catch_up(ctx:Context, job: Dictionary, ticks: int) -> bool:
	if job.done:
		return true
	if not ctx.ready():return false
	var wanted := mini(ticks, job.left)
	# The coarse engine when there is one: it may run past `wanted`, never past
	# what is left.
	if job.has("engine") and ctx.has("advance_away"):
		while wanted > 0:
			var moved := clampi(ctx.advance_away(wanted, job.left, job.engine), 1, job.left)
			wanted -= moved
			job.left -= moved
	while wanted > 0:
		var batch := mini(wanted,1200)
		ctx.advance(batch)
		wanted -= batch
		job.left -= batch
	if job.left == 0:
		ctx.away(false)
		ctx.credit_away(job.ticks)
		idle_marks_last = ctx.idle(job.seconds)
		ctx.chronicle(job)
		job.done = true
	return job.done

func read_valid(ctx:Context,path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length() > MAX_BYTES:
		return {}
	return decode_file(ctx,f.get_as_text())

func is_newer(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path,FileAccess.READ)
	# A newer build may allow larger files than this one reads.
	if f == null or f.get_length() > NEWER_BYTES:
		return false
	var json := JSON.new()
	return json.parse(f.get_as_text()) == OK and json.data is Dictionary and Envelope.is_newer(json.data)

func load_slot(ctx:Context,path: String) -> Dictionary:
	var data := read_valid(ctx,path)
	return read_valid(ctx,path+".bak") if data.is_empty() else data

# Opens the newest readable save. `slot` is the file the game writes; `older`
# files are only read. If only its Bastion run is unusable, nothing is renamed,
# saving is off and `recovery` holds what `recover` needs. A file in the slot that cannot be read is renamed, never
# deleted, so that saving cannot write over it. If a newer build wrote any of the
# slot's files, nothing is loaded or renamed and saving is off. Returns what was
# loaded, whether the slot is safe to write, and what the player should be told.

func open_slots(ctx:Context,slot: String, older: Array[String], timestamp: int) -> Dictionary:
	var loaded: Dictionary = {}
	var found := -1 # Which of the slot's files was loaded: 0 is the slot itself.
	var rejected: Array[int] = []
	var can_save := true
	var files := slot_files(slot)
	if files.any(is_newer):
		_revision = 0
		_accounted_until = timestamp
		return {"loaded":{},"can_save":false,"notice":"This save is from a newer version of the game. Update the game to continue. Saving is off."}
	for i in range(files.size()):
		if not FileAccess.file_exists(files[i]):
			continue
		var data := read_valid(ctx,files[i])
		if loaded.is_empty() and data.has("run_problem"):
			_revision = int(data.get("revision", 0))
			_accounted_until = int(data.saved_at)
			return {"loaded":data,"can_save":false,"notice":"","recovery":{"problem":data.run_problem,"file":i,"backup":_clean_file(ctx,files, i + 1)}}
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
			loaded = load_slot(ctx,path)
			from_older = not loaded.is_empty()
	_revision = int(loaded.get("revision", 0))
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
	_accounted_until = timestamp if loaded.is_empty() else int(loaded.saved_at)
	return {"loaded":loaded,"can_save":can_save,"notice":notice}

# The first file from `start` on that loads whole, or -1.

func _clean_file(ctx:Context,files: Array[String], start: int) -> int:
	for i in range(start, files.size()):
		var data := read_valid(ctx,files[i])
		if not data.is_empty() and not data.has("run_problem"):
			return i
	return -1

# Settles a save whose run could not be used: either the whole backup is loaded,
# or the rest of the save goes on without the run. The files that could not be
# used are kept under new names. Returns the same shape as `open_slots`.

func recover(ctx:Context,slot: String, recovery: Dictionary, use_backup: bool, timestamp: int) -> Dictionary:
	var files := slot_files(slot)
	var chosen: int = recovery.backup if use_backup else recovery.file
	if chosen < 0:
		return {}
	var loaded := read_valid(ctx,files[chosen])
	if loaded.is_empty():
		return {}
	var kept := true
	for i in range(files.size()):
		var data := read_valid(ctx,files[i])
		if data.has("run_problem"):
			kept = set_aside(files[i], timestamp) and kept
	loaded.erase("run_problem")
	_revision = int(loaded.get("revision", 0))
	_accounted_until = int(loaded.saved_at)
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

func keep_history(ctx:Context,slot: String) -> void:
	var files := slot_files(slot)
	var newest := read_valid(ctx,files[1])
	if newest.is_empty():
		return
	var kept := read_valid(ctx,files[2])
	if not kept.is_empty() and absi(ctx.record_ticks(newest) - ctx.record_ticks(kept)) < SNAPSHOT_TICKS:
		return
	# Copy first, so that a failed copy does not cost the oldest backup.
	var staged := files[2]+".tmp"
	if not ctx.copy_file(files[1], staged):
		return
	for i in range(BACKUPS, 2, -1):
		if FileAccess.file_exists(files[i-1]) and not ctx.move_file(files[i-1], files[i]):
			return
	ctx.move_file(staged, files[2])

# Before the first write over a save from an older version, keeps a copy that is
# never rotated out. After a backup was loaded, the old save is in .bak. False
# only when there is a save to keep and it could not be copied.

func keep_old_version(ctx:Context,slot: String) -> bool:
	for path in [slot, slot+".bak"]:
		var data := read_valid(ctx,path)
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
		return ctx.copy_file(path, target)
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

func save_slot(ctx:Context,path: String, timestamp: int) -> bool:
	if not ctx.ready():return false
	_accounted_until = maxi(_accounted_until, timestamp)
	var raw := encode(ctx,_accounted_until)
	if not _whole_save(decode(ctx,raw)):
		return false
	var sealed := Envelope.pack(raw, _revision+1, int(ctx.clock().get("ticks",0)), int(ctx.clock().get("away",0)))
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
	if error != OK or not _whole_save(read_valid(ctx,temp)):
		return false
	if not keep_old_version(ctx,path):
		return false
	if not read_valid(ctx,path).is_empty():
		keep_history(ctx,path)
		if not ctx.copy_file(path, path+".bak"):
			return false
	if not ctx.move_file(temp, path):
		return false
	_revision += 1
	return true
