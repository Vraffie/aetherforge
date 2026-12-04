extends SceneTree
const ProgressionBalance = preload("res://content/balance/progression.gd")
# Recipes with several inputs in a real session. Ore tiers, bars, wallet money, Cogs,
# crops and stocked items are paid and returned together through the shared ledger:
# once, all or nothing, from the receipt. The ledger on its own is in resource_ledger.
# The recipes here are test tables: the game ships no recipe with `inputs` yet.
const Session = preload("res://domains/excavation_session.gd")
const Codec = preload("res://persistence/excavation_save.gd")
const Game = preload("res://simulation/game.gd")
const World = preload("res://simulation/world.gd")
const Content = preload("res://content/farm.gd")
const JobContent = preload("res://content/jobs.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Materials = preload("res://content/materials.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Fixture = preload("res://tests/component_fixture.gd")
const MAX: int = 9223372036854775807
const FLOOR: int = 20
var failures: Array[String] = []
var codec := Codec.new()
var table: Dictionary = {}

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func tier() -> int:
	return Materials.tier_of(FLOOR)

func rows(pairs: Array) -> Array:
	var out: Array = []
	for pair in pairs:
		out.append({"id": pair[0], "amount": pair[1]})
	return out

# Every kind of input at once: two ore tiers, a bar, Cogs, wallet money, a crop and an item.
func mixed() -> Array:
	return rows([["ore", 3], ["ore:%d" % (tier() - 1), 2], ["bar1", 2], ["cogs", 4], ["shards", 5], ["crop:ironroot", 2], ["item:embercap_ration", 1]])

# The shipped Gatebreaker recipe with its `crops` and `cost` replaced by `inputs`.
func recipes(inputs: Array) -> Dictionary:
	var entry: Dictionary = Content.item("gatebreaker").duplicate(true)
	entry.erase("crops")
	entry.erase("cost")
	entry["inputs"] = inputs
	return {"gatebreaker": entry}

func bind_farm(s, saved: Dictionary) -> void:
	var next = World.create_farm(table)
	next.restore(saved)
	World.bind_farm_provider(s.ventures.farm, next)

# A late-game session with known stock in every lane. A null `inputs` keeps the shipped farm.
func stage(inputs: Variant, stock: Dictionary = {}) -> Variant:
	var s = Session.new()
	Fixture.prestige(s.prestige, {"heirloom_seed": 77})
	Fixture.guardians(s.guardians, {"beaten": Guardians.passed_by(FLOOR)})
	Fixture.mining(s.mining, {"deepest": FLOOR})
	Fixture.mining(s.mining, {"floor_number": FLOOR})
	Fixture.mining(s.mining, {"repeating": true})
	Fixture.mining_path(s.mining, "ores", [tier()], stock.get("ore", 100000))
	Fixture.mining_path(s.mining, "ores", [tier() - 1], stock.get("low", 50))
	Fixture.forge_fill(s.refinery, 1000)
	s.apply_bonuses()
	Fixture.mining_edit(s.mining, "nodes", "fill", [s.mining.node_health()])
	check(s.raise_rank("farm_burner"), "a second bench slot")
	Fixture.forge_stock(s.refinery, 1, stock.get("bar", 1000))
	Fixture.automata(s.automata, {"cogs": stock.get("cogs", 30)})
	s.ventures.give("shards", stock.get("shards", 20))
	Fixture.farm(s.ventures.farm, {"crops": {"ironroot": stock.get("crop", 6), "embercap": 4}, "held": {"embercap_ration": stock.get("item", 3)}})
	table = {} if inputs == null else recipes(inputs)
	if inputs != null:
		bind_farm(s, s.ventures.farm.encode())
	return s

# What every lane holds, not the farm's clocks.
func lanes(s) -> Dictionary:
	var farm = s.ventures.farm
	return {"ores": s.mining.ores().duplicate(), "bars": s.refinery.stock().duplicate(), "cogs": s.automata.cogs(), "shards": s.ventures.held("shards"), "crop": farm.crop_held("ironroot"), "item": farm.item_held("embercap_ration")}

# The lanes that mining and time do not move.
func kept(s) -> Dictionary:
	var all := lanes(s)
	return {"cogs": all.cogs, "shards": all.shards, "crop": all.crop, "item": all.item, "low": all.ores[tier() - 1], "bars": all.bars}

func everything(s) -> Dictionary:
	var out := lanes(s)
	out["farm"] = JSON.stringify(s.ventures.farm.encode())
	return out

func queue(s) -> Array:
	return s.ventures.farm.state_view().queue

func reload(s) -> Variant:
	var raw: String = codec.encode(s, 0)
	var back: Dictionary = codec.decode(raw)
	var again = back.get("session")
	if again == null:
		return null
	# The shipped farm has no recipe with inputs, so the saved queue is read back by one that has.
	bind_farm(again, JSON.parse_string(JSON.stringify(s.ventures.farm.encode())))
	return again

func _initialize() -> void:
	check(tier() >= 1, "a lower ore tier exists at this depth")
	_atomic()
	_duplicates()
	_amounts()
	_providers()
	_cancel()
	_act()
	_reload()
	_away()
	_reforge()
	_room()
	_damaged()
	_legacy()
	_review()
	_jobs()
	for message in failures:
		printerr(message)
	print(JSON.stringify({"suite": "resource_recipes", "passed": failures.is_empty(), "failures": failures}))
	quit(0 if failures.is_empty() else 1)

func _atomic() -> void:
	var s = stage(mixed())
	var before := lanes(s)
	var t := tier()
	check(s.provision_craft("gatebreaker"), "a recipe with every kind of input starts")
	var paid := lanes(s)
	check(paid.ores[t] == before.ores[t] - 3 and paid.ores[t - 1] == before.ores[t - 1] - 2 and paid.bars[1] == before.bars[1] - 2, "ore tiers and bars are taken once")
	check(paid.cogs == before.cogs - 4 and paid.shards == before.shards - 5 and paid.crop == before.crop - 2 and paid.item == before.item - 1, "Cogs, wallet, crops and items are taken once")
	check(queue(s).size() == 1 and queue(s)[0].has("paid"), "the work carries its receipt")
	var shorts := {"ore": {"ore": 2}, "lower ore": {"low": 1}, "bar": {"bar": 1}, "cogs": {"cogs": 3}, "shards": {"shards": 4}, "crop": {"crop": 1}, "item": {"item": 0}}
	for name in shorts:
		var poor = stage(mixed(), shorts[name])
		var was := everything(poor)
		check(not poor.provision_craft("gatebreaker") and everything(poor) == was, "a short %s changes nothing" % name)

func _duplicates() -> void:
	var s = stage(rows([["cogs", 4], ["cogs", 4]]), {"cogs": 7})
	var was := everything(s)
	check(not s.provision_craft("gatebreaker") and everything(s) == was, "two rows of 4 Cogs need 8")
	var enough = stage(rows([["cogs", 4], ["cogs", 4]]), {"cogs": 8})
	check(enough.provision_craft("gatebreaker") and enough.automata.cogs() == 0, "and with 8 they are paid once")
	check(enough.provision_cancel(0) and enough.automata.cogs() == 8 and not enough.provision_cancel(0) and enough.automata.cogs() == 8, "and refunded once")
	var t := tier()
	var alias = stage(rows([["ore", 3], ["ore:%d" % t, 2]]), {"ore": 4})
	var short := everything(alias)
	check(not alias.provision_craft("gatebreaker") and everything(alias) == short, "ore and the deepest tier by name are one stock")
	var exact = stage(rows([["ore", 3], ["ore:%d" % t, 2]]), {"ore": 5})
	check(exact.provision_craft("gatebreaker") and exact.mining.ores()[t] == 0, "and are paid together")

func _amounts() -> void:
	var s = stage(rows([["shards", MAX]]))
	var was := everything(s)
	check(not s.provision_craft("gatebreaker") and everything(s) == was, "more than anyone holds is refused")
	var wrap = stage(rows([["shards", MAX], ["shards", 1]]), {"shards": 5})
	var wrapped := everything(wrap)
	check(not wrap.provision_craft("gatebreaker") and everything(wrap) == wrapped, "added amounts cannot wrap around")
	var rich = stage(rows([["shards", MAX]]), {"shards": 0})
	rich.ventures.give("shards", MAX)
	check(rich.ventures.held("shards") == MAX and rich.provision_craft("gatebreaker") and rich.ventures.held("shards") == 0, "the largest possible amount is paid")
	check(rich.provision_cancel(0) and rich.ventures.held("shards") == MAX and not rich.provision_cancel(0) and rich.ventures.held("shards") == MAX, "and returned once")

func _providers() -> void:
	var s = stage(mixed())
	var whole = World.resource_ledger(s)
	for lane in ["ore", "bar", "wallet", "cogs", "crop", "item"]:
		check(whole.has_lane(lane), "the session offers the %s lane" % lane)
	var partial = stage(mixed())
	partial.automata = null
	var no_cogs = World.resource_ledger(partial)
	check(not no_cogs.has_lane("cogs") and not no_cogs.can_pay(rows([["cogs", 1]]), 0) and no_cogs.last_error == "provider" and no_cogs.last_id == "cogs", "a missing Cogs provider refuses Cogs")
	check(no_cogs.can_pay(rows([["shards", 1], ["ore:%d" % tier(), 1]]), 0), "and nothing else")
	var bare = stage(mixed())
	bare.ventures.farm.attach_provider(null)
	var no_farm = World.resource_ledger(bare)
	check(not no_farm.has_lane("crop") and not no_farm.has_lane("item") and no_farm.has_lane("wallet"), "a missing farm provider takes away crops and items")
	check(not no_farm.can_pay(rows([["crop:ironroot", 1]]), 0) and no_farm.last_error == "provider", "and refuses them")
	check(World.resource_ledger(null).pay(rows([["shards", 1]]), 0).is_empty(), "no session, no payment")

func _cancel() -> void:
	var s = stage(mixed())
	var start := lanes(s)
	check(s.provision_craft("gatebreaker") and s.provision_craft("gatebreaker"), "two crafts, two payments")
	var both := lanes(s)
	check(both.cogs == start.cogs - 8 and both.shards == start.shards - 10 and both.crop == start.crop - 4, "each is paid in full")
	check(not s.provision_cancel(2) and not s.provision_cancel(-1) and lanes(s) == both, "no such place changes nothing")
	check(s.provision_cancel(1) and s.provision_cancel(0), "both cancel")
	check(lanes(s) == start and queue(s).is_empty(), "every input comes back exactly")
	check(not s.provision_cancel(0) and lanes(s) == start, "a second cancel gives nothing")

func _act() -> void:
	var game = Game.new(stage(mixed()))
	var start := lanes(game.session)
	check(not game.act("provision_craft", {"id": "nothing"}).ok and lanes(game.session) == start, "an unknown recipe changes nothing")
	var crafted: Dictionary = game.act("provision_craft", {"id": "gatebreaker"})
	check(crafted.ok and lanes(game.session).cogs == start.cogs - 4, "Game.act pays the recipe")
	var cancelled: Dictionary = game.act("provision_cancel", {"index": 0})
	check(cancelled.ok and lanes(game.session) == start, "Game.act refunds it")
	check(not game.act("provision_cancel", {"index": 0}).ok and lanes(game.session) == start, "and only once")

func _reload() -> void:
	var s = stage(mixed())
	var start := lanes(s)
	check(s.provision_craft("gatebreaker") and s.provision_craft("gatebreaker"), "two in the queue")
	s.advance(50)
	var raw: String = codec.encode(s, 0)
	check(raw.contains("\"paid\""), "the receipt is saved")
	var again = reload(s)
	check(again != null and lanes(again) == lanes(s), "the stock survives a save")
	check(queue(again).size() == 2 and queue(again)[0].has("paid") and queue(again)[1].has("paid") and queue(again)[0].left < 2400, "so does the queue, with its receipts and progress")
	check(again.provision_cancel(0), "cancel after a reload")
	var half := lanes(again)
	check(half.cogs == start.cogs - 4 and half.shards == start.shards - 5, "returns that one only")
	check(again.provision_cancel(0) and lanes(again).cogs == start.cogs and lanes(again).shards == start.shards and lanes(again).crop == start.crop and lanes(again).item == start.item, "the other follows")
	check(not again.provision_cancel(0) and lanes(again).cogs == start.cogs, "and nothing is returned twice")

func _away() -> void:
	var s = stage(mixed())
	var start := kept(s)
	check(s.provision_craft("gatebreaker"), "crafting before time away")
	var again = reload(s)
	check(again != null and codec.catch_up(again, 0, 20) == 20 * ProgressionBalance.offline_percent / 100, "twenty seconds away")
	check(queue(again).size() == 1 and queue(again)[0].has("paid") and queue(again)[0].left < 2400, "the work is partway, its receipt kept")
	check(again.provision_cancel(0) and kept(again) == start, "and still cancels in full")
	var long = stage(mixed())
	var spent: Dictionary
	check(long.provision_craft("gatebreaker"), "crafting before a long absence")
	spent = kept(long)
	var back = reload(long)
	var limit: int = Codec.offline_limit(back)
	check(codec.catch_up(back, 0, limit) > limit / 2, "a long absence")
	check(queue(back).is_empty() and back.ventures.farm.item_held("gatebreaker") == 1, "the work is done")
	check(not back.provision_cancel(0) and kept(back) == spent, "a finished item has nothing to refund")

func _reforge() -> void:
	var s = stage(mixed())
	Fixture.bastion_path(s.bastion, "best", [0], 100)
	var start := lanes(s)
	check(s.provision_craft("gatebreaker") and s.provision_craft("gatebreaker"), "two crafts before a Reforge")
	var paid := lanes(s)
	s.xp.restore(PlayerLevel.total_for(20))
	var offer: Dictionary = Reforge.preview(s)
	check(offer.available and Reforge.apply(s, offer.revision), "Reforge")
	var after := lanes(s)
	check(after.cogs == paid.cogs and after.shards == paid.shards and after.crop == paid.crop and after.item == paid.item, "wallet, Cogs, crops and items are kept")
	check(queue(s).size() == 2 and queue(s)[0].has("paid"), "the queue and its receipts are kept")
	check(s.provision_cancel(1), "cancel after a Reforge")
	var one := lanes(s)
	check(one.cogs == paid.cogs + 4 and one.shards == paid.shards + 5 and one.crop == paid.crop + 2 and one.item == paid.item + 1, "kept inputs come back")
	check(one.ores == after.ores and one.bars == after.bars, "ore and bars that the Reforge reset do not")
	check(not s.provision_cancel(1) and lanes(s) == one, "and only once")
	check(s.provision_cancel(0) and lanes(s).cogs == start.cogs and lanes(s).ores == after.ores and lanes(s).bars == after.bars, "the other follows the same rules")
	# A craft in the new cycle refunds everything, ore and bars too.
	var next := Materials.tier_of(s.mining.deepest())
	Fixture.mining_path(s.mining, "ores", [next], 10)
	Fixture.mining_path(s.mining, "ores", [tier() - 1], 5)
	Fixture.forge_stock(s.refinery, 1, 5)
	var fresh := lanes(s)
	check(s.provision_craft("gatebreaker") and lanes(s) != fresh, "a craft in the new cycle")
	check(s.provision_cancel(0) and lanes(s) == fresh, "refunds everything it took")

func _room() -> void:
	var s = stage(rows([["cogs", 4], ["shards", 5]]))
	check(s.provision_craft("gatebreaker"), "crafting before the stock is full")
	var paid := lanes(s)
	s.automata.credit_cogs(s.automata.cogs_room())
	var full := everything(s)
	check(not s.provision_cancel(0) and everything(s) == full, "no room for the Cogs: nothing returns, not even the shards")
	check(queue(s).size() == 1 and queue(s)[0].has("paid"), "and the work and its receipt stay")
	check(s.automata.spend_cogs(10) and s.provision_cancel(0), "with room it cancels")
	check(lanes(s).shards == paid.shards + 5 and s.automata.cogs() == full_cogs(full) - 10 + 4, "and returns everything once")
	check(not s.provision_cancel(0), "and not again")
	var item = stage(rows([["item:embercap_ration", 1], ["shards", 5]]), {"item": 3})
	check(item.provision_craft("gatebreaker"), "crafting from the stocked items")
	var saved: Dictionary = item.ventures.farm.encode()
	saved["held"] = {"embercap_ration": 20}
	bind_farm(item, saved)
	var packed := everything(item)
	check(not item.provision_cancel(0) and everything(item) == packed, "a full stock of the item blocks the refund")
	saved = item.ventures.farm.encode()
	saved["held"] = {"embercap_ration": 19}
	bind_farm(item, saved)
	check(item.provision_cancel(0) and item.ventures.farm.item_held("embercap_ration") == 20 and queue(item).is_empty(), "one free place is enough")

func full_cogs(shot: Dictionary) -> int:
	return shot.cogs

func _damaged() -> void:
	for mode in ["missing", "epoch", "garbage", "amount", "id", "duplicate"]:
		var s = stage(mixed())
		check(s.provision_craft("gatebreaker"), "%s: crafting" % mode)
		var paid := lanes(s)
		var saved = JSON.parse_string(JSON.stringify(s.ventures.farm.encode()))
		var work: Dictionary = saved.queue[0]
		match mode:
			"missing": work.erase("paid")
			"epoch": work.paid.epoch = 5
			"garbage": work.paid = "paid"
			"amount": work.paid.lines[0].amount = "-4"
			"id": work.paid.lines[0].id = "ore:99999"
			"duplicate": work.paid.lines.append(work.paid.lines[0].duplicate())
		bind_farm(s, saved)
		check(queue(s).size() == 1 and not queue(s)[0].has("paid"), "%s: a receipt that cannot be right is left out" % mode)
		# Cancelling is refused, so the work finishes and nothing is lost or returned twice.
		check(not s.provision_cancel(0) and queue(s).size() == 1 and lanes(s) == paid, "%s: cancel is refused and changes nothing" % mode)
		var farm = s.ventures.farm
		check(not farm.refunds(s, 0), "%s: the warning does not promise a refund" % mode)

func warning(s, index: int) -> Dictionary:
	return s.ventures.farm._bench_section(s).rows[index].buttons[0]

# Findings from the Stage 3 review.
func _review() -> void:
	var WalletContent = load("res://content/wallet.gd")
	for currency in WalletContent.CURRENCIES:
		var w = stage(null)
		w.ventures.give(currency, 7)
		var base: int = w.ventures.held(currency)
		var ledger = World.resource_ledger(w)
		var receipt: Dictionary = ledger.pay(rows([[currency, 5]]), tier())
		check(not receipt.is_empty() and w.ventures.held(currency) == base - 5, "%s is paid from the wallet" % currency)
		check(not ledger.refund(receipt, 0).is_empty() and w.ventures.held(currency) == base, "%s returns to the wallet" % currency)
	var crop = stage(rows([["crop:ironroot", 2], ["shards", 5]]))
	check(crop.provision_craft("gatebreaker"), "a crop recipe starts")
	var saved: Dictionary = crop.ventures.farm.encode()
	saved["crops"] = {"ironroot": Content.CROP_LIMIT + 9}
	bind_farm(crop, saved)
	check(crop.provision_cancel(0) and crop.ventures.farm.crop_held("ironroot") == Content.CROP_LIMIT + 11, "a crop stock above its limit still gets the refund")
	var own = stage(rows([["item:gatebreaker", 1], ["shards", 5]]), {})
	saved = own.ventures.farm.encode()
	saved["held"] = {"gatebreaker": 18}
	bind_farm(own, saved)
	check(own.provision_craft("gatebreaker"), "a recipe that eats its own output starts")
	saved = own.ventures.farm.encode()
	saved["held"] = {"gatebreaker": Content.ITEM_LIMIT - 1}
	bind_farm(own, saved)
	check(own.provision_cancel(0) and own.ventures.farm.item_held("gatebreaker") == Content.ITEM_LIMIT, "the queued output does not take the room its own refund needs")
	var old = stage(mixed())
	check(old.provision_craft("gatebreaker"), "work to be saved by an older build")
	check(warning(old, 0).confirm.begins_with("Cancel? Back: ") and warning(old, 0).confirm.contains("5 shards") and warning(old, 0).enabled, "the warning lists what the receipt returns")
	saved = old.ventures.farm.encode()
	for work in saved.queue: work.erase("paid")
	bind_farm(old, saved)
	var stripped := everything(old)
	check(queue(old).size() == 1 and not queue(old)[0].has("paid"), "an older build's save has no receipt")
	check(not old.provision_cancel(0) and everything(old) == stripped, "so the cancel is refused and nothing moves")
	check(warning(old, 0).confirm.contains("lost its receipt") and not warning(old, 0).enabled, "and the bench says so instead of promising a refund")

func _legacy() -> void:
	var s = stage(null)
	var start := lanes(s)
	check(s.provision_craft("gatebreaker"), "the shipped Gatebreaker")
	check(queue(s)[0].keys() == ["id", "left", "cycle", "tier"], "has no receipt and the same saved fields")
	check(lanes(s).bars[1] == start.bars[1] - 5 and lanes(s).crop == start.crop - 2, "and the same price")
	check(s.provision_cancel(0) and lanes(s) == start, "and the same refund")

func _jobs() -> void:
	var entry: Dictionary = JobContent.job("cast").duplicate(true)
	entry["inputs"] = rows([["shards", 5], ["shards", 3], ["cogs", 2], ["crop:ironroot", 1]])
	var s = stage(null)
	World.bind_jobs(s.ventures, World.create_jobs({"cast": entry}))
	var start := lanes(s)
	check(s.start_job("cast"), "a job with inputs starts")
	var one := lanes(s)
	check(one.shards == start.shards - 8 and one.cogs == start.cogs - 2 and one.crop == start.crop - 1, "its inputs are paid once")
	check(s.start_job("cast") and lanes(s).shards == start.shards - 16, "and again for a queued run")
	var poor = stage(null, {"shards": 7})
	World.bind_jobs(poor.ventures, World.create_jobs({"cast": entry}))
	var was := everything(poor)
	check(not poor.start_job("cast") and everything(poor) == was, "a job that one input cannot pay for changes nothing")
