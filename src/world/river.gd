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

static var _normal_tex: Texture2D
static var _foam_tex: Texture2D


## Lays the river along [param points] (its middle, upstream first, the
## water level in y) with [param half_widths] metres to each bank.
func build(points: PackedVector3Array, half_widths: PackedFloat32Array) -> void:
	name = "River"
	mesh = build_mesh(points, half_widths)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/river.gdshader")
	mat.set_shader_parameter("normal_tex", normal_texture())
	mat.set_shader_parameter("foam_tex", foam_texture())
	mat.set_shader_parameter("uv_scale", Vector2(float(Data.tune("river.repeats_across", 3.0)), 1.0))
	mat.set_shader_parameter("flow_speed", float(Data.tune("river.flow_speed", 0.25)))
	mat.set_shader_parameter("flow_strength", float(Data.tune("river.flow_strength", 1.0)))
	mat.set_shader_parameter("foam_amount", float(Data.tune("river.foam", 1.6)))
	material_override = mat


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
