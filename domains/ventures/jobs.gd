extends RefCounted
## Legacy presentation/payment adapter; job state/rules are owned separately.
const Content=preload("res://content/jobs.gd")
const Materials=preload("res://content/materials.gd")
const Effects=preload("res://content/ventures.gd")
const LIMIT: int=Content.LIMIT
const RUNS_MAX: int=Content.RUNS_MAX
var _provider
func _init(provider = null) -> void:
	_provider=provider
func attach_provider(provider) -> void:
	_provider=provider
func provider():
	return _provider
func state_view() -> Dictionary:
	return _provider.state_view() if _provider!=null else {"left":{},"ready":{},"queued":{},"runs":{},"repeating":[],"cooling":{}}
func running_bonus(effect: String) -> int:
	return _provider.running_bonus(effect) if _provider!=null else 0
func repeat_open(id: String) -> bool:
	return _provider!=null and _provider.repeat_open(id)
func encode() -> Dictionary:
	return state_view()
func restore(saved: Variant) -> void:
	if _provider!=null: _provider.restore(saved)
func shorten_work(amount: int, apply: bool) -> bool:
	return _provider!=null and _provider.shorten_work(amount,apply)
func clear_spell_rest(apply: bool) -> bool:
	return _provider!=null and _provider.clear_spell_rest(apply)
static func job(id: String) -> Dictionary:
	return Content.job(id)
static func screen_of(entry: Dictionary) -> String:
	return Content.screen_of(entry)
static func time_text(ticks: int) -> String:
	return Content.time_text(ticks)

func available(s, entry: Dictionary) -> bool:
	return _provider.available(s.jobs_context(),entry) if _provider!=null else false

func can_start(s, id: String) -> bool:
	return _provider.can_start(s.jobs_context(),id) if _provider!=null else false

func start(s, id: String) -> bool:
	return _provider.start(s.jobs_context(),id) if _provider!=null else false

func quiet_ticks(s) -> int:
	return _provider.quiet_ticks(s.jobs_context()) if _provider!=null else 1 << 40

func skip(ticks: int) -> void:
	if _provider!=null: _provider.skip(ticks)

func advance_tick(s) -> void:
	if _provider!=null: _provider.advance_tick(s.jobs_context())

func pay_percent(s, entry: Dictionary) -> int:
	return _provider.pay_percent(s.jobs_context(),entry) if _provider!=null else 0

func amounts(s, entry: Dictionary, reward: Dictionary) -> Dictionary:
	return _provider.amounts(s.jobs_context(),entry,reward) if _provider!=null else {}

func collectable(s, id: String) -> int:
	return _provider.collectable(s.jobs_context(),id) if _provider!=null else 0

func collect(s, id: String) -> bool:
	return _provider.collect(s.jobs_context(),id) if _provider!=null else false

func can_trade(s, id: String) -> bool:
	return _provider.can_trade(s.jobs_context(),id) if _provider!=null else false

func trade(s, id: String) -> bool:
	return _provider.trade(s.jobs_context(),id) if _provider!=null else false

func toggle_repeat(s, id: String) -> bool:
	return _provider.toggle_repeat(s.jobs_context(),id) if _provider!=null else false

func duration(s, entry: Dictionary) -> int:
	return _provider.duration(s.jobs_context(),entry) if _provider!=null else 0

func store(s, entry: Dictionary) -> int:
	return _provider.store(s.jobs_context(),entry) if _provider!=null else 0

static func _held(s, kind: String) -> int:
	return s.legacy_job_held(kind)

# Ore is the one of the deepest floor reached; anything else is a currency.

static func can_pay(s, cost: Dictionary) -> bool:
	return s.legacy_job_can_pay(cost)

static func pay(s, cost: Dictionary) -> void:
	s.legacy_job_pay(cost)

static func items_text(s, values: Variant) -> String:
	return s.legacy_job_items_text(values)

# Sections in the form the venture engine's screens use.

static func _button(text: String, enabled: bool, action: String, id: String) -> Dictionary:
	return {"text": text, "enabled": enabled, "action": action, "args": {"id": id}}

func view(s, screen: String) -> Array:
	var sections: Array = []
	for section in Content.SECTIONS:
		if section.screen != screen:
			continue
		var rows: Array = []
		for entry in Content.all_jobs():
			if entry.section == section.id and (not entry.get("chain", false) or available(s, entry)):
				rows.append(_stock_row(s, entry) if entry.kind == "stock" else _work_row(s, entry))
		sections.append({"title": section.title, "note": section.note, "rows": rows})
	return sections

func _stock_row(s, entry: Dictionary) -> Dictionary:
	var state: Dictionary=state_view()
	var id: String = entry.id
	var count: int = state.ready.get(id, 0)
	var most := store(s, entry)
	var lines: Array = ["Each: %s." % items_text(s, amounts(s, entry, entry.reward))]
	if entry.has("events"):
		lines[0] += " May bring a find."
	if entry.has("auto") and s.ventures.bonus(entry.auto) > 0:
		lines.append("Collected by itself.")
	if count >= most:
		lines.append("Full. Collect to fill again.")
	else:
		lines.append("Next in %s." % time_text(state.left.get(id, entry.ticks)))
	var buttons: Array = [_button("Collect %d" % count if count > 0 else "Collect", count > 0, "venture_collect", id)]
	if entry.has("trade"):
		var words := "Trade %s for %s" % [items_text(s, entry.trade.cost), items_text(s, entry.trade.reward)]
		buttons.append(_button(words, can_trade(s, id), "venture_trade", id))
	return {"title": "%s · %d of %d ready" % [entry.title, count, most], "text": "\n".join(lines), "buttons": buttons}

func _work_row(s, entry: Dictionary) -> Dictionary:
	var state: Dictionary=state_view()
	var id: String = entry.id
	var running: bool = state.left.has(id)
	var count: int = state.ready.get(id, 0)
	var lines: Array = []
	if not entry.reward.is_empty():
		lines.append("Gives %s.%s" % [items_text(s, amounts(s, entry, entry.reward)), " May bring a find." if entry.has("events") else ""])
	for effect in entry.get("while", {}):
		lines.append("While it runs: %s." % Effects.effect_text(effect, entry["while"][effect]))
	var cost: Variant = _provider.price(s.jobs_context(), entry) if _provider != null else entry.get("cost", {})
	var spell: bool = entry.has("cool")
	lines.append("%s %s%s." % ["Lasts" if spell else "Takes", time_text(duration(s, entry)), "" if cost.is_empty() else ", costs " + items_text(s, cost)])
	if spell:
		lines.append("Rests %s afterwards." % time_text(entry.cool))
	if entry.has("rank") and s.ventures.ranks.level(entry.rank[0]) < entry.rank[1]:
		lines.append("Needs Arcanist training at level %d." % entry.rank[1])
	elif state.cooling.has(id):
		lines.append("Resting, %s left." % time_text(state.cooling[id]))
	elif s.ventures.owned_in("companions") < entry.get("companions", 0):
		lines.append("Needs %d companion%s." % [entry.companions, "" if entry.companions == 1 else "s"])
	elif running:
		var waiting: int = state.queued.get(id, 0)
		lines.append("Running, %s left%s." % [time_text(state.left[id]), " · %d queued" % waiting if waiting > 0 else ""])
	else:
		lines.append("Idle.")
	var words: String = "Cast" if spell else "Start"
	if running:
		words = "Queue one more" if entry.get("queue", 0) > 0 else "Running"
	var buttons: Array = [_button(words, can_start(s, id), "venture_start", id)]
	if not entry.reward.is_empty():
		buttons.append(_button("Collect %d" % count if count > 0 else "Collect", collectable(s, id) > 0, "venture_collect", id))
	if entry.get("repeat", false):
		var repeat := "Repeat: %s" % ("on" if state.repeating.has(id) else "off")
		if not repeat_open(id):
			repeat = "Repeat after %d runs (%d)" % [Content.REPEAT_AFTER, state.runs.get(id, 0)]
		buttons.append(_button(repeat, repeat_open(id), "venture_repeat", id))
	return {"title": entry.title if count == 0 else "%s · %d ready" % [entry.title, count], "text": "\n".join(lines), "buttons": buttons}
