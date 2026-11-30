extends RefCounted
# Research: timed projects that give permanent bonuses. A project is paid for when
# it joins the queue, only the first in the queue makes progress, and progress
# follows the game's own clock. All names and numbers are our own and provisional.
const Ladder = preload("res://domains/mining/ladder.gd")
const QUEUE_MAX: int = 3
const TICKS_PER_MINUTE: int = 1200
# In an order where every project comes after the ones it needs.
const PROJECTS: Array[Dictionary] = [
	{"id": "survey", "title": "Rock survey", "needs": [], "bars": {0: 20}, "marks": 0, "minutes": 5, "effect": "ore", "amount": 10},
	{"id": "flues", "title": "Furnace notes", "needs": [], "bars": {1: 20}, "marks": 0, "minutes": 10, "effect": "refine", "amount": 10},
	{"id": "shift", "title": "Night shift", "needs": ["survey"], "bars": {1: 30}, "marks": 10, "minutes": 20, "effect": "offline", "amount": 1},
	{"id": "tips", "title": "Hardened tips", "needs": ["survey"], "bars": {2: 30}, "marks": 0, "minutes": 30, "effect": "damage", "amount": 10},
	{"id": "lodes", "title": "Lode reading", "needs": ["survey"], "bars": {2: 30}, "marks": 0, "minutes": 30, "effect": "lodes", "amount": 8},
	{"id": "tallies", "title": "Tally boards", "needs": ["flues"], "bars": {2: 40}, "marks": 0, "minutes": 30, "effect": "xp", "amount": 10},
	{"id": "gears", "title": "Gear charts", "needs": ["flues"], "bars": {3: 30}, "marks": 20, "minutes": 45, "effect": "cogs", "amount": 15},
	{"id": "lamps", "title": "Lamp relays", "needs": ["shift"], "bars": {4: 40}, "marks": 30, "minutes": 60, "effect": "offline", "amount": 1},
	{"id": "strata", "title": "Strata maps", "needs": ["tips", "tallies"], "bars": {5: 40}, "marks": 0, "minutes": 90, "effect": "ore", "amount": 15},
	{"id": "draught", "title": "Forge draught", "needs": ["tallies"], "bars": {10: 20}, "marks": 0, "minutes": 90, "effect": "refine", "amount": 10},
	{"id": "bits", "title": "Bit geometry", "needs": ["tips", "gears"], "bars": {6: 40}, "marks": 40, "minutes": 120, "effect": "damage", "amount": 15},
	{"id": "watch", "title": "Long watch", "needs": ["lamps", "strata"], "bars": {11: 20}, "marks": 60, "minutes": 180, "effect": "offline", "amount": 1},
	{"id": "atlas", "title": "Hollow atlas", "needs": ["strata", "draught", "bits"], "bars": {13: 15}, "marks": 100, "minutes": 240, "effect": "ore", "amount": 20},
]
const EFFECT_TEXT: Dictionary = {
	"ore": "+%d%% ore from every rock", "damage": "+%d%% pickaxe damage", "xp": "+%d%% XP",
	"cogs": "+%d%% Cogs", "refine": "Refining takes %d%% less time", "offline": "+%d h of time away counted",
	"lodes": "%d%% of rocks hold Lode",
}
const LIMIT: int = 9223372036854775807

var done: Array[String] = []
# Each entry is {"id": String, "paid": int}; `paid` is the Reforge count then.
var queue: Array[Dictionary] = []
var progress: int = 0 # Ticks worked on the first entry.

static func find(id: String) -> Dictionary:
	for project in PROJECTS:
		if project.id == id:
			return project
	return {}

# The projects with one effect. Every hit asks, so they are sorted out once.
static var _by_effect: Dictionary = {}

static func _giving(effect: String) -> Array:
	if not _by_effect.has(effect):
		_by_effect[effect] = PROJECTS.filter(func(project: Dictionary) -> bool: return project.effect == effect)
	return _by_effect[effect]

static func ticks_for(id: String) -> int:
	return find(id).minutes * TICKS_PER_MINUTE

static func effect_text(id: String) -> String:
	var project := find(id)
	return EFFECT_TEXT[project.effect] % project.amount

# The sum of one effect over the finished projects.
func bonus(effect: String) -> int:
	var total := 0
	for project in _giving(effect):
		if done.has(project.id):
			total += project.amount
	return total

func position(id: String) -> int:
	for i in range(queue.size()):
		if queue[i].id == id:
			return i
	return -1

# The projects still needed before this one can join the queue. One already
# queued ahead counts, since it will be finished first.
func missing(id: String) -> Array:
	return find(id).needs.filter(func(need: String) -> bool: return not done.has(need) and position(need) < 0)

func ticks_left() -> int:
	return 0 if queue.is_empty() else ticks_for(queue[0].id) - progress

func can_start(s, id: String) -> bool:
	var project := find(id)
	if project.is_empty() or done.has(id) or position(id) >= 0 or queue.size() >= QUEUE_MAX or not missing(id).is_empty():
		return false
	if not Ladder.has(s, "research." + id):
		return false
	if s.bastion.marks < project.marks:
		return false
	for item in project.bars:
		if s.refinery.stock[item] < project.bars[item]:
			return false
	return true

# Pays for a project and adds it to the end of the queue.
func start(s, id: String) -> bool:
	if not can_start(s, id):
		return false
	var project := find(id)
	for item in project.bars:
		s.refinery.stock[item] -= project.bars[item]
	s.bastion.marks -= project.marks
	queue.append({"id": id, "paid": s.reforges})
	return true

# What cancelling this entry also removes: every queued project that needs it,
# directly or through another. Lists ids in queue order, this one included.
func cancelled_with(id: String) -> Array[String]:
	var out: Array[String] = []
	if position(id) < 0:
		return out
	for entry in queue:
		if entry.id == id or find(entry.id).needs.any(func(need: String) -> bool: return out.has(need)):
			out.append(entry.id)
	return out

# Progress on a cancelled project is lost. Its price comes back, unless it was
# paid before a Reforge: bars from an earlier dig do not return in a later one.
func cancel(s, id: String) -> int:
	var gone := cancelled_with(id)
	if gone.is_empty():
		return 0
	if gone.has(queue[0].id):
		progress = 0
	for i in range(queue.size() - 1, -1, -1):
		var entry: Dictionary = queue[i]
		if not gone.has(entry.id):
			continue
		if entry.paid == s.reforges:
			var project := find(entry.id)
			for item in project.bars:
				s.refinery.add(item, project.bars[item])
			s.bastion.marks += mini(project.marks, LIMIT - s.bastion.marks)
		queue.remove_at(i)
	return gone.size()

# One tick of work. Returns the id of a project that finished, or "".
func advance_tick() -> String:
	if queue.is_empty():
		return ""
	progress += 1
	if progress < ticks_for(queue[0].id):
		return ""
	progress = 0
	var id: String = queue.pop_front().id
	done.append(id)
	return id

func encode() -> Dictionary:
	return {"done": done, "queue": queue.map(func(entry: Dictionary) -> Array: return [entry.id, str(entry.paid)]), "progress": progress}

# Missing in earlier saves. Anything that cannot be right is left out, together
# with whatever depended on it; research is never a reason to refuse a save.
func restore(saved: Variant, reforges: int) -> void:
	if not saved is Dictionary:
		return
	var finished: Variant = saved.get("done")
	if finished is Array:
		for id in finished:
			if id is String and not find(id).is_empty() and not done.has(id) and missing(id).is_empty():
				done.append(id)
	var waiting: Variant = saved.get("queue")
	if waiting is Array:
		for entry in waiting:
			if not (entry is Array and entry.size() == 2 and entry[0] is String and entry[1] is String):
				continue
			var id: String = entry[0]
			var paid: String = entry[1]
			if queue.size() >= QUEUE_MAX or find(id).is_empty() or done.has(id) or position(id) >= 0 or not missing(id).is_empty():
				continue
			if not paid.is_valid_int() or str(paid.to_int()) != paid or paid.to_int() < 0 or paid.to_int() > reforges:
				continue
			queue.append({"id": id, "paid": paid.to_int()})
	var worked: Variant = saved.get("progress")
	if not queue.is_empty() and (typeof(worked) == TYPE_FLOAT or typeof(worked) == TYPE_INT) and worked >= 0 and worked < ticks_for(queue[0].id) and worked == floor(worked):
		progress = int(worked)
