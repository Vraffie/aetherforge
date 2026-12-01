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
const Lodes = preload("res://domains/mining/lodes.gd")
const Kegs = preload("res://domains/mining/kegs.gd")
const Veins = preload("res://domains/mining/veins.gd")
const Materials = preload("res://content/materials.gd")
const Geodes = preload("res://domains/vault/geodes.gd")
const Chests = preload("res://domains/vault/chests.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Market = preload("res://domains/market/market.gd")
const Research = preload("res://domains/research/research.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
const Overrides = preload("res://tools/overrides.gd")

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
	for level in range(Upgrades.TRACKS.swing.max + 1):
		_row("mine", "swing_rate", Swing.rate(level), level)
	for level in range(Upgrades.TRACKS.aim.max + 1):
		_row("mine", "crit_chance", Swing.crit_chance(level), level)
		_row("mine", "crit_certain_within", Swing.certain_within(Swing.crit_chance(level)), level)
	for level in range(Upgrades.TRACKS.impact.max + 1):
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
	_numbers("drops", "lode_grades", Lodes.GRADES)
	_row("drops", "lode_find_limit", Lodes.FIND_LIMIT)
	_row("drops", "lode_best_limit", Lodes.BEST_LIMIT)
	_numbers("drops", "lode_upgrades", Lodes.UPGRADES)
	_row("drops", "keg_unlock_floor", Kegs.UNLOCK_FLOOR)
	_row("drops", "keg_capacity", Kegs.CAPACITY)
	_row("drops", "keg_refill_ticks", Kegs.REFILL_TICKS)
	_row("drops", "keg_hits", Kegs.HITS)
	_row("drops", "geode_find_percent", Geodes.FIND_PERCENT)
	_row("drops", "geode_find_limit", Geodes.FIND_LIMIT)
	_row("drops", "geode_best_limit", Geodes.BEST_LIMIT)
	_numbers("drops", "geode_grades", Geodes.GRADES)
	_row("drops", "geode_cogs_per_worth", Geodes.COGS_PER_WORTH)
	_row("drops", "geode_xp_per_worth", Geodes.XP_PER_WORTH)
	_row("drops", "cache_rocks", Chests.CACHE_ROCKS)
	for number in range(1, Chests.MAX_COFFERS + 1):
		_row("drops", "coffer_rocks_total", Chests.coffer_total(number), number)
	_numbers("drops", "chest_supplies", Chests.SUPPLIES)
	_numbers("drops", "vein_kinds", Veins.KINDS)
	for name in ["CARVE_MAX", "ORE_CARVE_BASE", "ALLOY_CARVE_BASE", "SURVEY_BARS", "SURVEY_VEINS", "ALLOY_SURVEY_BARS", "ALLOY_SURVEY_VEINS", "CERTAIN", "CHANCE_BASE"]:
		_row("drops", "vein_" + name.to_lower(), (Veins as Script).get_script_constant_map()[name])

func _upgrades() -> void:
	for id in Upgrades.TRACKS:
		var most: int = Upgrades.TRACKS[id].max
		_row("upgrades", id + ".max", most)
		_row("upgrades", id + ".player_level", Upgrades.unlock_level(id))
		# The pickaxe starts at level 1, everything else at 0.
		for level in range(1 if id == "pickaxe" else 0, most):
			var price: Dictionary = Upgrades.cost(id, level)
			_row("upgrades", id + ".item", price.item, level)
			_row("upgrades", id + ".amount", price.amount, level)
	_numbers("upgrades", "alloys", Materials.ALLOYS)

func _automata() -> void:
	_numbers("automata", "count_prices", Swarm.PRICES)
	_numbers("automata", "tracks", Swarm.TRACKS)
	_numbers("automata", "track_prices", Swarm.TRACK_PRICES)
	_numbers("automata", "reach_prices", Swarm.REACH_PRICES)
	_row("automata", "shell_price", Swarm.SHELL_PRICE)
	for name in ["MAX_COUNT", "DAMAGE_PERCENT", "DAMAGE_STEP", "SWING_TICKS", "SWING_STEP", "BREAKER_PERCENT", "HAULER_PERCENT", "SCHOLAR_PERCENT", "TINKER_PERCENT"]:
		_row("automata", name.to_lower(), (Swarm as Script).get_script_constant_map()[name])

func _prestige() -> void:
	_row("prestige", "gate_floor", Reforge.GATE_FLOOR)
	for floor_number in range(1, Grid.MAX_FLOOR + 1):
		_row("prestige", "temper_base", Reforge.base_gain(floor_number), floor_number)
	_row("prestige", "temper_most", Reforge.most_per_reforge())
	for table in [Heirlooms.ITEMS, Heirlooms.GREAT]:
		for id in table:
			_numbers("prestige", "heirloom." + id, table[id])
			for level in range(1, table[id].max):
				_row("prestige", "heirloom_price." + id, Heirlooms.price_at(id, level), level)
	for owned in range(Heirlooms.ITEMS.size()):
		var held := {}
		for id in Heirlooms.ITEMS.keys().slice(0, owned):
			held[id] = 1
		_row("prestige", "heirloom_unlock_price", Heirlooms.unlock_price(held), owned)
	_numbers("prestige", "bench", Bench.ITEMS)
	var bench := Bench.new()
	for id in Bench.ITEMS:
		for level in range(Bench.ITEMS[id].max):
			bench.levels = {id: level}
			_row("prestige", "bench_price." + id, bench.price(id), level)
	_row("prestige", "bench_auto_floor_low", Bench.FLOOR_LOW)
	_row("prestige", "bench_auto_floor_high", Bench.FLOOR_HIGH)
	_numbers("prestige", "bench_auto_waits", Bench.WAITS)

func _progression() -> void:
	for level in range(1, PlayerLevel.MAX_LEVEL + 1):
		_row("progression", "level_cost", PlayerLevel.cost(level), level)
	_row("progression", "level_first_limit", PlayerLevel.FIRST_LIMIT)
	_row("progression", "level_limit_step", PlayerLevel.LIMIT_STEP)
	_numbers("progression", "rock_xp", PlayerLevel.ROCK_XP)
	_row("progression", "refine_cost", Refinery.COST)
	_row("progression", "refine_ticks", Refinery.DURATION_TICKS)
	_numbers("progression", "market_prices", Market.PRICES)
	_numbers("progression", "market_portions", Market.PORTIONS)
	_numbers("progression", "market_gear", Market.GEAR)
	var market: Dictionary = (Market as Script).get_script_constant_map()
	for name in ["CONTRACT_DAMAGE", "CONTRACT_MAX", "FIRST_ORDER"]:
		_numbers("progression", "market_" + name.to_lower(), market[name])
	_numbers("progression", "research", Research.PROJECTS)
	_numbers("progression", "skills", SkillTree.SKILLS)
	_row("progression", "offline_seconds", Save.BASE_OFFLINE_SECONDS)
	_row("progression", "offline_seconds_most", Save.MAX_OFFLINE_SECONDS)
