extends RefCounted
const Schema=preload("res://content/bastion_run.gd")
# The Bastion run as it stands, saved exactly so that it can be resumed. Large
# numbers are text. Nothing is changed unless the whole block holds together.
const Bastion = preload("res://components/bastion/model.gd")
const Tactics = preload("res://content/tactics.gd")
const SCHEMA=Schema.SCHEMA
const MODE=Schema.MODE
const RAID=Schema.RAID
const VALUE_MAX=Schema.VALUE_MAX
const DAMAGED=Schema.DAMAGED
const UNSUPPORTED=Schema.UNSUPPORTED

static func encode(b) -> Dictionary:
	var out := {"schema": SCHEMA, "serial": str(b.run_serial), "speed": b.speed, "cleared": str(b.cleared_waves), "status": b.status}
	if not b.summary.is_empty():
		out["summary"] = _encode_summary(b.summary)
	if b.has_active_run():
		var enemies: Array = b.enemies.map(func(e: Dictionary) -> Array:
			return [str(e.id), e.kind, str(e.hp), str(e.max_hp), str(e.damage), e.distance, e.step, e.cooldown, e.wave, e.index])
		out["run"] = {
			"id": str(b.run_serial), "rules": b.rules, "mode": b.mode, "tier": b.tier, "seed": str(b.run_seed),
			"start": str(b.start_tick), "base_ticks": str(b.base_ticks), "ticks": str(b.clock),
			"wave": b.wave, "elapsed": str(b.elapsed), "spawned": b.spawned, "next_id": str(b.next_id), "paid": b.paid_wave,
			"health": str(b.health), "shield": b.shield, "levels": Bastion.without_unused(b.run_levels), "reload": b.reload, "mend": b.mend_progress,
			"charge": str(b.charge), "kills": str(b.kills), "marks": str(b.run_marks), "bars": str(b.run_bars),
			"enemies": enemies,
		}
		if b.skipped > 0:
			out.run["skipped"] = str(b.skipped)
		if b.rules != "f1" and b.rules != "f2":
			out.run["kit"] = {"targeting": b.kit.targeting, "effects": b.kit.effects.duplicate()}
			out.run["timers"] = b.timers.duplicate()
			out.run["perks"] = b.perks.duplicate()
			if b.skips > 0:
				out.run["skips"] = b.skips
			out.run["offer"] = b.offer.duplicate()
			if _has_report(b.report):
				out.run["report"] = _encode_report(b.report)
	return out

# Fills a Bastion whose permanent upgrades, tier and records are already loaded.
# A running run comes back paused. Returns "" or why the run could not be used; the
# Bastion then keeps the sound counts it could read and no run.
static func restore(saved: Variant, b) -> String:
	seed_cleared(b)
	if saved == null:
		return "" # Saves from before runs were kept hold none.
	if not saved is Dictionary or not _whole(saved.get("schema"), 1, VALUE_MAX):
		return DAMAGED
	if int(saved.schema) != SCHEMA:
		return UNSUPPORTED
	var speed: Variant = saved.get("speed")
	if not (_counter(saved.get("serial")) and _counter(saved.get("cleared")) and _whole(speed, 1, Bastion.FAST_SPEED) and b.speeds().has(int(speed))):
		return DAMAGED
	b.run_serial = saved.serial.to_int()
	b.cleared_waves = saved.cleared.to_int()
	b.speed = int(speed)
	var summary := {}
	if saved.has("summary"):
		summary = _summary(saved.summary, b.run_serial)
		if summary.is_empty():
			return DAMAGED
	var status: Variant = saved.get("status")
	if not status is String:
		return DAMAGED
	if status == Bastion.IDLE and not saved.has("run"):
		b.summary = summary
		return ""
	if status == Bastion.FINISHED and not saved.has("run"):
		if summary.is_empty() or summary.run != b.run_serial:
			return DAMAGED
		b.summary = summary
		b.status = Bastion.FINISHED
		b.wave = summary.wave
		b.health = summary.health
		b.clock = summary.combat_ticks
		b.kills = summary.kills
		b.report = summary.report
		b.run_marks = summary.marks
		b.run_bars = summary.bars
		return ""
	if status != Bastion.RUNNING and status != Bastion.PAUSED:
		return DAMAGED
	var problem := _restore_run(saved.get("run"), b)
	b.summary = summary
	return problem

# Waves cleared before they were counted: at least the best of every tier.
static func seed_cleared(b) -> void:
	var total := 0
	for value in b.best:
		total += value
	b.cleared_waves = total

static func _restore_run(run: Variant, b) -> String:
	if not run is Dictionary or not run.get("rules") is String:
		return DAMAGED
	if not Bastion.CURVES.has(run.rules):
		return UNSUPPORTED
	for key in ["id", "seed", "start", "base_ticks", "ticks", "elapsed", "next_id", "health", "charge", "kills", "marks", "bars"]:
		if not _counter(run.get(key)):
			return DAMAGED
	if run.id.to_int() != b.run_serial or b.run_serial < 1 or not run.get("mode") is String or not (run.get("mode") == MODE or (run.get("mode") == RAID and run.rules != "f1" and run.rules != "f2")):
		return DAMAGED
	if not _whole(run.get("tier"), b.tier, b.tier) or not _whole(run.get("wave"), 1, Bastion.MAX_BEST):
		return DAMAGED
	var wave := int(run.wave)
	# Every earlier wave of the run has been paid, and the record shows it.
	if not _whole(run.get("paid"), wave - 1, wave - 1) or b.best[b.tier - 1] < wave - 1 or b.cleared_waves < wave - 1:
		return DAMAGED
	var elapsed: int = run.elapsed.to_int()
	if not _whole(run.get("spawned"), 0, Bastion.due_spawns(wave, elapsed)) or elapsed > run.ticks.to_int():
		return DAMAGED
	var next_id: int = run.next_id.to_int()
	if next_id < int(run.spawned):
		return DAMAGED
	# Runs from before loadouts carry none.
	var saved_kit: Variant = run.get("kit")
	if saved_kit is Dictionary and saved_kit.get("effects") is Dictionary and saved_kit.effects.keys().any(func(effect: Variant) -> bool: return not Tactics.EFFECTS.has(effect)):
		return UNSUPPORTED # Effects of a later build.
	var kit := _kit(saved_kit) if run.has("kit") else Bastion.NO_KIT.duplicate(true)
	if kit.is_empty():
		return DAMAGED
	var timers := _timers(run.get("timers", {}))
	var perks := _perks(run.get("perks", []))
	var offer := _perks(run.get("offer", []))
	var report := _report(run.get("report"))
	if timers.has("") or perks.has("") or offer.has("") or report.has(""):
		return DAMAGED
	var top_health := Bastion.health_cap(b.workshop.bulwark + (run.levels.get("bulwark", 0) if run.get("levels") is Dictionary and _whole(run.levels.get("bulwark"), 0, Bastion.RUN_MAX) else 0), kit.effects.get("health", 0))
	var top_shield := Bastion.shield_cap(kit.effects.get("shield", 0)) + (top_health / 4 if kit.effects.has("laststand") else 0)
	if not _whole(run.get("skips", 0), 0, Bastion.CINDER_UPGRADES.skips.max):
		return DAMAGED
	if not (_whole(run.get("shield"), 0, top_shield) and _whole(run.get("reload"), 0, Bastion.reload_cap(run.ticks.to_int())) and _whole(run.get("mend"), 0, 19)):
		return DAMAGED
	var levels := _levels(run.get("levels"), Bastion.RUN_MAX)
	if levels.is_empty():
		return DAMAGED
	var health: int = run.health.to_int()
	if health < 1 or health > Bastion.health_cap(b.workshop.bulwark + levels.bulwark, kit.effects.get("health", 0)):
		return DAMAGED
	var saved_enemies: Variant = run.get("enemies")
	# Enemies a skip removed were neither killed nor kept; saves from before skips have none.
	var skipped_text: Variant = run.get("skipped", "0")
	if not _counter(skipped_text):
		return DAMAGED
	if not saved_enemies is Array or saved_enemies.size() > Bastion.MAX_ENEMIES or run.kills.to_int() + skipped_text.to_int() != next_id - saved_enemies.size():
		return DAMAGED
	var enemies: Array[Dictionary] = []
	var last := -1
	for entry in saved_enemies:
		var enemy := _enemy(entry, wave)
		if enemy.is_empty() or enemy.id <= last or enemy.id >= next_id:
			return DAMAGED
		last = enemy.id
		enemies.append(enemy)
	b.status = Bastion.PAUSED
	b.rules = run.rules
	b.kit = kit
	b.mode = run.mode
	b.timers = timers
	b.perks.assign(perks)
	b.offer.assign(offer)
	b.run_seed = run.seed.to_int()
	b.start_tick = run.start.to_int()
	b.base_ticks = run.base_ticks.to_int()
	b.clock = run.ticks.to_int()
	b.wave = wave
	b.elapsed = elapsed
	b.spawned = int(run.spawned)
	b.next_id = next_id
	b.paid_wave = wave - 1
	b.health = health
	b.shield = int(run.shield)
	b.run_levels = levels
	b.reload = int(run.reload)
	b.mend_progress = int(run.mend)
	b.skips = int(run.get("skips", 0))
	b.charge = run.charge.to_int()
	b.kills = run.kills.to_int()
	b.skipped = skipped_text.to_int()
	b.report = report
	b.run_marks = run.marks.to_int()
	b.run_bars = run.bars.to_int()
	b.enemies = enemies
	return ""

# Run counters; {"": 0} when one is unknown or out of its range.
static func _timers(saved: Variant) -> Dictionary:
	if not saved is Dictionary:
		return {"": 0}
	var out := {}
	for key in saved:
		if not Bastion.TIMERS.has(key) or not _whole(saved[key], 0, Bastion.TIMERS[key]):
			return {"": 0}
		out[key] = int(saved[key])
	return out

# Perk ids, each known and once; [""] when not.
static func _perks(saved: Variant) -> Array:
	if not saved is Array or saved.size() > Tactics.PERKS.size():
		return [""]
	var out: Array = []
	for id in saved:
		if not id is String or Tactics.perk(id).is_empty() or out.has(id):
			return [""]
		out.append(id)
	return out

# A saved loadout exactly as the run carried it, or {} when it is not one.
static func _kit(saved: Variant) -> Dictionary:
	if not saved is Dictionary or not Tactics.is_target(saved.get("targeting")) or not saved.get("effects") is Dictionary:
		return {}
	var effects := {}
	for effect in saved.effects:
		if not Tactics.EFFECTS.has(effect) or not _whole(saved.effects[effect], Tactics.EFFECTS[effect].low, Tactics.EFFECTS[effect].high):
			return {}
		effects[effect] = int(saved.effects[effect])
	return {"targeting": saved.targeting, "effects": effects}

static func _enemy(entry: Variant, wave: int) -> Dictionary:
	if not entry is Array or entry.size() != 10 or not entry[1] is String or not Bastion.KINDS.has(entry[1]):
		return {}
	for i in [0, 2, 3, 4]:
		if not _counter(entry[i]):
			return {}
	var hp: int = entry[2].to_int()
	var max_hp: int = entry[3].to_int()
	var damage: int = entry[4].to_int()
	if hp < 1 or hp > max_hp or max_hp > VALUE_MAX or damage < 1 or damage > VALUE_MAX:
		return {}
	if not (_whole(entry[5], Bastion.CORE_DISTANCE, Bastion.SPAWN_DISTANCE) and _whole(entry[6], 0, Bastion.ANGLE_STEPS - 1) and _whole(entry[7], 0, Bastion.KINDS[entry[1]].get("rate", Bastion.STRIKE_INTERVAL) - 1) and _whole(entry[8], 1, wave)):
		return {}
	if not _whole(entry[9], 0, Bastion.enemy_count(int(entry[8])) - 1):
		return {}
	var step := int(entry[6])
	return {"id": entry[0].to_int(), "kind": entry[1], "hp": hp, "max_hp": max_hp, "damage": damage, "distance": int(entry[5]), "step": step, "angle": Bastion.angle_of(step), "cooldown": int(entry[7]), "wave": int(entry[8]), "index": int(entry[9])}

const SUMMARY_COUNTS=Schema.SUMMARY_COUNTS

static func _encode_summary(summary: Dictionary) -> Dictionary:
	var out := summary.duplicate(true)
	for key in SUMMARY_COUNTS:
		out[key] = str(summary[key])
	out["stats"] = Bastion.without_unused(summary.stats)
	out.erase("report")
	if _has_report(summary.get("report", {})):
		out["report"] = _encode_report(summary.report)
	return out

# The battle report is optional in a save: a build without it, or a run with nothing to tell, leaves it out.
static func _has_report(report: Dictionary) -> bool:
	for key in report:
		if report[key] != 0:
			return true
	return false

static func _encode_report(report: Dictionary) -> Dictionary:
	var out := {}
	for key in report:
		if report[key] != 0:
			out[key] = str(report[key])
	return out

# The counters of a saved report, every missing one 0; {"": 0} when a key is unknown or a counter is not one.
static func _report(saved: Variant) -> Dictionary:
	var out: Dictionary = Bastion.empty_report()
	if saved == null:
		return out
	if not saved is Dictionary:
		return {"": 0}
	for key in saved:
		if not out.has(key) or not _counter(saved[key]):
			return {"": 0}
		out[key] = saved[key].to_int()
	return out

# The record of the last run that ended, or nothing when it cannot be read.
static func _summary(saved: Variant, serial: int) -> Dictionary:
	if not saved is Dictionary:
		return {}
	var out := {}
	for key in SUMMARY_COUNTS:
		if not _counter(saved.get(key)):
			return {}
		out[key] = saved[key].to_int()
	var reason: Variant = saved.get("reason")
	var source: Variant = saved.get("source")
	if not reason is String or not Bastion.REASONS.has(reason) or not source is String or (source != "" and not Bastion.KINDS.has(source)):
		return {}
	if out.run < 1 or out.run > serial or out.health > out.max_health:
		return {}
	if not (_whole(saved.get("tier"), 1, Bastion.MAX_TIER) and _whole(saved.get("wave"), 1, Bastion.MAX_BEST) and _whole(saved.get("cleared"), 0, int(saved.get("wave")))):
		return {}
	var stats := _levels(saved.get("stats"), Bastion.workshop_max_for(Bastion.MAX_TIER) + Bastion.RUN_MAX)
	if stats.is_empty():
		return {}
	var report := _report(saved.get("report"))
	if report.has(""):
		return {}
	out.merge({"report": report, "reason": reason, "source": source, "tier": int(saved.tier), "wave": int(saved.wave), "cleared": int(saved.cleared), "stats": stats})
	return out

static func _levels(saved: Variant, high: int) -> Dictionary:
	if not saved is Dictionary:
		return {}
	var out := {}
	for stat in Bastion.STATS:
		if Bastion.LATER_STATS.has(stat) and not saved.has(stat):
			out[stat] = 0 # From a build without it.
			continue
		if not _whole(saved.get(stat), 0, high):
			return {}
		out[stat] = int(saved[stat])
	return out

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)

static func _counter(value: Variant) -> bool:
	return value is String and value.length() <= 19 and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value
