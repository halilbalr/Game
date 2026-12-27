class_name River
extends MeshInstance3D
## A river that flows: a ribbon of water laid along a course, drawn by
## river.gdshader. The mesh and the flowing surface follow Waterways by
## Kasper Arnklit Frandsen (MIT License, see THIRD_PARTY.md); where
## Waterways bakes its flow and foam maps in the editor, here they are worked
## out from the course itself and carried in each vertex's colour.
##
## [codeblock]
## var course := River.scamander_course()
## var river := River.new()
## river.build(course["points"], course["half_widths"])
## add_child(river)
## [/codeblock]

## Strips across the river: enough for the flow to be faster in the middle
## and the foam to gather at the banks.
const ACROSS := 8
## Metres of river per unit of UV along it (the pattern's repeat).
const METRES_PER_V := 12.0

## How far the crest of a wave leans over its foot, metres for each metre of
## height.
const LEAN := 0.8
## How many times over that is worked out backward.
const LEAN_STEPS := 4

## The most stains of blood the water carries at once (river.gdshader).
const STAINS := 8

## The river that runs through the world now, or null: what men wade in.
static var here: River

## How far the water stands above its own level (m): the Scamander in flood.
## See [method widen].
var rise: float = 0.0:
	set(v):
		rise = v
		position.y = v
## How wild the water is, 0 (as it always runs) to 1: foam, mud and speed.
var fury: float = 0.0:
	set(v):
		fury = v
		_say("fury", v)
## A wave coming down the river: where its crest is (z), how high it stands
## (m, 0 for none), and how far it reaches behind and before (m).
var bore := Vector4(0.0, 0.0, 7.0, 2.4):
	set(v):
		bore = v
		_say("bore", v)
var _course: PackedVector3Array
var _mat: ShaderMaterial
## Blood in the water: x, z, radius, strength; it goes with the stream.
var _stains: Array[Vector4] = []
## What it carries: node -> how it lies to the water (m above its level).
var _afloat: Dictionary = {}

static var _normal_tex: Texture2D
static var _foam_tex: Texture2D


## Lays the river along [param points] (its middle, upstream first, the
## water level in y) with [param half_widths] metres to each bank.
func build(points: PackedVector3Array, half_widths: PackedFloat32Array) -> void:
	name = "River"
	_course = points
	mesh = build_mesh(points, half_widths)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/river.gdshader")
	mat.set_shader_parameter("normal_tex", normal_texture())
	mat.set_shader_parameter("foam_tex", foam_texture())
	mat.set_shader_parameter("uv_scale", Vector2(float(Data.tune("river.repeats_across", 3.0)), 1.0))
	mat.set_shader_parameter("lean", LEAN)
	mat.set_shader_parameter("flow_speed", float(Data.tune("river.flow_speed", 0.25)))
	mat.set_shader_parameter("flow_strength", float(Data.tune("river.flow_strength", 1.0)))
	mat.set_shader_parameter("foam_amount", float(Data.tune("river.foam", 1.6)))
	material_override = mat
	_mat = mat
	set_process(false)


## Makes a quiet, clear stream of it: less foam than the Scamander's, greener
## water, and [param outfall] the heights between which it is lost in the sea
## it runs into (gone, whole).
func still(foam: float, outfall: Vector2) -> void:
	_say(&"foam_amount", foam)
	_say(&"near_color", Color(0.33, 0.43, 0.30))
	_say(&"far_color", Color(0.10, 0.23, 0.20))
	_say(&"clarity", 2.4)
	_say(&"outfall", outfall)


func _enter_tree() -> void:
	here = self


func _exit_tree() -> void:
	if here == self:
		here = null


func _say(what: StringName, value: Variant) -> void:
	if _mat != null:
		_mat.set_shader_parameter(what, value)


## Lays the river wide enough to spread over its banks when it rises by up to
## [param metres], with a finer mesh between [param z0] and [param z1] (south
## first) for a wave to run down, finest where the machine can afford it. What
## is wider than the water now lies hidden under the banks.
func widen(metres: float, z0: float, z1: float) -> void:
	var points := PackedVector3Array()
	var widths := PackedFloat32Array()
	var z := _course[0].z
	var fine := 1.0 if Game.lite else 0.5
	while z >= _course[-1].z:
		var at := Vector3(TroyLayout.scamander_x(z), level_at(z) - rise, z)
		points.append(at)
		widths.append(wet_half_width(at.x, z, at.y + metres))
		z -= fine if z <= z0 and z > z1 else 3.0
	mesh = build_mesh(points, widths)


## The river as it always was: no flood, no wave, no blood.
func calm() -> void:
	rise = 0.0
	fury = 0.0
	bore = Vector4(0.0, 0.0, 7.0, 2.4)
	_stains.clear()
	_afloat.clear()
	_show_stains()


## How fast it runs (m/s): faster in its anger.
func drift() -> float:
	return float(Data.tune("river.drift", 0.55)) * (1.0 + 2.6 * fury)


## Takes [param thing] (a dead man, a shield, a branch) down the stream from
## where it floats now, riding the flood and the waves.
func bear(thing: Node3D) -> void:
	_afloat[thing] = thing.global_position.y - level_at(thing.global_position.z) - wave_at(thing.global_position.z)
	set_process(true)


## Height of the water at [param z], the flood counted and the wave not.
func level_at(z: float) -> float:
	var first := _course[0].z
	var step := first - _course[1].z
	var i := clampf((first - z) / step, 0.0, _course.size() - 1.001)
	var k := int(i)
	return lerpf(_course[k].y, _course[k + 1].y, i - k) + rise


## How high the wave stands at [param z] (m; the shader's own shape).
func wave_at(z: float) -> float:
	# The crest leans forward: what stands at z has come from a little above it.
	var d := z - bore.x
	var from := d
	for i in LEAN_STEPS:
		var k := from / (bore.z if from > 0.0 else bore.w)
		from = d + LEAN * bore.y * exp(-4.0 * k * k)
	var at := from / (bore.z if from > 0.0 else bore.w)
	return bore.y * exp(-at * at)


## Where the wave breaks, at [param x] across the river: on top of its crest,
## as far forward as that leans (river.gdshader's lean).
func crest_at(x: float) -> Vector3:
	return Vector3(x, level_at(bore.x) + bore.y, bore.x - bore.y * LEAN)


## How deep the water is over [param p], a point on the ground (m): 0 on dry
## land, away from the river, or where no river is.
static func depth_at(p: Vector3) -> float:
	if here == null or p.z > here._course[0].z or p.z < here._course[-1].z:
		return 0.0
	if absf(p.x - TroyLayout.scamander_x(p.z)) > TroyLayout.SCAMANDER_HALF_WIDTH * 2.0:
		return 0.0
	return maxf(here.level_at(p.z) + here.wave_at(p.z) - p.y, 0.0)


## Which way the water runs at [param z]: level, one metre long.
static func downstream(z: float) -> Vector3:
	return Vector3(TroyLayout.scamander_x(z - 1.0) - TroyLayout.scamander_x(z + 1.0), 0.0, -2.0).normalized()


## Blood in the water at [param at], spreading as the stream takes it.
func bleed(at: Vector3, amount: float = 1.0) -> void:
	if _stains.size() >= STAINS:
		_stains.pop_front()
	_stains.append(Vector4(at.x, at.z, 0.5 * amount, 1.0))
	_show_stains()
	set_process(true)


func _process(delta: float) -> void:
	var speed := drift()
	var fades: float = Data.tune("river.blood_seconds", 26.0)
	for i in range(_stains.size() - 1, -1, -1):
		var s := _stains[i]
		var go := downstream(s.y) * speed * delta
		s.x += go.x
		s.y += go.z
		s.z += (0.45 + 1.1 * s.w * s.w) * delta * 0.5
		s.w -= delta / fades
		if s.w <= 0.0:
			_stains.remove_at(i)
		else:
			_stains[i] = s
	_show_stains()
	for thing: Variant in _afloat.keys():
		if not is_instance_valid(thing):
			_afloat.erase(thing)
			continue
		var node := thing as Node3D
		var at := node.global_position + downstream(node.global_position.z) * speed * delta
		if at.z < _course[-1].z + 4.0:
			_afloat.erase(thing)
			continue
		at.y = level_at(at.z) + wave_at(at.z) + float(_afloat[thing]) + 0.03 * sin(Time.get_ticks_msec() * 0.0017 + at.x)
		node.global_position = at
	if _stains.is_empty() and _afloat.is_empty():
		set_process(false)


func _show_stains() -> void:
	var all: Array[Vector4] = _stains.duplicate()
	all.resize(STAINS)
	_say("stains", all)
	_say("stain_count", _stains.size())


## The river's mesh: [constant ACROSS] strips wide, a row of vertices at
## each of [param points], with tangents for the normal map. COLOR carries
## the flow (see [method flow_at]).
static func build_mesh(points: PackedVector3Array, half_widths: PackedFloat32Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var count := points.size()
	for i in count:
		if i > 0:
			along += Vector2(points[i].x, points[i].z).distance_to(Vector2(points[i - 1].x, points[i - 1].z))
		# Waterways' smoothing: the heading from the points either side.
		var ahead := points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]
		var right := ahead.cross(Vector3.UP)
		right.y = 0.0
		right = right.normalized()
		var drop := 0.0
		if i > 0:
			drop = (points[i - 1].y - points[i].y) / maxf(points[i - 1].distance_to(points[i]), 0.01)
		for w in ACROSS + 1:
			var u := float(w) / ACROSS
			st.set_color(flow_at(u, drop, half_widths[i], along))
			st.set_uv(Vector2(u, along / METRES_PER_V))
			st.set_normal(Vector3.UP)
			st.add_vertex(points[i] + right * half_widths[i] * (2.0 * u - 1.0))
	for i in count - 1:
		var row := i * (ACROSS + 1)
		var next := row + ACROSS + 1
		for w in ACROSS:
			st.add_index(row + w)
			st.add_index(next + w)
			st.add_index(row + w + 1)
			st.add_index(row + w + 1)
			st.add_index(next + w)
			st.add_index(next + w + 1)
	st.generate_tangents()
	return st.commit()


## The flow at [param u] across the river (0 one bank, 1 the other) where
## the water falls [param drop] metres per metre and spreads
## [param half_width] to each bank: r, g its direction and speed in UV
## space (0.5 still, g rising downstream), b the foam it brings, a a phase
## offset, drifting with the distance [param along] downstream, so the
## pattern does not pulse in step all along.
static func flow_at(u: float, drop: float, half_width: float, along: float) -> Color:
	var side := absf(2.0 * u - 1.0)
	# Fastest in the middle, held back at the banks; quicker where it falls.
	var speed := clampf((0.35 + 0.65 * (1.0 - side * side)) * (1.0 + drop * float(Data.tune("river.fall_speedup", 60.0))), 0.0, 1.0)
	# Foam: in the shallows at the banks, and where the channel narrows and
	# the water is pressed through faster.
	var narrow := clampf((float(Data.tune("river.wide", 10.0)) - half_width) / 8.0, 0.0, 1.0)
	var foam := clampf(smoothstep(0.7, 1.0, side) * 0.85 + narrow * 0.4 * (1.0 - side) + drop * 20.0, 0.0, 1.0)
	# A slow swell [param along] the river (metres downstream), never a jump
	# from one row to the next, which would show as a seam across the water.
	var phase := 0.5 + 0.5 * sin(TAU * along / float(Data.tune("river.phase_length", 240.0)))
	return Color(0.5, 0.5 + 0.5 * speed, foam, phase)


## The Scamander across the walkable plain, upstream (south) first: its
## middle at water level and the half width the water spreads to.
static func scamander_course() -> Dictionary:
	var z0: float = Data.tune("river.scamander_from", 520.0)
	var z1: float = Data.tune("river.scamander_to", -256.0)
	var step: float = Data.tune("river.step", 3.0)
	var depth: float = Data.tune("river.depth", 1.3)
	var freeboard: float = Data.tune("river.freeboard", 0.35)
	var points := PackedVector3Array()
	var half_widths := PackedFloat32Array()
	var level := INF
	var z := z0
	while z >= z1:
		var x := TroyLayout.scamander_x(z)
		var bed := TroyLayout.height(x, z)
		var bank := minf(TroyLayout.height(x - TroyLayout.SCAMANDER_HALF_WIDTH - 6.0, z),
			TroyLayout.height(x + TroyLayout.SCAMANDER_HALF_WIDTH + 6.0, z))
		# Never higher than upstream: a river runs down to the sea.
		level = minf(level, minf(bed + depth, bank - freeboard))
		points.append(Vector3(x, level, z))
		half_widths.append(wet_half_width(x, z, level))
		z -= step
	return {"points": points, "half_widths": half_widths}


## How far out from [param x] at [param z] the ground stays below
## [param level], on the wider side, plus a margin tucked under the bank.
static func wet_half_width(x: float, z: float, level: float) -> float:
	var widest := 0.0
	for s: float in [-1.0, 1.0]:
		var d := 0.0
		while d < TroyLayout.SCAMANDER_HALF_WIDTH * 2.0 and TroyLayout.height(x + s * d, z) < level:
			d += 0.5
		widest = maxf(widest, d)
	return maxf(widest, 1.0) + float(Data.tune("river.margin", 1.5))


## The ripples the flow carries: a seamless noise normal map, made once.
static func normal_texture() -> Texture2D:
	if _normal_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.02
		n.fractal_octaves = 4
		var tex := NoiseTexture2D.new()
		tex.width = 256
		tex.height = 256
		tex.seamless = true
		tex.as_normal_map = true
		tex.bump_strength = 6.0
		tex.noise = n
		_normal_tex = tex
	return _normal_tex


## The foam's grain: seamless fractal noise, as Waterways' foam channel, made once.
static func foam_texture() -> Texture2D:
	if _foam_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.045
		n.fractal_octaves = 5
		var tex := NoiseTexture2D.new()
		tex.width = 256
		tex.height = 256
		tex.seamless = true
		tex.noise = n
		_foam_tex = tex
	return _foam_tex
