extends Control
## Pure polygon geometry, no raster assets. A living guardian breathes, and wears and
## gives off its element (guardian_element.gd).
## A beaten one is still, and Reduced motion holds a single frame. A thumbnail is
## a small still figure with no hall behind it and nothing in the air.
## The roster increases silhouette height/mass monotonically at a shared scale.
const P = preload("res://art/palette.gd")
const Roster = preload("res://content/guardian_roster.gd")
const Element = preload("res://art/guardian_element.gd")
const Organic = preload("res://art/organic.gd")
const Lit = preload("res://art/lit.gd")
const Shapes = preload("res://art/shapes.gd")
const Hearthmark = preload("res://art/hearthmark.gd")
const Ground = preload("res://art/guardian_ground.gd")
const FRAME: float = 1.0 / 30.0
const STILL_TIME: float = 2.3 # The frame that Reduced motion holds.
const BREATH_SECONDS: float = 4.5
const BREATH: float = 0.012 # How much taller a full breath makes it; the feet stay.
static var _cache: Dictionary = {}
var guardian: int = 0
var defeated: bool = false
var injury: float = 0.0
var reduced_motion: bool = false:
	set(value):
		reduced_motion = value
		queue_redraw()
var clock: float = 0.0
var flash: float = 0.0 # 1 right after a hit, fades out. Reduced motion fades slower.
var _since_frame: float = 0.0
var _ground: Ground # Stays null in a thumbnail.
var thumbnail: bool = false

func _init(small: bool = false) -> void:
	thumbnail = small
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	if thumbnail:
		custom_minimum_size = Vector2(96, 96)
		set_process(false)
		return
	custom_minimum_size = Vector2(0, 160)
	_ground = Ground.new()
	add_child(_ground)
	_ground.show_hall(Element.accent(guardian), defeated)

func moving() -> bool:
	return not thumbnail and not reduced_motion and not defeated and is_visible_in_tree()

func _process(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - delta / (0.9 if reduced_motion else 0.45))
		queue_redraw()
	if not moving():
		return
	clock = fmod(clock + delta, 3600.0)
	_since_frame += delta
	if _since_frame >= FRAME:
		_since_frame = fmod(_since_frame, FRAME)
		queue_redraw()

func show_guardian(index: int, cleared: bool = false, damage: float = 0.0) -> void:
	if guardian == index and defeated == cleared and is_equal_approx(injury, damage):
		return
	if not cleared and index == guardian and damage > injury + 0.0001:
		flash = 1.0
	guardian = clampi(index, 0, Roster.COUNT-1)
	defeated = cleared
	injury = clampf(damage, 0, 1)
	if _ground != null:
		_ground.show_hall(Element.accent(guardian), defeated)
	queue_redraw()

# Each part is a convex polygon in a normalized, shared design space.
static func _part(parts: Array, points: Array, tone: int = 0) -> void:
	var path := PackedVector2Array()
	for point in points:
		path.append(Vector2(point[0], point[1]))
	parts.append({"points":path, "tone":tone})

static func _plate(parts: Array, x: float, y: float, w: float, h: float, tone: int = 0) -> void:
	_part(parts, [[x-w*0.5,y-h*0.28],[x-w*0.26,y-h*0.5],[x+w*0.3,y-h*0.5],[x+w*0.5,y-h*0.15],[x+w*0.38,y+h*0.5],[x-w*0.34,y+h*0.5]],tone)

static func _limb(parts: Array, a: Vector2, b: Vector2, width: float, tone: int = 0) -> void:
	var side := (b-a).normalized().orthogonal()*width*0.5
	_part(parts, [[a.x+side.x,a.y+side.y],[b.x+side.x,b.y+side.y],[b.x-side.x,b.y-side.y],[a.x-side.x,a.y-side.y]],tone)

static func geometry(index: int) -> Array:
	if _cache.has(index):
		return _cache[index]
	var info := Roster.entry(index)
	var parts: Array = []
	var family: int = info.family
	var rank: int = info.rank
	var growth: float = info.presence
	var span := 0.48 + growth * 0.42
	var height := 0.48 + growth * 0.42
	var crown := -height
	var foot := 0.8
	var body_width := 0.30 + growth * 0.25
	# The neck/spine connects the elevated head to the central body on every form.
	_limb(parts,Vector2(0,0.08),Vector2(0,crown+0.18),0.12+growth*0.07,0)
	# Family silhouette, with six structural evolutions rather than colour swaps.
	match family:
		0, 6, 14: # Standing sentinel, foundry golem, monolithic titan.
			for side in [-1,1]:
				_limb(parts, Vector2(side*0.14,0.17),Vector2(side*0.22,foot),0.16+growth*0.06,1)
				_plate(parts,side*0.23,foot-0.03,0.28,0.13,0)
				_plate(parts,side*(body_width*0.65+0.12),-0.15,0.25+growth*0.13,0.32,1)
				_limb(parts,Vector2(side*body_width*0.75,-0.12),Vector2(side*span,0.4),0.17+growth*0.11,0)
			_plate(parts,0,-0.03,body_width*1.65,0.7+growth*0.15,0)
			_plate(parts,0,-0.13,body_width*0.85,0.45,2 if family==6 else 1)
			_plate(parts,0,crown+0.16,0.3+growth*0.1,0.26,1)
			if family==0:
				_limb(parts,Vector2(span,0.05),Vector2(span,0.72),0.06,1)
				_plate(parts,span,0.05,0.32,0.22,1)
			if family==14:
				for side in [-1,1]:
					_part(parts,[[side*0.2,-0.4],[side*span,-0.6],[side*(span+0.07),-0.17],[side*0.32,-0.15]],1)
		1, 8, 11: # Scarab, eight-legged weaver, fortress-backed crawler.
			var legs := 4 if family==8 else 3
			for side in [-1,1]:
				for leg in range(legs):
					var y := -0.23+leg*0.19
					var knee := Vector2(side*span,y+0.02)
					_limb(parts,Vector2(side*0.2,y),knee,0.055+growth*0.025,1)
					_limb(parts,knee,Vector2(side*(span-0.09),y+0.31),0.045,0)
			_plate(parts,0,0.08,body_width*2.0,0.9,0)
			_plate(parts,0,-0.05,body_width*1.2,0.68,1)
			_plate(parts,0,crown+0.16,0.32,0.3,0)
			if family==11:
				for tower in range(3+rank):
					var x := (tower-(2+rank)*0.5)*0.1
					_plate(parts,x,-0.39,0.08,0.35,1)
			if family==1:
				for side in [-1,1]:
					_part(parts,[[side*0.06,crown+0.08],[side*0.26,crown-0.02],[side*0.20,crown+0.29]],1)
		2, 13: # Horizontal wyrm and many-finned leviathan.
			var segments := 6+rank
			for segment in range(segments):
				var t := float(segment)/(segments-1)
				var x := lerpf(-span,span,t)
				var y := 0.26-sin(t*PI)*0.25
				_plate(parts,x,y,0.3,0.33+growth*0.15,segment%2)
				_part(parts,[[x-0.08,y-0.12],[x+0.04,crown+0.1+t*0.15],[x+0.12,y-0.09]],1)
				if family==13:
					_part(parts,[[x-0.1,y+0.07],[x+0.18,y+0.15],[x+0.08,0.7]],0)
			_plate(parts,span-0.06,0.12,0.4,0.36,0)
		3, 12: # Two very different wing profiles.
			for side in [-1,1]:
				if family==3:
					_part(parts,[[0,-0.22],[side*span,crown],[side*(span+0.05),0.13],[side*0.32,0.56],[0,0.3]],0)
					_part(parts,[[side*0.09,-0.1],[side*span,crown+0.1],[side*0.4,0.3]],1)
				else:
					_part(parts,[[0,-0.05],[side*0.43,crown+0.2],[side*span,crown],[side*0.71,0.37],[side*0.35,0.19],[side*0.18,0.51]],0)
					_part(parts,[[side*0.12,-0.02],[side*span,crown],[side*0.41,0.05]],1)
			_plate(parts,0,0.05,0.26,0.85,1)
			_plate(parts,0,-0.35,0.25,0.24,0)
		4, 9: # Antlered warden vs. low-slung battering ram.
			for side in [-1,1]:
				_limb(parts,Vector2(side*0.19,0.12),Vector2(side*0.27,foot),0.10 if family==4 else 0.18,1)
				_limb(parts,Vector2(side*0.11,-0.25),Vector2(side*span,crown+0.08),0.055+growth*0.03,1)
				for tine in range(2+rank):
					var t := float(tine+1)/(3+rank)
					var at := Vector2(side*lerpf(0.11,span,t),lerpf(-0.25,crown+0.08,t))
					_part(parts,[[at.x,at.y],[at.x+side*0.13,at.y-0.14],[at.x+side*0.06,at.y+0.07]],1)
			_plate(parts,0,0.08,body_width*1.65,0.6,0)
			_plate(parts,0,-0.23,0.3 if family==4 else 0.56,0.42,1)
		5, 7: # Coiled guardian vs. a visibly multiplying hydra.
			for coil in range(4+rank):
				var y := 0.65-coil*0.1
				_plate(parts,sin(coil*1.5)*0.12,y,0.7-coil*0.025,0.2,coil%2)
			var heads := 1 if family==5 else 2+rank
			for head in range(heads):
				var x := (head-(heads-1)*0.5)*0.18
				_limb(parts,Vector2(0,0.25),Vector2(x,crown+0.2),0.09,1)
				_plate(parts,x,crown+0.16,0.2,0.24,0)
		10: # Mantis: blade arms, high abdomen, splayed legs.
			for side in [-1,1]:
				_limb(parts,Vector2(side*0.1,0.1),Vector2(side*0.45,foot),0.06,1)
				_limb(parts,Vector2(side*0.11,-0.25),Vector2(side*span,-0.5),0.08,0)
				_part(parts,[[side*span,-0.5],[side*(span+0.1),0.18],[side*(span-0.1),0.47]],1)
			_plate(parts,0,0.11,0.3,0.78,0)
			_plate(parts,0,crown+0.14,0.38,0.28,1)
	# A solid helmet brow grounds the progressively larger crown plates.
	_limb(parts,Vector2(-0.065-rank*0.065,crown+0.15),Vector2(0.065+rank*0.065,crown+0.15),0.055,1)
	# Every rank gains a different dorsal armour configuration.
	for plate in range(rank+1):
		var x := (plate-rank*0.5)*0.13
		_part(parts,[[x-0.07,crown+0.16],[x,crown-0.06-growth*0.08],[x+0.07,crown+0.16]],1)
	# A small lit core/eye identifies the living target, not decorative UI chrome.
	_plate(parts,0,crown+0.17,0.13+growth*0.04,0.055,2)
	# Shared framing makes each later guardian physically larger on screen.
	var bounds := Rect2(parts[0].points[0],Vector2.ZERO)
	for part in parts:
		for point in part.points:
			bounds = bounds.expand(point)
	var target := Vector2(0.85+growth*1.05,0.85+growth*1.05)
	for part in parts:
		for point in range(part.points.size()):
			part.points[point] = ((part.points[point]-bounds.position)/bounds.size-Vector2(0.5,0.5))*target
	_cache[index] = parts
	return parts

static var _grown: Dictionary = {}

## Surface detail on one plate, placed from the guardian and plate numbers only: a bright rim on the edges that
## face the light, a seam across the plate, two rivets and a few scratches.
func _surface(points: PackedVector2Array, fill: Color, extent: float, seed: int) -> void:
	var count := points.size()
	if count < 3:
		return
	var middle := Vector2.ZERO
	for point in points:
		middle += point
	middle /= count
	var span := 0.0
	for point in points:
		span = maxf(span, point.distance_to(middle))
	if span < extent * 0.05:
		return
	for i in range(count):
		var a := points[i]
		var b := points[(i + 1) % count]
		var out := (b - a).orthogonal().normalized()
		if out.dot(middle - a) > 0.0:
			out = -out
		if out.dot(Vector2(-0.7, -0.7)) > 0.35:
			draw_line(a, b, fill.lightened(0.45) * Color(1, 1, 1, 0.7), 1.5, true)
	draw_line(points[0].lerp(middle, 0.15), points[count / 2].lerp(middle, 0.15), fill.darkened(0.4) * Color(1, 1, 1, 0.6), 1.0, true)
	if span > extent * 0.1:
		for k in range(2):
			draw_circle(points[k * 2 % count].lerp(middle, 0.4), maxf(extent * 0.011, 1.0), fill.lightened(0.3))
		for k in range(3):
			var at := middle + Vector2(Shapes.noise(seed, k * 2) - 0.5, Shapes.noise(seed, k * 2 + 1) - 0.5) * span
			var turn := TAU * Shapes.noise(seed, k + 9)
			draw_line(at, at + Vector2.from_angle(turn) * span * 0.18, fill.darkened(0.55) * Color(1, 1, 1, 0.55), 1.0, true)

## The parts as they are drawn: geometry() with its edges and corners grown over.
static func grown(index: int) -> Array:
	if not _grown.has(index):
		var result: Array = []
		for part in geometry(index):
			result.append({"points":Organic.sway(Organic.soften(part.points)),"tone":part.tone})
		_grown[index] = result
	return _grown[index]

func _motes(item: int, theme_kind: int, spots: PackedVector2Array, center: Vector2, extent: float, reach: float, accent: Color, time: float, front: bool) -> void:
	if item >= 0:
		Element.motes(self,item,spots,center,extent,accent,time,front)
	else:
		Element.theme_motes(self,theme_kind,Element.step_of(guardian),spots,center,extent,reach,accent,time,front)

const CRACK: Array[Vector2] = [Vector2(-0.15,-0.18),Vector2(-0.07,-0.09),Vector2(-0.09,0.0),Vector2(0.0,0.08),Vector2(0.04,0.18)]
const DEEP_CRACK: Array[Vector2] = [Vector2(0.04,0.18),Vector2(0.09,0.2),Vector2(0.12,0.27),Vector2(0.2,0.30)]

func _crack(path: Array[Vector2], center: Vector2, extent: float) -> void:
	var points := PackedVector2Array()
	for at in path:
		points.append(center+at*extent)
	draw_polyline(points,P.VOID,1.5,true)

func _draw() -> void:
	if flash > 0.0:
		# A warm wash over the hall while a hit lands.
		draw_rect(Rect2(Vector2.ZERO,size),Color(P.EMBER.r,P.EMBER.g,P.EMBER.b,0.28*flash))
	var extent := minf(size.x*0.40,size.y*0.44)
	var center := Vector2(size.x*0.5,size.y*0.51)
	var colors: Array[Color] = [P.STONE,P.STONE_LIGHT,P.EMBER]
	var item := Element.tier(guardian)
	var theme_kind := Element.theme(guardian)
	var accent := Element.accent(guardian)
	if defeated:
		colors = [P.NAVY,P.LOCKED,P.TEXT_DIM]
		accent = P.TEXT_DIM
	var still := reduced_motion or defeated or thumbnail
	var time := STILL_TIME if still else clock
	var breath := 0.0 if still else (0.5-0.5*cos(time*TAU/BREATH_SECONDS))*BREATH
	var parts := grown(guardian)
	var reach := (0.85+float(guardian)/(Roster.COUNT-1)*1.05)*0.5
	if thumbnail:
		# The roster's shared scale makes the early ones tiny, so a thumbnail fits its own outline.
		var bounds := Rect2(parts[0].points[0],Vector2.ZERO)
		for part in parts:
			for point in part.points:
				bounds = bounds.expand(point)
		extent = minf(size.x/bounds.size.x,size.y/bounds.size.y)*0.82
		center = size*0.5-bounds.get_center()*extent
	var spots := Element.anchors(guardian,parts)
	var feet := maxf(spots[5].y,spots[6].y)
	if not defeated and not thumbnail:
		_motes(item,theme_kind,spots,center,extent,reach,accent,time,false)
	# A soft ground shadow under the feet, pushed away from the light.
	var base := center+Vector2(0.0,feet*extent)
	for i in range(3):
		var t := float(i+1)/3.0
		var wide := extent*(0.62+reach*0.5)*(1.15-0.35*t)
		draw_set_transform(base+Vector2(extent*0.05,extent*0.02),0.0,Vector2(1.0,0.16))
		draw_circle(Vector2.ZERO,wide,Color(0.0,0.0,0.0,0.16*t))
		draw_set_transform(Vector2.ZERO)
	var part_index := 0
	for part in parts:
		var points := PackedVector2Array()
		for point in part.points:
			points.append(center+Vector2(point.x,feet+(point.y-feet)*(1.0+breath))*extent)
		var fill: Color = colors[part.tone]
		if part.tone == 2 and not defeated:
			# The core takes the element's colour and beats slowly.
			fill = accent.darkened(0.18*(0.5+0.5*sin(time*2.4)))
		if part.tone == 2 and not defeated:
			Lit.halo(self,points[0].lerp(points[points.size()/2],0.5),extent*0.35,accent,0.22)
		draw_polygon(points,Lit.tones(fill,Lit.shade(points)))
		if part.tone < 2:
			_surface(points,fill,extent,guardian*37+part_index)
			# Marked from the resting outline and stretched with the breath, so it is built once.
			draw_set_transform(center-Vector2(0.0,feet*breath*extent),0.0,Vector2(extent,extent*(1.0+breath)))
			Hearthmark.draw(self,PackedVector2Array(part.points),extent,Hearthmark.FORGED,fill)
			draw_set_transform(Vector2.ZERO)
		part_index += 1
		points.append(points[0])
		draw_polyline(points,P.TEXT_DIM if part.tone==1 else P.EDGE,1.0,true)
	var risen := PackedVector2Array()
	for spot in spots:
		risen.append(Vector2(spot.x,feet+(spot.y-feet)*(1.0+breath)))
	if item >= 0:
		Element.growths(self,item,risen,center,extent,accent,P.LOCKED)
	else:
		Element.theme_growths(self,theme_kind,Element.step_of(guardian),risen,center,extent,reach,accent,P.LOCKED)
	if not defeated and not thumbnail:
		_motes(item,theme_kind,risen,center,extent,reach,accent,time,true)
	if injury > 0 and not defeated:
		# Persistent damage has static feedback, also under Reduced motion.
		_crack(CRACK,center,extent)
		if injury > 0.5:
			_crack(DEEP_CRACK,center,extent)
