extends RefCounted
## Atomic multi-input payment, receipts and refunds over narrow ResourceLane ports.
## One shared contract for Jobs and the Farm bench: legacy `{id: amount}` dictionaries
## and new `[{id, amount}]` lists take the same preflight → take → rollback path.
## It owns no stock, recipe, price or clock, and mutates nothing it refuses.
##
## Ids: `ore` (the deepest tier at pay time), `ore:N`, `barN` (Forge item N, bars and
## alloys), `cogs`, `crop:ID`, `item:ID`, or any other bare name for a venture wallet
## currency. Repeated and aliased ids are added up (subtraction-first, so a total can
## never wrap) before anything is checked.
##
## A receipt keeps the resolved ids, amounts, queue identity, epoch, per-input
## retention and settlement. Refunds read the receipt, never current prices or depth:
## kept inputs return once, inputs that a Reforge reset never return, and a refund
## that cannot be paid in full (provider missing, no room) changes nothing.
const Lane=preload("res://contracts/resource_lane.gd")
const MAX: int=9223372036854775807
const MAX_LINES: int=16
const MAX_EPOCH: int=1000000000
const PAID: String="paid"
const REFUNDED: String="refunded"
var last_error: String="" # Why the last call refused: id, provider, amount, overflow, lines, short, take, room, give, rollback, epoch, receipt, settled.
var last_id: String=""
var _lanes: Dictionary={}

func _init(lanes: Dictionary = {}) -> void:
	for name in lanes:
		if lanes[name] is Lane: _lanes[name]=lanes[name]

# A copy that also has this lane, replacing any lane of that name. Lets an owner pay
# from its own stock without a callback through the composition.
func with_lane(name: String, lane: Lane) -> RefCounted:
	var out=get_script().new(_lanes)
	if lane!=null: out._lanes[name]=lane
	return out

func has_lane(name: String) -> bool:
	return _lanes.has(name)

static func _digits(text: String, limit: int) -> bool:
	if text.is_empty() or text.length()>limit: return false
	for i in range(text.length()):
		var code: int=text.unicode_at(i)
		if code<48 or code>57: return false
	return true

static func _name(text: String) -> bool:
	if text.is_empty() or text.length()>40: return false
	for i in range(text.length()):
		var code: int=text.unicode_at(i)
		if not ((code>=97 and code<=122) or (code>=48 and code<=57) or code==95): return false
	return true

static func _target(lane: String, key: String, id: String) -> Dictionary:
	return {"lane": lane, "key": key, "id": id}

# The lane, lane key and canonical id of one input, or {} when it is not one.
static func resolve(id: Variant, tier: int = -1) -> Dictionary:
	if typeof(id)!=TYPE_STRING: return {}
	var text: String=id
	if text=="ore": return _target("ore",str(tier),"ore:%d"%tier) if tier>=0 and tier<=9999 else {}
	if text.begins_with("ore:"):
		var number: String=text.trim_prefix("ore:")
		return _target("ore",str(number.to_int()),"ore:%d"%number.to_int()) if _digits(number,4) else {}
	if text.begins_with("bar") and _digits(text.trim_prefix("bar"),3):
		var item: int=text.trim_prefix("bar").to_int()
		return _target("bar",str(item),"bar%d"%item)
	if text=="cogs": return _target("cogs","","cogs")
	if text.begins_with("crop:") or text.begins_with("item:"):
		var kind: String=text.substr(0,4)
		var key: String=text.substr(5)
		return _target(kind,key,"%s:%s"%[kind,key]) if _name(key) else {}
	if text.contains(":"): return {}
	return _target("wallet",text,text) if _name(text) else {}

func _refuse(reason: String, id: String) -> Dictionary:
	last_error=reason
	last_id=id
	return {}

# Checked, aggregated lines in order of first appearance, or {} (with the reason).
func _normalize(spec: Variant, tier: int) -> Dictionary:
	last_error=""
	last_id=""
	var rows: Array=[]
	if spec is Dictionary:
		for id in spec: rows.append([id,spec[id]])
	elif spec is Array:
		for row in spec:
			if not (row is Dictionary and row.size()==2 and row.has("id") and row.has("amount")): return _refuse("shape","")
			rows.append([row.id,row.amount])
	else:
		return _refuse("shape","")
	var order: Array=[]
	var seen: Dictionary={}
	for row in rows:
		var target: Dictionary=resolve(row[0],tier)
		if target.is_empty(): return _refuse("id",str(row[0]))
		if not _lanes.has(target.lane): return _refuse("provider",target.id)
		if typeof(row[1])!=TYPE_INT or row[1]<0: return _refuse("amount",target.id)
		var amount: int=row[1]
		if seen.has(target.id):
			var line: Dictionary=order[seen[target.id]]
			if amount>MAX-line.amount: return _refuse("overflow",target.id)
			line.amount+=amount
		elif amount>0:
			if order.size()>=MAX_LINES: return _refuse("lines",target.id)
			seen[target.id]=order.size()
			order.append({"id": target.id, "lane": target.lane, "key": target.key, "amount": amount})
	return {"lines": order}

func can_pay(spec: Variant, tier: int = -1) -> bool:
	var plan: Dictionary=_normalize(spec,tier)
	if plan.is_empty(): return false
	for line in plan.lines:
		if _lanes[line.lane].held(line.key)<line.amount:
			_refuse("short",line.id)
			return false
	return true

# Takes every input or none. Returns the receipt, or {} with the reason in last_error.
func pay(spec: Variant, tier: int = -1, ref: String = "", epoch: int = 0) -> Dictionary:
	if epoch<0 or epoch>MAX_EPOCH: return _refuse("epoch","")
	var plan: Dictionary=_normalize(spec,tier)
	if plan.is_empty(): return {}
	for line in plan.lines:
		if _lanes[line.lane].held(line.key)<line.amount: return _refuse("short",line.id)
	var taken: Array=[]
	for line in plan.lines:
		if _lanes[line.lane].take(line.key,line.amount):
			taken.append(line)
			continue
		return _refuse("take" if _return(taken) else "rollback",line.id)
	var lines: Array=[]
	for line in plan.lines: lines.append({"id": line.id, "amount": line.amount, "keep": _lanes[line.lane].keeps})
	return {"state": PAID, "ref": ref, "epoch": epoch, "lines": lines}

# Gives back what a failed payment already took, newest first.
func _return(taken: Array) -> bool:
	var whole: bool=true
	for index in range(taken.size()-1,-1,-1):
		var line: Dictionary=taken[index]
		if not _lanes[line.lane].give(line.key,line.amount): whole=false
	return whole

# Takes back what a failed refund already gave, newest first.
func _retake(given: Array) -> bool:
	var whole: bool=true
	for index in range(given.size()-1,-1,-1):
		var line: Dictionary=given[index]
		if not _lanes[line.lane].take(line.key,line.amount): whole=false
	return whole

# Whether every input of this receipt could come back now.
func can_refund(receipt: Variant, epoch_now: int) -> bool:
	return not _due(receipt,epoch_now).is_empty()

func _due(receipt: Variant, epoch_now: int) -> Dictionary:
	last_error=""
	last_id=""
	if epoch_now<0 or epoch_now>MAX_EPOCH: return _refuse("epoch","")
	if not valid(receipt): return _refuse("receipt","")
	if receipt.state!=PAID: return _refuse("settled","")
	var due: Array=[]
	for line in receipt.lines:
		if not (line.keep or receipt.epoch==epoch_now): continue # Reset by a Reforge: never returns.
		var target: Dictionary=resolve(line.id,-1)
		if not _lanes.has(target.lane): return _refuse("provider",line.id)
		if _lanes[target.lane].room(target.key)<line.amount: return _refuse("room",line.id)
		due.append({"lane": target.lane, "key": target.key, "amount": line.amount})
	return {"due": due}

# Returns what the receipt owes, once. The settled receipt comes back; {} means nothing
# changed and the paid receipt must be kept.
func refund(receipt: Variant, epoch_now: int) -> Dictionary:
	var plan: Dictionary=_due(receipt,epoch_now)
	if plan.is_empty(): return {}
	var given: Array=[]
	for line in plan.due:
		if _lanes[line.lane].give(line.key,line.amount):
			given.append(line)
			continue
		return _refuse("give" if _retake(given) else "rollback","")
	var out: Dictionary=receipt.duplicate(true)
	out.state=REFUNDED
	return out

static func valid(receipt: Variant) -> bool:
	if not receipt is Dictionary: return false
	for key in ["state","ref","epoch","lines"]:
		if not receipt.has(key): return false
	if typeof(receipt.state)!=TYPE_STRING or (receipt.state!=PAID and receipt.state!=REFUNDED): return false
	if typeof(receipt.ref)!=TYPE_STRING or typeof(receipt.epoch)!=TYPE_INT or receipt.epoch<0 or receipt.epoch>MAX_EPOCH: return false
	if not receipt.lines is Array or receipt.lines.size()>MAX_LINES: return false
	var seen: Dictionary={}
	for line in receipt.lines:
		if not (line is Dictionary and line.has("id") and line.has("amount") and line.has("keep")): return false
		if typeof(line.amount)!=TYPE_INT or line.amount<1 or typeof(line.keep)!=TYPE_BOOL: return false
		var target: Dictionary=resolve(line.id,-1)
		if target.is_empty() or target.id!=line.id or seen.has(line.id): return false
		seen[line.id]=true
	return true

# Saved shape of a paid receipt. Amounts are text so no integer is rounded as a float.
static func encode(receipt: Dictionary) -> Dictionary:
	var lines: Array=[]
	for line in receipt.get("lines",[]): lines.append({"id": line.id, "amount": str(line.amount), "keep": line.keep})
	return {"epoch": receipt.get("epoch",0), "lines": lines}

# A paid receipt for this queue identity, or {} when anything cannot be right.
static func decode(saved: Variant, ref: String) -> Dictionary:
	if not saved is Dictionary: return {}
	var epoch: Variant=saved.get("epoch")
	if not (typeof(epoch)==TYPE_INT or typeof(epoch)==TYPE_FLOAT) or epoch<0 or epoch>MAX_EPOCH or epoch!=floor(epoch): return {}
	var rows: Variant=saved.get("lines")
	if not rows is Array or rows.size()>MAX_LINES: return {}
	var lines: Array=[]
	for row in rows:
		if not (row is Dictionary and typeof(row.get("id"))==TYPE_STRING and typeof(row.get("amount"))==TYPE_STRING and typeof(row.get("keep"))==TYPE_BOOL): return {}
		var text: String=row.amount
		if not _digits(text,19) or str(text.to_int())!=text or text.to_int()<1: return {}
		lines.append({"id": row.id, "amount": text.to_int(), "keep": row.keep})
	var receipt: Dictionary={"state": PAID, "ref": ref, "epoch": int(epoch), "lines": lines}
	return receipt if valid(receipt) else {}
