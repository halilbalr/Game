class_name Erebus
extends Node3D
## The shore where the living do not come (Odyssey 10.508-515, 11.13-22): a
## black beach at the edge of Ocean, the groves of Persephone with their tall
## poplars and willows, a glade of pale asphodel, and beyond it the rock
## where the river of fire and the river of wailing fall together into
## Acheron. Everything lies under a mist that never lifts, with the
## thousands of the dead drifting in it.
##
## [codeblock]
## var land := Erebus.new()
## sea_world.add_child(land)
## land.raise(sea_world)
## land.gathered = 1.0           # the far dead all there
## land.press(glade, 0.6)        # and closing in
## [/codeblock]

const BEACH := Vector2(0.0, 148.0)
const GLADE := Vector2(0.0, 62.0)
const GLADE_R := 21.0
const GLADE_Y := 4.0
const ROCK := Vector2(0.0, 6.0)
## Where the two rivers meet, before the rock.
const MEETING := Vector2(1.0, 31.0)
## The way up from the shore to the glade.
const PATH := [Vector2(0.0, 148.0), Vector2(5.0, 128.0), Vector2(1.0, 109.0), Vector2(-5.0, 92.0), Vector2(0.0, 74.0)]
const FIRE := Color(1.0, 0.36, 0.10)
## The colours of the ground (island.gdshader).
const TINT := {
	"sand": Color(0.062, 0.066, 0.072), "wet_sand": Color(0.020, 0.023, 0.027), "rock": Color(0.135, 0.142, 0.150),
	"scrub": Color(0.092, 0.100, 0.088), "grass": Color(0.150, 0.155, 0.138), "photo_tone_amount": 0.96,
}
const STONE := {"tone": Color(0.125, 0.132, 0.140), "dust": Color(0.075, 0.082, 0.078), "dust_amount": 0.4}

var isle: Island
## The far dead: 0 none, 1 all of them.
var gathered: float = 0.0:
	set(v):
		gathered = clampf(v, 0.0, 1.0)
		if _multitude != null:
			_multitude.visible = gathered > 0.0
			_far.set_shader_parameter("gathered", gathered)
## The fire river's light.
var glow: OmniLight3D

var _multitude: MultiMeshInstance3D
var _far: ShaderMaterial
var _mist: Array[ShaderMaterial] = []
var _t: float = 0.0
var _glow_energy: float = 0.0


## The height of the ground at (x, z).
func ground(x: float, z: float) -> float:
	return isle.height(x, z)


## A point of the glade [param away] m from its middle in direction
## [param angle] (0 toward the shore, turning to the left as one faces it).
func round_glade(angle: float, away: float) -> Vector3:
	var x := GLADE.x + sin(angle) * away
	var z := GLADE.y + cos(angle) * away
	return Vector3(x, ground(x, z), z)


## Raises it all in [param world].
func raise(world: SeaWorld) -> void:
	name = "Erebus"
	isle = Island.new(Vector2(0.0, -12.0), Vector2(185.0, 176.0), 9.0, 19)
	isle.walked = true
	isle.clothed = false
	isle.coves = 0.7
	isle.ridges = 0.35
	isle.tint = TINT
	isle.hills.append([Vector2(-78.0, 40.0), 46.0, 13.0])
	isle.hills.append([Vector2(84.0, 58.0), 50.0, 15.0])
	isle.stacks.append([ROCK + Vector2(-11.5, 0.0), 11.0, 25.0])
	isle.stacks.append([ROCK + Vector2(11.0, -4.0), 13.0, 33.0])
	isle.stacks.append([ROCK + Vector2(27.0, 3.0), 7.0, 15.0])
	isle.stacks.append([Vector2(-64.0, 150.0), 6.0, 14.0])
	isle.stacks.append([Vector2(-73.0, 141.0), 4.0, 8.0])
	isle.stacks.append([Vector2(70.0, 158.0), 7.0, 19.0])
	isle.flats.append([BEACH, 17.0, 1.0])
	isle.flats.append([PATH[1], 11.0, 2.0])
	isle.flats.append([PATH[2], 10.0, 2.8])
	isle.flats.append([PATH[3], 10.0, 3.5])
	isle.flats.append([MEETING, 10.0, 3.5])
	isle.flats.append([GLADE, GLADE_R + 2.0, GLADE_Y])
	world.add_island(isle)
	_rivers()
	_groves()
	_stones()
	_asphodel()
	_lay_mist()
	_raise_multitude()


func _process(delta: float) -> void:
	_t += delta
	if glow != null:
		# Fire light is never still.
		glow.light_energy = _glow_energy * (0.86 + 0.09 * sin(_t * 7.3) + 0.05 * sin(_t * 17.1 + 1.0))


func _rng(salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 110 + salt
	return rng


## Metres from (x, z) to the way up from the shore.
static func off_path(at: Vector2) -> float:
	var best := INF
	for i in PATH.size() - 1:
		best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, PATH[i], PATH[i + 1])))
	return best


# ---- the two rivers ----

func _rivers() -> void:
	var y := 3.5
	# Pyriphlegethon, down the left of the cleft; Cocytus, down the right:
	# each falls in strands over the edge, and runs from its foot.
	var falling := {"drawn_out": 3.4, "speed": 1.5, "ragged": 0.42, "open_share": 0.62, "glow_energy": 3.2}
	for strand: Array in [[-6.4, 0.0, 1.5, 24.0], [-7.9, -0.5, 0.7, 21.0], [-4.9, -0.3, 0.8, 19.5]]:
		var x: float = strand[0]
		var z: float = strand[1]
		_ribbon(PackedVector3Array([Vector3(x - 0.3, strand[3], 9.0 + z), Vector3(x, float(strand[3]) - 1.6, 14.0 + z), Vector3(x + 0.2, 14.0, 17.0 + z),
			Vector3(x + 0.5, 8.0, 18.3 + z), Vector3(x + 0.7, y + 0.1, 19.6 + z)]), [0.6, 0.8, 1.0, 1.15, 1.35].map(func(w: float) -> float:
			return w * float(strand[2])), falling, 1.0)
	var fire := PackedVector3Array([Vector3(-6.2, y + 0.22, 19.0), Vector3(-5.0, y + 0.2, 21.4), Vector3(-3.4, y + 0.16, 24.6),
		Vector3(-1.4, y + 0.13, 27.8), Vector3(1.0, y + 0.12, 31.0)])
	_ribbon(fire, [2.2, 1.9, 1.7, 1.8, 1.7], {"ragged": 0.2}, 1.2)
	var cold := {"dark": Color(0.012, 0.017, 0.022), "glow": Color(0.36, 0.52, 0.62), "hot": Color(0.75, 0.86, 0.92), "glow_energy": 0.30,
		"open_share": 0.45, "speed": 0.8, "roughness": 0.08}
	var spilling := cold.duplicate()
	spilling.merge(falling, true)
	spilling["glow_energy"] = 0.42
	for strand: Array in [[9.2, 0.0, 1.3, 27.0], [7.6, -0.4, 0.7, 22.0]]:
		var x: float = strand[0]
		var z: float = strand[1]
		_ribbon(PackedVector3Array([Vector3(x + 0.3, strand[3], 5.0 + z), Vector3(x, float(strand[3]) - 1.8, 11.5 + z), Vector3(x - 0.2, 14.0, 16.0 + z),
			Vector3(x - 0.5, 8.0, 17.8 + z), Vector3(x - 0.7, y + 0.1, 19.2 + z)]), [0.6, 0.8, 1.0, 1.15, 1.35].map(func(w: float) -> float:
			return w * float(strand[2])), spilling, 1.0)
	var wail := PackedVector3Array([Vector3(8.6, y + 0.2, 18.8), Vector3(7.4, y + 0.18, 21.4), Vector3(5.6, y + 0.15, 25.0),
		Vector3(3.6, y + 0.12, 28.2), Vector3(1.0, y + 0.10, 31.0)])
	_ribbon(wail, [2.0, 1.9, 1.8, 1.9, 1.7], cold, 1.2)
	# Acheron: black, with the last of the fire going out in it.
	var course: Array[Vector2] = [MEETING, Vector2(-5.0, 33.5), Vector2(-13.0, 34.5), Vector2(-22.0, 38.0), Vector2(-30.0, 46.0),
		Vector2(-37.0, 57.0), Vector2(-46.0, 68.0), Vector2(-60.0, 78.0), Vector2(-78.0, 86.0)]
	var pts := PackedVector3Array()
	for p in course:
		var h := -INF
		for o: Vector2 in [Vector2.ZERO, Vector2(2.0, 0.0), Vector2(-2.0, 0.0), Vector2(0.0, 2.0), Vector2(0.0, -2.0)]:
			h = maxf(h, isle.drawn_height(p.x + o.x, p.y + o.y))
		pts.append(Vector3(p.x, h + 0.10, p.y))
	_ribbon(pts, [2.0, 2.2, 2.4, 2.4, 2.5, 2.6, 2.8, 3.0, 3.2], {"dark": Color(0.010, 0.012, 0.014), "glow": Color(0.95, 0.24, 0.05),
		"open_share": 0.16, "glow_energy": 1.0, "speed": 0.35, "roughness": 0.06}, 4.5)
	# Its light on the rock above, and on all that stands before it.
	var high := OmniLight3D.new()
	high.light_color = Color(1.0, 0.40, 0.13)
	high.light_energy = 12.0
	high.omni_range = 24.0
	high.shadow_enabled = false
	add_child(high)
	high.position = Vector3(-5.5, 17.0, 22.5)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.43, 0.15)
	_glow_energy = 13.0
	glow.light_energy = _glow_energy
	glow.omni_range = 40.0
	glow.omni_attenuation = 1.1
	glow.light_specular = 0.6
	glow.shadow_enabled = false
	add_child(glow)
	glow.position = Vector3(-4.0, y + 5.0, 23.5)
	# Sparks off the fall.
	var sparks := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.55, 0.2) if Game.lite else Color(4.0, 1.7, 0.5)
	q.material = m
	sparks.mesh = q
	sparks.amount = 24 if Game.lite else 70
	sparks.lifetime = 4.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(3.0, 1.0, 3.5)
	sparks.direction = Vector3(0.1, 1.0, 0.3)
	sparks.spread = 35.0
	sparks.gravity = Vector3(0.15, 0.5, 0.2)
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 2.4
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 1.2
	var dying := Gradient.new()
	dying.set_color(0, Color(1, 1, 1))
	dying.set_color(1, Color(0.15, 0.02, 0.0, 0.0))
	sparks.color_ramp = dying
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	sparks.position = Vector3(-4.0, y + 1.0, 22.0)


func _ribbon(points: PackedVector3Array, widths: Array, look: Dictionary, finer: float) -> void:
	# Rounded off between the points given.
	var fine := PackedVector3Array()
	var half := PackedFloat32Array()
	var n := points.size()
	for i in n - 1:
		for s in 4:
			var t := s / 4.0
			fine.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, n - 1)], t))
			half.append(lerpf(float(widths[i]), float(widths[i + 1]), t))
	fine.append(points[n - 1])
	half.append(float(widths[n - 1]))
	var mi := MeshInstance3D.new()
	mi.mesh = River.build_mesh(fine, half)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/deadwater.gdshader")
	m.set_shader_parameter("across", 3.0 * finer)
	for key: String in look:
		m.set_shader_parameter(key, look[key])
	mi.material_override = m
	add_child(mi)


# ---- the groves of Persephone ----

func _groves() -> void:
	var rng := _rng(1)
	var kinds := {"poplar": [] as Array[Transform3D], "willow": [] as Array[Transform3D]}
	var trunks: Array[Vector3] = []
	var plant := func(kind: String, at: Vector2, size: float) -> void:
		var h := isle.drawn_height(at.x, at.y)
		if h < 1.4:
			return
		var tall := rng.randf_range(0.92, 1.15)
		(kinds[kind] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * tall, size)),
			Vector3(at.x, h - 0.15, at.y)))
		trunks.append(Vector3(at.x, h, at.y))
	# An avenue of poplars from the shore to the glade.
	for i in PATH.size() - 1:
		var a: Vector2 = PATH[i]
		var b: Vector2 = PATH[i + 1]
		var side := (b - a).normalized().orthogonal()
		for s in 3:
			var on := a.lerp(b, (s + 0.5) / 3.0)
			for sgn: float in [-1.0, 1.0]:
				var at := on + side * sgn * rng.randf_range(6.5, 9.0) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				if at.distance_to(GLADE) > GLADE_R + 1.0 and at.y < 138.0:
					plant.call("poplar", at, rng.randf_range(1.25, 1.7))
	# The ring about the glade, open toward the shore and toward the rock.
	for i in 30:
		var a := TAU * i / 30.0 + rng.randf_range(-0.07, 0.07)
		var off := absf(wrapf(a, -PI, PI))
		if off < 0.32 or off > PI - 0.50:
			continue
		var r := GLADE_R + rng.randf_range(1.0, 6.5)
		var at := GLADE + Vector2(sin(a), cos(a)) * r
		plant.call("willow" if i % 4 == 1 else "poplar", at, rng.randf_range(1.1, 1.75))
	# And the wood beyond, as far as the mist lets one see.
	var tries := 60 if Game.lite else 125
	for i in tries:
		var at := Vector2(rng.randf_range(-105.0, 105.0), rng.randf_range(-50.0, 138.0))
		if at.distance_to(GLADE) < GLADE_R + 9.0 or off_path(at) < 10.0 or at.distance_to(ROCK) < 32.0 or \
				(absf(at.x) < 14.0 and at.y < GLADE.y and at.y > 0.0):
			continue
		plant.call("willow" if rng.randf() < 0.22 else "poplar", at, rng.randf_range(1.0, 1.9))
	for kind: String in kinds:
		var list: Array[Transform3D] = kinds[kind]
		# Two trees of each kind, so no two side by side are alike.
		for half in 2:
			var some: Array[Transform3D] = []
			for i in list.size():
				if i % 2 == half:
					some.append(list[i])
			if some.is_empty():
				continue
			var mmi := Props._multimesh(self, Props.tree_mesh(kind, 40 + half * 7 + kind.length()), some, "Grove_%s_%d" % [kind, half], 260.0)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Game.lite else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var body := StaticBody3D.new()
	add_child(body)
	for t in trunks:
		if Vector2(t.x, t.z).distance_to(GLADE) > GLADE_R + 14.0 and off_path(Vector2(t.x, t.z)) > 12.0:
			continue
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.4
		c.height = 4.0
		cs.shape = c
		body.add_child(cs)
		cs.position = t + Vector3(0.0, 2.0, 0.0)


func _stones() -> void:
	var rng := _rng(2)
	var big: Array[Transform3D] = []
	var add := func(at: Vector2, size: float) -> void:
		var h := isle.drawn_height(at.x, at.y)
		var grad := Vector2(isle.height(at.x + 1.5, at.y) - isle.height(at.x - 1.5, at.y), isle.height(at.x, at.y + 1.5) - isle.height(at.x, at.y - 1.5)) / 3.0
		big.append(Island.bed(at.x, h, at.y, grad, rng.randf() * TAU, size, rng.randf_range(0.7, 1.1)))
	# Drowned black rocks along the strand.
	for i in 46:
		var a := rng.randf_range(-0.55, 0.55)
		var at := Vector2(sin(a) * 178.0, -12.0 + cos(a) * rng.randf_range(160.0, 178.0))
		if at.distance_to(BEACH) > 15.0:
			add.call(at, rng.randf_range(1.6, 6.0))
	# About the foot of the rock, and a few in the wood.
	for i in 34:
		var a := rng.randf() * TAU
		var at := ROCK + Vector2(sin(a) * rng.randf_range(20.0, 30.0), cos(a) * rng.randf_range(12.0, 17.0))
		if at.distance_to(MEETING) > 9.0 and not (absf(at.x) < 11.0 and at.y > 14.0):
			add.call(at, rng.randf_range(2.0, 7.5))
	for i in 40:
		var at := Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(30.0, 135.0))
		if off_path(at) > 5.0 and at.distance_to(GLADE) > GLADE_R - 3.0:
			add.call(at, rng.randf_range(0.8, 3.2))
	if not (Scans.wanted() and Scans.scatter(self, "boulder", big, "Rocks", 220.0, not Game.lite, 0.0, STONE)):
		Clutter._scatter(self, Clutter.stone_mesh(), big, "Rocks", 220.0, not Game.lite, 0.0)


## Asphodel: the pale flower of the dead's meadow (Odyssey 11.539), a spike
## of small stars on a bare stem over grey blades.
func _asphodel() -> void:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var blade := Color(0.20, 0.225, 0.18)
	var petal := Color(0.80, 0.80, 0.77)
	for i in 9:
		var a := TAU * i / 9.0 + 0.7 * Sculpt.noise(i, 3.0)
		var h := 0.34 * (0.6 + 0.6 * Sculpt.noise(i, 5.0))
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-out.z, 0.0, out.x) * 0.014
		gb.tri_smooth(&"tint_2s", out * 0.03 - side, out * 0.03 + side, out * (0.05 + h * 0.6) + Vector3(0.0, h, 0.0),
			Vector3.UP, Vector3.UP, Vector3.UP, blade.darkened(0.5), blade.darkened(0.5), blade)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var foot := Vector3(cos(a), 0.0, sin(a)) * 0.07
		var tip := foot * 2.0 + Vector3(0.0, 0.62 + 0.2 * Sculpt.noise(i, 9.0), 0.0)
		var side := Vector3(0.007, 0.0, 0.007)
		gb.tri_smooth(&"tint_2s", foot - side, foot + side, tip, Vector3.UP, Vector3.UP, Vector3.UP, blade.darkened(0.3), blade.darkened(0.3), blade)
		for k in 5:
			var c := tip.lerp(foot, 0.085 * k)
			var r := 0.024 + 0.006 * k
			for turn in 2:
				var d := Vector3(cos(turn * 1.7 + k + a), 0.25, sin(turn * 1.7 + k + a)) * r
				gb.tri_smooth(&"tint_2s", c - d, c + d, c + Vector3(-d.z, r * 0.9, d.x), Vector3.UP, Vector3.UP, Vector3.UP,
					petal, petal, petal.darkened(0.12))
	var mesh := gb.build_mesh(Mats.all())
	var rng := _rng(3)
	var xf: Array[Transform3D] = []
	for i in (900 if Game.lite else 2600):
		var at := Vector2(rng.randf_range(-62.0, 62.0), rng.randf_range(20.0, 132.0))
		var thick := Island._fbm(at * 0.06, 41.0)
		var off := at.distance_to(GLADE)
		if thick < (0.44 if off < GLADE_R + 6.0 else 0.53) or off < 4.6 or off_path(at) < 2.2 or at.distance_to(MEETING) < 7.0:
			continue
		var h := isle.drawn_height(at.x, at.y)
		if h < 1.6:
			continue
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.45)), Vector3(at.x, h - 0.02, at.y)))
	Clutter._scatter(self, mesh, xf, "Asphodel", 42.0 if Game.lite else 70.0, false, 24.0)


# ---- the mist ----

static var _cloud: ImageTexture


static func _cloud_texture() -> ImageTexture:
	if _cloud == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.012
		noise.fractal_octaves = 4
		noise.seed = 11
		var img := noise.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_cloud = ImageTexture.create_from_image(img)
	return _cloud


func _lay_mist() -> void:
	var lo := Vector2(-84.0, 12.0)
	var hi := Vector2(84.0, 196.0)
	var step := 6.0
	var nx := int((hi.x - lo.x) / step)
	var nz := int((hi.y - lo.y) / step)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz + 1:
		for i in nx + 1:
			var x := lo.x + i * step
			var z := lo.y + j * step
			# The highest ground about, so no sheet cuts into a bank.
			var h := maxf(isle.height(x, z), 0.0)
			h = maxf(h, (isle.height(x + 2.0, z) + isle.height(x - 2.0, z) + isle.height(x, z + 2.0) + isle.height(x, z - 2.0)) * 0.25)
			var e := minf(minf(i, nx - i), minf(j, nz - j)) / 3.0
			st.set_color(Color(1, 1, 1, clampf(e, 0.0, 1.0) * (1.0 - smoothstep(8.0, 14.0, h))))
			st.add_vertex(Vector3(x, h, z))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			for k: int in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	var mesh := st.commit()
	var sheets: Array = [[0.25, 0.75], [0.6, 0.55], [1.05, 0.34]]
	if Game.lite:
		sheets = [[0.3, 0.8], [0.8, 0.45]]
	for i in sheets.size():
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/ground_mist.gdshader")
		m.set_shader_parameter("cloud", _cloud_texture())
		m.set_shader_parameter("layer", float(i))
		m.set_shader_parameter("thick", sheets[i][1])
		m.set_shader_parameter("clearing", Vector4(GLADE.x, GLADE.y, 1.6, 6.5))
		m.set_shader_parameter("clear_to", 0.0 if i == 0 else 0.1)
		m.set_shader_parameter("fire_at", Vector3(-4.0, 5.0, 24.0))
		m.set_shader_parameter("fire_reach", 26.0)
		m.set_shader_parameter("fire_color", FIRE * 0.8)
		m.render_priority = i - 3
		_mist.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.position.y = sheets[i][0]


# ---- the thousands ----

static var _far_body: ArrayMesh


## One of the far dead: a cloaked body, a head, arms half lifted.
static func far_body() -> ArrayMesh:
	if _far_body != null:
		return _far_body
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Sculpt.lathe(gb, &"tint", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.10, 0.12), Vector2(0.24, 0.5), Vector2(0.20, 0.95),
		Vector2(0.225, 1.25), Vector2(0.20, 1.40), Vector2(0.065, 1.48), Vector2(0.05, 1.54)]), 8, Color.WHITE, 0.62, 1)
	Sculpt.lathe(gb, &"tint", Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0.0, 1.50, -0.02)), PackedVector2Array([Vector2(0.0, 0.0),
		Vector2(0.075, 0.05), Vector2(0.095, 0.13), Vector2(0.07, 0.21), Vector2(0.0, 0.245)]), 7, Color.WHITE, 1.1, 1)
	for sx: float in [-1.0, 1.0]:
		Sculpt.lathe(gb, &"tint", Transform3D(Basis(Vector3.RIGHT, 2.3) * Basis(Vector3.BACK, sx * 0.25), Vector3(sx * 0.21, 1.36, 0.0)),
			PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.045, 0.28), Vector2(0.035, 0.52), Vector2(0.0, 0.66)]), 5, Color.WHITE, 1.0, 1)
	_far_body = gb.build_mesh(Mats.all())
	return _far_body


func _raise_multitude() -> void:
	var rng := _rng(4)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = far_body()
	var count := 110 if Game.lite else 320
	mm.instance_count = count
	var n := 0
	var guard := 0
	while n < count and guard < count * 20:
		guard += 1
		# Thickest toward the rock, whence they come; some along the wood on
		# either side of the way down.
		var at: Vector2
		if n % 3 != 2:
			var a := PI + rng.randfn(0.0, 0.95)
			at = GLADE + Vector2(sin(a), cos(a)) * rng.randf_range(17.0, 54.0)
		else:
			var i := rng.randi() % (PATH.size() - 1)
			var on: Vector2 = (PATH[i] as Vector2).lerp(PATH[i + 1], rng.randf())
			at = on + Vector2(rng.randf_range(13.0, 40.0) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-6.0, 6.0))
		var h := isle.height(at.x, at.y)
		if h < 1.2 or h > 13.0:
			continue
		var s := rng.randf_range(0.86, 1.14)
		mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(at.x, h + 0.05, at.y)))
		mm.set_instance_custom_data(n, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		n += 1
	mm.visible_instance_count = n
	_far = ShaderMaterial.new()
	_far.shader = load("res://assets/shaders/multitude.gdshader")
	_multitude = MultiMeshInstance3D.new()
	_multitude.name = "Multitude"
	_multitude.multimesh = mm
	_multitude.material_override = _far
	_multitude.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_multitude.custom_aabb = AABB(Vector3(-90.0, -2.0, -10.0), Vector3(180.0, 40.0, 210.0))
	_multitude.visible = false
	add_child(_multitude)


## The far dead press toward [param at], [param share] of the way there,
## and stop [param halt] m off.
func press(at: Vector3, share: float, halt: float = 9.0) -> void:
	_far.set_shader_parameter("toward", Vector2(at.x, at.z))
	_far.set_shader_parameter("press", clampf(share, 0.0, 1.0))
	_far.set_shader_parameter("halt", halt)


## How thickly the mist lies, as a share of the usual.
func thicken(k: float) -> void:
	var base: Array = [0.8, 0.45] if Game.lite else [0.75, 0.55, 0.34]
	for i in _mist.size():
		_mist[i].set_shader_parameter("thick", minf(float(base[i]) * k, 1.0))
