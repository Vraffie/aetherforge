extends Control
# Presentation only: draws the enemies, shots and kills of the simulated run.
const Bastion = preload("res://domains/bastion/prototype.gd")
const Shapes = preload("res://art/shapes.gd")
const Palette = preload("res://art/palette.gd")
const Lit = preload("res://art/lit.gd")
const ENEMY_SIZE: Dictionary = {"normal": 13.0, "elite": 19.0, "boss": 28.0, "skitter": 9.0, "carapace": 15.0, "veiler": 14.0, "brood": 16.0, "gunner": 12.0, "vampire": 14.0, "ray": 13.0, "marksman": 12.0, "titan": 28.0, "siege": 30.0}
# Each kind wears its own body colour, so a wave reads at a glance; multiplied into the shared wraith.
const KIND_TINT: Dictionary = {"skitter": Color("ffd08a"), "carapace": Color("b9c0cc"), "veiler": Color("c7a8ff"), "brood": Color("a8e6c8"), "titan": Color("e0b8a0"), "siege": Color("ff9a8a"), "gunner": Color("9fd0ff"), "vampire": Color("ff8fb8"), "ray": Color("f4ff9a"), "marksman": Color("ffb36b")}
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
	draw_rect(Rect2(Vector2.ZERO, size), Palette.VOID)
	# The ground: a worn stone disc inside a raised rim, so the field reads as an arena.
	draw_circle(center, reach + 4, Palette.SLATE.darkened(0.3))
	draw_arc(center, reach + 4, 0, TAU, 96, Palette.STONE_LIGHT, 3.0, true)
	for i in range(1, 4):
		draw_arc(center, reach * i / 3.0, 0, TAU, 72, Color(Palette.EDGE, 0.3), 1.0, true)
	# Fine detail: ring ticks, faint spokes and a dim halo around the platform.
	for i in range(24):
		var dir := Vector2.from_angle(TAU * i / 24.0)
		draw_line(center + dir * (core + 4), center + dir * reach, Color(Palette.EDGE, 0.1), 1.0)
		for ring in range(1, 4):
			var r := reach * ring / 3.0
			draw_line(center + dir * (r - 3), center + dir * (r + 3), Color(Palette.EDGE, 0.45), 1.0)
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

# Orbs circle the core; the wall is a ring of segments, one for each strike it can still take.
func _draw_helpers(center: Vector2, core: float) -> void:
	var effects: Dictionary = bastion.kit().get("effects", {})
	var spin: float = 0.0 if reduced_motion else bastion.clock() * 0.08
	if effects.get("orbs", 0) > 0:
		for i in range(3):
			var at := center + Vector2.from_angle(spin + TAU * i / 3.0) * (core + 24)
			draw_circle(at, 4.0, Palette.TEAL)
			draw_arc(at, 6.0, 0, TAU, 16, Color(Palette.TEAL, 0.5), 1.0, true)
	var blocks: int = effects.get("wall", 0)
	if blocks > 0:
		var left: int = blocks - bastion.timers().get("wall", 0)
		for i in range(blocks):
			var from := -PI / 2 + TAU * i / blocks + 0.05
			var color: Color = Palette.SLATE if i >= left else Palette.EDGE
			draw_arc(center, core + 18, from, from + TAU / blocks - 0.1, 12, color, 3.0, true)

# Elites and bosses differ by size and by one or two rings, not only colour.
func _draw_enemy(at: Vector2, enemy: Dictionary) -> void:
	var radius: float = ENEMY_SIZE[enemy.kind] * unit
	var tint: Color = KIND_TINT.get(enemy.kind, Color.WHITE)
	Lit.halo(self, at + Vector2(0, radius * 0.5), radius * 1.1, Color.BLACK, 0.2) # Contact shadow.
	Shapes.draw(self, "enemy.wraith", at, radius, 0, enemy.angle + PI, tint)
	if enemy.kind != "normal":
		draw_arc(at, radius + 3, 0, TAU, 32, Palette.VIOLET, 2.0, true)
	if enemy.kind == "boss" or Bastion.KINDS[enemy.kind].get("boss", false):
		draw_arc(at, radius + 8, 0, TAU, 32, Palette.AMBER, 2.0, true)
	if Bastion.KINDS[enemy.kind].has("guard"): # A carapace: a thick plate ring.
		draw_arc(at, radius + 3, 0, TAU, 32, Palette.STONE_LIGHT, 4.0, true)
	if enemy.kind == "brood": # A brood carrier: two small rings, its young.
		draw_arc(at + Vector2(-radius * 0.4, 0), radius * 0.3, 0, TAU, 16, Palette.AMBER, 1.5, true)
		draw_arc(at + Vector2(radius * 0.4, 0), radius * 0.3, 0, TAU, 16, Palette.AMBER, 1.5, true)
	if enemy.kind == "ray": # A ray: a beam toward the core.
		draw_line(at, at - Vector2.from_angle(enemy.angle) * 60.0, Color(Palette.AMBER, 0.6), 1.5, true)
	if enemy.kind == "vampire": # A vampire: a red core ring.
		draw_arc(at, radius * 0.5, 0, TAU, 16, Palette.AMBER, 2.5, true)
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
