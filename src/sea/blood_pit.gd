class_name BloodPit
extends Node3D
## The pit Odysseus digs among the dead, "a cubit this way and that"
## (Odyssey 11.25), and what goes into it: milk and honey, wine, water,
## barley, and the dark blood they come for. It stands on a low swell of
## ground of its own, so it can be sunk without cutting the island's.
##
## [codeblock]
## var pit := BloodPit.new()
## add_child(pit)
## pit.build(isle.material)
## pit.dig(0.5)                         # half dug
## pit.pour(BloodPit.WINE, 0.3)
## pit.blood = 1.0                      # brimming
## [/codeblock]

## Half the pit's side, and how high the swell stands at its lip (m).
const HALF := 0.4
const SWELL := 0.34
## Its floor when it is dug (m over the ground the swell lies on).
const FLOOR := 0.03
## How far out the swell runs (m).
const REACH := 3.4
const MILK := Color(0.60, 0.545, 0.41)
const WINE := Color(0.13, 0.012, 0.035)
const WATER := Color(0.055, 0.05, 0.05)
const BLOOD := Color(0.17, 0.006, 0.008)

## How deep it is dug: 0 not at all, 1 a cubit.
var dug: float = -1.0
## How full of blood it is, 0 to 1.
var blood: float = 0.0:
	set(v):
		blood = clampf(v, 0.0, 1.0)
		if _light != null:
			_light.light_color = COLD.lerp(Color(0.86, 0.50, 0.46), 0.5 * smoothstep(0.0, 0.5, blood))
		if blood > 0.0:
			_show_liquid(BLOOD, 0.18 + 0.72 * blood)
			_steam.emitting = blood > 0.05
		elif _liquid != null and _liquid.visible and _is_blood:
			_liquid.visible = false
			_steam.emitting = false

var _ground: Material
var _earth: MeshInstance3D
var _liquid: MeshInstance3D
var _liquid_mat: ShaderMaterial
var _steam: CPUParticles3D
var _grain: MultiMeshInstance3D
var _is_blood: bool = false
var _clods: CPUParticles3D
var _strewn: MultiMeshInstance3D
var _soil: StandardMaterial3D
## What little light the place has gathers over the pit: hands at work there
## must be seen.
var _light: OmniLight3D
const COLD := Color(0.62, 0.74, 0.82)


## Raises the swell, drawn with the island's own [param ground]; not dug.
func build(ground: Material) -> void:
	name = "BloodPit"
	_ground = ground
	_soil = _earth_stuff()
	_light = OmniLight3D.new()
	_light.light_color = COLD
	_light.light_energy = 0.85
	_light.light_specular = 0.15
	_light.omni_range = 5.5
	_light.position.y = 2.7
	add_child(_light)
	_earth = MeshInstance3D.new()
	add_child(_earth)
	_liquid_mat = ShaderMaterial.new()
	_liquid_mat.shader = Mats.shader("pit_liquid.gdshader")
	_liquid_mat.set_shader_parameter("half_side", HALF)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * HALF * 2.0
	plane.material = _liquid_mat
	_liquid = MeshInstance3D.new()
	_liquid.mesh = plane
	_liquid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_liquid.visible = false
	add_child(_liquid)
	_steam = CPUParticles3D.new()
	var puff := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Impact.soft_texture()
	m.albedo_color = Color(0.42, 0.33, 0.32, 1.0)
	puff.material = m
	_steam.mesh = puff
	_steam.amount = 5 if Game.lite else 10
	_steam.lifetime = 2.6
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_steam.emission_box_extents = Vector3(HALF * 0.6, 0.02, HALF * 0.6)
	_steam.direction = Vector3.UP
	_steam.spread = 15.0
	_steam.gravity = Vector3.ZERO
	_steam.initial_velocity_min = 0.15
	_steam.initial_velocity_max = 0.35
	_steam.scale_amount_min = 0.35
	_steam.scale_amount_max = 0.7
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color(1, 1, 1, 0.07))
	_steam.color_ramp = fade
	_steam.position.y = SWELL
	_steam.emitting = false
	add_child(_steam)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cone := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector3(cos(a) * REACH, -0.1, sin(a) * REACH))
		pts.append(Vector3(cos(a) * 1.1, SWELL - 0.02, sin(a) * 1.1))
	cone.points = pts
	shape.shape = cone
	body.add_child(shape)
	add_child(body)
	dig(0.0)


## Digs it to [param share] of its depth: the hole sinks and the earth
## thrown out of it rises round the lip.
func dig(share: float) -> void:
	share = clampf(share, 0.0, 1.0)
	if is_equal_approx(share, dug):
		return
	dug = share
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var below := Vector3(0.0, -4.0, 0.0)
	# The swell of turf, from the lip of the pit out and down into the plain;
	# whole over the place while he has not begun.
	var out := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := lerpf(_square(a) * 1.02 if share > 0.0 else 0.0, REACH, v * v)
		return Vector3(cos(a) * r, _turf(r), sin(a) * r)
	Sculpt.grid(gb, &"island", 40, 9, out, Color.WHITE, true, below)
	if share > 0.0:
		# The raw earth: floor, wall and lip, and the spoil thrown up round it.
		var floor_y := lerpf(SWELL - 0.01, FLOOR, share)
		var rows: Array = [[0.0, floor_y], [0.55, floor_y], [0.93, floor_y + 0.012], [1.0, lerpf(floor_y, SWELL, 0.55)], [1.03, SWELL + 0.025]]
		var hole := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var k := v * 4.0
			var i := mini(int(k), 3)
			var r: float = lerpf(float(rows[i][0]), float(rows[i + 1][0]), k - i) * _square(a)
			var rough := Sculpt.noise(floorf(u * 40.0) * 1.7, floorf(k) * 3.1) - 0.5
			return Vector3(cos(a) * r, lerpf(float(rows[i][1]), float(rows[i + 1][1]), k - i) + 0.012 * rough * share, sin(a) * r)
		var heap := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := _square(a) * 1.03 + v * _thrown(a, share)
			return Vector3(cos(a) * r, _heap(a, r, share), sin(a) * r)
		var photo := _soil.albedo_texture != null
		var wet := func(u: float, v: float) -> Color:
			return (Color(0.44, 0.40, 0.37) if photo else Color(0.16, 0.125, 0.10)).darkened(0.45 * Sculpt.noise(floorf(u * 40.0) + 3.0, floorf(v * 4.0) + 9.0))
		# (Fresh from below it is dark; it dries paler and greyer the farther out it lies.)
		var tone := func(u: float, v: float) -> Color:
			var dug_up := Color(0.54, 0.51, 0.49).lerp(Color(0.50, 0.53, 0.52), v) if photo else Color(0.24, 0.20, 0.165)
			return dug_up.darkened(0.4 * Sculpt.noise(u * 61.0 + 3.0, v * 9.0 + 9.0))
		Sculpt.grid(gb, &"earth", 40, 4, hole, wet, true, below)
		Sculpt.grid(gb, &"earth", 64, 9, heap, tone, true, below)
	var mats := Mats.all().duplicate()
	mats[&"island"] = _ground
	mats[&"earth"] = _soil
	_earth.mesh = gb.build_mesh(mats)
	_strew(share)


## The turf's height at [param r] metres from the middle.
static func _turf(r: float) -> float:
	return lerpf(SWELL + 0.02, -0.07, smoothstep(0.05, 1.0, (r - 0.9) / (REACH - 0.9)))


## How far from the lip the spoil has been thrown on the side [param a] when
## [param share] of it is dug: in tongues, and farthest to his either hand.
static func _thrown(a: float, share: float) -> float:
	var tongues := 0.5 + 0.22 * sin(a * 3.0 + 1.3) + 0.16 * sin(a * 7.0 + 0.4) + 0.12 * sin(a * 13.0 + 2.1)
	return (0.16 + 0.26 * tongues + 0.34 * cos(a) * cos(a)) * (0.35 + 0.65 * share)


## The height of the spoil on the side [param a], [param r] metres from the
## middle: heaped near the lip, lumpy, and gone under the grass at its edge.
static func _heap(a: float, r: float, share: float) -> float:
	var lip := _square(a) * 1.03
	var o := clampf((r - lip) / _thrown(a, share), 0.0, 1.0)
	var lumps := Sculpt.noise(cos(a) * r * 9.0 + 40.0, sin(a) * r * 9.0 + 40.0)
	var high := (0.05 + 0.09 * lumps + 0.05 * cos(a) * cos(a)) * share
	return _turf(r) + high * smoothstep(0.0, 0.3, o) * (1.0 - smoothstep(0.35, 0.95, o)) + 0.005 - 0.05 * smoothstep(0.8, 1.0, o)


## Clods lie strewn over the spoil and out on the grass round it, more of them
## the deeper it is dug.
func _strew(share: float) -> void:
	if _strewn == null:
		var lump := SphereMesh.new()
		lump.radius = 0.5
		lump.height = 0.8
		lump.radial_segments = 6
		lump.rings = 3
		lump.material = _soil
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = lump
		many.instance_count = 90 if Game.lite else 220
		_strewn = MultiMeshInstance3D.new()
		_strewn.multimesh = many
		_strewn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_strewn)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1125
	var all := _strewn.multimesh
	for i in all.instance_count:
		var a := rng.randf() * TAU
		var far := rng.randf()
		var r := _square(a) * 1.06 + _thrown(a, 1.0) * (0.15 + 1.35 * far * far + 0.35 * far)
		var big := lerpf(0.045, 0.012, far) * rng.randf_range(0.5, 1.5)
		var turned := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
		var ground := maxf(_turf(r), _heap(a, r, share))
		all.set_instance_transform(i, Transform3D(turned.scaled(Vector3(1.0, rng.randf_range(0.6, 0.9), rng.randf_range(0.7, 1.2)) * big),
			Vector3(cos(a) * r, ground + big * 0.12, sin(a) * r)))
		var shade := rng.randf_range(0.32, 0.6) * (1.0 if _soil.albedo_texture != null else 0.42)
		all.set_instance_color(i, Color(shade, shade * 0.95, shade * 0.92))
	all.visible_instance_count = int(all.instance_count * smoothstep(0.0, 0.9, share))


## Turned earth, quite matt: the photographed set laid from three sides, or
## plain colour where photographs are not used.
static func _earth_stuff() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.05
	if Mats.photo_wanted():
		m.albedo_texture = load("res://assets/polyhaven/earth/albedo.jpg")
		m.normal_enabled = true
		m.normal_scale = 1.3
		m.normal_texture = load("res://assets/polyhaven/earth/normal.jpg")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.9
	return m


## A thrust of the blade: clods thrown up out of the pit to its [param side]
## (-1 or 1).
func toss(side: float) -> void:
	if _clods == null:
		_clods = CPUParticles3D.new()
		var lump := SphereMesh.new()
		lump.radius = 0.02
		lump.height = 0.03
		lump.radial_segments = 6
		lump.rings = 3
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.17, 0.12, 0.085)
		m.roughness = 1.0
		lump.material = m
		_clods.mesh = lump
		_clods.amount = 14 if Game.lite else 26
		_clods.one_shot = true
		_clods.explosiveness = 0.88
		_clods.lifetime = 0.62
		_clods.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_clods.emission_sphere_radius = 0.09
		_clods.spread = 26.0
		_clods.initial_velocity_min = 1.2
		_clods.initial_velocity_max = 2.7
		_clods.scale_amount_min = 0.3
		_clods.scale_amount_max = 1.5
		_clods.angular_velocity_max = 400.0
		_clods.angle_max = 360.0
		_clods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clods.emitting = false
		add_child(_clods)
	_clods.position = Vector3(0.12 * side, lerpf(SWELL, FLOOR, maxf(dug, 0.0)) + 0.04, 0.1)
	_clods.direction = Vector3(0.55 * side, 1.0, -0.1)
	_clods.restart()


## The distance to the pit's square side in the direction [param a].
static func _square(a: float) -> float:
	return minf(HALF / maxf(maxf(absf(cos(a)), absf(sin(a))), 0.01), HALF * 1.28)


## Pours [param stuff] (one of the colours here) to [param level] of the depth.
func pour(stuff: Color, level: float) -> void:
	_show_liquid(stuff, level)


func _show_liquid(stuff: Color, level: float) -> void:
	_is_blood = stuff == BLOOD
	_liquid.visible = true
	_liquid.position.y = lerpf(FLOOR + 0.02, SWELL - 0.02, clampf(level, 0.0, 1.0))
	_liquid_mat.set_shader_parameter("stuff", stuff)
	# Blood keeps a little of its own colour where no light falls.
	_liquid_mat.set_shader_parameter("glow", Color(0.115, 0.005, 0.005) if _is_blood else Color.BLACK)


## Something runs into it at [param at] (world), [param much] of it (0 to 1):
## the rings go out from there.
func stir(at: Vector3, much: float) -> void:
	var here := to_local(at)
	_liquid_mat.set_shader_parameter("poured", Vector3(here.x, here.z, much))


## White barley scattered over it ([param share] of the handful).
func sow(share: float) -> void:
	if _grain == null:
		var corn := SphereMesh.new()
		corn.radius = 0.007
		corn.height = 0.022
		corn.radial_segments = 5
		corn.rings = 3
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.80, 0.64)
		corn.material = m
		var xf: Array[Transform3D] = []
		var rng := RandomNumberGenerator.new()
		rng.seed = 1128
		for i in 160:
			var a := rng.randf() * TAU
			var r := 0.75 * sqrt(rng.randf())
			var on := maxf(absf(cos(a) * r), absf(sin(a) * r)) < HALF
			var h := (SWELL + 0.02) if on else (SWELL + 0.05 + 0.04 * rng.randf())
			xf.append(Transform3D(Basis(Vector3(rng.randf(), rng.randf(), rng.randf()).normalized(), rng.randf() * TAU),
				Vector3(cos(a) * r, h - (0.05 if on else 0.0), sin(a) * r)))
		_grain = Props._multimesh(self, corn, xf, "Barley")
		_grain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grain.multimesh.visible_instance_count = int(clampf(share, 0.0, 1.0) * _grain.multimesh.instance_count)


## A place on the lip in the direction of [param from] (world), where one
## who drinks bends down.
func lip(from: Vector3, off: float = 0.75) -> Vector3:
	var d := from - global_position
	d.y = 0.0
	if d.length() < 0.01:
		d = Vector3.BACK
	return global_position + d.normalized() * off + Vector3(0.0, SWELL, 0.0)
