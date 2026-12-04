extends RefCounted
## Permanent Research owner: queue, prerequisites, clocks, bonuses and paid epochs.
const Content=preload("res://content/research.gd")
const Saved=preload("res://core/saved.gd")
const Context=preload("res://contracts/research_context.gd")
const QUEUE_MAX: int=Content.QUEUE_MAX
var _done: Array[String]=[]
var _queue: Array[Dictionary]=[]
var _progress: int=0

func bonus(effect: String) -> int:
	var total := 0
	for project in Content._giving(effect):
		if _done.has(project.id):
			total += project.amount
	return total

func position(id: String) -> int:
	for i in range(_queue.size()):
		if _queue[i].id == id:
			return i
	return -1

# The projects still needed before this one can join the queue. One already
# queued ahead counts, since it will be finished first.

func missing(id: String) -> Array:
	return Content.find(id).needs.filter(func(need: String) -> bool: return not _done.has(need) and position(need) < 0)

func ticks_left() -> int:
	return 0 if _queue.is_empty() else Content.ticks_for(_queue[0].id) - _progress

func can_start(context: Context, id: String) -> bool:
	var project := Content.find(id)
	if project.is_empty() or _done.has(id) or position(id) >= 0 or _queue.size() >= QUEUE_MAX or not missing(id).is_empty():
		return false
	return context.has_epoch() and context.unlocked(id) and context.can_pay(project.bars,project.marks)

func start(context: Context, id: String) -> bool:
	if not can_start(context, id):
		return false
	var project := Content.find(id)
	if not context.pay(project.bars,project.marks): return false
	_queue.append({"id": id, "paid": context.epoch()})
	return true

# What cancelling this entry also removes: every queued project that needs it,
# directly or through another. Lists ids in queue order, this one included.

func cancelled_with(id: String) -> Array[String]:
	var out: Array[String] = []
	if position(id) < 0:
		return out
	for entry in _queue:
		if entry.id == id or Content.find(entry.id).needs.any(func(need: String) -> bool: return out.has(need)):
			out.append(entry.id)
	return out

# Progress on a cancelled project is lost. Its price comes back, unless it was
# paid before a Reforge: bars from an earlier dig do not return in a later one.

func cancel(context: Context, id: String) -> int:
	if not context.has_epoch(): return 0
	var gone := cancelled_with(id)
	if gone.is_empty():
		return 0
	for entry in _queue:
		if gone.has(entry.id) and entry.paid==context.epoch():
			var project:=Content.find(entry.id)
			if not context.can_refund(project.bars,project.marks): return 0
	if gone.has(_queue[0].id):
		_progress = 0
	for i in range(_queue.size() - 1, -1, -1):
		var entry: Dictionary = _queue[i]
		if not gone.has(entry.id):
			continue
		if entry.paid == context.epoch():
			var project := Content.find(entry.id)
			context.refund(project.bars,project.marks)
		_queue.remove_at(i)
	return gone.size()

# One tick of work. Returns the id of a project that finished, or "".

func advance_tick() -> String:
	if _queue.is_empty():
		return ""
	_progress += 1
	if _progress < Content.ticks_for(_queue[0].id):
		return ""
	_progress = 0
	var id: String = _queue.pop_front().id
	_done.append(id)
	return id

func encode() -> Dictionary:
	return {"done": _done.duplicate(true), "queue": _queue.map(func(entry: Dictionary) -> Array: return [entry.id, str(entry.paid)]), "progress": _progress}

# Missing in earlier saves. Anything that cannot be right is left out, together
# with whatever depended on it; research is never a reason to refuse a save.

func restore(saved: Variant, reforges: int) -> void:
	if not saved is Dictionary:
		return
	var finished: Variant = saved.get("done")
	if finished is Array:
		for id in finished:
			if id is String and not Content.find(id).is_empty() and not _done.has(id) and missing(id).is_empty():
				_done.append(id)
	var waiting: Variant = saved.get("queue")
	if waiting is Array:
		for entry in waiting:
			if not (entry is Array and entry.size() == 2 and entry[0] is String and entry[1] is String):
				continue
			var id: String = entry[0]
			var paid: String = entry[1]
			# A queue longer than today's room is kept; nothing more can be added to it.
			if Content.find(id).is_empty() or _done.has(id) or position(id) >= 0 or not missing(id).is_empty():
				continue
			if not paid.is_valid_int() or str(paid.to_int()) != paid or paid.to_int() < 0 or paid.to_int() > reforges:
				continue
			_queue.append({"id": id, "paid": paid.to_int()})
	if not _queue.is_empty():
		var worked := Saved.cut(saved.get("progress"), 0, Content.ticks_for(_queue[0].id) - 1)
		if worked >= 0:
			_progress = worked

func state_view() -> Dictionary:
	return {"done":_done.duplicate(true),"queue":_queue.duplicate(true),"progress":_progress}
func actions() -> Array[String]:
	return ["start_research","cancel_research"]
func unlocked(context: Context, id: String) -> bool:
	return context.unlocked(id)
# Ticks that can pass in one go before the running project finishes, for the
# catch-up after time away. skip() moves through no more than that.
func quiet_ticks() -> int:
	return 1 << 40 if _queue.is_empty() else maxi(0, Content.ticks_for(_queue[0].id) - _progress - 1)
func skip(ticks: int) -> void:
	if not _queue.is_empty() and ticks > 0:
		_progress += mini(ticks, quiet_ticks())
func advance(ticks: int, _away: bool = false) -> bool:
	if ticks<0: return false
	for tick in range(ticks): advance_tick()
	return true
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
