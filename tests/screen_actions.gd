extends SceneTree
# What every control on the real screens does to the game, and whether it saves at
# once. A fake codec stands in for the save files, so nothing is read or written.
const Save = preload("res://persistence/excavation_save.gd")
const Materials = preload("res://content/materials.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Shapes = preload("res://art/shapes.gd")
const Session = preload("res://domains/excavation_session.gd")
const Screens = preload("res://domains/screens.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
# Text that means a screen changes the game itself instead of asking for an
# action. It cannot catch everything, so review screen changes too.
const FORBIDDEN: Dictionary = {
	"calls a rule that changes the game": "\\.(strike|buy|buy_skill|buy_automaton|buy_upgrade|buy_shell|wear|upgrade|open_cache|open_coffer|unlock_automation|unlock_heirloom|upgrade_heirloom|refine_all|make_alloy|raise_power|advance|advance_bastion|previous_floor|next_floor|select_tier|start|retire|apply|unlock|repeat_floor|record_rock|earn|apply_bonuses)\\(",
	"changes something the game holds": "\\b(session|bastion|mining|refinery|chests|automata)(\\.\\w+|\\[[^\\]]*\\])*\\.(append|erase|clear|add|set|push_back|remove_at|fill|merge)\\(",
	"writes to the game": "\\b(session|bastion|mining|refinery|chests|automata)(\\.\\w+|\\[[^\\]]*\\])+\\s*([-+*/]?=)(?!=)",
}

class Recorder extends "res://persistence/excavation_save.gd":
	var saves: int = 0
	func open_slots(_slot: String, _older: Array[String], _timestamp: int) -> Dictionary:
		return {"loaded": {}, "can_save": true, "notice": ""}
	func save_slot(_path: String, _s, _timestamp: int) -> bool:
		saves += 1
		return true

var failures: Array[String] = []
var main
var recorder := Recorder.new()
var seen_saves: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

# Saves made since the last call.
func saved() -> int:
	var made := recorder.saves - seen_saves
	seen_saves = recorder.saves
	return made

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	main = load("res://ui/main.tscn").instantiate()
	main.codec = recorder
	root.add_child(main)
	main.set_process(false)
	main.session.guide.restore(main.session.guide.encode().merged({"step":main.session.guide.DONE},true)) # The guide saves as it advances; tests/guided_start.gd covers it.
	await process_frame
	check(main.session.prestige.heirloom_seed() > 0, "a new game gets an unlock order")
	check(saved() == 0, "opening saves nothing")
	_excavation()
	_forge_and_chests()
	_bastion()
	_automata()
	_skills()
	_reforge_and_heirlooms()
	_navigation()
	_locks()
	await _layout()
	await _levels()
	await _guardian_panel()
	await _lodes()
	await _veins()
	await _bench()
	await _cultivation()
	await _provisions()
	_job_art()
	await _working_notes()
	_long_away()
	_screens_only_read()
	_replaced_session()
	main.free()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "screen_actions", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _excavation() -> void:
	var s = main.session
	var health: int = s.mining.nodes()[0]
	main.mine_floor.strike_requested.emit(0)
	check(s.mining.nodes()[0] == maxi(0, health - s.strike_damage()), "a tap hits the rock")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":20})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":5})
	main._refresh()
	main.previous_button.pressed.emit()
	check(s.mining.floor_number() == 4, "previous floor")
	main.floor_button.pressed.emit()
	check(s.mining.floor_number() == 5, "next floor")
	main.repeat_button.button_pressed = true
	check(s.mining.repeating(), "repeat on")
	main.repeat_button.button_pressed = false
	check(not s.mining.repeating(), "repeat off")
	main.research_button.pressed.emit()
	check(not s.mining.automation_unlocked() and s.bastion.marks() == 0, "research needs Marks")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":25})
	main.research_button.pressed.emit()
	check(s.mining.automation_unlocked() and s.bastion.marks() == 15, "research costs 10 Marks")
	main.auto.button_pressed = true
	check(s.mining.auto_enabled(), "auto mining on")
	main.auto.button_pressed = false
	check(not s.mining.auto_enabled(), "auto mining off")
	check(saved() == 0, "none of that saves at once")

func _forge_and_chests() -> void:
	var s = main.session
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],50)
	var cost: int = s.refinery.cost()
	main.refine_button.pressed.emit()
	var batch: int = s.refinery.batch_size()
	check(batch > 0 and s.mining.ores()[0] == 50 - batch * cost and s.refinery.remaining() > 0, "refine all starts one batch")

	# The Forge screen smelts too.
	s.refinery.advance(s.refinery.remaining())
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],cost * 2)
	var bars: int = s.refinery.stock()[0]
	main._open_screen("forge")
	main._refresh()
	check(not main.forge_page.refine_button.disabled and main.forge_page.refine_button.text == "Refine all (+2 bars)", "the Forge offers to smelt")
	main.forge_page.refine_button.pressed.emit()
	check(s.refinery.batch_size() == 2 and s.mining.ores()[0] == 0 and main.forge_page.refine_button.disabled and main.forge_page.furnace_status.text.begins_with("Refining 2 bars"), "and starts the batch")
	main._open_screen("excavation")

	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	var parts: Array = Materials.ALLOYS[0].parts
	var alloys: int = s.refinery.stock()[Materials.BARS]
	main.forge_page.make_requested.emit(0, 3)
	check(s.refinery.stock()[Materials.BARS] == alloys + 3 and s.refinery.stock()[parts[0]] == 99997, "alloys cost one of each part")

	var damage: int = s.mining.damage()
	var held: Array = s.refinery.stock().duplicate()
	main.shop.pickaxe.button.pressed.emit()
	check(s.mining.damage() == damage + 1 and s.refinery.stock() != held, "buys one pickaxe level")
	main.buy_mode.button_pressed = true
	var offered: int = s.plan("pickaxe", 100).count
	main.shop.pickaxe.button.pressed.emit()
	check(offered > 1 and s.mining.damage() == damage + 1 + offered, "bulk buying takes every level it can")
	main.buy_mode.button_pressed = false

	var power: int = s.bastion.power()
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,5)
	main.defense_upgrade.pressed.emit()
	check(s.bastion.power() == power + 1 and s.refinery.stock()[0] == 3, "defense power costs two bars")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,1)
	main.defense_upgrade.pressed.emit()
	check(s.bastion.power() == power + 1 and s.refinery.stock()[0] == 1, "defense power needs two bars")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"power":20})
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,5)
	main.defense_upgrade.pressed.emit()
	check(s.bastion.power() == 20 and s.refinery.stock()[0] == 5, "defense power stops at 20")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"power":power})
	check(saved() == 0, "forge actions do not save at once")

	main.cache_meter.pressed.emit()
	check(s.chests.count("caches") == 0, "no cache before one is earned")
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 100000)
	main.cache_meter.pressed.emit()
	check(s.chests.count("caches") == 1 and main.mine_floor != null, "opens one cache")
	check(saved() == 0, "a cache does not save at once")
	main.coffer_meter.pressed.emit()
	check(s.chests.count("coffers") == 1 and s.chests.rank("keen") == 1, "opens one coffer")
	check(saved() == 1, "a coffer saves at once")

func _bastion() -> void:
	var s = main.session
	var bastion = s.bastion
	preload("res://tests/component_fixture.gd").bastion_path(bastion,"best",[0],100) # Enough to open the next tier.
	main._refresh()
	main.tier_up.pressed.emit()
	check(bastion.tier() == 2, "tier up")
	main.tier_down.pressed.emit()
	check(bastion.tier() == 1, "tier down")
	var stat: String = main.cards.keys()[0]
	preload("res://tests/component_fixture.gd").bastion(bastion,{"marks":10000})
	var marks: int = bastion.marks()
	var price: int = bastion.workshop_cost(stat)
	main.cards[stat].buy.pressed.emit()
	check(bastion.workshop()[stat] == 1 and bastion.marks() == marks - price, "workshop level costs Marks")
	check(not main.retire_button.visible and main.wave_label.text == "Bastion idle", "idle offers only a start")
	main.defense_start.pressed.emit()
	check(bastion.running() and main.retire_button.visible and main.defense_start.text == "Pause run", "starts a run")
	preload("res://tests/component_fixture.gd").bastion(bastion,{"charge":1000000})
	main.cards[stat].buy.pressed.emit()
	check(bastion.run_levels()[stat] == 1 and bastion.workshop()[stat] == 1, "during a run the card buys a run level")
	main.defense_start.pressed.emit()
	check(bastion.status() == bastion.PAUSED and main.defense_start.text == "Resume run", "pauses the run")
	check(main.wave_label.text.begins_with("Paused at wave") and main.run_note.visible and main.retire_button.visible, "a paused run says so: " + main.wave_label.text)
	check(main.tier_up.disabled and main.defense_status.text.begins_with("Run upgrades"), "a paused run is still the active run")
	main._advance(40)
	check(bastion.clock() == 0 and bastion.status() == bastion.PAUSED, "a paused run does not fight")
	main.defense_start.pressed.emit()
	check(bastion.running() and main.defense_start.text == "Pause run", "resumes the run")
	main.retire_button.pressed.emit()
	check(not bastion.has_active_run() and not main.retire_button.visible, "retires the run")
	check(main.wave_label.text.begins_with("Retired at wave") and main.run_note.text.begins_with("Last run, tier 1"), "the result is shown: " + main.run_note.text)
	main.speed_button.pressed.emit()
	check(bastion.speed() == 2 and main.speed_button.text == "×2", "run speed cycles")
	check(saved() == 7, "each run change, defense purchase and speed saves at once")
	main.defense_start.pressed.emit()
	saved()
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(bastion.status() == bastion.PAUSED and saved() == 1, "leaving the app pauses the run and saves")
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(bastion.status() == bastion.PAUSED, "and it waits for the player")
	saved()
	main.retire_button.pressed.emit()
	for key in bastion.workshop():
		preload("res://tests/component_fixture.gd").bastion_path(bastion,"workshop",[key],bastion.workshop_max())
	main._refresh()
	check(main.cards[stat].buy.text == "Maxed until tier %d" % (bastion.unlocked_tier() + 1), "a full Workshop names the next cap: " + main.cards[stat].buy.text)
	for key in bastion.workshop():
		preload("res://tests/component_fixture.gd").bastion_path(bastion,"workshop",[key],1 if key == stat else 0)
	saved()

func _automata() -> void:
	var s = main.session
	var figures := true
	for id in main.automata_page.shell_buttons:
		figures = figures and main.automata_page.shell_icons.has(id) and main.automata_page.shell_icons[id].id == "automaton." + id
	check(figures and preload("res://art/shapes.gd").IDS.has("automaton.plain"), "every shell on offer is shown as a figure")
	main.automata_page.automaton_requested.emit()
	check(s.automata.count() == 1 and saved() == 1, "the first automaton saves at once")
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":0})
	main.automata_page.automaton_requested.emit()
	check(s.automata.count() == 1 and saved() == 0, "no Cogs, no automaton, no save")
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":1000000})
	main.automata_page.upgrade_requested.emit("power")
	check(s.automata.power() == 1 and saved() == 1, "automaton upgrade saves at once")
	main.automata_page.shell_requested.emit("breaker")
	check(s.automata.shells() == ["breaker"] and saved() == 1, "shell saves at once")
	main.automata_page.wear_requested.emit(0, "breaker")
	check(s.automata.worn()[0] == "breaker" and saved() == 1, "wearing a shell saves at once")
	main.automata_page.wear_requested.emit(5, "breaker")
	check(saved() == 0, "a refused change does not save")

func _skills() -> void:
	var s = main.session
	main.skill_page.buy_requested.emit("no_such_skill")
	check(s.skills.is_empty() and saved() == 0, "unknown skills are refused")
	main.skill_page.buy_requested.emit("spark")
	check(s.skills.owned() == ["spark"] and saved() == 1, "a skill saves at once")

func _reforge_and_heirlooms() -> void:
	var s = main.session
	s.xp.restore(PlayerLevel.total_for(20))
	main.reforge_page.unlock_requested.emit()
	check(s.prestige.heirlooms().is_empty() and saved() == 0, "no Temper, no Heirloom")
	main.reforge_page.reforge_requested.emit("stale")
	check(s.prestige.reforges() == 0 and saved() == 0, "an old offer is refused")
	var offer: Dictionary = Reforge.preview(s)
	main.reforge_page.reforge_requested.emit(offer.revision)
	check(s.prestige.reforges() == 1 and s.prestige.temper() == offer.temper_after and s.mining.floor_number() == 1 and s.mining.damage() == 1, "Reforge resets and pays")
	check(saved() == 1, "Reforge saves at once")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":100})
	main.reforge_page.unlock_requested.emit()
	check(s.prestige.heirlooms() == {"maul": 1} and s.prestige.temper() == 99, "the first unlock is the maul")
	check(saved() == 1 and main.reforge_page.news_label.visible, "an unlock is announced and saved")
	main.reforge_page.upgrade_requested.emit("maul")
	check(s.prestige.heirlooms().maul == 2 and saved() == 1, "raising a level saves at once")
	var beaten: int = s.guardians.beaten()
	main.reforge_page.great_requested.emit("anvil")
	check(s.prestige.great_heirlooms().is_empty() and saved() == 0, "no Great Heirloom before its guardian")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":8})
	main.reforge_page.great_requested.emit("anvil")
	check(s.prestige.great_heirlooms() == {"anvil": 1} and saved() == 1, "a Great Heirloom saves at once")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":beaten})
	preload("res://tests/component_fixture.gd").prestige_edit(s.prestige,"great_heirlooms","clear",[])

# The bar's buttons from left to right, by their captions.
func _bar() -> Array:
	return main.nav_bar.get_children().filter(func(b): return b.visible).map(func(b): return b.caption.text)

func _lit() -> String:
	for button in main.nav_bar.get_children():
		if button.button_pressed:
			return button.caption.text
	return ""

func _listed() -> Array:
	return Screens.IDS.filter(func(id): return main.menu_page.tiles[id].visible)

func _navigation() -> void:
	var s = main.session
	var tabs: TabContainer = main.tabs
	check(tabs.get_tab_count() == Screens.IDS.size() + 1, "a page for every screen and one for the menu")
	for i in range(Screens.IDS.size()):
		check(tabs.get_tab_title(i) == Screens.TITLES[Screens.IDS[i]], "page %d is %s" % [i, Screens.IDS[i]])
	check(_bar() == ["Excavation", "Bastion", "Forge", "More"], "the starting bar: %s" % str(_bar()))
	var icons := {}
	for button in main.nav_bar.get_children():
		icons[button.icon_art.id] = true
		check(Shapes.IDS.has(button.icon_art.id), "art exists for " + button.caption.text)
	check(icons.size() == Screens.IDS.size() + 1, "every button has its own icon")

	check(not main.geode_meter.disabled, "the geode meter shows the odds with nothing waiting")
	main.geode_meter.pressed.emit()
	check(tabs.get_tab_title(tabs.current_tab) == "Geodes" and main.geode_page.open_button.disabled and saved() == 0, "it opens the Geodes screen")
	var opened: int = s.geodes.count("opened")
	preload("res://tests/component_fixture.gd").geodes(s.geodes, {"rolls":s.geodes.count("rolls") + 1, "found":s.geodes.count("found") + 1})
	main._refresh()
	main.geode_page.open_button.pressed.emit()
	check(s.geodes.count("opened") == opened + 1 and saved() == 1 and main.geode_page.result_label.text.contains("geode: +"), "opening a geode saves and says what was inside")
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 700) # 35 caches and 10 coffers earned.
	preload("res://tests/component_fixture.gd").chests(s, "caches", 30)
	preload("res://tests/component_fixture.gd").chests(s, "coffers", 8)
	preload("res://tests/component_fixture.gd").geodes(s.geodes, {"rolls":s.geodes.count("rolls") + 2, "found":s.geodes.count("found") + 2})
	main._open_screen("excavation")
	main._refresh()
	var waiting: int = s.openable()
	check(main.open_all_button.visible and main.open_all_button.text == "Open all (%d waiting)" % waiting and main.open_all_button.custom_minimum_size.y >= 48, "the mine offers Open all")
	saved()
	main.open_all_button.pressed.emit()
	check(s.openable() == 0 and saved() == 1 and not main.open_all_button.visible, "one tap opens everything and saves")
	check(main.open_all_result.visible and main.open_all_result.text.begins_with("Opened ") and main.geode_page.result_label.text == main.open_all_result.text, "and shows the totals")
	main._open_screen("geodes")
	check(not main.open_all_result.visible and not main.geode_page.open_all_button.visible, "the totals clear and nothing waits")
	preload("res://tests/component_fixture.gd").geodes(s.geodes, {"rolls":s.geodes.count("rolls") + 2, "found":s.geodes.count("found") + 2})
	main._refresh()
	main.geode_page.open_all_button.pressed.emit()
	check(s.openable() == 0 and saved() == 1 and main.geode_page.result_label.text.begins_with("Opened 2 geodes."), "the Geodes screen opens everything too")
	main._open_screen("market")
	var held: int = s.mining.ores()[0]
	var stock: int = s.refinery.stock()[s.market.state_view().wanted]
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],100)
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,s.market.state_view().wanted,50)
	preload("res://tests/component_fixture.gd").market(s.market,{"gold":40})
	main._refresh()
	var pictured := true
	for tier in range(main.market_page.sale_icons.size()):
		pictured = pictured and main.market_page.sale_icons[tier].id == preload("res://art/ore_shapes.gd").id_for(tier)
	check(pictured and main.market_page.sale_icons.size() == preload("res://content/materials.gd").BARS, "every ore on the market has its own picture")
	var Page = preload("res://ui/market_page.gd")
	check(not main.market_page.bonus_note.visible and Page.bonus_text(0, 0).is_empty(), "no sale bonus, no note")
	check(Page.bonus_text(0, 6) == "Each price is the base price. Sales also pay +6% from veins.", "one sale bonus is named")
	var scales: int = s.bench.levels().get("scales", 0)
	preload("res://tests/component_fixture.gd").bench_level(s.bench, "scales", 2)
	main._refresh()
	check(main.market_page.bonus_note.visible and main.market_page.bonus_note.text.ends_with("+20% from Honest Scales."), "the Market says why sales pay more than the base price: " + main.market_page.bonus_note.text)
	preload("res://tests/component_fixture.gd").bench_level(s.bench, "scales", scales)
	main._refresh()
	main.market_page.portion_buttons[10].pressed.emit()
	check(main.market_page.portion == 10 and saved() == 0, "choosing a portion changes nothing")
	main.market_page.sale_buttons[0].pressed.emit()
	check(s.mining.ores()[0] == 90 and s.market.balance() == 50 and saved() == 1, "selling saves")
	main.market_page.all_button.pressed.emit()
	check(s.mining.ores()[0] == 90 and main.market_page.all_button.text.begins_with("Tap again") and saved() == 0, "one tap does not sell everything")
	main.market_page.all_button.pressed.emit()
	check(s.mining.ores()[0] == 81 and saved() == 1, "the second tap sells")
	main.market_page.gear_buttons.whetstone.pressed.emit()
	check(s.market.state_view().gear.whetstone == 1 and saved() == 1, "buying gear saves")
	var filled: int = s.market.state_view().contracts
	main.market_page.contract_button.pressed.emit()
	check(s.market.state_view().contracts == filled + 1 and saved() == 1, "delivering saves")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],held)
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,stock)
	main._open_screen("research")
	main._refresh()
	check(main.research_page.away_label.text.contains("counts at 75%, up to"), "research states the offline rate: " + main.research_page.away_label.text)
	var projects: Dictionary = main.research_page.project_cards
	check(projects.survey.accent != projects.shift.accent and main.research_page.project_titles.survey.text == "Rock survey", "a project card shows whether it is in reach")
	var bars: int = s.refinery.stock()[0]
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,20)
	main._refresh()
	main.research_page.project_buttons.survey.pressed.emit()
	check(s.research.state_view().queue.size() == 1 and s.refinery.stock()[0] == 0 and saved() == 1, "starting research saves")
	main.research_page.cancel_buttons[0].pressed.emit()
	check(s.research.state_view().queue.size() == 1 and main.research_page.cancel_buttons[0].text == "Tap again" and saved() == 0, "one tap does not cancel")
	main.research_page.cancel_buttons[0].pressed.emit()
	check(s.research.state_view().queue.is_empty() and s.refinery.stock()[0] == 20 and saved() == 1, "the second tap cancels and saves")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,bars)
	main._refresh()
	main.nav_bar.buttons.bastion.pressed.emit()
	check(tabs.current_tab == 1 and _lit() == "Bastion", "a pinned screen opens from the bar")
	main.nav_bar.menu_button.pressed.emit()
	check(tabs.get_tab_title(tabs.current_tab) == "More" and _lit() == "More", "the menu opens")
	check(_listed() == Screens.IDS, "the menu holds every screen: %s" % str(_listed()))
	main.menu_page.tiles.skills.pressed.emit()
	check(tabs.get_tab_title(tabs.current_tab) == "Skills" and _lit() == "More", "an unpinned screen lights the menu button")
	check(saved() == 0, "moving between screens saves nothing")

	main.nav_bar.menu_button.pressed.emit()
	main.menu_page.edit_button.pressed.emit()
	check(_listed() == Screens.IDS, "every screen can be chosen")
	check(main.menu_page.tiles.skills.disabled and not main.menu_page.tiles.forge.disabled, "a full bar takes no more")
	main.menu_page.tiles.excavation.pressed.emit()
	check(s.navigation.pins() == ["bastion", "forge"] and saved() == 1, "unpinning saves at once")
	check(_bar() == ["Bastion", "Forge", "More"] and not main.menu_page.tiles.skills.disabled, "a space opens up")
	main.menu_page.tiles.skills.pressed.emit()
	check(s.navigation.pins() == ["bastion", "forge", "skills"] and saved() == 1, "pinning saves at once")
	check(_bar() == ["Bastion", "Forge", "Skills", "More"] and _lit() == "More", "the new pin goes on the right")
	check(main.menu_page.tiles.skills.button_pressed and not main.menu_page.tiles.excavation.button_pressed, "pinned screens are marked")
	main.menu_page.edit_button.pressed.emit()
	check(_listed() == Screens.IDS, "pinned screens stay in the menu")
	main.menu_page.edit_button.pressed.emit()
	main.nav_bar.buttons.skills.pressed.emit()
	check(not main.menu_page.editing and _lit() == "Skills", "leaving the menu ends the choosing")

	var other = Session.new()
	other.set_pins(["reforge"])
	main.session = other
	main._refresh()
	check(_bar() == ["Reforge", "More"], "the bar follows the session shown")
	main.session = s
	main._refresh()

func _locks() -> void:
	var shown = main.session
	var fresh = Session.new()
	fresh.set_pins(["excavation", "bastion", "reforge"])
	main.session = fresh
	main.tabs.current_tab = 0
	main.nav_bar.menu_button.pressed.emit()
	main._refresh()
	var tiles: Dictionary = main.menu_page.tiles
	check(_listed() == Screens.IDS, "locked screens are listed, pinned or not: %s" % str(_listed()))
	for id in ["automatons", "skills", "reforge"]:
		check(tiles[id].locked and tiles[id].padlock.visible and tiles[id].tooltip_text.contains("Locked: "), "%s shows its goal" % id)
	check(not tiles.forge.locked and not tiles.statistics.locked, "an open screen is not locked")
	check(main.nav_bar.buttons.reforge.visible and main.nav_bar.buttons.reforge.disabled and not main.nav_bar.buttons.bastion.disabled, "a locked pin is greyed on the bar")
	var page: int = main.tabs.current_tab
	main.nav_bar.buttons.reforge.pressed.emit()
	tiles.skills.pressed.emit()
	check(main.tabs.current_tab == page, "a locked screen does not open")
	check(main.menu_page.hint.visible and main.menu_page.hint.text.begins_with("Skills · "), "pressing a locked tile says how to open it")
	var before := saved()
	main.menu_page.edit_button.pressed.emit()
	check(not tiles.reforge.disabled and tiles.skills.disabled, "a locked screen can leave the bar but not join it")
	tiles.reforge.pressed.emit()
	check(fresh.navigation.pins() == ["excavation", "bastion"] and saved() == before + 1 and tiles.reforge.disabled, "it cannot be put back while locked")
	check(tiles.automatons.disabled and not tiles.forge.disabled, "a space does not unlock anything")
	main.menu_page.edit_button.pressed.emit()

	# Time passing alone can open a screen, so the refresh has to notice.
	preload("res://tests/component_fixture.gd").chests(fresh, "rocks", fresh.chests.coffer_total(1))
	main._refresh()
	check(not tiles.skills.locked and not tiles.skills.padlock.visible, "a met goal opens the screen")
	tiles.skills.pressed.emit()
	check(main.tabs.get_tab_title(main.tabs.current_tab) == "Skills", "and it can be visited")
	main.session = shown
	main.tabs.current_tab = 0
	main._refresh()

# The bar is the only way between screens, so no page may push it off screen. The
# guide takes the most room, open in a new game or paused.
func _layout() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720, 900)
	main.size = Vector2(720, 900)
	var shown = main.session
	for paused in [false, true]:
		var fresh = Session.new()
		fresh.set_pins(["excavation", "automatons", "reforge"])
		fresh.guide.restore(fresh.guide.encode().merged({"paused":paused},true))
		main.session = fresh
		for i in range(main.tabs.get_tab_count()):
			main.tabs.current_tab = i
			main._refresh()
			await process_frame
			await process_frame
			var title: String = main.tabs.get_tab_title(i)
			check(main.guide_panel.visible == not paused, "paused guidance stays out of the work area")
			var bar: Rect2 = main.nav_bar.get_global_rect()
			check(bar.end.y <= 884.5 and bar.end.x <= 704.5, "%s keeps the bar on screen, guide paused %s: %s" % [title, paused, str(bar)])
			for button in main.nav_bar.get_children():
				if button.visible:
					check(button.size.x >= 48 and button.size.y >= 48, "%s bar target %s" % [title, button.caption.text])
	main.session = shown
	main._refresh()

# The guardian panel: when it shows, what it says and how a win is announced. It
# must never cover a rock or either floating column.
func _guardian_panel() -> void:
	var shown = main.session
	var fresh = Session.new()
	main.session = fresh
	main.game.session = fresh
	main.tabs.current_tab = 0
	var panel = main.guardian_panel
	var view = main.mine_floor
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"floor_number":2})
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"deepest":2})
	main._refresh()
	check(not panel.visible and view.bottom_lane == 0.0, "no panel above the first gate")
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"floor_number":3})
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"deepest":3})
	fresh.mining.reset_trial_nodes()
	preload("res://tests/component_fixture.gd").mining_edit(fresh.mining,"nodes","fill",[0])
	for paused in [false, true]:
		fresh.guide.restore(fresh.guide.encode().merged({"paused":paused},true))
		fresh.guide.restore(fresh.guide.encode().merged({"step":fresh.guide.DONE if paused else 0},true))
		main._refresh()
		await process_frame
		await process_frame
		check(panel.visible and view.bottom_lane == 0.0, "the gate panel leaves the rocks unobstructed")
		var box: Rect2 = panel.get_global_rect()
		check(box.position.y >= view.get_global_rect().end.y, "the guardian sits below the mine %s %s" % [str(box), str(view.get_global_rect())])
		for i in range(fresh.mining.nodes().size()):
			var low: float = view.global_position.y + view.rock_position(i).y + view.rock_radius()
			check(low <= box.position.y, "rock %d is clear of the panel, guide paused %s" % [i, paused])
		for control in [main.cache_meter, main.geode_meter, main.previous_button, main.floor_button, main.auto]:
			check(not box.intersects(control.get_global_rect()), "the panel covers no floating control, guide paused %s" % paused)
		check(panel.open_button.size.y >= 48, "open button target")
	check(main.floor_button.disabled, "the way down is shut at a gate")
	check(panel.title_label.text.begins_with("Rubble Warden · floor 3") and panel.opens_label.text == "Opens: The Research screen", panel.title_label.text)
	check(panel.state_label.text.begins_with("A fight lasts 0:30"), panel.state_label.text)
	var screen = main.guardian_screen
	check(not screen.visible, "the guardian screen waits to be opened")
	saved()
	panel.open_button.pressed.emit()
	await process_frame
	check(screen.visible and screen.get_index() == main.get_child_count() - 1, "it pops out over everything")
	check(saved() == 0 and fresh.guardians.fight() == 0, "opening starts no fight")
	for i in range(4):
		await process_frame
	check(Rect2(Vector2.ZERO, screen.size).encloses(screen.frame.get_rect()), "the guardian screen fits: %s in %s" % [screen.frame.get_rect(), screen.size])
	check(screen.title_label.text == "Rubble Warden" and screen.number_label.text == "Guardian 1 · floor 3", screen.number_label.text)
	check(screen.reward_label.text.begins_with("Opens: The Research screen") and screen.state_label.text == "Ready.", screen.state_label.text)
	check(not screen.challenge_button.disabled and screen.previous_button.disabled, "ready on the first guardian")
	for control in [screen.close_button, screen.challenge_button, screen.previous_button, screen.next_button]:
		check(control.size.y >= 48 and control.size.x >= 48, "guardian screen target %s" % control.text)
	screen.next_button.pressed.emit()
	check(screen.title_label.text == "Ledger Golem" and not screen.challenge_button.visible, "a later one can be looked at, not fought")
	check(screen.state_label.text == "Beat the Rubble Warden first.", screen.state_label.text)
	screen.previous_button.pressed.emit()
	panel.open_button.grab_focus()
	await process_frame
	check(screen.is_ancestor_of(root.gui_get_focus_owner()), "focus stays on the guardian screen")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	screen._input(cancel)
	check(not screen.visible, "Escape closes it")
	panel.open_button.pressed.emit()
	screen.challenge_button.pressed.emit()
	check(fresh.guardians.fight() > 0, "challenge starts a fight")
	check(saved() == 1, "a challenge saves at once")
	check(screen.challenge_button.disabled and panel.state_label.text.begins_with("Fighting") and screen.state_label.text.begins_with("Fighting"), screen.state_label.text)
	screen.close_button.pressed.emit()
	check(not screen.visible and fresh.guardians.fight() > 0, "closing leaves the fight running")
	panel.open_button.pressed.emit()
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"fight":1})
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"swing":0})
	main.game.step(1, 1)
	main._refresh()
	check(screen.challenge_button.disabled and panel.state_label.text.begins_with("Ready again in 5:00") and screen.state_label.text.begins_with("Ready again in 5:00"), screen.state_label.text)
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"cooldown":0})
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"dealt":fresh.guardians.health(0) - 1})
	main._refresh()
	screen.challenge_button.pressed.emit()
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"swing":fresh.strike_interval() - 1})
	var cogs: int = fresh.automata.cogs()
	main.game.step(1, 1)
	main._refresh()
	check(fresh.guardians.beaten() == 1, "the guardian falls")
	check(screen.visible and screen.title_label.text == "Rubble Warden" and screen.state_label.text.begins_with("Beaten"), "the screen shows the win")
	check(not screen.challenge_button.visible and screen.reward_label.text.begins_with("Opened: The Research screen"), screen.reward_label.text)
	screen.close_button.pressed.emit()
	check(view.notice.begins_with("Rubble Warden beaten!\n+4 "), view.notice)
	check(view.notice.ends_with("+%d Cogs\nLevel limit 10\nOpened: The Research screen" % (fresh.automata.cogs() - cogs)), view.notice)
	check(not panel.visible and view.bottom_lane == 0.0, "the panel leaves until the next gate")
	check(not main.floor_button.disabled, "the way down opens")
	view.announce("")
	main._refresh()
	check(view.notice == "", "a win is announced once")
	check(fresh.navigation.fresh() == ["research"] and main.nav_bar.menu_button.note.text == "New" and main.menu_page.tiles.research.note.text == "New", "what opened is marked New")
	saved()
	main._open_screen("research")
	check(fresh.navigation.fresh().is_empty() and saved() == 1 and main.nav_bar.menu_button.note.text == "", "opening it clears the mark")
	main._open_screen("guardians")
	var ladder = main.guardians_page
	check(ladder.next_title.text == "Next: Ledger Golem · floor 6" and ladder.next_opens.text == "Opens: The Market\nRaises the level limit from 10 to 15.", ladder.next_title.text)
	check(ladder.behind[0].visible and not ladder.behind[1].visible and ladder.ahead[2].visible and not ladder.ahead[1].visible, "the ladder shows what is behind and ahead")
	check(ladder.behind_cards[0].visible and not ladder.behind_cards[1].visible and ladder.ahead_cards[2].visible and not ladder.ahead_cards[1].visible, "no empty guardian card is left showing")
	main._open_screen("excavation")
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"beaten":9})
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"floor_number":30})
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"deepest":30})
	main._refresh()
	check(panel.state_label.text.begins_with("Armour 32"), panel.state_label.text)
	panel.open_button.pressed.emit()
	check(main.guardian_screen.title_label.text == "Heart of the Hollow" and not main.guardian_screen.next_button.disabled, "the tenth is the last one that can be fought")
	check(main.guardian_screen.challenge_button.disabled and main.guardian_screen.state_label.text.begins_with("Armour 32"), main.guardian_screen.state_label.text)
	main.guardian_screen.close()
	main.session = shown
	main.game.session = shown
	main.guardians_seen = shown.guardians.beaten()
	main._refresh()

# The keg button, the marked rocks and the Lode screen.
func _lodes() -> void:
	var shown = main.session
	var fresh = Session.new()
	preload("res://tests/component_fixture.gd").prestige(fresh.prestige,{"heirloom_seed":77})
	fresh.guide.restore(fresh.guide.encode().merged({"paused":true},true))
	main.session = fresh
	main.game.session = fresh
	main.lodes_seen = 0
	main.tabs.current_tab = 0
	main._refresh()
	check(main.keg_button.disabled and main.keg_button.text == "Kegs: floor 6", main.keg_button.text)
	check(main.mine_floor.lode_marks.max() == -1, "no marked rocks before the research")
	preload("res://tests/component_fixture.gd").research_done(fresh.research,["survey", "lodes"],true)
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"deepest":6})
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"beaten":1})
	main._refresh()
	await process_frame
	check(main.mine_floor.lode_marks == fresh.lode_grades(), "the floor marks the rocks that hold Lode")
	check(not main.keg_button.disabled and main.keg_button.text == "Blast keg 3/3", main.keg_button.text)
	check(main.keg_button.size.y >= 48, "keg button target")
	saved()
	var health: int = fresh.mining.nodes()[19]
	main.keg_button.pressed.emit()
	check(fresh.kegs.count("stored") == 2 and fresh.mining.nodes()[19] < health, "the button throws a keg")
	check(saved() == 1, "a throw saves at once")
	preload("res://tests/component_fixture.gd").lodes(fresh.lodes, {"held":0}) # The throw above paid some.
	main._open_screen("lodes")
	main._refresh()
	check(main._current_screen() == "lodes", "the Lode screen opens")
	var row: Dictionary = main.lode_page.rows.edge
	check(row.button.disabled and row.button.text == "3 Lode" and row.words.text.contains("Next: +5%"), row.words.text)
	preload("res://tests/component_fixture.gd").lodes(fresh.lodes, {"held":fresh.lodes.count("held") + 5})
	main._refresh()
	check(main.mine_floor.notice == "Rich find: +5 Lode", main.mine_floor.notice)
	saved()
	row.button.pressed.emit()
	check(fresh.lodes.level("edge") == 1 and fresh.lodes.count("held") == 2, "the upgrade is bought")
	check(saved() == 1, "an upgrade saves at once")
	for id in main.lode_page.rows:
		check(main.lode_page.rows[id].button.custom_minimum_size.y >= 48, "%s target" % id)
	check(main.lode_page.chance_label.text.begins_with("8% of rocks"), main.lode_page.chance_label.text)
	await process_frame
	await process_frame
	var page: Control = main.tabs.get_current_tab_control()
	check(main.lode_page.get_combined_minimum_size().y <= page.size.y, "the Lode screen fits: %s in %s" % [main.lode_page.get_combined_minimum_size().y, page.size.y])
	main.session = shown
	main.game.session = shown
	main.lodes_seen = shown.lodes.count("held")
	main.guardians_seen = shown.guardians.beaten()
	main.tabs.current_tab = 0
	main._refresh()

func _veins() -> void:
	var shown = main.session
	var fresh = Session.new()
	preload("res://tests/component_fixture.gd").prestige(fresh.prestige,{"heirloom_seed":77})
	fresh.guide.restore(fresh.guide.encode().merged({"paused":true},true))
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"deepest":4})
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"beaten":3})
	main.guardians_seen = 3
	main.session = fresh
	main.game.session = fresh
	main.tabs.current_tab = 0
	main._open_screen("veins")
	main._refresh()
	check(main._current_screen() == "veins" and main.page_context.text == "0 of 84 versions found", "the Veins screen opens: " + main.page_context.text)
	var rows: Array = main.veins_page.rows
	check(rows[0].button.visible and rows[0].button.disabled and rows[0].button.text == "Survey" and rows[0].words.text.contains("5 Cinderite bars"), rows[0].words.text)
	check(rows[0].words.text.contains("Still needs 5 more Cinderite bars"), "a survey you cannot pay says what is short: " + rows[0].words.text)
	check(not rows[2].button.visible and rows[2].words.text.contains("Reach floor 7"), "a kind further down shows its goal: " + rows[2].words.text)
	check(not rows[10].button.visible and rows[10].words.text.contains("First survey Cinderite and Mossiron"), rows[10].words.text)
	check(rows[0].art.get_child_count() == 1 and rows[10].art.get_child_count() == 2, "a vein shows the ore it lies in, an alloy both parts")
	check(rows[0].art.modulate.a == 1.0 and rows[2].art.modulate.a < 1.0, "a kind not yet reached is dimmed")
	preload("res://tests/component_fixture.gd").forge_stock(fresh.refinery,0,5)
	main._refresh()
	saved()
	rows[0].button.pressed.emit()
	check(fresh.veins.value("surveyed",0) and fresh.refinery.stock()[0] == 0 and saved() == 1, "a survey saves at once")
	check(rows[0].button.text == "Carve · 10" and rows[0].button.disabled and rows[0].words.text.contains("6.66% per rock"), rows[0].words.text)
	check(rows[0].words.text.contains("Needs 10 more Cinderite veins to carve"), "a carving you cannot pay says what is short: " + rows[0].words.text)
	preload("res://tests/component_fixture.gd").vein_value(fresh.veins,"held",0,12)
	main._refresh()
	rows[0].button.pressed.emit()
	check(fresh.veins.value("carved",0) == 1 and fresh.veins.value("held",0) == 2 and saved() == 1, "a carving saves at once")
	preload("res://tests/component_fixture.gd").vein_value(fresh.veins,"dry",0,preload("res://content/veins.gd").certain_within(0) - 1)
	fresh.veins.collect(fresh.prestige.heirloom_seed(), 0)
	main._refresh()
	check(main.mine_floor.notice.begins_with("New! ") and main.mine_floor.notice.contains("Cinderite vein"), "a new version is called out: " + main.mine_floor.notice)
	check(rows[0].words.text.contains("Found 1/6"), rows[0].words.text)
	for row in rows:
		check(row.button.custom_minimum_size.y >= 48, "vein button target")
	await process_frame
	await process_frame
	var page: Control = main.tabs.get_current_tab_control()
	check(main.veins_page.get_combined_minimum_size().x <= page.size.x, "the Veins screen fits across")
	main.session = shown
	main.game.session = shown
	main.lodes_seen = shown.lodes.count("held")
	main.guardians_seen = shown.guardians.beaten()
	main.tabs.current_tab = 0
	main._refresh()

# The Bench view, its settings and an automatic Reforge on the running screen.
func _bench() -> void:
	var shown = main.session
	var fresh = Session.new()
	preload("res://tests/component_fixture.gd").prestige(fresh.prestige,{"heirloom_seed":77})
	fresh.guide.restore(fresh.guide.encode().merged({"paused":true},true))
	preload("res://tests/component_fixture.gd").prestige(fresh.prestige,{"reforges":10})
	preload("res://tests/component_fixture.gd").prestige(fresh.prestige,{"temper":20})
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"beaten":7})
	main.session = fresh
	main.game.session = fresh
	main.guardians_seen = 7
	main.lodes_seen = 0
	main.tabs.current_tab = 0
	main._refresh()
	main._open_screen("reforge")
	var page = main.reforge_page
	page.bench_tab.pressed.emit()
	await process_frame
	check(page.bench_view.visible and not page.reforge_view.visible and not page.heirloom_view.visible, "the Bench view opens")
	check(page.auto_toggle.disabled and page.wait_button.disabled and page.auto_status.text.begins_with("Locked"), "automatic Reforge is greyed out with its goal")
	saved()
	page.bench_rows.clockwork.buy.pressed.emit()
	check(fresh.bench.level("clockwork") == 1 and fresh.prestige.temper() == 10 and saved() == 1, "the Clockwork Hammer is bought and saved")
	check(not page.auto_toggle.disabled and page.auto_status.text == "Off.", page.auto_status.text)
	page.auto_toggle.button_pressed = true
	check(fresh.bench.auto_on() and saved() == 1, "switching it on saves at once")
	page.lower_button.pressed.emit()
	page.wait_button.pressed.emit()
	check(fresh.bench.auto_level() == 19 and fresh.bench.auto_wait() == 30 and fresh.bench.auto_on(), "level target and wait change")
	check(page.level_label.text == "Once player level 19 is reached" and page.wait_button.text.contains("30 minutes"), page.wait_button.text)
	check(page.auto_status.text.begins_with("On. Waits 30:00"), page.auto_status.text)
	for button in [page.auto_toggle, page.lower_button, page.higher_button, page.wait_button, page.bench_rows.edge.buy]:
		check(button.custom_minimum_size.y >= 48, "bench target")
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"beaten":fresh.guardians.passed_by(19)})
	fresh.apply_bonuses()
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"floor_number":19})
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"deepest":19})
	fresh.xp.restore(PlayerLevel.total_for(19))
	fresh.mining.reset_trial_nodes()
	preload("res://tests/component_fixture.gd").clock(fresh.clock,{"sim_ticks":fresh.bench.since() + fresh.bench.auto_wait() * 1200})
	main.guardians_seen = fresh.guardians.beaten() # Set here, not won on screen.
	saved()
	main._advance(1)
	check(fresh.prestige.reforges() == 11 and fresh.mining.deepest() == 1 and saved() == 1, "the running game reforges and saves")
	check(main.mine_floor.notice.begins_with("Automatic Reforge: +"), main.mine_floor.notice)
	page.show_view(false)
	main.session = shown
	main.game.session = shown
	main.lodes_seen = shown.lodes.count("held")
	main.guardians_seen = shown.guardians.beaten()
	main.tabs.current_tab = 0
	main._refresh()

func _settle() -> void:
	for i in range(4):
		await process_frame

# A new game far enough down for cultivation, with plenty to pay with.
func _farm_session(floor_number: int) -> Variant:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	s.guide.restore(s.guide.encode().merged({"step":s.guide.DONE},true))
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", floor_number)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":floor_number})
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[1000000])
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,1000)
	main.session = s
	main.game.session = s
	main.guardians_seen = s.guardians.beaten()
	main.lodes_seen = s.lodes.count("held")
	main.tabs.current_tab = 0
	main._refresh()
	saved()
	return s

func _restore_session(shown) -> void:
	main.session = shown
	main.game.session = shown
	main.guardians_seen = shown.guardians.beaten()
	main.lodes_seen = shown.lodes.count("held")
	main.tabs.current_tab = 0
	main._refresh()

# The shown button of a venture row, by the start of its section and row titles.
func _venture_button(page, section: String, row: String, index: int = 0) -> Button:
	for entry in page.sections:
		if not entry.box.visible or not entry.title.text.begins_with(section):
			continue
		for card in entry.rows:
			if card.panel.visible and card.title.text.begins_with(row) and index < card.buttons.size() and card.buttons[index].visible:
				return card.buttons[index]
	failures.append("no button %d on %s / %s" % [index, section, row])
	return Button.new()

# A real tap, so that presses outside a button are seen as well.
func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		root.push_input(event, true)

# A long time away is worked through over several frames. Nothing is saved or
# played until it is done.
func _long_away() -> void:
	var s = main.session
	var before: int = s.clock.away()
	saved()
	main.suspended = true
	preload("res://tests/component_fixture.gd").persistence(main.codec.provider(),{"accounted_until":int(Time.get_unix_time_from_system()) - 3600})
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not main.catching.is_empty(), "an hour away is stepped")
	if main.catching.is_empty():
		return
	var view: Control = main.catching.view
	check(view.is_inside_tree() and view.get_index() == main.get_child_count() - 1, "progress covers the screen")
	main._save()
	check(saved() == 0 and s.clock.away() == before, "nothing is saved partway")
	# Sent to the background partway: still nothing is written.
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	main._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var left: int = main.catching.job.left
	main._process(0.016)
	check(saved() == 0 and main.catching.job.left == left, "it waits while in the background")
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var frames := 0
	while not main.catching.is_empty() and frames < 100000:
		main._process(0.016)
		frames += 1
	check(main.catching.is_empty() and view.is_queued_for_deletion(), "it finishes and the cover goes")
	check(s.clock.away() >= before + 36000 and saved() == 1, "the hour is counted and saved once")
	main.skip_resume_delta = false

func _cultivation() -> void:
	var shown = main.session
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(360, 800)
	main.size = Vector2(360, 800)
	var s = _farm_session(30)
	var farm = s.ventures.farm
	main._open_screen("cultivation")
	var page = main.venture_pages.cultivation
	await _settle()
	check(main._current_screen() == "cultivation" and page.is_visible_in_tree(), "Cultivation opens")
	check(_row_art(page).has("crop.embercap") and _row_art(page).has("crop.sunthread"), "every culture row shows its art: %s" % [_row_art(page)])
	_venture_button(page, "Cultures", "Embercap").pressed.emit()
	check(farm.state_view().plots[0].get("crop") == "embercap" and saved() == 1, "planting saves")
	check(_venture_button(page, "Cultures", "Embercap").disabled, "no free plot to plant in")

	# Uproot asks first, and keeps asking while the countdown runs.
	var uproot := _venture_button(page, "Plots", "Plot 1")
	uproot.pressed.emit()
	check(farm.state_view().plots[0].get("crop") == "embercap" and saved() == 0 and uproot.text.begins_with("Uproot? "), "one press only asks: " + uproot.text)
	var scroll: ScrollContainer = page.get_parent().get_parent()
	await _settle()
	scroll.scroll_vertical = 60
	var growing: String = page.sections[0].rows[0].text.text
	main._advance(100)
	await _settle()
	check(page.sections[0].rows[0].text.text != growing, "the countdown moves")
	# A frame of the running clock redraws the pages five times a second, not every time.
	var frame_text: String = page.sections[0].rows[0].text.text
	main._since_refresh = 0.0
	main._advance(100, true)
	check(page.sections[0].rows[0].text.text == frame_text, "a frame soon after a redraw leaves the pages as they were")
	main._since_refresh = 0.2
	main._advance(1, true)
	check(page.sections[0].rows[0].text.text != frame_text, "a frame after a fifth of a second brings them up to date")
	check(_venture_button(page, "Plots", "Plot 1") == uproot and uproot.text.begins_with("Uproot? "), "the same button still asks after a refresh")
	check(scroll.scroll_vertical == 60, "a refresh keeps the scroll position: %d" % scroll.scroll_vertical)
	scroll.ensure_control_visible(page.intro)
	await _settle()
	_tap(page.intro.get_global_rect().get_center())
	check(uproot.text == "Uproot" and page.armed.is_empty() and saved() == 0, "a tap elsewhere drops it")
	uproot.pressed.emit()
	# A frame after each switch: the page must really have been hidden.
	main._open_screen("provisions")
	await _settle()
	main._open_screen("cultivation")
	await _settle()
	check(uproot.text == "Uproot" and page.armed.is_empty(), "leaving the page drops it")
	scroll.ensure_control_visible(uproot)
	await _settle()
	_tap(uproot.get_global_rect().get_center())
	check(uproot.text.begins_with("Uproot? ") and not farm.state_view().plots[0].is_empty(), "a real tap asks")
	await _settle()
	main._refresh()
	_tap(uproot.get_global_rect().get_center())
	check(farm.state_view().plots[0].is_empty() and saved() == 1, "the second tap uproots and saves")

	# A crop ripening under the question drops it.
	_venture_button(page, "Cultures", "Embercap").pressed.emit()
	_venture_button(page, "Plots", "Plot 1").pressed.emit()
	preload("res://tests/component_fixture.gd").farm_nested(farm,"plots",0,"left",0)
	main._refresh()
	var harvest := _venture_button(page, "Plots", "Plot 1")
	check(page.armed.is_empty() and harvest.text == "Harvest", "a ripe plot offers the harvest: " + harvest.text)
	saved()
	harvest.pressed.emit()
	check(farm.crop_held("embercap") == 2 and farm.state_view().plots[0].is_empty() and saved() == 1, "harvesting saves")
	_venture_button(page, "Cultures", "Embercap").pressed.emit()
	preload("res://tests/component_fixture.gd").farm_nested(farm,"plots",0,"left",0)
	main._refresh()
	saved()
	_venture_button(page, "Plots", "Plot 1", 1).pressed.emit()
	check(farm.crop_held("embercap") == 4 and farm.state_view().plots[0].get("left", 0) > 0 and saved() == 1, "harvest and replant saves")
	_venture_button(page, "Beds", "Another plot").pressed.emit()
	check(farm.plot_count(s) == 2 and saved() == 1, "a plot is bought")
	_venture_button(page, "Beds", "Grow lamps").pressed.emit()
	check(s.ventures.ranks.level("farm_lamps") == 1 and saved() == 1, "a grow lamp is bought")
	_venture_button(page, "Cultures", "Ironroot").pressed.emit()
	check(farm.state_view().plots[1].get("crop") == "ironroot" and saved() == 1, "the new plot is planted")
	for button in page.buttons:
		check(not button.visible or button.size.y >= 48, "cultivation target: " + button.text)
	_restore_session(shown)

func _row_art(page) -> Array:
	var art: Array = []
	for section in page.sections:
		for row in section.rows:
			if row.icon.is_visible_in_tree():
				art.append(row.icon.id)
	return art

# Every job names an icon on the screen that shows it, and only there.
func _job_art() -> void:
	var Page = load("res://ui/venture_page.gd")
	var Jobs = load("res://content/jobs.gd")
	var screen_of: Dictionary = {}
	for section: Dictionary in Jobs.SECTIONS:
		screen_of[section.id] = section.screen
	for entry: Dictionary in Jobs.all_jobs():
		var art: String = Page.art_for(screen_of[entry.section], "%s · 2 ready" % entry.title)
		check(art == "job." + entry.section and Shapes.IDS.has(art), "job art for " + entry.title)
	check(Page.art_for("records", "Visitor") == "", "no job art on other screens")
	var Farm = load("res://content/farm.gd")
	for slot: Dictionary in Farm.SLOTS:
		for entry: Dictionary in Farm.ITEMS:
			if entry.slot == slot.id:
				check(Page.art_for("provisions", "%s: %s" % [slot.one, entry.title]) == "item." + slot.id, "art for working " + entry.title)

func _provisions() -> void:
	var shown = main.session
	var s = _farm_session(30)
	var farm = s.ventures.farm
	preload("res://tests/component_fixture.gd").farm(farm,{"crops":{"embercap": 20}})
	main._open_screen("provisions")
	var page = main.venture_pages.provisions
	await _settle()
	for art: String in ["item.meal", "item.tonic", "item.flask"]:
		check(_row_art(page).has(art), "provision rows show " + art)
	var craft := _venture_button(page, "Meals", "Embercap ration")
	craft.pressed.emit()
	check(farm.state_view().queue.size() == 1 and farm.crop_held("embercap") == 16 and saved() == 1, "crafting saves")
	var cancel := _venture_button(page, "Bench ·", "Embercap ration")
	cancel.pressed.emit()
	check(farm.state_view().queue.size() == 1 and saved() == 0 and cancel.text.begins_with("Cancel? "), "cancelling asks first: " + cancel.text)
	main._advance(20)
	check(cancel.text.begins_with("Cancel? "), "and keeps asking while the bench works")
	saved()
	_venture_button(page, "Bench upgrades", "Second burner").pressed.emit()
	check(farm.bench_room(s) == 2 and farm.state_view().queue.size() == 1 and saved() == 1, "a press on another button acts and drops it")
	check(cancel.text == "Cancel" and page.armed.is_empty(), "the question is gone")
	cancel.pressed.emit()
	cancel.pressed.emit()
	check(farm.state_view().queue.is_empty() and farm.crop_held("embercap") == 20 and saved() == 1, "the second press cancels and saves")
	# The bench changing under the question drops it.
	craft.pressed.emit()
	craft.pressed.emit()
	cancel = _venture_button(page, "Bench ·", "Embercap ration")
	cancel.pressed.emit()
	preload("res://tests/component_fixture.gd").farm_nested(farm,"queue",0,"left",1)
	main._advance(1)
	saved()
	cancel = _venture_button(page, "Bench ·", "Embercap ration")
	check(page.armed.is_empty() and cancel.text == "Cancel" and farm.state_view().queue.size() == 1, "a finished item drops the question")
	cancel.pressed.emit()
	check(farm.state_view().queue.size() == 1 and saved() == 0, "so the next one is asked about afresh")

	preload("res://tests/component_fixture.gd").farm(farm,{"held":{"embercap_ration": 2, "cave_loaf": 1}})
	main._refresh()
	var ration := _venture_button(page, "Meals", "Embercap ration", 1)
	ration.pressed.emit()
	check(farm.state_view().slots.get("meal", {}).get("id") == "embercap_ration" and saved() == 1, "an empty slot takes a meal at once")
	var loaf := _venture_button(page, "Meals", "Cave loaf", 1)
	loaf.pressed.emit()
	check(farm.state_view().slots.meal.id == "embercap_ration" and saved() == 0 and loaf.text.begins_with("Replace Embercap ration?"), "replacing asks first: " + loaf.text)
	main._advance(20)
	saved()
	check(loaf.text.begins_with("Replace "), "through a refresh")
	loaf.pressed.emit()
	check(farm.state_view().slots.meal.id == "cave_loaf" and farm.item_held("cave_loaf") == 0 and saved() == 1, "the second press replaces and saves")
	var away := _venture_button(page, "Working now", "While you are away")
	away.pressed.emit()
	check(farm.state_view().use_away and saved() == 1, "meals while away is switched on")
	away.pressed.emit()
	check(not farm.state_view().use_away and saved() == 1, "and off")
	for button in page.buttons:
		check(not button.visible or button.size.y >= 48, "provisions target: " + button.text)
	_restore_session(shown)

# What is working is named on the screens it matters to.
func _working_notes() -> void:
	var shown = main.session
	root.size = Vector2i(720, 900)
	main.size = Vector2(720, 900)
	var s = _farm_session(10)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":500})
	var farm = s.ventures.farm
	for id in ["excavation", "guardians", "bastion"]:
		main._open_screen(id)
		check(not main.working_note.visible, "nothing working, nothing named on " + id)
	var plain: int = s.guardians.blow(s)
	preload("res://tests/component_fixture.gd").farm(farm,{"held":{"embercap_ration": 1, "gatebreaker": 1, "bulwark": 1}})
	main._do("provision_use", {"id": "embercap_ration", "replace": false})
	main._do("provision_use", {"id": "gatebreaker", "replace": false})
	main._open_screen("excavation")
	check(main.working_note.visible and main.working_note.text.begins_with("Embercap ration: ") and not main.working_note.text.contains("Gatebreaker"), "Excavation names the meal: " + main.working_note.text)
	main._open_screen("guardians")
	check(main.working_note.visible and main.working_note.text.begins_with("Gatebreaker tonic: "), "Guardians names the tonic: " + main.working_note.text)
	var boosted: int = s.guardians.blow(s)
	check(boosted > plain and main.guardians_page.next_needs.text.contains("A swing in the fight does %d." % boosted), "the preview shows the boosted swing: " + main.guardians_page.next_needs.text)
	main._open_screen("bastion")
	check(not main.working_note.visible, "neither matters in the Bastion")
	main._do("provision_use", {"id": "bulwark", "replace": true})
	check(main.working_note.visible and main.working_note.text.begins_with("Bulwark draught: "), "Bastion names the draught: " + main.working_note.text)
	main._open_screen("forge")
	check(not main.working_note.visible, "the Forge names nothing")
	preload("res://tests/component_fixture.gd").farm(farm,{"held":{"gatebreaker": 1}})
	main._do("provision_use", {"id": "gatebreaker", "replace": true})
	main._open_screen("excavation")
	check(not main.working_note.text.contains("Gatebreaker"), "no fight, so the tonic is idle on Excavation")
	main.guardian_panel.open_button.pressed.emit()
	main.guardian_screen.challenge_button.pressed.emit()
	main.guardian_screen.close()
	check(s.guardians.fight() > 0 and main.working_note.text.contains("\nGatebreaker tonic: +40% damage to guardians · "), "a fight names its tonic: " + main.working_note.text)
	main.size = Vector2(360, 800)
	main._refresh()
	var short: PackedStringArray = main.working_note.text.split("\n")
	check(short.size() == 2 and short[0].begins_with("Embercap ration · ") and short[0].ends_with(" left") and short[1].begins_with("Gatebreaker tonic · ") and short[1].ends_with(" of guardian fighting left"), "a phone's mine gets names and times: " + main.working_note.text)
	_restore_session(shown)

# The level bar, the Upgrades it opens and the single row each shop tab keeps.
func _levels() -> void:
	var shown = main.session
	var s = Session.new()
	main.session = s
	main.tabs.current_tab = 0
	main._refresh()
	check(main.level_label.text == "Level 1  ·  0 / 15 XP", "level bar at the start: %s" % main.level_label.text)
	var prospect: Dictionary = main.shop.prospect
	check(not prospect.card.visible and prospect.button.disabled and main.shop_hint.text.contains("Critical chance opens at level 2"), "unavailable upgrades have a next-discovery hint")
	s.xp.restore(PlayerLevel.total_for(3) + PlayerLevel.cost(3) * PlayerLevel.POINT / 2)
	main._refresh()
	check(prospect.card.modulate.a == 1.0 and prospect.button.text != "Player level 3", "reaching the level opens it")
	check(main.level_label.text.begins_with("Level 3  ·  14 / 29 XP"), "XP towards the next level: %s" % main.level_label.text)
	check(main.level_bar.value > 49.0 and main.level_bar.value <= 50.0, "the bar fills with XP")
	s.xp.restore(PlayerLevel.total_for(PlayerLevel.MAX_LEVEL))
	main._refresh()
	check(main.level_label.text == "Level %d  ·  Top level" % PlayerLevel.MAX_LEVEL, "top level")
	s.xp.restore(PlayerLevel.total_for(s.level_limit()))
	main._refresh()
	check(main.level_label.text == "Level 5  ·  Limit: beat Rubble Warden", "at the limit: %s" % main.level_label.text)
	check(main.shop_hint.text == "Field notes opens at level 7 · beat the Rubble Warden to raise your level limit", main.shop_hint.text)
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10})
	s.xp.restore(PlayerLevel.total_for(s.level_limit()))
	main._refresh()
	check(main.level_label.text == "Level 55  ·  Limit: clear rank 2", "after the tenth: %s" % main.level_label.text)
	main.upgrades_archive.button_pressed = true
	var listed: Array = []
	for title in Upgrades.MENUS:
		main.menu_buttons[title].pressed.emit()
		await process_frame
		await process_frame
		var tops: Dictionary = {}
		for id in main.shop:
			if main.shop[id].card.visible:
				listed.append(id)
				tops[main.shop[id].card.global_position.y] = true
				check(UpgradeBalance.tracks[id].menu == title, "%s is listed under its own tab" % id)
		check(tops.size() <= 2, "%s reflows within the desktop page" % title)
	check(listed.size() == UpgradeBalance.tracks.size(), "every track has a card")
	main.upgrades_archive.button_pressed = false
	main.menu_buttons["Upgrades"].pressed.emit()
	main.session = shown
	main._refresh()

# Actions must reach whichever session the screen is showing.
func _replaced_session() -> void:
	var old = main.session
	var held: int = old.mining.nodes()[0]
	main.session = Session.new()
	main._refresh()
	var health: int = main.session.mining.nodes()[0]
	main.mine_floor.strike_requested.emit(0)
	check(main.session.mining.nodes()[0] < health and old.mining.nodes()[0] == held, "controls act on a replaced session")

func _screens_only_read() -> void:
	for what in FORBIDDEN:
		var pattern := RegEx.create_from_string(FORBIDDEN[what])
		for folder in ["ui", "art"]:
			for file in DirAccess.get_files_at("res://" + folder):
				if not file.ends_with(".gd"):
					continue
				var lines := FileAccess.get_file_as_string("res://%s/%s" % [folder, file]).split("\n")
				for i in range(lines.size()):
					if pattern.search(lines[i]) != null:
						failures.append("%s/%s:%d %s: %s" % [folder, file, i + 1, what, lines[i].strip_edges()])
