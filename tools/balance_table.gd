extends SceneTree
## godot --headless --path . --script res://tools/balance_table.gd -- [out.csv]
## Writes the live numbers as rows of group,name,index,value. Per-floor and
## per-level rows come from the game's own formulas. Row names stay the same when
## a number moves to another file, so two tables can be compared line by line.
## set=file.name:value,... changes balance numbers for this table only.
## Farm, goals, jobs, ranks, ventures, tactics and the Bastion are not covered yet.

const Grid = preload("res://domains/mining/grid.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Swing = preload("res://domains/mining/swing.gd")
const Veins = preload("res://content/veins.gd")
const Materials = preload("res://content/materials.gd")
const Chests = preload("res://components/chests/component.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Market = preload("res://domains/market/market.gd")
const Research = preload("res://domains/research/research.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Session = preload("res://domains/excavation_session.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const UnlocksBalance = preload("res://content/balance/unlocks.gd")
const Save = preload("res://persistence/excavation_save.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
const Overrides = preload("res://tools/overrides.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")

var rows: Array[String] = ["group,name,index,value"]

func _initialize() -> void:
	var paths: Array[String] = []
	for word in OS.get_cmdline_user_args():
		if not word.begins_with("set="):
			paths.append(word)
			continue
		var refused := Overrides.apply(word.trim_prefix("set="))
		if refused != "":
			printerr("ERROR: " + refused)
			quit(1)
			return
	_mine()
	_guardians()
	_drops()
	_upgrades()
	_automata()
	_prestige()
	_progression()
	_unlocks()
	var text := "\n".join(rows) + "\n"
	if paths.is_empty():
		print(text)
	else:
		var file := FileAccess.open(paths[0], FileAccess.WRITE)
		if file == null:
			printerr("cannot write " + paths[0])
			quit(1)
			return
		file.store_string(text)
		print("%d rows written" % (rows.size() - 1))
	quit()

func _row(group: String, name: String, value: Variant, index: Variant = "") -> void:
	var text := str(value)
	if value is float and value == floorf(value) and absf(value) < 1e15:
		text = str(int(value))
	rows.append("%s,%s,%s,%s" % [group, name, index, text])

# Every number inside a table, named by its path. Screen text is left out.
func _numbers(group: String, name: String, value: Variant) -> void:
	if value is Dictionary:
		for key in value:
			_numbers(group, "%s.%s" % [name, key], value[key])
	elif value is Array:
		for index in range(value.size()):
			_numbers(group, "%s.%d" % [name, index], value[index])
	elif value is int or value is float or value is bool:
		_row(group, name, value)

func _mine() -> void:
	_row("mine", "max_floor", Grid.MAX_FLOOR)
	_row("mine", "node_count", Grid.NODE_COUNT)
	for floor_number in range(1, Grid.MAX_FLOOR + 1):
		_row("mine", "rock_health", Grid.health_for(floor_number), floor_number)
		_row("mine", "ore", Materials.tier_of(floor_number), floor_number)
		_row("mine", "rock_cogs", Swarm.rock_cogs(floor_number), floor_number)
	_row("mine", "strike_ticks", MineBalance.strike_ticks)
	_row("mine", "respawn_ticks", MineBalance.respawn_ticks)
	for level in range(UpgradeBalance.tracks.swing.max + 1):
		_row("mine", "swing_rate", Swing.rate(level), level)
	for level in range(UpgradeBalance.tracks.aim.max + 1):
		_row("mine", "crit_chance", Swing.crit_chance(level), level)
		_row("mine", "crit_certain_within", Swing.certain_within(Swing.crit_chance(level)), level)
	for level in range(UpgradeBalance.tracks.impact.max + 1):
		_row("mine", "crit_force", Swing.crit_force(level), level)
	_row("mine", "swing_reach", MineBalance.swing_reach)
	_row("mine", "swing_most_near", Swing.MOST_NEAR)

func _guardians() -> void:
	for index in range(Guardians.COUNT):
		var number := index + 1
		_row("guardians", "floor", Guardians.floor_of(index), number)
		_row("guardians", "health", Guardians.health(index), number)
		_row("guardians", "armour", Guardians.armour_of(index), number)
		_numbers("guardians", "reward.%d" % number, Guardians.reward(index))
	_row("guardians", "spacing", Guardians.SPACING)
	_row("guardians", "fight_ticks", GuardianBalance.fight_ticks)
	_row("guardians", "cooldown_ticks", GuardianBalance.cooldown_ticks)

func _drops() -> void:
	_numbers("drops", "lode_grades", DropBalance.lode_grades)
	_row("drops", "lode_find_limit", DropBalance.lode_find_limit)
	_row("drops", "lode_best_limit", DropBalance.lode_best_limit)
	_numbers("drops", "lode_upgrades", DropBalance.lode_upgrades)
	_row("drops", "keg_unlock_floor", DropBalance.keg_unlock_floor)
	_row("drops", "keg_capacity", DropBalance.keg_capacity)
	_row("drops", "keg_refill_ticks", DropBalance.keg_refill_ticks)
	_row("drops", "keg_hits", DropBalance.keg_hits)
	_row("drops", "geode_find_percent", DropBalance.geode_find_percent)
	_row("drops", "geode_find_limit", DropBalance.geode_find_limit)
	_row("drops", "geode_best_limit", DropBalance.geode_best_limit)
	_numbers("drops", "geode_grades", DropBalance.geode_grades)
	_row("drops", "geode_cogs_per_worth", DropBalance.geode_cogs_per_worth)
	_row("drops", "geode_xp_per_worth", DropBalance.geode_xp_per_worth)
	_row("drops", "cache_rocks", DropBalance.cache_rocks)
	for number in range(1, Chests.MAX_COFFERS + 1):
		_row("drops", "coffer_rocks_total", Chests.coffer_total(number), number)
	_numbers("drops", "chest_supplies", DropBalance.chest_supplies)
	_numbers("drops", "vein_kinds", DropBalance.vein_kinds)
	_row("drops", "vein_carve_max", DropBalance.vein_carve_max)
	_row("drops", "vein_ore_carve_base", DropBalance.vein_ore_carve_base)
	_row("drops", "vein_alloy_carve_base", DropBalance.vein_alloy_carve_base)
	_row("drops", "vein_survey_bars", DropBalance.vein_survey_bars)
	_row("drops", "vein_survey_veins", DropBalance.vein_survey_veins)
	_row("drops", "vein_alloy_survey_bars", DropBalance.vein_alloy_survey_bars)
	_row("drops", "vein_alloy_survey_veins", DropBalance.vein_alloy_survey_veins)
	_row("drops", "vein_certain", DropBalance.vein_certain)
	_row("drops", "vein_chance_base", Veins.CHANCE_BASE)
	_numbers("drops", "vein_forms", DropBalance.vein_forms)
	for kind in range(DropBalance.vein_kinds.size()):
		_row("drops", "vein_rarity", Veins.rarity(kind), kind)

func _upgrades() -> void:
	for id in UpgradeBalance.tracks:
		var most: int = UpgradeBalance.tracks[id].max
		_row("upgrades", id + ".max", most)
		_row("upgrades", id + ".player_level", Upgrades.unlock_level(id))
		# The pickaxe starts at level 1, everything else at 0.
		for level in range(1 if id == "pickaxe" else 0, most):
			var price: Dictionary = Upgrades.cost(id, level)
			_row("upgrades", id + ".item", price.item, level)
			_row("upgrades", id + ".amount", price.amount, level)
	# The Workshop's depth limit by floor, alone and with three bonus levels.
	for id in UpgradeBalance.tracks:
		if UpgradeBalance.tracks[id].menu != "Workshop":
			continue
		for floor_number in range(1, Grid.MAX_FLOOR + 1):
			_row("upgrades", id + ".cap", Upgrades.cap(id, floor_number), floor_number)
			_row("upgrades", id + ".cap_bonus_3", Upgrades.cap(id, floor_number, 3), floor_number)
	_numbers("upgrades", "alloys", Materials.ALLOYS)

func _automata() -> void:
	_numbers("automata", "count_prices", AutomataBalance.count_prices)
	_numbers("automata", "tracks", AutomataBalance.tracks)
	_numbers("automata", "track_prices", AutomataBalance.track_prices)
	_numbers("automata", "reach_prices", AutomataBalance.reach_prices)
	_row("automata", "shell_price", AutomataBalance.shell_price)
	_row("automata", "max_count", Swarm.MAX_COUNT)
	for name in ["damage_percent", "damage_step", "swing_ticks", "swing_step", "breaker_percent", "hauler_percent", "scholar_percent", "tinker_percent"]:
		_row("automata", name, (AutomataBalance as Script).get(name))

func _prestige() -> void:
	_row("prestige", "gate_level", PrestigeBalance.gate_level)
	for player_level in range(1, preload("res://domains/player_level.gd").MAX_LEVEL + 1):
		_row("prestige", "temper_base_by_level", Reforge.base_gain(player_level), player_level)
	_row("prestige", "pay_anchor_level", PrestigeBalance.pay_anchor_level)
	_row("prestige", "temper_most", Reforge.most_per_reforge())
	_row("prestige", "gate_pay", PrestigeBalance.gate_pay)
	_row("prestige", "full_pay", PrestigeBalance.full_pay)
	_row("prestige", "first_gate_pay", PrestigeBalance.first_gate_pay)
	_row("prestige", "first_full_pay", PrestigeBalance.first_full_pay)
	_row("prestige", "heirloom_level_growth", PrestigeBalance.heirloom_level_growth)
	_row("prestige", "heirloom_price_scale", PrestigeBalance.heirloom_price_scale)
	for table in [PrestigeBalance.heirlooms, PrestigeBalance.great_heirlooms]:
		for id in table:
			_numbers("prestige", "heirloom." + id, table[id])
			for level in range(1, table[id].max):
				_row("prestige", "heirloom_price." + id, Heirlooms.price_at(id, level), level)
	for owned in range(PrestigeBalance.heirlooms.size()):
		var held := {}
		for id in PrestigeBalance.heirlooms.keys().slice(0, owned):
			held[id] = 1
		_row("prestige", "heirloom_unlock_price", Heirlooms.unlock_price(held), owned)
	_numbers("prestige", "bench", PrestigeBalance.bench)
	var bench := preload("res://simulation/world.gd").create_bench()
	for id in PrestigeBalance.bench:
		for level in range(PrestigeBalance.bench[id].max):
			bench=preload("res://simulation/world.gd").create_bench()
			bench.restore({"levels":{id:level}})
			_row("prestige", "bench_price." + id, bench.price(id), level)
	_row("prestige", "bench_auto_level_low", Bench.level_low())
	_row("prestige", "bench_auto_level_high", Bench.LEVEL_HIGH)
	_numbers("prestige", "bench_auto_waits", Bench.WAITS)

func _unlocks() -> void:
	for screen in UnlocksBalance.screen_floors:
		_row("unlocks", "screen_floor." + screen, UnlocksBalance.screen_floors[screen])
	_row("unlocks", "challenge_guardians", UnlocksBalance.challenge_guardians)
	_row("unlocks", "mastery_guardians", UnlocksBalance.mastery_guardians)
	_row("unlocks", "tactics_waves", UnlocksBalance.tactics_waves)
	var fresh = Session.new()
	for screen in ["supplies", "exploration", "arcanum", "cultivation", "provisions", "challenges", "records", "mastery", "tactics"]:
		_row("unlocks", "goal." + screen, Unlocks.goal(fresh, screen))

func _progression() -> void:
	for level in range(1, PlayerLevel.MAX_LEVEL + 1):
		_row("progression", "level_cost", PlayerLevel.cost(level), level)
	_row("progression", "level_first_limit", ProgressionBalance.level_first_limit)
	_row("progression", "level_limit_step", ProgressionBalance.level_limit_step)
	_numbers("progression", "rock_xp", ProgressionBalance.rock_xp)
	_row("progression", "refine_cost", ProgressionBalance.refine_cost)
	_row("progression", "refine_ticks", ProgressionBalance.refine_ticks)
	_numbers("progression", "market_prices", ProgressionBalance.market_prices)
	_numbers("progression", "market_portions", Market.PORTIONS)
	_numbers("progression", "market_gear", ProgressionBalance.market_gear)
	_row("progression", "market_contract_damage", ProgressionBalance.contract_damage)
	_row("progression", "market_contract_max", ProgressionBalance.contract_max)
	_row("progression", "market_first_order", ProgressionBalance.contract_first_order)
	_numbers("progression", "research", Research.PROJECTS)
	_numbers("progression", "skills", SkillTree.SKILLS)
	_row("progression", "offline_seconds", ProgressionBalance.offline_seconds)
	_row("progression", "offline_seconds_most", ProgressionBalance.offline_seconds_most)
	_row("progression", "offline_percent", ProgressionBalance.offline_percent)
