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
	main.session.guide.step = main.session.guide.DONE # The guide saves as it advances; tests/guided_start.gd covers it.
	await process_frame
	check(main.session.heirloom_seed > 0, "a new game gets an unlock order")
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
	_screens_only_read()
	_replaced_session()
	main.free()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "screen_actions", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _excavation() -> void:
	var s = main.session
	var health: int = s.mining.nodes[0]
	main.mine_floor.strike_requested.emit(0)
	check(s.mining.nodes[0] == maxi(0, health - s.strike_damage()), "a tap hits the rock")
	s.mining.deepest = 20
	s.mining.floor_number = 5
	main._refresh()
	main.previous_button.pressed.emit()
	check(s.mining.floor_number == 4, "previous floor")
	main.floor_button.pressed.emit()
	check(s.mining.floor_number == 5, "next floor")
	main.repeat_button.button_pressed = true
	check(s.mining.repeating, "repeat on")
	main.repeat_button.button_pressed = false
	check(not s.mining.repeating, "repeat off")
	main.research_button.pressed.emit()
	check(not s.automation_unlocked and s.bastion.marks == 0, "research needs Marks")
	s.bastion.marks = 25
	main.research_button.pressed.emit()
	check(s.automation_unlocked and s.bastion.marks == 15, "research costs 10 Marks")
	main.auto.button_pressed = true
	check(s.auto_enabled, "auto mining on")
	main.auto.button_pressed = false
	check(not s.auto_enabled, "auto mining off")
	check(saved() == 0, "none of that saves at once")

func _forge_and_chests() -> void:
	var s = main.session
	s.mining.ores[0] = 50
	var cost: int = s.refinery.cost
	main.refine_button.pressed.emit()
	var batch: int = s.refinery.batch_size()
	check(batch > 0 and s.mining.ores[0] == 50 - batch * cost and s.refinery.remaining > 0, "refine all starts one batch")

	# The Forge screen smelts too.
	s.refinery.advance(s.refinery.remaining)
	s.mining.ores[0] = cost * 2
	var bars: int = s.refinery.stock[0]
	main._open_screen("forge")
	main._refresh()
	check(not main.forge_page.refine_button.disabled and main.forge_page.refine_button.text == "Refine all (+2 bars)", "the Forge offers to smelt")
	main.forge_page.refine_button.pressed.emit()
	check(s.refinery.batch_size() == 2 and s.mining.ores[0] == 0 and main.forge_page.refine_button.disabled and main.forge_page.furnace_status.text.begins_with("Refining 2 bars"), "and starts the batch")
	main._open_screen("excavation")

	s.refinery.stock.fill(100000)
	var parts: Array = Materials.ALLOYS[0].parts
	var alloys: int = s.refinery.stock[Materials.BARS]
	main.forge_page.make_requested.emit(0, 3)
	check(s.refinery.stock[Materials.BARS] == alloys + 3 and s.refinery.stock[parts[0]] == 99997, "alloys cost one of each part")

	var damage: int = s.damage
	var held: Array = s.refinery.stock.duplicate()
	main.shop.pickaxe.button.pressed.emit()
	check(s.damage == damage + 1 and s.refinery.stock != held, "buys one pickaxe level")
	main.buy_mode.button_pressed = true
	var offered: int = s.plan("pickaxe", 100).count
	main.shop.pickaxe.button.pressed.emit()
	check(offered > 1 and s.damage == damage + 1 + offered, "bulk buying takes every level it can")
	main.buy_mode.button_pressed = false

	var power: int = s.bastion.power
	s.refinery.stock[0] = 5
	main.defense_upgrade.pressed.emit()
	check(s.bastion.power == power + 1 and s.refinery.stock[0] == 3, "defense power costs two bars")
	s.refinery.stock[0] = 1
	main.defense_upgrade.pressed.emit()
	check(s.bastion.power == power + 1 and s.refinery.stock[0] == 1, "defense power needs two bars")
	s.bastion.power = 20
	s.refinery.stock[0] = 5
	main.defense_upgrade.pressed.emit()
	check(s.bastion.power == 20 and s.refinery.stock[0] == 5, "defense power stops at 20")
	s.bastion.power = power
	check(saved() == 0, "forge actions do not save at once")

	main.cache_meter.pressed.emit()
	check(s.chests.caches_opened == 0, "no cache before one is earned")
	s.chests.rocks_broken = 100000
	main.cache_meter.pressed.emit()
	check(s.chests.caches_opened == 1 and main.mine_floor != null, "opens one cache")
	check(saved() == 0, "a cache does not save at once")
	main.coffer_meter.pressed.emit()
	check(s.chests.coffers_opened == 1 and s.chests.rank("keen") == 1, "opens one coffer")
	check(saved() == 1, "a coffer saves at once")

func _bastion() -> void:
	var s = main.session
	var bastion = s.bastion
	bastion.best[0] = 100 # Enough to open the next tier.
	main._refresh()
	main.tier_up.pressed.emit()
	check(bastion.tier == 2, "tier up")
	main.tier_down.pressed.emit()
	check(bastion.tier == 1, "tier down")
	var stat: String = main.cards.keys()[0]
	bastion.marks = 10000
	var marks: int = bastion.marks
	var price: int = bastion.workshop_cost(stat)
	main.cards[stat].buy.pressed.emit()
	check(bastion.workshop[stat] == 1 and bastion.marks == marks - price, "workshop level costs Marks")
	check(not main.retire_button.visible and main.wave_label.text == "Bastion idle", "idle offers only a start")
	main.defense_start.pressed.emit()
	check(bastion.running and main.retire_button.visible and main.defense_start.text == "Pause run", "starts a run")
	bastion.charge = 1000000
	main.cards[stat].buy.pressed.emit()
	check(bastion.run_levels[stat] == 1 and bastion.workshop[stat] == 1, "during a run the card buys a run level")
	main.defense_start.pressed.emit()
	check(bastion.status == bastion.PAUSED and main.defense_start.text == "Resume run", "pauses the run")
	check(main.wave_label.text.begins_with("Paused at wave") and main.run_note.visible and main.retire_button.visible, "a paused run says so: " + main.wave_label.text)
	check(main.tier_up.disabled and main.defense_status.text.begins_with("Run upgrades"), "a paused run is still the active run")
	main._advance(40)
	check(bastion.clock == 0 and bastion.status == bastion.PAUSED, "a paused run does not fight")
	main.defense_start.pressed.emit()
	check(bastion.running and main.defense_start.text == "Pause run", "resumes the run")
	main.retire_button.pressed.emit()
	check(not bastion.has_active_run() and not main.retire_button.visible, "retires the run")
	check(main.wave_label.text.begins_with("Retired at wave") and main.run_note.text.begins_with("Last run, tier 1"), "the result is shown: " + main.run_note.text)
	main.speed_button.pressed.emit()
	check(bastion.speed == 2 and main.speed_button.text == "×2", "run speed cycles")
	check(saved() == 7, "each run change, defense purchase and speed saves at once")
	main.defense_start.pressed.emit()
	saved()
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(bastion.status == bastion.PAUSED and saved() == 1, "leaving the app pauses the run and saves")
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(bastion.status == bastion.PAUSED, "and it waits for the player")
	saved()
	main.retire_button.pressed.emit()
	for key in bastion.workshop:
		bastion.workshop[key] = bastion.workshop_max()
	main._refresh()
	check(main.cards[stat].buy.text == "Maxed until tier %d" % (bastion.unlocked_tier() + 1), "a full Workshop names the next cap: " + main.cards[stat].buy.text)
	for key in bastion.workshop:
		bastion.workshop[key] = 1 if key == stat else 0
	saved()

func _automata() -> void:
	var s = main.session
	main.automata_page.automaton_requested.emit()
	check(s.automata.count == 1 and saved() == 1, "the first automaton saves at once")
	s.automata.cogs = 0
	main.automata_page.automaton_requested.emit()
	check(s.automata.count == 1 and saved() == 0, "no Cogs, no automaton, no save")
	s.automata.cogs = 1000000
	main.automata_page.upgrade_requested.emit("power")
	check(s.automata.power == 1 and saved() == 1, "automaton upgrade saves at once")
	main.automata_page.shell_requested.emit("breaker")
	check(s.automata.shells == ["breaker"] and saved() == 1, "shell saves at once")
	main.automata_page.wear_requested.emit(0, "breaker")
	check(s.automata.worn[0] == "breaker" and saved() == 1, "wearing a shell saves at once")
	main.automata_page.wear_requested.emit(5, "breaker")
	check(saved() == 0, "a refused change does not save")

func _skills() -> void:
	var s = main.session
	main.skill_page.buy_requested.emit("no_such_skill")
	check(s.skills.is_empty() and saved() == 0, "unknown skills are refused")
	main.skill_page.buy_requested.emit("spark")
	check(s.skills == ["spark"] and saved() == 1, "a skill saves at once")

func _reforge_and_heirlooms() -> void:
	var s = main.session
	main.reforge_page.unlock_requested.emit()
	check(s.heirlooms.is_empty() and saved() == 0, "no Temper, no Heirloom")
	main.reforge_page.reforge_requested.emit("stale")
	check(s.reforges == 0 and saved() == 0, "an old offer is refused")
	var offer: Dictionary = Reforge.preview(s)
	main.reforge_page.reforge_requested.emit(offer.revision)
	check(s.reforges == 1 and s.temper == offer.temper_after and s.mining.floor_number == 1 and s.damage == 1, "Reforge resets and pays")
	check(saved() == 1, "Reforge saves at once")
	s.temper = 100
	main.reforge_page.unlock_requested.emit()
	check(s.heirlooms == {"maul": 1} and s.temper == 99, "the first unlock is the maul")
	check(saved() == 1 and main.reforge_page.news_label.visible, "an unlock is announced and saved")
	main.reforge_page.upgrade_requested.emit("maul")
	check(s.heirlooms.maul == 2 and saved() == 1, "raising a level saves at once")
	var beaten: int = s.guardians.beaten
	main.reforge_page.great_requested.emit("anvil")
	check(s.great_heirlooms.is_empty() and saved() == 0, "no Great Heirloom before its guardian")
	s.guardians.beaten = 8
	main.reforge_page.great_requested.emit("anvil")
	check(s.great_heirlooms == {"anvil": 1} and saved() == 1, "a Great Heirloom saves at once")
	s.guardians.beaten = beaten
	s.great_heirlooms.clear()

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
	main.menu_page.show_locked = true # Exercise the complete discovery catalog.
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
	var opened: int = s.geodes.opened
	s.geodes.rolls += 1
	s.geodes.found += 1
	main._refresh()
	main.geode_page.open_button.pressed.emit()
	check(s.geodes.opened == opened + 1 and saved() == 1 and main.geode_page.result_label.text.contains("geode: +"), "opening a geode saves and says what was inside")
	s.chests.rocks_broken = 700 # 35 caches and 10 coffers earned.
	s.chests.caches_opened = 30
	s.chests.coffers_opened = 8
	s.geodes.rolls += 2
	s.geodes.found += 2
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
	s.geodes.rolls += 2
	s.geodes.found += 2
	main._refresh()
	main.geode_page.open_all_button.pressed.emit()
	check(s.openable() == 0 and saved() == 1 and main.geode_page.result_label.text.begins_with("Opened 2 geodes."), "the Geodes screen opens everything too")
	main._open_screen("market")
	var held: int = s.mining.ores[0]
	var stock: int = s.refinery.stock[s.market.wanted]
	s.mining.ores[0] = 100
	s.refinery.stock[s.market.wanted] = 50
	s.market.gold = 40
	main._refresh()
	main.market_page.portion_buttons[10].pressed.emit()
	check(main.market_page.portion == 10 and saved() == 0, "choosing a portion changes nothing")
	main.market_page.sale_buttons[0].pressed.emit()
	check(s.mining.ores[0] == 90 and s.market.gold == 50 and saved() == 1, "selling saves")
	main.market_page.all_button.pressed.emit()
	check(s.mining.ores[0] == 90 and main.market_page.all_button.text.begins_with("Tap again") and saved() == 0, "one tap does not sell everything")
	main.market_page.all_button.pressed.emit()
	check(s.mining.ores[0] == 81 and saved() == 1, "the second tap sells")
	main.market_page.gear_buttons.whetstone.pressed.emit()
	check(s.market.gear.whetstone == 1 and saved() == 1, "buying gear saves")
	var filled: int = s.market.contracts
	main.market_page.contract_button.pressed.emit()
	check(s.market.contracts == filled + 1 and saved() == 1, "delivering saves")
	s.mining.ores[0] = held
	s.refinery.stock[0] = stock
	main._open_screen("research")
	var bars: int = s.refinery.stock[0]
	s.refinery.stock[0] = 20
	main._refresh()
	main.research_page.project_buttons.survey.pressed.emit()
	check(s.research.queue.size() == 1 and s.refinery.stock[0] == 0 and saved() == 1, "starting research saves")
	main.research_page.cancel_buttons[0].pressed.emit()
	check(s.research.queue.size() == 1 and main.research_page.cancel_buttons[0].text == "Tap again" and saved() == 0, "one tap does not cancel")
	main.research_page.cancel_buttons[0].pressed.emit()
	check(s.research.queue.is_empty() and s.refinery.stock[0] == 20 and saved() == 1, "the second tap cancels and saves")
	s.refinery.stock[0] = bars
	main._refresh()
	main.nav_bar.buttons.bastion.pressed.emit()
	check(tabs.current_tab == 1 and _lit() == "Bastion", "a pinned screen opens from the bar")
	main.nav_bar.menu_button.pressed.emit()
	check(tabs.get_tab_title(tabs.current_tab) == "More" and _lit() == "More", "the menu opens")
	check(_listed() == ["guardians", "market", "research", "automatons", "skills", "geodes", "lodes", "veins", "reforge", "collections", "supplies", "companions", "exploration", "arcanum", "challenges", "mastery", "records", "tactics", "statistics", "settings"], "the menu holds the rest: %s" % str(_listed()))
	main.menu_page.tiles.skills.pressed.emit()
	check(tabs.get_tab_title(tabs.current_tab) == "Skills" and _lit() == "More", "an unpinned screen lights the menu button")
	check(saved() == 0, "moving between screens saves nothing")

	main.nav_bar.menu_button.pressed.emit()
	main.menu_page.edit_button.pressed.emit()
	check(_listed() == Screens.IDS, "every screen can be chosen")
	check(main.menu_page.tiles.skills.disabled and not main.menu_page.tiles.forge.disabled, "a full bar takes no more")
	main.menu_page.tiles.excavation.pressed.emit()
	check(s.pins == ["bastion", "forge"] and saved() == 1, "unpinning saves at once")
	check(_bar() == ["Bastion", "Forge", "More"] and not main.menu_page.tiles.skills.disabled, "a space opens up")
	main.menu_page.tiles.skills.pressed.emit()
	check(s.pins == ["bastion", "forge", "skills"] and saved() == 1, "pinning saves at once")
	check(_bar() == ["Bastion", "Forge", "Skills", "More"] and _lit() == "More", "the new pin goes on the right")
	check(main.menu_page.tiles.skills.button_pressed and not main.menu_page.tiles.excavation.button_pressed, "pinned screens are marked")
	main.menu_page.edit_button.pressed.emit()
	check(_listed() == ["excavation", "guardians", "market", "research", "automatons", "geodes", "lodes", "veins", "reforge", "collections", "supplies", "companions", "exploration", "arcanum", "challenges", "mastery", "records", "tactics", "statistics", "settings"], "the menu follows the bar")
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
	main.menu_page.show_locked = true # Goals remain available in the catalog.
	var shown = main.session
	var fresh = Session.new()
	fresh.set_pins(["excavation", "bastion", "reforge"])
	main.session = fresh
	main.tabs.current_tab = 0
	main.nav_bar.menu_button.pressed.emit()
	main._refresh()
	var tiles: Dictionary = main.menu_page.tiles
	check(_listed() == ["forge", "guardians", "market", "research", "automatons", "skills", "geodes", "lodes", "veins", "reforge", "collections", "supplies", "companions", "exploration", "arcanum", "challenges", "mastery", "records", "tactics", "statistics", "settings"], "locked screens are listed, pinned or not: %s" % str(_listed()))
	for id in ["automatons", "skills", "reforge"]:
		check(tiles[id].disabled and tiles[id].note.visible and tiles[id].note.text.begins_with("Locked: "), "%s shows its goal" % id)
	check(not tiles.forge.disabled and not tiles.statistics.disabled, "an open screen is not greyed")
	check(main.nav_bar.buttons.reforge.visible and main.nav_bar.buttons.reforge.disabled and not main.nav_bar.buttons.bastion.disabled, "a locked pin is greyed on the bar")
	var page: int = main.tabs.current_tab
	main.nav_bar.buttons.reforge.pressed.emit()
	tiles.skills.pressed.emit()
	check(main.tabs.current_tab == page, "a locked screen does not open")
	var before := saved()
	main.menu_page.edit_button.pressed.emit()
	check(not tiles.reforge.disabled and tiles.skills.disabled, "a locked screen can leave the bar but not join it")
	tiles.reforge.pressed.emit()
	check(fresh.pins == ["excavation", "bastion"] and saved() == before + 1 and tiles.reforge.disabled, "it cannot be put back while locked")
	check(tiles.automatons.disabled and not tiles.forge.disabled, "a space does not unlock anything")
	main.menu_page.edit_button.pressed.emit()

	# Time passing alone can open a screen, so the refresh has to notice.
	fresh.chests.rocks_broken = fresh.chests.coffer_total(1)
	main._refresh()
	check(not tiles.skills.disabled and not tiles.skills.note.visible, "a met goal opens the screen")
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
		fresh.guide.paused = paused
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
	fresh.mining.floor_number = 2
	fresh.mining.deepest = 2
	main._refresh()
	check(not panel.visible and view.bottom_lane == 0.0, "no panel above the first gate")
	fresh.mining.floor_number = 3
	fresh.mining.deepest = 3
	fresh.mining._reset_nodes()
	fresh.mining.nodes.fill(0)
	for paused in [false, true]:
		fresh.guide.paused = paused
		fresh.guide.step = fresh.guide.DONE if paused else 0
		main._refresh()
		await process_frame
		await process_frame
		check(panel.visible and view.bottom_lane == 0.0, "the gate panel leaves the rocks unobstructed")
		var box: Rect2 = panel.get_global_rect()
		check(box.position.y >= view.get_global_rect().end.y, "the guardian sits below the mine %s %s" % [str(box), str(view.get_global_rect())])
		for i in range(fresh.mining.nodes.size()):
			var low: float = view.global_position.y + view.rock_position(i).y + view.rock_radius()
			check(low <= box.position.y, "rock %d is clear of the panel, guide paused %s" % [i, paused])
		for control in [main.cache_meter, main.geode_meter, main.previous_button, main.floor_button, main.auto]:
			check(not box.intersects(control.get_global_rect()), "the panel covers no floating control, guide paused %s" % paused)
		check(panel.challenge_button.size.y >= 48, "challenge button target")
	check(main.floor_button.disabled, "the way down is shut at a gate")
	check(panel.title_label.text.begins_with("Rubble Warden · floor 3") and panel.opens_label.text == "Opens: The Research screen", panel.title_label.text)
	check(not panel.challenge_button.disabled and panel.state_label.text.begins_with("A fight lasts 0:30"), panel.state_label.text)
	saved()
	panel.challenge_button.pressed.emit()
	check(fresh.guardians.fight > 0, "challenge starts a fight")
	check(saved() == 1, "a challenge saves at once")
	check(panel.challenge_button.disabled and panel.state_label.text.begins_with("Fighting"), panel.state_label.text)
	fresh.guardians.fight = 1
	fresh.guardians.swing = 0
	main.game.step(1, 1)
	main._refresh()
	check(panel.challenge_button.disabled and panel.state_label.text.begins_with("Ready again in 5:00"), panel.state_label.text)
	fresh.guardians.cooldown = 0
	fresh.guardians.dealt = fresh.guardians.health(0) - 1
	main._refresh()
	panel.challenge_button.pressed.emit()
	fresh.guardians.swing = fresh.strike_interval() - 1
	var cogs: int = fresh.automata.cogs
	main.game.step(1, 1)
	main._refresh()
	check(fresh.guardians.beaten == 1, "the guardian falls")
	check(view.notice.begins_with("Rubble Warden beaten!\n+4 "), view.notice)
	check(view.notice.ends_with("+%d Cogs\nLevel limit 10\nOpened: The Research screen" % (fresh.automata.cogs - cogs)), view.notice)
	check(not panel.visible and view.bottom_lane == 0.0, "the panel leaves until the next gate")
	check(not main.floor_button.disabled, "the way down opens")
	view.announce("")
	main._refresh()
	check(view.notice == "", "a win is announced once")
	check(fresh.fresh == ["research"] and main.nav_bar.menu_button.note.text == "New" and main.menu_page.tiles.research.note.text == "New", "what opened is marked New")
	saved()
	main._open_screen("research")
	check(fresh.fresh.is_empty() and saved() == 1 and main.nav_bar.menu_button.note.text == "", "opening it clears the mark")
	main._open_screen("guardians")
	var ladder = main.guardians_page
	check(ladder.next_title.text == "Next: Ledger Golem · floor 6" and ladder.next_opens.text == "Opens: The Market\nRaises the level limit from 10 to 15." and ladder.next_second.text == "Second reward: not built yet", ladder.next_title.text)
	check(ladder.behind[0].visible and not ladder.behind[1].visible and ladder.ahead[2].visible and not ladder.ahead[1].visible, "the ladder shows what is behind and ahead")
	main._open_screen("excavation")
	fresh.guardians.beaten = 9
	fresh.mining.floor_number = 30
	fresh.mining.deepest = 30
	main._refresh()
	check(panel.challenge_button.disabled and panel.state_label.text.begins_with("Armour 26"), panel.state_label.text)
	main.session = shown
	main.game.session = shown
	main.guardians_seen = shown.guardians.beaten
	main._refresh()

# The keg button, the marked rocks and the Lode screen.
func _lodes() -> void:
	var shown = main.session
	var fresh = Session.new()
	fresh.heirloom_seed = 77
	fresh.guide.paused = true
	main.session = fresh
	main.game.session = fresh
	main.lodes_seen = 0
	main.tabs.current_tab = 0
	main._refresh()
	check(main.keg_button.disabled and main.keg_button.text == "Kegs: floor 6", main.keg_button.text)
	check(main.mine_floor.lode_marks.max() == -1, "no marked rocks before the research")
	fresh.research.done.assign(["survey", "lodes"])
	fresh.mining.deepest = 6
	fresh.guardians.beaten = 1
	main._refresh()
	await process_frame
	check(main.mine_floor.lode_marks == fresh.lode_grades(), "the floor marks the rocks that hold Lode")
	check(not main.keg_button.disabled and main.keg_button.text == "Blast keg 3/3", main.keg_button.text)
	check(main.keg_button.size.y >= 48, "keg button target")
	saved()
	var health: int = fresh.mining.nodes[19]
	main.keg_button.pressed.emit()
	check(fresh.kegs.stored == 2 and fresh.mining.nodes[19] < health, "the button throws a keg")
	check(saved() == 1, "a throw saves at once")
	fresh.lodes.held = 0 # The throw above paid some.
	main._open_screen("lodes")
	main._refresh()
	check(main._current_screen() == "lodes", "the Lode screen opens")
	var row: Dictionary = main.lode_page.rows.edge
	check(row.button.disabled and row.button.text == "3 Lode" and row.words.text.contains("Next: +5%"), row.words.text)
	fresh.lodes.held += 5
	main._refresh()
	check(main.mine_floor.notice == "Rich find: +5 Lode", main.mine_floor.notice)
	saved()
	row.button.pressed.emit()
	check(fresh.lodes.level("edge") == 1 and fresh.lodes.held == 2, "the upgrade is bought")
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
	main.lodes_seen = shown.lodes.held
	main.guardians_seen = shown.guardians.beaten
	main.tabs.current_tab = 0
	main._refresh()

func _veins() -> void:
	var shown = main.session
	var fresh = Session.new()
	fresh.heirloom_seed = 77
	fresh.guide.paused = true
	fresh.mining.deepest = 4
	fresh.guardians.beaten = 3
	main.guardians_seen = 3
	main.session = fresh
	main.game.session = fresh
	main.tabs.current_tab = 0
	main._open_screen("veins")
	main._refresh()
	check(main._current_screen() == "veins" and main.page_context.text == "0 of 84 versions found", "the Veins screen opens: " + main.page_context.text)
	var rows: Array = main.veins_page.rows
	check(rows[0].button.visible and rows[0].button.disabled and rows[0].button.text == "Survey" and rows[0].words.text.contains("5 Cinderite bars"), rows[0].words.text)
	check(not rows[2].button.visible and rows[2].words.text.contains("Reach floor 7"), "a kind further down shows its goal: " + rows[2].words.text)
	check(not rows[10].button.visible and rows[10].words.text.contains("First survey Cinderite and Mossiron"), rows[10].words.text)
	fresh.refinery.stock[0] = 5
	main._refresh()
	saved()
	rows[0].button.pressed.emit()
	check(fresh.veins.surveyed[0] and fresh.refinery.stock[0] == 0 and saved() == 1, "a survey saves at once")
	check(rows[0].button.text == "Carve · 10" and rows[0].button.disabled and rows[0].words.text.contains("6.66% per rock"), rows[0].words.text)
	fresh.veins.held[0] = 12
	main._refresh()
	rows[0].button.pressed.emit()
	check(fresh.veins.carved[0] == 1 and fresh.veins.held[0] == 2 and saved() == 1, "a carving saves at once")
	fresh.veins.dry[0] = fresh.veins.certain_within(0) - 1
	fresh.veins.collect(fresh.heirloom_seed, 0)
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
	main.lodes_seen = shown.lodes.held
	main.guardians_seen = shown.guardians.beaten
	main.tabs.current_tab = 0
	main._refresh()

# The Bench view, its settings and an automatic Reforge on the running screen.
func _bench() -> void:
	var shown = main.session
	var fresh = Session.new()
	fresh.heirloom_seed = 77
	fresh.guide.paused = true
	fresh.reforges = 10
	fresh.temper = 20
	fresh.guardians.beaten = 7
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
	check(fresh.bench.level("clockwork") == 1 and fresh.temper == 10 and saved() == 1, "the Clockwork Hammer is bought and saved")
	check(not page.auto_toggle.disabled and page.auto_status.text == "Off.", page.auto_status.text)
	page.auto_toggle.button_pressed = true
	check(fresh.bench.auto_on and saved() == 1, "switching it on saves at once")
	page.lower_button.pressed.emit()
	page.wait_button.pressed.emit()
	check(fresh.bench.auto_floor == 19 and fresh.bench.auto_wait == 30 and fresh.bench.auto_on, "floor and wait change")
	check(page.floor_label.text == "Once floor 19 is reached" and page.wait_button.text.contains("30 minutes"), page.wait_button.text)
	check(page.auto_status.text.begins_with("On. Waits 30:00"), page.auto_status.text)
	for button in [page.auto_toggle, page.lower_button, page.higher_button, page.wait_button, page.bench_rows.edge.buy]:
		check(button.custom_minimum_size.y >= 48, "bench target")
	fresh.guardians.beaten = fresh.guardians.passed_by(19)
	fresh.apply_bonuses()
	fresh.mining.floor_number = 19
	fresh.mining.deepest = 19
	fresh.mining._reset_nodes()
	fresh.sim_ticks = fresh.bench.since + fresh.bench.auto_wait * 1200
	main.guardians_seen = fresh.guardians.beaten # Set here, not won on screen.
	saved()
	main._advance(1)
	check(fresh.reforges == 11 and fresh.mining.deepest == 1 and saved() == 1, "the running game reforges and saves")
	check(main.mine_floor.notice.begins_with("Automatic Reforge: +"), main.mine_floor.notice)
	page.show_view(false)
	main.session = shown
	main.game.session = shown
	main.lodes_seen = shown.lodes.held
	main.guardians_seen = shown.guardians.beaten
	main.tabs.current_tab = 0
	main._refresh()

# The level bar, the Upgrades it opens and the single row each shop tab keeps.
func _levels() -> void:
	var shown = main.session
	var s = Session.new()
	main.session = s
	main.tabs.current_tab = 0
	main._refresh()
	check(main.level_label.text == "Level 1  ·  0 / 15 XP", "level bar at the start: %s" % main.level_label.text)
	var prospect: Dictionary = main.shop.prospect
	check(not prospect.card.visible and prospect.button.disabled and main.shop_hint.text.contains("Prospecting opens at level 3"), "unavailable upgrades have a next-discovery hint")
	s.xp = PlayerLevel.total_for(3) + PlayerLevel.cost(3) * PlayerLevel.POINT / 2
	main._refresh()
	check(prospect.card.modulate.a == 1.0 and prospect.button.text != "Player level 3", "reaching the level opens it")
	check(main.level_label.text.begins_with("Level 3  ·  14 / 29 XP"), "XP towards the next level: %s" % main.level_label.text)
	check(main.level_bar.value > 49.0 and main.level_bar.value <= 50.0, "the bar fills with XP")
	s.xp = PlayerLevel.total_for(PlayerLevel.MAX_LEVEL)
	main._refresh()
	check(main.level_label.text == "Level %d  ·  Top level" % PlayerLevel.MAX_LEVEL, "top level")
	s.xp = PlayerLevel.total_for(s.level_limit())
	main._refresh()
	check(main.level_label.text == "Level 5  ·  Limit: beat Rubble Warden", "at the limit: %s" % main.level_label.text)
	check(main.shop_hint.text == "Field notes opens at level 7 · beat the Rubble Warden to raise your level limit", main.shop_hint.text)
	s.guardians.beaten = 10
	s.xp = PlayerLevel.total_for(s.level_limit())
	main._refresh()
	check(main.level_label.text == "Level 55  ·  Top level", "the last limit: %s" % main.level_label.text)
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
				check(Upgrades.TRACKS[id].menu == title, "%s is listed under its own tab" % id)
		check(tops.size() <= 2, "%s reflows within the desktop page" % title)
	check(listed.size() == Upgrades.TRACKS.size(), "every track has a card")
	main.upgrades_archive.button_pressed = false
	main.menu_buttons["Upgrades"].pressed.emit()
	main.session = shown
	main._refresh()

# Actions must reach whichever session the screen is showing.
func _replaced_session() -> void:
	var old = main.session
	var held: int = old.mining.nodes[0]
	main.session = Session.new()
	main._refresh()
	var health: int = main.session.mining.nodes[0]
	main.mine_floor.strike_requested.emit(0)
	check(main.session.mining.nodes[0] < health and old.mining.nodes[0] == held, "controls act on a replaced session")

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
