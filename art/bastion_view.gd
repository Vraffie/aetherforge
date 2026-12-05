extends Control
# Presentation only: draws the enemies, shots and kills of the simulated run.
const Bastion = preload("res://domains/bastion/prototype.gd")
const Shapes = preload("res://art/shapes.gd")
const Palette = preload("res://art/palette.gd")
const Lit = preload("res://art/lit.gd")
const Ground = preload("res://art/bastion_ground.gd")
const ENEMY_SIZE: Dictionary = {"normal": 13.0, "elite": 19.0, "boss": 28.0, "skitter": 9.0, "carapace": 15.0, "veiler": 14.0, "brood": 16.0, "gunner": 12.0, "vampire": 14.0, "ray": 13.0, "marksman": 12.0, "titan": 28.0, "siege": 30.0}
# Each kind wears its own body colour, so a wave reads at a glance; multiplied into the shared wraith.
const BEAM_TICKS: int = 4
var reduced_motion: bool = false:
	set(value):
		reduced_motion = value
		queue_redraw()
var bastion
var unit: float = 1.0 # Enemy scale: a bigger arena draws bigger bodies.
const MIN_HEIGHT: float = 140.0

func _init() -> void:
	custom_minimum_size = Vector2(0, MIN_HEIGHT)
	clip_contents = true
	add_child(Ground.new())

func show_state(state) -> void:
	bastion = state
	queue_redraw()

# Screen distance from the centre for a simulated distance.
static func ring_radius(distance: int, core: float, reach: float) -> float:
	var travel := float(distance - Bastion.CORE_DISTANCE) / (Bastion.SPAWN_DISTANCE - Bastion.CORE_DISTANCE)
	return lerpf(core + 16, reach - 10, clampf(travel, 0.0, 1.0))

func _draw() -> void:
	var center := size / 2
	var reach := minf(size.x, size.y) / 2 - 8
	if bastion == null or reach <= 40:
		return
	var core := reach * 0.24
	unit = clampf(reach / 150.0, 1.0, 1.7)
	# Range steps over the floor, with ticks to judge distance by.
	for i in range(1, 4):
		draw_arc(center, reach * i / 3.0, 0, TAU, 72, Color(Palette.STONE_LIGHT, 0.35), 1.0, true)
	for i in range(24):
		var dir := Vector2.from_angle(TAU * i / 24.0)
		for ring in range(1, 3):
			var r := reach * ring / 3.0
			draw_line(center + dir * (r - 3), center + dir * (r + 3), Color(Palette.STONE_LIGHT, 0.4), 1.0)
	Lit.halo(self, center, core * 2.2, Palette.TEAL, 0.12)
	# Weapon range.
	draw_arc(center, ring_radius(Bastion.RANGE, core, reach), 0, TAU, 72, Color(Palette.TEAL_DIM, 0.7), 1.5, true)
	Shapes.draw(self, "bastion.platform", center, core)
	if bastion.has_active_run():
		for enemy in bastion.enemies():
			_draw_enemy(center + Vector2.from_angle(enemy.angle) * ring_radius(enemy.distance, core, reach), enemy)
		_draw_shot(center, core, reach)
		if not reduced_motion:
			for dead in bastion.fallen():
				var age: float = float(bastion.clock() - dead.tick) / Bastion.EFFECT_TICKS
				if age < 1.0:
					_draw_burst(center + Vector2.from_angle(dead.angle) * ring_radius(dead.distance, core, reach), age, ENEMY_SIZE[dead.kind] * unit / 13.0)
	if bastion.has_active_run():
		_draw_helpers(center, core)
	Shapes.draw(self, "bastion.turret", center, core * 0.6, 0, bastion.aim() if bastion.has_active_run() else -PI / 2)
	# Core integrity and shield: arc length carries the value, colour is secondary.
	var fraction := clampf(float(bastion.health()) / bastion.max_health(), 0.0, 1.0)
	draw_arc(center, core + 6, 0, TAU, 72, Palette.SLATE, 5.0, true)
	if fraction > 0.0:
		draw_arc(center, core + 6, -PI / 2, -PI / 2 + TAU * fraction, 72, Palette.TEAL if fraction > 0.35 else Palette.DANGER, 5.0, true)
	if bastion.has_active_run() and bastion.shield() > 0:
		draw_arc(center, core + 12, -PI / 2, -PI / 2 + TAU * bastion.shield() / maxf(1.0, bastion.max_shield()), 72, Palette.VIOLET, 2.0, true)

# Orbs circle the core; the wall is a ring of stones, one for each strike it can still take.
# A spent stone is broken into two stumps, so it differs by shape and not only by colour.
func _draw_helpers(center: Vector2, core: float) -> void:
	var effects: Dictionary = bastion.kit().get("effects", {})
	var spin: float = 0.0 if reduced_motion else bastion.clock() * 0.08
	var blocks: int = effects.get("wall", 0)
	if blocks > 0:
		var left: int = blocks - bastion.timers().get("wall", 0)
		for i in range(blocks):
			var from := -PI / 2 + TAU * i / blocks + 0.06
			var width := TAU / blocks - 0.12
			if i < left:
				_draw_stone(center, core + 14.5, core + 21.5, from, width, Palette.STONE_LIGHT, Palette.TEXT_DIM)
			else:
				_draw_stone(center, core + 15.5, core + 19.0, from, width * 0.28, Palette.STONE_LIGHT, Palette.TEXT_DIM)
				_draw_stone(center, core + 15.5, core + 20.0, from + width * 0.72, width * 0.28, Palette.STONE_LIGHT, Palette.TEXT_DIM)
	if effects.get("orbs", 0) > 0:
		for i in range(3):
			var angle := spin + TAU * i / 3.0
			_draw_orb(center, core + 27, angle)

# One wall stone: an annular block with a lit outer edge and a mortar seam when it is long enough.
func _draw_stone(center: Vector2, inner: float, outer: float, from: float, width: float, body: Color, edge: Color) -> void:
	var points := PackedVector2Array()
	for step in range(5):
		points.append(center + Vector2.from_angle(from + width * step / 4.0) * outer)
	for step in range(5):
		points.append(center + Vector2.from_angle(from + width * (4 - step) / 4.0) * inner)
	draw_colored_polygon(points, body)
	draw_arc(center, outer - 0.5, from, from + width, 8, edge, 1.5, true)
	draw_arc(center, inner + 0.5, from, from + width, 8, Color(Palette.SLATE, 0.9), 1.0, true)
	if width * outer > 16.0:
		var seam := Vector2.from_angle(from + width * 0.5)
		draw_line(center + seam * (inner + 1.0), center + seam * (outer - 2.0), Color(Palette.SLATE, 0.8), 1.0, true)

# One orb: a cut crystal held in two prongs, with a short wake when motion is on.
func _draw_orb(center: Vector2, orbit: float, angle: float) -> void:
	if not reduced_motion:
		for step in range(1, 4):
			draw_circle(center + Vector2.from_angle(angle - step * 5.0 / orbit) * orbit, 3.2 - step * 0.7, Color(Palette.TEAL, 0.5 - step * 0.12))
	var out := Vector2.from_angle(angle)
	var along := out.orthogonal()
	var at := center + out * orbit
	Lit.halo(self, at, 11.0, Palette.TEAL, 0.3)
	draw_colored_polygon(PackedVector2Array([at + out * 6.0, at + along * 4.5, at - out * 6.0, at - along * 4.5]), Palette.TEAL)
	draw_colored_polygon(PackedVector2Array([at + out * 4.0, at + along * 2.5, at]), Color(1.0, 1.0, 1.0, 0.55))
	for side: float in [-1.0, 1.0]:
		var facing := (along * side).angle()
		draw_arc(at, 6.5, facing - 0.7, facing + 0.7, 8, Palette.AMBER, 1.5, true)

# Each threat has its own creature; elites and bosses also carry one or two rings.
func _draw_enemy(at: Vector2, enemy: Dictionary) -> void:
	var radius: float = ENEMY_SIZE[enemy.kind] * unit
	Lit.halo(self, at + Vector2(0, radius * 0.5), radius * 1.1, Color.BLACK, 0.2) # Contact shadow.
	Shapes.draw(self, Shapes.FoeShapes.id_for(enemy.kind), at, radius, 0, enemy.angle + PI)
	if enemy.kind != "normal":
		draw_arc(at, radius + 3, 0, TAU, 32, Palette.VIOLET, 2.0, true)
	if enemy.kind == "boss" or Bastion.KINDS[enemy.kind].get("boss", false):
		draw_arc(at, radius + 8, 0, TAU, 32, Palette.AMBER, 2.0, true)
	if Bastion.KINDS[enemy.kind].has("guard"): # A carapace: a thick plate ring.
		draw_arc(at, radius + 3, 0, TAU, 32, Palette.STONE_LIGHT, 4.0, true)
	if enemy.kind == "ray": # A ray: a beam toward the core.
		draw_line(at, at - Vector2.from_angle(enemy.angle) * 60.0, Color(Palette.AMBER, 0.6), 1.5, true)
	if enemy.kind == "gunner" or enemy.kind == "marksman": # A gunner or marksman: a bar along its line of fire.
		draw_line(at, at - Vector2.from_angle(enemy.angle) * (radius + 9), Palette.AMBER, 2.0, true)
	if enemy.kind == "veiler": # A veil: a wide faint ring.
		draw_arc(at, radius + 12, 0, TAU, 32, Color(Palette.VIOLET, 0.5), 1.5, true)
	if enemy.hp < enemy.max_hp:
		var bar := Rect2(at.x - radius, at.y - radius - 7, radius * 2, 3)
		draw_rect(bar, Palette.SLATE)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * enemy.hp / enemy.max_hp, bar.size.y)), Palette.TEXT)

func _draw_shot(center: Vector2, core: float, reach: float) -> void:
	var shot: Dictionary = bastion.last_shot()
	if shot.is_empty() or bastion.clock() - shot.tick >= BEAM_TICKS:
		return
	var fade := 1.0 if reduced_motion else 1.0 - float(bastion.clock() - shot.tick) / BEAM_TICKS
	var crit: bool = shot.get("crit", false)
	_draw_beam(center, core, reach, shot, fade, 1.0, crit)
	# A split shot: a thinner second beam to the second enemy, from the same core.
	if shot.has("second"):
		_draw_beam(center, core, reach, shot.second, fade, 0.6, false)

# One beam from the core. A crit is amber and wider, with a flare at the impact.
func _draw_beam(center: Vector2, core: float, reach: float, shot: Dictionary, fade: float, width: float, crit: bool) -> void:
	var ray := Vector2.from_angle(shot.angle)
	var from := center + ray * core * 0.55
	var to := center + ray * ring_radius(shot.distance, core, reach)
	var tint: Color = Palette.AMBER if crit else Palette.TEAL
	var boost := 1.6 if crit else 1.0
	draw_line(from, to, Color(tint, fade * 0.25), 7.0 * width * boost, true) # Soft glow under the beam.
	draw_line(from, to, Color(tint, fade), 2.5 * width * boost, true)
	draw_line(from, to, Color(1.0, 1.0, 1.0, fade * 0.7), 1.0 * width, true) # Hot core.
	Lit.halo(self, to, 10.0 * boost, tint, 0.3 * fade)
	if crit:
		for i in range(4):
			var spoke := Vector2.from_angle(TAU * i / 4.0 + PI / 4.0)
			draw_line(to + spoke * 4.0, to + spoke * (9.0 + 8.0 * fade), Color(tint, fade), 2.0, true)

func _draw_burst(at: Vector2, age: float, scale_factor: float) -> void:
	var fade := Color(Palette.AMBER, 1.0 - age)
	draw_circle(at, 9.0 * scale_factor * (1.0 - age), fade)
	draw_arc(at, (8.0 + 16.0 * age) * scale_factor, 0, TAU, 24, fade, 2.0, true)
	for i in range(6):
		var spoke := Vector2.from_angle(TAU * i / 6.0 + 0.4)
		draw_line(at + spoke * (6.0 + 18.0 * age) * scale_factor, at + spoke * (12.0 + 22.0 * age) * scale_factor, fade, 3.0, true)
