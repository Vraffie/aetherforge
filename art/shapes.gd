extends RefCounted
# Code-drawn artwork registry. Geometry is built once per (id, variant) in unit
# space and cached. Variants use a local hash, never simulation RNG.
const Hearthmark = preload("res://art/hearthmark.gd")
const Palette = preload("res://art/palette.gd")
const OreShapes = preload("res://art/ore_shapes.gd")
const FoeShapes = preload("res://art/foe_shapes.gd")
const FarmShapes = preload("res://art/farm_shapes.gd")
const JobShapes = preload("res://art/job_shapes.gd")
const Lit = preload("res://art/lit.gd")
const IDS: Array[String] = ["ore.rock", "ore.rubble", "ore.shadow", "cave.boulder", "icon.ore", "icon.bar", "icon.mark", "icon.damage", "icon.core", "bastion.platform", "bastion.turret", "enemy.normal", "enemy.elite", "enemy.boss", "enemy.skitter", "enemy.carapace", "enemy.veiler", "enemy.brood", "enemy.vampire", "enemy.ray", "enemy.gunner", "enemy.marksman", "enemy.titan", "enemy.siege", "chest.cache", "chest.coffer", "chest.geode", "skill.owned", "skill.ready", "skill.short", "skill.locked", "automaton.plain", "automaton.breaker", "automaton.hauler", "automaton.scholar", "automaton.tinker", "icon.temper", "heirloom.maul", "heirloom.compass", "heirloom.coal", "heirloom.pulse", "heirloom.spring", "heirloom.ledger", "heirloom.quench", "heirloom.anvil", "heirloom.wedge", "heirloom.dowser", "heirloom.lantern", "nav.menu", "nav.excavation", "nav.bastion", "nav.forge", "nav.guardians", "nav.market", "nav.research", "nav.automatons", "nav.skills", "nav.geodes", "nav.lodes", "nav.veins", "nav.reforge", "nav.collections", "nav.tactics", "nav.challenges", "nav.mastery", "nav.records", "nav.supplies", "nav.companions", "nav.exploration", "nav.arcanum", "nav.cultivation", "nav.provisions", "nav.statistics", "nav.settings", "nav.effigies", "nav.regions", "ore.cinderite", "ore.mossiron", "ore.palecopper", "ore.gloomsilver", "ore.rustvein", "ore.duskcobalt", "ore.boneglass", "ore.emberquartz", "ore.voidtin", "ore.hollowgold", "crop.embercap", "crop.ironroot", "crop.lampmoss", "crop.rimecap", "crop.sunthread", "item.meal", "item.tonic", "item.flask", "job.spells", "job.parcels", "job.machines", "job.fuel", "job.expeditions", "job.digs", "job.visitors", "job.stars", "job.water"]
static var _cache: Dictionary = {}

static func noise(variant: int, index: int) -> float:
	var n := (variant * 374761393 + index * 668265263) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) % 1000) / 999.0

static func parts(id: String, variant: int = 0) -> Array:
	var key := "%s:%d" % [id, variant]
	if not _cache.has(key):
		var built := _build(id, variant) + _extra(id, variant)
		for part in built:
			if not part.has("shade"):
				part["shade"] = Lit.shade(part.points) # Parts made outside _part, such as the ores.
		_cache[key] = built
	return _cache[key]

static func draw(canvas: CanvasItem, id: String, center: Vector2, radius: float, variant: int = 0, rotation: float = 0.0, tint: Color = Color.WHITE, accent: Color = Color.TRANSPARENT) -> void:
	if radius <= 0.0:
		return
	canvas.draw_set_transform(center, rotation, Vector2(radius, radius))
	for part in parts(id, variant):
		var recolor: bool = part.accent and accent.a > 0.0
		var fill: Color = accent if recolor else part.fill
		# Shaded faces follow the accent too, so a whole bar takes its material colour.
		if accent.a > 0.0 and part.fill == Palette.AMBER_DIM:
			fill = accent.darkened(0.4)
		canvas.draw_polygon(part.points, Lit.tones(fill * tint, part.shade))
		var kind := _surface(id)
		if kind >= 0:
			Hearthmark.draw(canvas, part.points, radius, kind, fill, tint)
		if part.line.a > 0.0:
			canvas.draw_polyline(part.loop, (accent.lightened(0.4) if recolor else part.line) * tint, 1.5 / radius)
	canvas.draw_set_transform(Vector2.ZERO)

# Interface icons are forged like the rest; Hearthmark gives small parts less, so they
# still read at a glance. Shadows are not surfaces.
static func _surface(id: String) -> int:
	if id == "ore.shadow":
		return -1
	return Hearthmark.ROCK if id.begins_with("ore.") or id.begins_with("cave.") else Hearthmark.FORGED

static func _extra(id: String, variant: int) -> Array:
	# Second detail layer drawn over the base silhouette: rivets, seams, glints.
	var P := Palette
	var out: Array = []
	match id:
		"cave.boulder":
			for i in range(3): # Pits and a pale chipped edge.
				out.append(_part(_rock(variant + 40 * i, 5, 0.12 + 0.06 * noise(variant, i), Vector2(-0.4 + 0.4 * i, 0.3 * noise(variant, 20 + i))), P.VOID.lightened(0.05)))
			out.append(_part(_poly([-0.55, -0.35, -0.2, -0.62, 0.1, -0.6, -0.2, -0.5]), P.EDGE.lightened(0.2)))
		"chest.cache":
			for i in range(5): # Plank seams between the straps.
				var x: float = [-0.72, -0.2, 0.0, 0.2, 0.72][i]
				out.append(_part(_bar(Vector2(x, -0.2), Vector2(x, 0.62), 0.035), P.NAVY))
			for x in [-0.46, 0.46]: # Rivets down both straps.
				for y in [-0.62, -0.06, 0.28, 0.6]:
					out.append(_part(ring(4, 0.05, 0.0, Vector2(x, y)), P.TEXT_DIM))
			out.append(_part(ring(6, 0.075, 0.0, Vector2(0, -0.1)), P.VOID))
			out.append(_part(_poly([-0.035, -0.08, 0.035, -0.08, 0.06, 0.08, -0.06, 0.08]), P.VOID))
		"chest.coffer":
			for side in [-1.0, 1.0]: # Ring handles and the studs of the lid.
				out.append(_part(ring(8, 0.13, 0.0, Vector2(0.84 * side, 0.1)), P.STONE_LIGHT, P.TEXT_DIM))
				out.append(_part(ring(8, 0.06, 0.0, Vector2(0.84 * side, 0.1)), P.NAVY))
				out.append(_part(ring(4, 0.055, 0.0, Vector2(0.6 * side, -0.27)), P.TEXT_DIM))
				out.append(_part(ring(4, 0.055, 0.0, Vector2(0.3 * side, -0.42)), P.TEXT_DIM))
				out.append(_part(_crystal(Vector2(0.4 * side, 0.26), 0.17, 0.0), P.TEAL_DIM, P.TEAL))
			out.append(_part(ring(4, 0.13, 0.0, Vector2(0, 0.2)), P.TEXT))
		"chest.geode":
			for i in range(5): # Facets and glints on the crystals.
				out.append(_part(_crystal(Vector2(-0.45 + 0.22 * i, 0.3 + 0.06 * noise(variant, i)), 0.14 + 0.08 * noise(variant, 5 + i), 0.5 - 0.25 * i), P.TEAL, P.TEXT))
		"automaton.plain", "automaton.breaker", "automaton.hauler", "automaton.scholar", "automaton.tinker":
			# Feet, knee joints, a hip band and a clamp arm.
			for side in [-1.0, 1.0]:
				out.append(_part(_poly([0.38 * side, 0.85, 0.73 * side, 0.85, 0.74 * side, 0.94, 0.36 * side, 0.94]), P.SLATE, P.TEXT_DIM))
				out.append(_part(ring(6, 0.09, 0.0, Vector2(0.49 * side, 0.62)), P.STONE, P.TEXT_DIM))
			out.append(_part(_poly([-0.5, 0.29, 0.5, 0.29, 0.48, 0.43, -0.48, 0.43]), P.STONE, P.TEXT_DIM))
			out.append(_part(_poly([-0.54, -0.32, -0.5, -0.14, -0.78, 0.12, -0.94, -0.02]), P.STONE_LIGHT, P.TEXT_DIM))
			out.append(_part(_poly([-0.94, 0.04, -0.76, 0.04, -0.74, 0.34, -0.92, 0.34]), P.STONE, P.TEXT_DIM))
			for claw in [[-0.96, 0.32, -0.86, 0.34, -0.9, 0.6], [-0.8, 0.34, -0.7, 0.32, -0.74, 0.6]]:
				out.append(_part(_poly(claw), P.STONE_LIGHT, P.TEXT_DIM))
			out.append(_part(ring(6, 0.09, 0.0, Vector2(-0.84, 0.05)), P.SLATE, P.TEXT_DIM))
			if id != "automaton.breaker": # The others bore with a threaded drill; the breaker has its hammer.
				out.append(_part(_poly([0.54, -0.32, 0.94, -0.02, 0.8, 0.12, 0.5, -0.14]), P.STONE_LIGHT, P.TEXT_DIM))
				out.append(_part(_poly([0.68, 0.04, 1.02, 0.04, 1.02, 0.16, 0.68, 0.16]), P.STONE, P.TEXT_DIM))
				out.append(_part(_poly([0.7, 0.16, 1.0, 0.16, 0.85, 0.72]), P.TEXT_DIM, P.STONE_LIGHT))
				out.append(_part(_poly([0.73, 0.26, 0.96, 0.34, 0.95, 0.38, 0.74, 0.31]), P.SLATE))
				out.append(_part(_poly([0.78, 0.45, 0.92, 0.49, 0.91, 0.53, 0.79, 0.49]), P.SLATE))
			# Chest plate with a vent, shoulder bolts and a glowing eye.
			out.append(_part(_poly([-0.22, -0.2, 0.22, -0.2, 0.18, 0.14, -0.18, 0.14]), P.NAVY, P.TEXT_DIM))
			for i in range(3):
				out.append(_part(_poly([-0.12, -0.12 + 0.09 * i, 0.12, -0.12 + 0.09 * i, 0.12, -0.08 + 0.09 * i, -0.12, -0.08 + 0.09 * i]), P.VOID))
			for side in [-1.0, 1.0]:
				out.append(_part(ring(6, 0.06, 0.0, Vector2(0.34 * side, -0.32)), P.TEXT_DIM))
				out.append(_part(ring(5, 0.045, 0.0, Vector2(0.28 * side, 0.3)), P.TEXT_DIM))
			out.append(_part(ring(4, 0.05, 0.0, Vector2(0, -0.86 if id != "automaton.scholar" else -0.82)), P.TEXT))
		"skill.owned", "skill.ready", "skill.short":
			for i in range(6): # A stud on every corner of the hexagon.
				out.append(_part(ring(4, 0.07, 0.0, Vector2.from_angle(PI / 6 + TAU * i / 6.0) * 0.9), P.TEXT if id != "skill.short" else P.STONE_LIGHT))
			if id == "skill.ready": # Spark above the node: open to buy.
				out.append(_part(_poly([0, -0.2, 0.08, 0.0, 0, 0.2, -0.08, 0.0]), P.AMBER))
		"skill.locked":
			for i in range(4):
				out.append(_part(ring(4, 0.06, 0.0, Vector2.from_angle(TAU * i / 4.0) * 0.82), P.EDGE.lightened(0.2)))
			out.append(_part(ring(4, 0.06, 0.0, Vector2(0, 0.22)), P.VOID)) # Keyhole.
		"bastion.turret":
			for i in range(3): # Coil bands, a muzzle brake and a glowing core.
				out.append(_part(_bar(Vector2(0.52 + 0.14 * i, -0.2), Vector2(0.52 + 0.14 * i, 0.2), 0.05), P.TEAL_DIM, P.TEAL))
			out.append(_part(_poly([0.9, -0.19, 1.04, -0.22, 1.04, -0.05, 0.96, -0.05, 0.96, 0.05, 1.04, 0.05, 1.04, 0.22, 0.9, 0.19]), P.STONE, P.TEXT_DIM))
			for i in range(3): # Vents in the breech.
				out.append(_part(_bar(Vector2(-0.72 + 0.12 * i, -0.17), Vector2(-0.72 + 0.12 * i, 0.17), 0.05), P.VOID))
			out.append(_part(ring(6, 0.1, 0.0), P.TEXT))
			for i in range(8):
				out.append(_part(ring(4, 0.035, 0.0, Vector2.from_angle(TAU * i / 8.0 + PI / 8) * 0.4), P.TEXT_DIM))
		"bastion.platform":
			for i in range(4):
				out.append(_part(ring(4, 0.04 + 0.02 * noise(variant, i), 0.0, Vector2(-0.4 + 0.27 * i, -0.15 + 0.3 * noise(variant, 7 + i))), P.TEXT_DIM))
			for i in range(8): # Iron pins between the flagstones.
				out.append(_part(ring(4, 0.03, 0.0, Vector2.from_angle(TAU * i / 8.0) * 0.69), P.TEXT_DIM))
			for i in range(4): # Banded lamp slits on the sides facing out.
				var way := Vector2.from_angle(TAU * i / 4.0)
				out.append(_part(_bar(way.rotated(-0.11) * 0.84, way.rotated(0.11) * 0.84, 0.05), P.AMBER_DIM, P.AMBER))
		"heirloom.compass":
			for i in range(12): # Bezel ticks.
				var a := TAU * i / 12.0
				out.append(_part(_bar(Vector2.from_angle(a) * 0.78, Vector2.from_angle(a) * (0.9 if i % 3 == 0 else 0.84), 0.035), P.TEXT_DIM))
			out.append(_part(ring(6, 0.08), P.TEXT))
		"heirloom.maul":
			for i in range(4): # Grain on the haft and a band on the head.
				out.append(_part(_bar(Vector2(-0.04, 0.0 + 0.2 * i), Vector2(0.04, 0.1 + 0.2 * i), 0.02), P.VOID))
			out.append(_part(_bar(Vector2(-0.5, -0.7), Vector2(0.5, -0.7), 0.05), P.TEXT_DIM))
			for side in [-1.0, 1.0]: # Struck faces, proud of the head at both ends.
				out.append(_part(_poly([side * 0.64, -0.94, side * 0.88, -0.78, side * 0.88, -0.28, side * 0.66, -0.14]), P.STONE_LIGHT, P.TEXT_DIM))
			# The collar that holds head to haft, with a set stone.
			out.append(_part(_poly([-0.22, -0.96, 0.22, -0.96, 0.18, -0.1, -0.18, -0.1]), P.STONE, P.TEXT_DIM))
			out.append(_part(ring(4, 0.14, 0.0, Vector2(0, -0.54)), P.TEAL_DIM, P.TEAL))
			for i in range(3): # Leather wraps on the grip, then the pommel.
				out.append(_part(_bar(Vector2(-0.15, 0.5 + 0.13 * i), Vector2(0.15, 0.42 + 0.13 * i), 0.04), P.AMBER_DIM))
			out.append(_part(ring(6, 0.14, 0.0, Vector2(0, 0.84)), P.STONE_LIGHT, P.TEXT_DIM))
		"heirloom.wedge":
			# The stone it is splitting: two halves driven apart by the point.
			out.append(_part(_poly([-0.95, 0.3, -0.52, 0.14, -0.2, 0.42, -0.1, 0.96, -0.68, 0.95]), P.STONE, P.TEXT_DIM))
			out.append(_part(_poly([0.95, 0.36, 0.6, 0.12, 0.22, 0.4, 0.14, 0.96, 0.69, 0.95]), P.SLATE, P.TEXT_DIM))
			for side in [-1.0, 1.0]: # The struck cap, spread by years of blows.
				out.append(_part(_poly([side * 0.08, -0.98, side * 0.66, -0.98, side * 0.76, -0.9, side * 0.68, -0.8, side * 0.1, -0.8]), P.STONE_LIGHT, P.TEXT_DIM))
				out.append(_part(ring(6, 0.07, 0.0, Vector2(side * 0.36, -0.62)), P.TEXT_DIM))
			out.append(_part(_bar(Vector2(-0.52, 0.3), Vector2(-0.34, 0.72), 0.03), P.VOID))
			out.append(_part(_bar(Vector2(0.6, 0.28), Vector2(0.4, 0.68), 0.03), P.VOID))
			out.append(_part(_poly([0, 0.7, 0.08, 0.84, 0, 0.98, -0.08, 0.84]), P.TEAL))
		"heirloom.dowser":
			for side in [-1.0, 1.0]: # Bound grips at the two tips, and rings of what it hears.
				out.append(_part(_bar(Vector2(side * 0.7, -0.64), Vector2(side * 0.44, -0.78), 0.06), P.STONE_LIGHT, P.TEXT_DIM))
				out.append(_part(_bar(Vector2(side * 0.56, -0.48), Vector2(side * 0.32, -0.62), 0.04), P.TEXT_DIM))
				out.append(_part(_arc_block(PI * 0.5 - side * PI * 0.62, PI * 0.5 - side * PI * 0.38, 0.8, 0.88), P.TEAL_DIM))
			for i in range(3): # Cord wound round the stem.
				out.append(_part(_bar(Vector2(-0.19, 0.34 + 0.17 * i), Vector2(0.19, 0.26 + 0.17 * i), 0.045), P.SLATE, P.TEXT_DIM))
			out.append(_part(ring(4, 0.1, 0.0, Vector2(0, -0.76)), P.TEXT))
			out.append(_part(_poly([0, 0.78, 0.2, 0.9, 0, 1.0, -0.2, 0.9]), P.AMBER_DIM, P.AMBER))
		"heirloom.ledger":
			for i in range(5): # Ruled lines and a ribbon.
				out.append(_part(_bar(Vector2(-0.45 + 0.1, -0.5 + 0.2 * i), Vector2(0.5, -0.5 + 0.2 * i), 0.02), P.TEXT_DIM))
			out.append(_part(_poly([0.2, 0.4, 0.3, 0.4, 0.3, 0.8, 0.25, 0.7, 0.2, 0.8]), P.TEAL))
		"heirloom.anvil":
			out.append(_part(_bar(Vector2(-0.4, 0.62), Vector2(0.4, 0.62), 0.04), P.TEXT_DIM))
			for side in [-1.0, 1.0]:
				out.append(_part(ring(5, 0.045, 0.0, Vector2(0.3 * side, 0.8)), P.TEXT_DIM))
		"heirloom.lantern":
			for i in range(3): # Cage bars and a ring handle.
				out.append(_part(_bar(Vector2(-0.3 + 0.3 * i, -0.45), Vector2(-0.3 + 0.3 * i, 0.5), 0.025), P.TEAL))
			out.append(_part(ring(8, 0.16, 0.0, Vector2(0, -0.82)), P.TEXT_DIM))
		"nav.menu": # Bevelled tiles, each with its own centre stud.
			for at in [Vector2(-0.46, -0.46), Vector2(0.46, -0.46), Vector2(-0.46, 0.46), Vector2(0.46, 0.46)]:
				out.append(_part(ring(4, 0.27, PI / 4, at), P.TEAL_DIM.darkened(0.25), P.TEAL))
				out.append(_part(ring(4, 0.09, 0.0, at), P.TEXT_DIM))
		"nav.excavation": # Grip wraps, a collar and a honed edge.
			for y in [0.46, 0.64, 0.82]:
				out.append(_part(_poly([-0.17, y - 0.04, 0.17, y - 0.1, 0.17, y - 0.02, -0.17, y + 0.04]), P.AMBER_DIM))
			out.append(_part(_poly([-0.22, -0.6, 0.22, -0.6, 0.18, -0.36, -0.18, -0.36]), P.STONE, P.TEXT_DIM))
			for side in [-1.0, 1.0]:
				out.append(_part(_bar(Vector2(0.9 * side, -0.26), Vector2(0.52 * side, -0.7), 0.04), P.TEXT))
		"nav.bastion": # Mortar courses and two lit slits.
			for course in [[-0.02, 0.5], [0.3, 0.54]]:
				out.append(_part(_bar(Vector2(-course[1], course[0]), Vector2(course[1], course[0]), 0.04), P.STONE_LIGHT))
			for x in [-0.26, 0.26]:
				out.append(_part(_poly([x - 0.05, 0.04, x, -0.04, x + 0.05, 0.04, x + 0.05, 0.22, x - 0.05, 0.22]), P.AMBER))
		"nav.forge": # A bright striking face, bolts and flying sparks.
			out.append(_part(_bar(Vector2(-0.82, -0.3), Vector2(0.82, -0.3), 0.07), P.TEXT))
			for x in [-0.3, 0.46]:
				out.append(_part(ring(6, 0.07, 0.0, Vector2(x, 0.77)), P.TEXT_DIM))
			for at in [Vector2(-0.34, -0.66), Vector2(0.66, -0.74), Vector2(-0.12, -0.9)]:
				out.append(_part(ring(4, 0.07, 0.0, at), P.AMBER))
		"nav.market": # Stamped coin face and the seams between coins.
			out.append(_part(ring(10, 0.18, 0.0, Vector2(0.44, -0.46)), P.AMBER_DIM, P.TEXT))
			out.append(_part(_bar(Vector2(0.44, -0.56), Vector2(0.44, -0.36), 0.06), P.TEXT))
			for at in [Vector2(-0.42, 0.62), Vector2(-0.42, 0.28), Vector2(-0.42, -0.06), Vector2(0.46, 0.62), Vector2(0.46, 0.28)]:
				out.append(_part(_bar(at + Vector2(-0.22, -0.04), at + Vector2(0.22, -0.04), 0.04), P.TEXT))
		"nav.research": # A lip, graduations and rising bubbles.
			out.append(_part(_poly([-0.3, -0.98, 0.3, -0.98, 0.3, -0.84, -0.3, -0.84]), P.STONE_LIGHT, P.TEXT_DIM))
			for y in [0.34, 0.5, 0.66]:
				out.append(_part(_bar(Vector2(-0.44, y), Vector2(-0.24, y), 0.04), P.TEXT_DIM))
			for bubble in [[0.18, 0.46, 0.1], [0.34, 0.66, 0.06], [-0.04, -0.46, 0.06]]:
				out.append(_part(ring(6, bubble[2], 0.0, Vector2(bubble[0], bubble[1])), P.VIOLET))
		"nav.automatons": # Pupils, ear bolts and a mouth grille.
			for x in [-0.38, 0.38]:
				out.append(_part(ring(6, 0.08, 0.0, Vector2(x, 0.02)), P.TEXT))
				out.append(_part(_bar(Vector2(x - 0.24, -0.3), Vector2(x + 0.24, -0.3), 0.06), P.STONE_LIGHT))
			for x in [-0.94, 0.94]:
				out.append(_part(ring(6, 0.13, 0.0, Vector2(x, 0.16)), P.STONE_LIGHT, P.TEXT_DIM))
			for x in [-0.24, 0.0, 0.24]:
				out.append(_part(_bar(Vector2(x, 0.42), Vector2(x, 0.64), 0.05), P.SLATE))
		"nav.skills": # A lit heart in every node.
			for at in [Vector2(0, -0.56), Vector2(-0.62, 0.52), Vector2(0.62, 0.52)]:
				out.append(_part(ring(4, 0.18, 0.0, at), P.VIOLET, P.TEXT))
		"nav.geodes": # Two small crystals beside the large one, and cracked rind.
			out.append(_part(_crystal(Vector2(-0.24, 0.18), 0.22, -0.35), P.TEAL_DIM, P.TEAL))
			out.append(_part(_crystal(Vector2(0.26, 0.14), 0.2, 0.5), P.TEAL_DIM, P.TEAL))
			for turn in [0.7, 2.4, 4.6]:
				out.append(_part(_bar(Vector2.from_angle(turn) * 0.58, Vector2.from_angle(turn + 0.14) * 0.8, 0.05), P.SLATE))
		"nav.lodes": # A lit facet on each crystal and loose chips on the ledge.
			for facet in [[-0.46, 0.22, 0.4], [0.46, 0.18, 0.44], [0.0, -0.12, 0.74]]:
				out.append(_part(_bar(Vector2(facet[0], facet[1] - facet[2] * 0.8), Vector2(facet[0], facet[1] + facet[2] * 0.4), 0.04), P.TEXT))
			for x in [-0.22, 0.24, 0.68]:
				out.append(_part(ring(5, 0.08, 0.0, Vector2(x, 0.62)), P.TEAL_DIM, P.TEAL))
		"nav.guardians": # A crest, a brow band, rivets and eyes behind the visor.
			out.append(_part(_poly([-0.09, -0.56, -0.06, -0.86, 0.06, -0.86, 0.09, -0.56]), P.AMBER_DIM, P.AMBER))
			out.append(_part(_bar(Vector2(-0.54, -0.3), Vector2(0.54, -0.3), 0.09), P.TEXT_DIM))
			for x in [-0.22, 0.22]:
				out.append(_part(ring(4, 0.09, 0.0, Vector2(x, -0.04)), P.SLATE))
			for x in [-0.42, 0.42]:
				for y in [0.22, 0.52]:
					out.append(_part(ring(6, 0.06, 0.0, Vector2(x, y)), P.TEXT_DIM))
		"nav.veins": # Branch cracks off the seam and flecks in the rock.
			out.append(_part(_bar(Vector2(-0.18, 0.1), Vector2(-0.34, -0.52), 0.07), P.AMBER_DIM))
			out.append(_part(_bar(Vector2(0.2, 0.2), Vector2(0.36, 0.64), 0.07), P.AMBER_DIM))
			for at in [Vector2(0.2, -0.46), Vector2(-0.4, 0.58), Vector2(-0.58, -0.14)]:
				out.append(_part(ring(5, 0.08, 0.0, at), P.AMBER))
		"nav.statistics": # A cap on each bar and a trend line over them.
			for bar in [[-0.66, 0.12], [-0.18, -0.34], [0.3, -0.8]]:
				out.append(_part(_poly([bar[0] - 0.03, bar[1], bar[0] + 0.39, bar[1], bar[0] + 0.39, bar[1] + 0.12, bar[0] - 0.03, bar[1] + 0.12]), P.TEAL, P.TEXT))
			out.append(_part(_bar(Vector2(-0.66, -0.2), Vector2(0.04, -0.72), 0.07), P.AMBER))
			out.append(_part(_poly([0.2, -0.86, -0.08, -0.82, 0.08, -0.58]), P.AMBER))
		"nav.effigies": # A keystone over the arch and a coursed plinth.
			out.append(_part(ring(4, 0.13, PI / 2, Vector2(0.42, -0.76)), P.AMBER, P.TEXT))
			for x in [-0.42, 0.0, 0.42]:
				out.append(_part(_bar(Vector2(x, 0.68), Vector2(x, 0.84), 0.04), P.SLATE))
			out.append(_part(_bar(Vector2(-0.58, 0.28), Vector2(-0.22, 0.28), 0.07), P.AMBER))
		"nav.regions": # A lit seal ring on the top band and a mark on each lower band.
			out.append(_part(ring(10, 0.12, 0.0, Vector2(0.0, -0.56)), P.AMBER, P.TEXT))
			for at in [Vector2(-0.44, 0.0), Vector2(0.44, 0.0), Vector2(0.0, 0.56)]:
				out.append(_part(ring(4, 0.07, PI / 4, at), P.TEXT_DIM))
		"nav.settings": # Spoke holes and a centre bolt.
			for i in range(4):
				out.append(_part(ring(6, 0.09, 0.0, Vector2.from_angle(PI / 4 + TAU * i / 4.0) * 0.46), P.NAVY, P.TEXT_DIM))
			out.append(_part(ring(6, 0.13, 0.0), P.AMBER_DIM, P.AMBER))
		"nav.collections": # Corner pips on the front card and a cut gem.
			for at in [Vector2(-0.04, -0.46), Vector2(0.58, 0.68)]:
				out.append(_part(ring(4, 0.08, 0.0, at), P.AMBER))
			out.append(_part(_poly([0.27, -0.2, 0.4, 0.11, 0.27, 0.11, 0.14, 0.11]), P.TEXT))
			out.append(_part(_bar(Vector2(0.06, 0.58), Vector2(0.48, 0.58), 0.05), P.TEXT_DIM))
		"nav.supplies": # A second cord, a knot and a label.
			out.append(_part(_poly([-0.77, 0.1, 0.77, 0.1, 0.76, 0.32, -0.76, 0.32]), P.AMBER_DIM, P.AMBER))
			out.append(_part(ring(8, 0.17, 0.0, Vector2(0, -0.46)), P.AMBER, P.TEXT))
			out.append(_part(_poly([0.28, 0.44, 0.6, 0.44, 0.6, 0.64, 0.28, 0.64]), P.TEXT_DIM))
		"nav.companions": # A claw over each toe and a soft centre in the pad.
			for toe in [Vector2(-0.6, -0.28), Vector2(0.0, -0.62), Vector2(0.6, -0.28)]:
				out.append(_part(ring(8, 0.13, 0.0, toe), P.STONE_LIGHT, P.TEXT_DIM))
				var out_way: Vector2 = (toe - Vector2(0, 0.36)).normalized()
				var across := out_way.orthogonal() * 0.08
				out.append(_part(PackedVector2Array([toe + out_way * 0.22 + across, toe + out_way * 0.48, toe + out_way * 0.22 - across]), P.TEXT_DIM))
			out.append(_part(_poly([-0.26, 0.4, 0.0, 0.18, 0.26, 0.4, 0.16, 0.58, -0.16, 0.58]), P.AMBER_DIM, P.AMBER))
		"nav.exploration": # Cardinal marks, short diagonals and a pivot.
			for i in range(4):
				var way := Vector2.from_angle(TAU * i / 4.0)
				out.append(_part(_bar(way * 0.62, way * 0.86, 0.09), P.TEXT_DIM))
				var slant := way.rotated(PI / 4)
				out.append(_part(_bar(slant * 0.72, slant * 0.86, 0.05), P.STONE_LIGHT))
			out.append(_part(ring(8, 0.13, 0.0), P.AMBER, P.TEXT))
		"nav.arcanum": # Runes cut into the stone around the eye.
			for side in [-1.0, 1.0]:
				out.append(_part(_bar(Vector2(0.46 * side, -0.2), Vector2(0.4 * side, 0.1), 0.06), P.TEAL))
				out.append(_part(_bar(Vector2(0.44 * side, 0.3), Vector2(0.3 * side, 0.5), 0.06), P.TEAL))
			out.append(_part(ring(4, 0.13, 0.0, Vector2(0, 0.06)), P.TEAL, P.TEXT))
			out.append(_part(_bar(Vector2(-0.4, 0.72), Vector2(0.4, 0.72), 0.05), P.VIOLET))
		"nav.cultivation": # Spotted caps and pebbles in the bed.
			for spot in [[-0.46, -0.44, 0.1], [-0.1, -0.56, 0.07], [0.06, -0.34, 0.09], [0.54, -0.04, 0.07]]:
				out.append(_part(ring(6, spot[2], 0.0, Vector2(spot[0], spot[1])), P.TEXT))
			for x in [-0.56, -0.1, 0.34]:
				out.append(_part(ring(5, 0.09, 0.0, Vector2(x, 0.68)), P.STONE, P.TEXT_DIM))
		"nav.provisions": # A lid knob, rim rivets and two more bubbles.
			out.append(_part(_poly([-0.14, -0.46, 0.14, -0.46, 0.14, -0.36, -0.14, -0.36]), P.AMBER, P.TEXT))
			for x in [-0.56, -0.2, 0.2, 0.56]:
				out.append(_part(ring(6, 0.05, 0.0, Vector2(x, -0.04)), P.TEXT))
			out.append(_part(ring(6, 0.1, 0.0, Vector2(-0.34, -0.62)), P.TEAL_DIM, P.TEAL))
			out.append(_part(ring(6, 0.07, 0.0, Vector2(-0.12, -0.9)), P.TEAL_DIM, P.TEAL))
		"nav.challenges": # A finial, a device on the pennant and a foot for the pole.
			out.append(_part(ring(6, 0.12, 0.0, Vector2(-0.56, -0.88)), P.AMBER, P.TEXT))
			out.append(_part(ring(4, 0.17, 0.0, Vector2(-0.1, -0.35)), P.TEXT, P.STONE))
			out.append(_part(_poly([-0.76, 0.72, -0.36, 0.72, -0.32, 0.9, -0.76, 0.9]), P.STONE_LIGHT, P.TEXT_DIM))
		"nav.mastery": # An inner star and two side studs.
			var inner := PackedVector2Array()
			for i in range(10):
				inner.append(Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * (0.36 if i % 2 == 0 else 0.16) + Vector2(0, -0.18))
			out.append(_part(inner, P.AMBER, P.TEXT))
			for x in [-0.72, 0.72]:
				out.append(_part(ring(4, 0.13, 0.0, Vector2(x, 0.4)), P.AMBER_DIM, P.AMBER))
		"nav.records": # Written lines on both pages.
			for row in range(4):
				var y := -0.26 + 0.2 * row
				out.append(_part(_bar(Vector2(-0.72, y - 0.1), Vector2(-0.18, y), 0.05), P.TEXT_DIM))
				out.append(_part(_bar(Vector2(0.14, y + 0.04), Vector2(0.72, y - 0.08), 0.05), P.TEXT_DIM))
		"nav.tactics": # Corner rivets and a ring around the aiming point.
			for at in [Vector2(-0.52, -0.62), Vector2(0.52, -0.62), Vector2(-0.52, 0.0), Vector2(0.52, 0.0)]:
				out.append(_part(ring(6, 0.09, 0.0, at), P.AMBER_DIM, P.AMBER))
			out.append(_part(ring(8, 0.17, PI / 8, Vector2(0, -0.04)), P.NAVY, P.AMBER))
		"nav.reforge": # The ember being worked, at the middle of the turn.
			out.append(_part(_poly([0.0, -0.36, 0.2, -0.04, 0.12, 0.26, -0.12, 0.26, -0.2, -0.04]), P.AMBER_DIM, P.AMBER))
			out.append(_part(_poly([0.0, -0.12, 0.09, 0.08, 0.0, 0.18, -0.09, 0.08]), P.TEXT))
		"icon.ore": # Facets on the gem and chips off the matrix.
			out.append(_part(_bar(Vector2(0.0, -0.5), Vector2(0.03, 0.34), 0.05), P.TEXT))
			for at in [Vector2(-0.52, 0.34), Vector2(0.5, -0.3), Vector2(0.46, 0.46)]:
				out.append(_part(ring(5, 0.1, 0.0, at), P.AMBER_DIM, P.AMBER))
		"icon.bar": # A stamp in the top face and a lit edge.
			out.append(_part(ring(4, 0.12, 0.0, Vector2(0, -0.215)), P.AMBER_DIM, P.TEXT))
			out.append(_part(_bar(Vector2(-0.5, -0.3), Vector2(0.5, -0.3), 0.05), P.TEXT))
			for x in [-0.5, 0.0, 0.5]:
				out.append(_part(_bar(Vector2(x * 0.9, 0.06), Vector2(x * 1.2, 0.3), 0.05), P.AMBER))
		"icon.mark": # Four short rays between the long ones and a bright heart.
			for i in range(4):
				var way := Vector2.from_angle(PI / 4 + TAU * i / 4.0)
				out.append(_part(_bar(way * 0.46, way * 0.74, 0.08), P.VIOLET))
			out.append(_part(ring(4, 0.14, 0.0), P.TEXT))
		"icon.damage": # A bound grip, a collar and honed tips.
			for y in [0.44, 0.62, 0.8]:
				out.append(_part(_poly([-0.16, y - 0.03, 0.16, y - 0.09, 0.16, y - 0.01, -0.16, y + 0.05]), P.AMBER_DIM))
			out.append(_part(_poly([-0.2, -0.5, 0.2, -0.5, 0.17, -0.3, -0.17, -0.3]), P.STONE, P.TEXT_DIM))
			for side in [-1.0, 1.0]:
				out.append(_part(_bar(Vector2(0.88 * side, -0.16), Vector2(0.5 * side, -0.58), 0.04), P.TEXT))
		"icon.core": # Six studs and a lit centre.
			for i in range(6):
				out.append(_part(ring(6, 0.08, 0.0, Vector2.from_angle(TAU * i / 6.0) * 0.64), P.TEAL, P.TEXT))
			out.append(_part(ring(4, 0.18, 0.0), P.TEXT))
		"icon.temper": # A bright tongue in the flame and two sparks.
			out.append(_part(_poly([0.0, 0.14, 0.12, 0.38, 0.0, 0.54, -0.12, 0.38]), P.TEXT))
			for at in [Vector2(0.58, -0.58), Vector2(-0.56, -0.76)]:
				out.append(_part(ring(4, 0.09, 0.0, at), P.AMBER))
		"heirloom.coal": # Glowing cracks in each lump and sparks over the heap.
			for at in [Vector2(-0.48, 0.38), Vector2(0.48, 0.38), Vector2(0, 0.08)]:
				out.append(_part(_bar(at + Vector2(-0.18, -0.08), at + Vector2(0.02, 0.06), 0.05), P.AMBER))
				out.append(_part(_bar(at + Vector2(0.02, 0.06), at + Vector2(0.16, -0.04), 0.05), P.AMBER))
			for at in [Vector2(-0.42, -0.48), Vector2(0.46, -0.62)]:
				out.append(_part(ring(4, 0.08, 0.0, at), P.AMBER))
		"heirloom.pulse": # A lit seam along each chevron.
			for i in range(3):
				var top := -0.94 + 0.5 * i
				for side in [-1.0, 1.0]:
					out.append(_part(_bar(Vector2(0.12 * side, top + 0.22), Vector2(0.46 * side, top + 0.5), 0.05), P.TEXT))
		"heirloom.spring": # A guide pin through the coil and scale marks beside it.
			out.append(_part(_bar(Vector2(0.0, -0.72), Vector2(0.0, 0.72), 0.06), P.TEXT_DIM))
			for y in [-0.4, 0.0, 0.4]:
				out.append(_part(_bar(Vector2(0.74, y), Vector2(0.92, y), 0.05), P.TEAL))
		"heirloom.quench": # Water in the trough face, rivets and a third drop.
			out.append(_part(_poly([-0.72, 0.14, -0.4, -0.22, 0.72, -0.22, 0.4, 0.14]), P.TEAL_DIM, P.TEAL))
			for x in [-0.8, -0.26, 0.28]:
				out.append(_part(ring(6, 0.06, 0.0, Vector2(x, 0.42)), P.TEXT_DIM))
			out.append(_part(_poly([0.02, -0.62, 0.12, -0.46, 0.02, -0.36, -0.08, -0.46]), P.TEAL))
	return out

static func _bar(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var side := (b - a).orthogonal().normalized() * width * 0.5
	return PackedVector2Array([a - side, a + side, b + side, b - side])

static func _part(points: PackedVector2Array, fill: Color, line: Color = Color.TRANSPARENT) -> Dictionary:
	var loop := points.duplicate()
	loop.append(points[0])
	return {"points": points, "loop": loop, "fill": fill, "line": line, "accent": fill == Palette.AMBER or fill == Palette.AMBER_DIM, "shade": Lit.shade(points)}

static func _poly(coords: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		out.append(Vector2(coords[i], coords[i + 1]))
	return out

static func ring(sides: int, radius: float, turn: float = 0.0, center: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(sides):
		out.append(center + Vector2.from_angle(turn + TAU * i / sides) * radius)
	return out

static func _rock(variant: int, sides: int, radius: float, center: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(sides):
		var reach := radius * (0.78 + 0.22 * noise(variant, i))
		out.append(center + Vector2.from_angle(TAU * i / sides) * reach)
	return out

static func _crystal(center: Vector2, height: float, lean: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in [Vector2(0, -1), Vector2(0.34, -0.45), Vector2(0.24, 0.5), Vector2(-0.24, 0.5), Vector2(-0.34, -0.45)]:
		out.append(center + (p * height).rotated(lean))
	return out

# A curved dressed stone between two angles and two radii.
static func _arc_block(from: float, to: float, inner: float, outer: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(3):
		points.append(Vector2.from_angle(lerpf(from, to, i / 2.0)) * outer)
	for i in range(3):
		points.append(Vector2.from_angle(lerpf(to, from, i / 2.0)) * inner)
	return points

static func _automaton_body(fill: Color, line: Color) -> Array:
	return [_part(_poly([-0.5, 0.35, -0.28, 0.35, -0.42, 0.9, -0.72, 0.9]), Palette.STONE_LIGHT), _part(_poly([0.28, 0.35, 0.5, 0.35, 0.72, 0.9, 0.42, 0.9]), Palette.STONE_LIGHT), _part(_poly([-0.45, -0.48, 0.45, -0.48, 0.62, -0.1, 0.5, 0.45, -0.5, 0.45, -0.62, -0.1]), fill, line), _part(ring(4, 0.22, 0.0, Vector2(0, -0.1)), Palette.TEXT)]

static func _build(id: String, variant: int) -> Array:
	if id.begins_with("ore.") and id not in ["ore.rock", "ore.shadow", "ore.rubble"]:
		return OreShapes.parts(id, variant)
	if id.begins_with("enemy."):
		return FoeShapes.parts(id)
	if id.begins_with("crop.") or id.begins_with("item."):
		return FarmShapes.parts(id)
	if id.begins_with("job."):
		return JobShapes.parts(id)
	var P := Palette
	match id:
		"ore.rock":
			var out: Array = [_part(_rock(variant, 9, 1.0), P.STONE, P.STONE_LIGHT)]
			out.append(_part(_rock(variant + 31, 6, 0.55, Vector2(-0.15, -0.18)), P.STONE_LIGHT.darkened(0.15)))
			for i in range(3):
				var at := Vector2(-0.36 + 0.36 * i, 0.12 + 0.2 * noise(variant, 20 + i) - (0.18 if i == 1 else 0.0))
				out.append(_part(_crystal(at, 0.24 + 0.16 * noise(variant, 40 + i), noise(variant, 60 + i) - 0.5), P.AMBER, P.AMBER.lightened(0.4)))
			return out
		"ore.shadow":
			var oval := ring(16, 1.0)
			for i in range(oval.size()):
				oval[i] *= Vector2(1.0, 0.34)
			# Three stacked ovals: dark in the middle and fading toward the rim.
			var out: Array = [_part(oval, Color(0, 0, 0, 0.14))]
			for scale in [0.74, 0.46]:
				var inner := PackedVector2Array()
				for point in oval:
					inner.append(point * scale)
				out.append(_part(inner, Color(0, 0, 0, 0.16)))
			return out
		# Skill tree nodes differ in outline as well as colour: a ticked hexagon,
		# a double hexagon, a single hexagon, and a square with a padlock.
		"skill.owned":
			return [_part(ring(6, 1.0, PI / 6), P.TEAL_DIM, P.TEAL), _part(_poly([-0.48, 0.02, -0.27, -0.2, -0.08, 0.0, 0.34, -0.43, 0.55, -0.22, -0.08, 0.43]), P.TEXT)]
		"skill.ready":
			return [_part(ring(6, 1.0, PI / 6), P.AMBER_DIM, P.AMBER), _part(ring(6, 0.78, PI / 6), P.NAVY, P.AMBER)]
		"skill.short":
			return [_part(ring(6, 1.0, PI / 6), P.SLATE, P.STONE_LIGHT)]
		"skill.locked":
			return [_part(ring(4, 1.0, PI / 4), P.NAVY, P.EDGE), _part(_poly([-0.25, 0.0, -0.25, -0.33, -0.12, -0.45, 0.12, -0.45, 0.25, -0.33, 0.25, 0.0, 0.13, 0.0, 0.13, -0.27, 0.06, -0.33, -0.06, -0.33, -0.13, -0.27, -0.13, 0.0]), P.TEXT_DIM), _part(_poly([-0.36, 0.0, 0.36, 0.0, 0.36, 0.44, -0.36, 0.44]), P.TEXT_DIM)]
		# Automatons share a body; each shell changes the outline: the Breaker has
		# horns and a pointed maul, the Hauler carries a wide loaded tray.
		"automaton.plain":
			return _automaton_body(P.TEAL_DIM, P.TEAL) + [_part(_poly([-0.07, -0.45, -0.07, -0.78, 0.07, -0.78, 0.07, -0.45]), P.STONE_LIGHT), _part(ring(6, 0.14, 0.0, Vector2(0, -0.86)), P.TEAL)]
		"automaton.breaker":
			return _automaton_body(P.AMBER_DIM, P.AMBER_DIM.lightened(0.5)) + [_part(_poly([-0.62, -0.4, -0.72, -0.94, -0.22, -0.45]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([0.22, -0.45, 0.34, -0.92, 0.46, -0.45]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([0.5, -0.28, 0.78, -0.55, 1.15, -0.15, 0.78, 0.25, 0.5, -0.02]), P.STONE_LIGHT, P.TEXT)]
		"automaton.hauler":
			return _automaton_body(P.VIOLET_DIM, P.VIOLET) + [_part(_poly([-0.92, -0.76, -0.72, -0.76, -0.62, -0.58, 0.62, -0.58, 0.72, -0.76, 0.92, -0.76, 0.72, -0.4, -0.72, -0.4]), P.STONE_LIGHT, P.TEXT_DIM), _part(ring(5, 0.2, 0.0, Vector2(-0.34, -0.76)), P.TEXT_DIM), _part(ring(4, 0.24, 0.0, Vector2(0.2, -0.78)), P.TEXT)]
		"automaton.scholar": # A single wide lens held above the head.
			return _automaton_body(P.TEAL_DIM, P.TEXT) + [_part(_poly([-0.07, -0.45, -0.07, -0.62, 0.07, -0.62, 0.07, -0.45]), P.STONE_LIGHT), _part(ring(12, 0.34, 0.0, Vector2(0, -0.82)), P.NAVY, P.TEXT), _part(ring(8, 0.17, 0.0, Vector2(0, -0.82)), P.TEAL)]
		"automaton.tinker": # A forked tool raised on each side.
			return _automaton_body(P.AMBER_DIM, P.TEAL) + [_part(_poly([-0.84, -0.78, -0.72, -0.84, -0.66, -0.66, -0.56, -0.86, -0.42, -0.84, -0.44, -0.6, -0.58, -0.46, -0.58, -0.24, -0.74, -0.24, -0.74, -0.46, -0.86, -0.58]), P.STONE_LIGHT, P.TEXT_DIM), _part(ring(6, 0.26, 0.0, Vector2(0.62, -0.66)), P.AMBER_DIM, P.AMBER), _part(ring(6, 0.09, 0.0, Vector2(0.62, -0.66)), P.NAVY)]
		# Different silhouettes: a barrel-lidded strongbox and a low violet casket on feet.
		"chest.cache":
			var box: Array = [_part(_poly([-0.86, -0.3, 0.86, -0.3, 0.86, 0.68, -0.86, 0.68]), P.AMBER_DIM, P.AMBER)]
			box.append(_part(_poly([-0.9, -0.3, -0.9, -0.52, -0.66, -0.74, -0.3, -0.84, 0.3, -0.84, 0.66, -0.74, 0.9, -0.52, 0.9, -0.3]), P.AMBER_DIM.lightened(0.14), P.AMBER))
			box.append(_part(_poly([-0.9, -0.34, 0.9, -0.34, 0.9, -0.18, -0.9, -0.18]), P.STONE, P.STONE_LIGHT))
			for x in [-0.46, 0.46]: # Two iron straps over lid and body.
				box.append(_part(_poly([x - 0.1, -0.82, x + 0.1, -0.82, x + 0.1, 0.68, x - 0.1, 0.68]), P.STONE_LIGHT, P.TEXT_DIM))
			for side in [-1.0, 1.0]: # Corner shoes.
				box.append(_part(_poly([0.9 * side, 0.4, 0.9 * side, 0.76, 0.56 * side, 0.76, 0.56 * side, 0.62, 0.76 * side, 0.62, 0.76 * side, 0.4]), P.STONE_LIGHT, P.TEXT_DIM))
			box.append(_part(ring(8, 0.24, PI / 8, Vector2(0, -0.1)), P.TEXT_DIM, P.TEXT))
			return box
		"chest.coffer":
			var casket: Array = []
			for side in [-1.0, 1.0]: # Splayed feet.
				casket.append(_part(_poly([0.34 * side, 0.52, 0.68 * side, 0.52, 0.8 * side, 0.86, 0.54 * side, 0.86]), P.STONE_LIGHT, P.TEXT_DIM))
			casket.append(_part(_poly([-0.82, -0.14, 0.82, -0.14, 0.7, 0.44, 0.46, 0.62, -0.46, 0.62, -0.7, 0.44]), P.VIOLET_DIM, P.VIOLET))
			casket.append(_part(_poly([-0.9, -0.14, -0.66, -0.4, -0.22, -0.58, 0.22, -0.58, 0.66, -0.4, 0.9, -0.14]), P.VIOLET_DIM.lightened(0.15), P.VIOLET))
			casket.append(_part(_poly([-0.36, -0.52, -0.2, -0.56, -0.28, -0.16, -0.5, -0.16]), P.VIOLET_DIM.lightened(0.28)))
			casket.append(_part(_poly([0.2, -0.56, 0.36, -0.52, 0.5, -0.16, 0.28, -0.16]), P.VIOLET_DIM.lightened(0.28)))
			casket.append(_part(_poly([-0.92, -0.18, 0.92, -0.18, 0.92, -0.04, -0.92, -0.04]), P.STONE_LIGHT, P.TEXT_DIM))
			casket.append(_part(_poly([-0.1, -0.56, -0.07, -0.7, 0.07, -0.7, 0.1, -0.56]), P.STONE_LIGHT, P.TEXT_DIM))
			casket.append(_part(ring(6, 0.17, PI / 6, Vector2(0, -0.82)), P.TEAL_DIM, P.TEAL))
			casket.append(_part(ring(4, 0.3, 0.0, Vector2(0, 0.2)), P.TEAL_DIM, P.TEAL))
			return casket
		"chest.geode": # A rock split open on its crystals.
			return [_part(ring(9, 0.95, 0.2), P.STONE, P.STONE_LIGHT), _part(ring(9, 0.64, 0.2), P.VIOLET_DIM, P.VIOLET), _part(_crystal(Vector2(-0.24, 0.1), 0.34, -0.35), P.TEAL_DIM, P.TEAL), _part(_crystal(Vector2(0.26, 0.14), 0.3, 0.45), P.TEAL_DIM, P.TEAL), _part(_crystal(Vector2(0.02, -0.04), 0.46, 0.04), P.TEAL, P.TEXT)]
		"cave.boulder":
			return [_part(_rock(variant + 500, 7, 1.0), P.NAVY.lightened(0.1), P.EDGE), _part(_rock(variant + 900, 5, 0.5, Vector2(-0.2, -0.22)), P.SLATE.lightened(0.1))]
		"ore.rubble":
			var rubble: Array = []
			for i in range(5):
				var at := Vector2(-0.7 + 0.35 * i, 0.45 + 0.2 * noise(variant, i))
				rubble.append(_part(_rock(variant + i, 6, 0.14 + 0.1 * noise(variant, 10 + i), at), P.SLATE.lightened(0.08), P.EDGE))
			return rubble
		"icon.ore":
			return [_part(_rock(7, 7, 0.9), P.STONE, P.STONE_LIGHT), _part(_crystal(Vector2(0, 0.05), 0.62, 0.2), P.AMBER, P.AMBER.lightened(0.4))]
		"icon.bar":
			return [_part(_poly([-0.55, -0.35, 0.55, -0.35, 0.9, 0.4, -0.9, 0.4]), P.AMBER_DIM, P.AMBER), _part(_poly([-0.55, -0.35, 0.55, -0.35, 0.42, -0.08, -0.42, -0.08]), P.AMBER)]
		"icon.mark":
			return [_part(_poly([0, -1, 0.27, -0.27, 1, 0, 0.27, 0.27, 0, 1, -0.27, 0.27, -1, 0, -0.27, -0.27]), P.VIOLET_DIM, P.VIOLET), _part(ring(4, 0.28), P.VIOLET)]
		"icon.damage":
			return [_part(_poly([-0.12, -0.35, 0.12, -0.35, 0.12, 0.92, -0.12, 0.92]), P.STONE_LIGHT), _part(_poly([-0.95, -0.1, -0.5, -0.6, 0, -0.75, 0.5, -0.6, 0.95, -0.1, 0.4, -0.38, 0, -0.45, -0.4, -0.38]), P.TEAL_DIM, P.TEAL)]
		"icon.core":
			return [_part(ring(6, 0.92, PI / 6), P.TEAL_DIM, P.TEAL), _part(ring(4, 0.45), P.TEAL)]
		"bastion.platform":
			# A plinth of the same dressed brick as the walls, with teal conduits to the socket.
			var base: Array = [_part(ring(8, 1.0, PI / 8), P.SLATE, P.EDGE)]
			for i in range(16): # Coping stones around the rim, two shades turn about.
				base.append(_part(_arc_block(TAU * i / 16.0 + 0.025, TAU * (i + 1) / 16.0 - 0.025, 0.75, 0.93), P.STONE if i % 2 == 0 else P.STONE.lightened(0.09), P.EDGE))
			base.append(_part(ring(8, 0.72, PI / 8), P.NAVY, P.TEAL_DIM))
			for i in range(8): # Flagstones of the inner floor.
				base.append(_part(_arc_block(TAU * i / 8.0 + 0.07, TAU * (i + 1) / 8.0 - 0.07, 0.5, 0.66), P.NAVY.lightened(0.09), P.EDGE))
			for i in range(4): # Conduits under four violet-capped buttresses.
				var out := Vector2.from_angle(PI / 4 + TAU * i / 4)
				base.append(_part(_bar(out * 0.4, out * 0.78, 0.07), P.TEAL_DIM, P.TEAL))
				base.append(_part(_arc_block(out.angle() - 0.17, out.angle() + 0.17, 0.72, 0.99), P.STONE_LIGHT.darkened(0.12), P.EDGE))
				base.append(_part(ring(4, 0.11, 0.0, out * 0.84), P.VIOLET_DIM, P.VIOLET))
			base.append(_part(ring(8, 0.46, PI / 8), P.SLATE, P.STONE_LIGHT))
			return base
		"bastion.turret":
			# Points along +X so rotation aims the barrel: breech block, braces, twin rails, drum.
			var gun: Array = [_part(_poly([-0.82, -0.2, -0.66, -0.3, -0.3, -0.3, -0.3, 0.3, -0.66, 0.3, -0.82, 0.2]), P.STONE, P.STONE_LIGHT)]
			for side in [-1.0, 1.0]:
				gun.append(_part(_poly([-0.2, 0.34 * side, 0.06, 0.6 * side, 0.3, 0.55 * side, 0.2, 0.34 * side]), P.SLATE, P.STONE_LIGHT))
			gun.append(_part(_poly([0, -0.12, 0.92, -0.09, 0.92, 0.09, 0, 0.12]), P.VOID))
			for side in [-1.0, 1.0]:
				gun.append(_part(_poly([0, 0.27 * side, 1.0, 0.18 * side, 1.0, 0.06 * side, 0, 0.09 * side]), P.TEXT_DIM, P.TEXT))
			gun.append(_part(ring(8, 0.47, PI / 8), P.TEAL_DIM, P.TEAL))
			gun.append(_part(ring(8, 0.33, PI / 8), P.NAVY, P.TEAL_DIM))
			gun.append(_part(ring(6, 0.2), P.TEAL))
			return gun
		# Temper is a notched flame around a cool core. Every Heirloom has its own
		# outline: maul, compass dial, coal heap, rising chevrons, coil, book, whetstone.
		"icon.temper":
			return [_part(_poly([0, -1, 0.28, -0.5, 0.62, -0.2, 0.7, 0.3, 0.45, 0.75, 0, 0.95, -0.45, 0.75, -0.7, 0.3, -0.55, -0.15, -0.25, -0.05, -0.28, -0.5]), P.AMBER_DIM, P.AMBER), _part(_poly([0, -0.1, 0.28, 0.35, 0, 0.72, -0.28, 0.35]), P.TEAL)]
		"heirloom.maul":
			return [_part(_poly([-0.11, -0.3, 0.11, -0.3, 0.11, 0.98, -0.11, 0.98]), P.STONE_LIGHT), _part(_poly([-0.8, -0.75, -0.62, -0.9, 0.62, -0.9, 0.8, -0.75, 0.8, -0.35, 0.62, -0.2, -0.62, -0.2, -0.8, -0.35]), P.AMBER_DIM, P.AMBER)]
		"heirloom.compass":
			return [_part(ring(12, 0.95), P.SLATE, P.TEAL), _part(_poly([0, -0.74, 0.22, 0, -0.22, 0]), P.AMBER), _part(_poly([-0.22, 0, 0.22, 0, 0, 0.74]), P.TEXT_DIM)]
		"heirloom.coal":
			return [_part(ring(6, 0.42, 0.0, Vector2(-0.48, 0.38)), P.STONE, P.STONE_LIGHT), _part(ring(6, 0.42, 0.0, Vector2(0.48, 0.38)), P.STONE, P.STONE_LIGHT), _part(ring(7, 0.5, 0.0, Vector2(0, 0.08)), P.SLATE, P.DANGER), _part(_poly([0, -0.98, 0.24, -0.62, 0, -0.45, -0.24, -0.62]), P.AMBER)]
		"heirloom.pulse":
			var chevrons: Array = []
			for i in range(3): # Three of one width, lit from the bottom up, shod in iron.
				var top := -0.94 + 0.5 * i
				chevrons.append(_part(_poly([-0.62, top + 0.46, 0, top, 0.62, top + 0.46, 0.62, top + 0.72, 0, top + 0.28, -0.62, top + 0.72]), P.TEAL if i == 0 else P.TEAL_DIM, P.TEXT if i == 0 else P.TEAL))
				for side in [-1.0, 1.0]:
					chevrons.append(_part(_poly([0.6 * side, top + 0.4, 0.78 * side, top + 0.52, 0.78 * side, top + 0.78, 0.6 * side, top + 0.74]), P.STONE_LIGHT, P.TEXT_DIM))
			chevrons.append(_part(ring(4, 0.15, 0.0, Vector2(0, 0.76)), P.AMBER, P.TEXT))
			return chevrons
		"heirloom.spring":
			var coil: Array = []
			for i in range(3): # The far side of each turn first, darker.
				var y := -0.58 + 0.38 * i
				coil.append(_part(_bar(Vector2(0.58, y), Vector2(-0.58, y + 0.52), 0.1), P.TEAL_DIM.darkened(0.45)))
			for i in range(4):
				var y := -0.58 + 0.38 * i
				coil.append(_part(_bar(Vector2(-0.58, y + 0.14), Vector2(0.58, y), 0.15), P.TEAL_DIM, P.TEAL))
			for side in [-1.0, 1.0]:
				coil.append(_part(_poly([-0.62, 0.74 * side, 0.62, 0.74 * side, 0.5, 0.98 * side, -0.5, 0.98 * side]), P.STONE_LIGHT, P.TEXT_DIM))
				for x in [-0.34, 0.34]:
					coil.append(_part(ring(4, 0.07, 0.0, Vector2(x, 0.86 * side)), P.TEXT))
			return coil
		"heirloom.ledger":
			return [_part(_poly([-0.68, -0.86, 0.68, -0.86, 0.68, 0.86, -0.68, 0.86]), P.AMBER_DIM, P.AMBER), _part(_poly([-0.68, -0.86, -0.42, -0.86, -0.42, 0.86, -0.68, 0.86]), P.STONE_LIGHT), _part(ring(8, 0.34, 0.0, Vector2(0.13, 0)), P.TEXT), _part(ring(4, 0.14, 0.0, Vector2(0.13, 0)), P.NAVY)]
		"heirloom.quench":
			return [_part(_poly([-0.95, 0.2, -0.45, -0.32, 0.95, -0.32, 0.45, 0.2]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([-0.95, 0.2, 0.45, 0.2, 0.45, 0.62, -0.95, 0.62]), P.STONE, P.TEXT_DIM), _part(_poly([0.45, 0.2, 0.95, -0.32, 0.95, 0.1, 0.45, 0.62]), P.SLATE, P.TEXT_DIM), _part(_poly([-0.3, -0.96, -0.14, -0.68, -0.3, -0.52, -0.46, -0.68]), P.TEAL), _part(_poly([0.34, -0.88, 0.5, -0.6, 0.34, -0.44, 0.18, -0.6]), P.TEAL)]
		# The Great Heirlooms: anvil, split wedge, forked rod and lantern.
		"heirloom.anvil":
			return [_part(_poly([-0.95, -0.62, 0.8, -0.62, 0.8, -0.22, 0.3, -0.08, -0.45, -0.18]), P.AMBER_DIM, P.AMBER), _part(_poly([-0.22, -0.12, 0.26, -0.08, 0.34, 0.5, -0.3, 0.5]), P.STONE, P.TEXT_DIM), _part(_poly([-0.7, 0.5, 0.74, 0.5, 0.74, 0.86, -0.7, 0.86]), P.STONE_LIGHT, P.TEXT_DIM)]
		"heirloom.wedge":
			return [_part(_poly([-0.72, -0.9, -0.08, -0.9, -0.08, 0.96]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([0.08, -0.9, 0.72, -0.9, 0.08, 0.96]), P.SLATE, P.TEXT_DIM), _part(_poly([-0.1, -0.98, 0.1, -0.98, 0.1, -0.5, -0.1, -0.5]), P.AMBER)]
		"heirloom.dowser":
			return [_part(_poly([-0.74, -0.84, -0.5, -0.84, 0, -0.16, 0.5, -0.84, 0.74, -0.84, 0.15, 0.1, 0.15, 0.96, -0.15, 0.96, -0.15, 0.1]), P.AMBER_DIM, P.AMBER), _part(ring(4, 0.26, 0.0, Vector2(0, -0.76)), P.TEAL_DIM, P.TEAL)]
		"heirloom.lantern":
			return [_part(_poly([-0.2, -0.96, 0.2, -0.96, 0.5, -0.6, -0.5, -0.6]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([-0.5, -0.56, 0.5, -0.56, 0.6, 0.66, -0.6, 0.66]), P.SLATE, P.TEAL), _part(_poly([0, -0.34, 0.26, 0.14, 0, 0.46, -0.26, 0.14]), P.AMBER), _part(_poly([-0.68, 0.7, 0.68, 0.7, 0.68, 0.94, -0.68, 0.94]), P.STONE_LIGHT, P.TEXT_DIM)]
		"nav.menu":
			var tiles: Array = []
			for at in [Vector2(-0.46, -0.46), Vector2(0.46, -0.46), Vector2(-0.46, 0.46), Vector2(0.46, 0.46)]:
				tiles.append(_part(ring(4, 0.52, PI / 4, at), P.TEAL_DIM, P.TEAL))
			return tiles
		"nav.excavation": # A pickaxe.
			return [_part(_poly([-0.13, -0.45, 0.13, -0.45, 0.13, 0.98, -0.13, 0.98]), P.STONE_LIGHT), _part(_poly([-0.98, -0.18, -0.55, -0.72, 0, -0.9, 0.55, -0.72, 0.98, -0.18, 0.45, -0.46, 0, -0.52, -0.45, -0.46]), P.AMBER_DIM, P.AMBER)]
		"nav.bastion": # A tower with battlements.
			return [_part(_poly([-0.62, 0.92, -0.46, -0.3, 0.46, -0.3, 0.62, 0.92]), P.STONE, P.STONE_LIGHT), _part(_poly([-0.72, -0.3, -0.72, -0.92, -0.42, -0.92, -0.42, -0.66, -0.15, -0.66, -0.15, -0.92, 0.15, -0.92, 0.15, -0.66, 0.42, -0.66, 0.42, -0.92, 0.72, -0.92, 0.72, -0.3]), P.TEAL_DIM, P.TEAL), _part(_poly([-0.18, 0.92, -0.18, 0.46, 0, 0.28, 0.18, 0.46, 0.18, 0.92]), P.AMBER)]
		"nav.forge": # An anvil with a spark.
			return [_part(_poly([-0.98, -0.28, -0.5, -0.4, 0.86, -0.4, 0.86, -0.04, 0.34, 0.08, 0.26, 0.44, 0.62, 0.62, 0.62, 0.92, -0.46, 0.92, -0.46, 0.62, -0.1, 0.44, -0.18, 0.08, -0.52, 0]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([0.2, -0.98, 0.32, -0.76, 0.54, -0.66, 0.32, -0.56, 0.2, -0.46, 0.08, -0.56, -0.14, -0.66, 0.08, -0.76]), P.AMBER)]
		"nav.market": # Two stacks of coins.
			var coins: Array = []
			for at in [Vector2(-0.42, 0.62), Vector2(-0.42, 0.28), Vector2(-0.42, -0.06), Vector2(0.46, 0.62), Vector2(0.46, 0.28)]:
				coins.append(_part(_poly([at.x - 0.42, at.y - 0.1, at.x - 0.24, at.y - 0.22, at.x + 0.24, at.y - 0.22, at.x + 0.42, at.y - 0.1, at.x + 0.42, at.y + 0.08, at.x + 0.24, at.y + 0.2, at.x - 0.24, at.y + 0.2, at.x - 0.42, at.y + 0.08]), P.AMBER, P.TEXT_DIM))
			coins.append(_part(ring(10, 0.3, 0.0, Vector2(0.44, -0.46)), P.AMBER, P.TEXT))
			return coins
		"nav.research": # A flask with something brewing in it.
			return [_part(_poly([-0.2, -0.9, 0.2, -0.9, 0.2, -0.3, 0.72, 0.72, 0.56, 0.94, -0.56, 0.94, -0.72, 0.72, -0.2, -0.3]), P.SLATE, P.TEXT_DIM), _part(_poly([-0.42, 0.16, 0.42, 0.16, 0.66, 0.68, 0.52, 0.86, -0.52, 0.86, -0.66, 0.68]), P.VIOLET_DIM, P.VIOLET), _part(ring(6, 0.1, 0.0, Vector2(0.06, -0.08)), P.TEAL)]
		"nav.automatons": # An automaton's head.
			return [_part(_poly([-0.07, -0.98, 0.07, -0.98, 0.07, -0.55, -0.07, -0.55]), P.STONE_LIGHT), _part(ring(8, 0.17, 0.0, Vector2(0, -0.82)), P.AMBER), _part(_poly([-0.72, -0.55, 0.72, -0.55, 0.88, -0.3, 0.88, 0.62, 0.62, 0.86, -0.62, 0.86, -0.88, 0.62, -0.88, -0.3]), P.SLATE, P.TEAL), _part(ring(8, 0.2, 0.0, Vector2(-0.38, 0.02)), P.TEAL), _part(ring(8, 0.2, 0.0, Vector2(0.38, 0.02)), P.TEAL), _part(_poly([-0.45, 0.44, 0.45, 0.44, 0.45, 0.6, -0.45, 0.6]), P.TEXT_DIM)]
		"nav.skills": # Three joined nodes.
			var links: Array = []
			for end in [Vector2(-0.62, 0.52), Vector2(0.62, 0.52)]:
				var from := Vector2(0, -0.56)
				var side: Vector2 = (end - from).normalized().orthogonal() * 0.08
				links.append(_part(PackedVector2Array([from + side, end + side, end - side, from - side]), P.STONE_LIGHT))
			for at in [Vector2(0, -0.56), Vector2(-0.62, 0.52), Vector2(0.62, 0.52)]:
				links.append(_part(ring(8, 0.36, PI / 8, at), P.VIOLET_DIM, P.VIOLET))
			return links
		"nav.geodes": # A split rock with one crystal.
			return [_part(ring(7, 0.88, 0.3), P.STONE_LIGHT, P.TEXT_DIM), _part(ring(7, 0.56, 0.3), P.NAVY, P.TEAL_DIM), _part(_crystal(Vector2(0, 0.02), 0.5, 0.2), P.TEAL, P.TEXT)]
		"nav.lodes": # Three crystals growing from a ledge.
			return [_part(_poly([-0.86, 0.62, 0.86, 0.62, 0.66, 0.86, -0.66, 0.86]), P.STONE_LIGHT, P.TEXT_DIM), _part(_crystal(Vector2(-0.46, 0.22), 0.4, 0.17), P.TEAL_DIM, P.TEAL), _part(_crystal(Vector2(0.46, 0.18), 0.44, 0.17), P.TEAL_DIM, P.TEAL), _part(_crystal(Vector2(0, -0.12), 0.74, 0.24), P.TEAL, P.TEXT)]
		"nav.guardians": # A horned helm with a lit visor.
			return [_part(_poly([-0.52, -0.28, -0.84, -0.82, -0.28, -0.56]), P.AMBER_DIM, P.AMBER), _part(_poly([0.52, -0.28, 0.28, -0.56, 0.84, -0.82]), P.AMBER_DIM, P.AMBER), _part(_poly([-0.56, 0.74, -0.62, -0.24, -0.3, -0.58, 0.3, -0.58, 0.62, -0.24, 0.56, 0.74, 0.16, 0.74, 0.1, 0.24, -0.1, 0.24, -0.16, 0.74]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([-0.4, -0.14, 0.4, -0.14, 0.4, 0.06, -0.4, 0.06]), P.AMBER, P.TEXT)]
		"nav.veins": # A boulder crossed by one bright seam.
			return [_part(ring(8, 0.86, 0.2), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([-0.74, 0.34, -0.22, -0.02, 0.06, 0.12, 0.72, -0.42, 0.78, -0.22, 0.1, 0.38, -0.2, 0.26, -0.66, 0.56]), P.AMBER, P.TEXT)]
		"nav.statistics": # Three rising bars on a baseline.
			var chart: Array = [_part(_poly([-0.84, 0.68, 0.84, 0.68, 0.84, 0.84, -0.84, 0.84]), P.STONE_LIGHT)]
			for bar in [[-0.66, 0.12], [-0.18, -0.34], [0.3, -0.8]]:
				chart.append(_part(_poly([bar[0], 0.68, bar[0], bar[1], bar[0] + 0.36, bar[1], bar[0] + 0.36, 0.68]), P.TEAL_DIM, P.TEAL))
			return chart
		"nav.effigies": # A small iron figure on a plinth, one lit eye, beside a tall gate arch.
			return [_part(_poly([-0.84, 0.68, 0.84, 0.68, 0.84, 0.84, -0.84, 0.84]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([0.1, 0.68, 0.1, -0.2, 0.42, -0.74, 0.74, -0.2, 0.74, 0.68, 0.56, 0.68, 0.56, -0.1, 0.42, -0.4, 0.28, -0.1, 0.28, 0.68]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([-0.7, 0.68, -0.62, 0.0, -0.56, -0.5, -0.24, -0.5, -0.18, 0.0, -0.1, 0.68]), P.AMBER_DIM, P.AMBER), _part(_poly([-0.5, -0.5, -0.4, -0.8, -0.34, -0.8, -0.24, -0.5]), P.AMBER, P.TEXT), _part(_poly([-0.46, -0.2, -0.28, -0.2, -0.28, -0.08, -0.46, -0.08]), P.TEXT)]
		"nav.regions": # Three stacked bands of rock, a deeper colour for each, cut by one shaft.
			return [_part(_poly([-0.84, -0.84, 0.84, -0.84, 0.84, -0.3, -0.84, -0.3]), P.STONE_LIGHT, P.TEXT_DIM), _part(_poly([-0.84, -0.24, 0.84, -0.24, 0.84, 0.26, -0.84, 0.26]), P.TEAL_DIM, P.TEAL), _part(_poly([-0.84, 0.32, 0.84, 0.32, 0.84, 0.84, -0.84, 0.84]), P.AMBER_DIM, P.AMBER), _part(_bar(Vector2(0.0, -0.84), Vector2(0.0, 0.84), 0.06), P.SLATE)]
		"nav.settings": # A cog wheel with its hub.
			var rim := PackedVector2Array()
			for i in range(32):
				rim.append(Vector2.from_angle(TAU * i / 32.0) * (0.86 if i % 4 < 2 else 0.62))
			var hub := PackedVector2Array()
			for i in range(12):
				hub.append(Vector2.from_angle(TAU * i / 12.0) * 0.28)
			return [_part(rim, P.STONE_LIGHT), _part(hub, P.NAVY, P.AMBER)]
		"nav.collections": # Two cards, the front one holding a gem.
			return [_part(_poly([-0.7, -0.74, 0.14, -0.9, 0.38, 0.4, -0.46, 0.56]), P.STONE_LIGHT),
				_part(_poly([-0.18, -0.6, 0.72, -0.6, 0.72, 0.82, -0.18, 0.82]), P.NAVY, P.AMBER),
				_part(_poly([0.27, -0.2, 0.54, 0.11, 0.27, 0.42, 0.0, 0.11]), P.TEAL_DIM, P.TEAL)]
		"nav.supplies": # A tied parcel.
			return [_part(_poly([-0.8, -0.42, 0.8, -0.42, 0.72, 0.78, -0.72, 0.78]), P.STONE_LIGHT),
				_part(_poly([-0.13, -0.42, 0.13, -0.42, 0.13, 0.78, -0.13, 0.78]), P.AMBER_DIM, P.AMBER),
				_part(_poly([0.0, -0.44, -0.5, -0.88, -0.58, -0.46]), P.NAVY, P.AMBER),
				_part(_poly([0.0, -0.44, 0.5, -0.88, 0.58, -0.46]), P.NAVY, P.AMBER)]
		"nav.companions": # A paw: one pad and three toes.
			var paw: Array = [_part(_poly([-0.52, 0.34, -0.24, -0.02, 0.24, -0.02, 0.52, 0.34, 0.34, 0.76, -0.34, 0.76]), P.STONE_LIGHT)]
			for toe in [Vector2(-0.6, -0.28), Vector2(0.0, -0.62), Vector2(0.6, -0.28)]:
				var round := PackedVector2Array()
				for i in range(8):
					round.append(toe + Vector2.from_angle(TAU * i / 8.0) * 0.25)
				paw.append(_part(round, P.NAVY, P.AMBER))
			return paw
		"nav.exploration": # A compass needle in a ring.
			var ring := PackedVector2Array()
			for i in range(16):
				ring.append(Vector2.from_angle(TAU * i / 16.0) * 0.92)
			return [_part(ring, P.NAVY, P.STONE_LIGHT),
				_part(_poly([0.0, -0.74, 0.24, 0.0, -0.24, 0.0]), P.AMBER_DIM, P.AMBER),
				_part(_poly([0.0, 0.74, -0.24, 0.0, 0.24, 0.0]), P.TEAL_DIM, P.TEAL)]
		"nav.arcanum": # A standing rune stone.
			return [_part(_poly([0.0, -0.95, 0.68, -0.38, 0.54, 0.86, -0.54, 0.86, -0.68, -0.38]), P.VIOLET_DIM, P.VIOLET),
				_part(_poly([0.0, -0.5, 0.3, 0.06, 0.0, 0.6, -0.3, 0.06]), P.NAVY, P.TEAL)]
		"nav.cultivation": # Two mushrooms in a stone bed.
			return [_part(_poly([-0.86, 0.5, 0.86, 0.5, 0.68, 0.86, -0.68, 0.86]), P.STONE_LIGHT),
				_part(_poly([-0.36, 0.5, -0.3, -0.18, -0.06, -0.18, 0.0, 0.5]), P.NAVY, P.TEXT_DIM),
				_part(_poly([-0.82, -0.16, -0.62, -0.62, -0.18, -0.82, 0.26, -0.62, 0.46, -0.16]), P.AMBER_DIM, P.AMBER),
				_part(_poly([0.42, 0.5, 0.46, 0.14, 0.62, 0.14, 0.66, 0.5]), P.NAVY, P.TEXT_DIM),
				_part(_poly([0.18, 0.16, 0.32, -0.1, 0.54, -0.2, 0.76, -0.1, 0.9, 0.16]), P.TEAL_DIM, P.TEAL)]
		"nav.provisions": # A lidded pot with a bubble over it.
			return [_part(_poly([-0.72, -0.14, 0.72, -0.14, 0.66, 0.46, 0.42, 0.82, -0.42, 0.82, -0.66, 0.46]), P.STONE_LIGHT, P.TEXT_DIM),
				_part(_poly([-0.94, -0.06, -0.7, -0.06, -0.68, 0.18, -0.94, 0.14]), P.STONE_LIGHT),
				_part(_poly([0.7, -0.06, 0.94, -0.06, 0.94, 0.14, 0.68, 0.18]), P.STONE_LIGHT),
				_part(_poly([-0.82, -0.36, 0.82, -0.36, 0.82, -0.18, -0.82, -0.18]), P.AMBER_DIM, P.AMBER),
				_part(ring(8, 0.17, 0.0, Vector2(0.06, -0.66)), P.TEAL_DIM, P.TEAL),
				_part(_poly([-0.36, 0.1, 0.36, 0.1, 0.26, 0.38, -0.26, 0.38]), P.NAVY, P.AMBER)]
		"nav.challenges": # A pennant on its pole.
			return [_part(_poly([-0.66, -0.84, -0.46, -0.84, -0.46, 0.84, -0.66, 0.84]), P.STONE_LIGHT),
				_part(_poly([-0.46, -0.76, 0.82, -0.38, -0.46, 0.06]), P.AMBER_DIM, P.AMBER)]
		"nav.mastery": # A star over a plinth.
			var star := PackedVector2Array()
			for i in range(10):
				star.append(Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * (0.72 if i % 2 == 0 else 0.32) + Vector2(0, -0.18))
			return [_part(star, P.AMBER_DIM, P.AMBER), _part(_poly([-0.6, 0.62, 0.6, 0.62, 0.6, 0.84, -0.6, 0.84]), P.STONE_LIGHT)]
		"nav.records": # An open book with a marker.
			return [_part(_poly([-0.86, -0.6, -0.04, -0.42, -0.04, 0.74, -0.86, 0.54]), P.STONE_LIGHT, P.TEXT_DIM),
				_part(_poly([0.04, -0.42, 0.86, -0.6, 0.86, 0.54, 0.04, 0.74]), P.STONE_LIGHT, P.TEXT_DIM),
				_part(_poly([0.34, -0.5, 0.58, -0.56, 0.58, 0.08, 0.46, -0.06, 0.34, 0.14]), P.AMBER, P.TEXT)]
		"nav.tactics": # A kite shield with a sighting cross on it.
			return [_part(_poly([-0.72, -0.82, 0.72, -0.82, 0.72, 0.06, 0.0, 0.9, -0.72, 0.06]), P.STONE_LIGHT, P.TEXT_DIM),
				_part(_poly([-0.08, -0.62, 0.08, -0.62, 0.08, -0.12, 0.5, -0.12, 0.5, 0.04, 0.08, 0.04, 0.08, 0.6, -0.08, 0.6, -0.08, 0.04, -0.5, 0.04, -0.5, -0.12, -0.08, -0.12]), P.AMBER, P.TEXT)]
		"nav.reforge": # Two arrows going round.
			var cycle: Array = []
			for turn in [0.0, PI]:
				var band := PackedVector2Array()
				for i in range(7):
					band.append(Vector2.from_angle(turn + 0.25 + i * 0.32) * 0.82)
				for i in range(6, -1, -1):
					band.append(Vector2.from_angle(turn + 0.25 + i * 0.32) * 0.52)
				cycle.append(_part(band, P.AMBER_DIM, P.AMBER))
				var end: float = turn + 0.25 + 6 * 0.32
				var along := Vector2.from_angle(end + PI / 2)
				var base := Vector2.from_angle(end) * 0.67
				cycle.append(_part(PackedVector2Array([base + Vector2.from_angle(end) * 0.38, base + along * 0.5, base - Vector2.from_angle(end) * 0.38]), P.AMBER))
			return cycle
	return []
