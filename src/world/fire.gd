class_name Fire
extends Node3D
## A flame with its light: torch, brazier, hearth or burning house.
## [member size] is the flame's rough radius in metres.

static var _flame_mesh: QuadMesh
static var _smoke_mesh: QuadMesh
static var _noise_phase := 0.0

var size: float = 0.25
var light: OmniLight3D
var _flames: GPUParticles3D
var _smoke: GPUParticles3D
var _base_energy: float = 1.0
var _phase: float = 0.0
var _lit: bool = true
var _strength: float = 1.0
## How far (m/s² for each m/s) the wind of its own going lays a carried flame
## back, how fast it answers (1/s), and the speed (m/s) that counts for most.
const LEAN := 0.35
const LEAN_QUICK := 9.0
const LEAN_MOST := 7.0
## How many times its first breadth a puff of smoke has at the end.
const SMOKE_WIDENS := 2.8
var _carried: bool = false
var _was: Vector3 = Vector3.INF
var _goes: Vector3 = Vector3.ZERO


## A puff of smoke or dust: soft at the edge and billowed within (white, the shape in
## the alpha).
static func puff_texture() -> ImageTexture:
	const SIDE := 96
	var noise := FastNoiseLite.new()
	noise.seed = 61
	noise.frequency = 0.034
	noise.fractal_octaves = 4
	var img := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var r := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(SIDE, SIDE) * 0.5) / (SIDE * 0.5)
			var billow := 0.5 + 0.5 * noise.get_noise_2d(x, y)
			var a := smoothstep(0.0, 0.55, (1.0 - r) * 1.15 - (1.0 - billow) * 0.55)
			img.set_pixel(x, y, Color(1, 1, 1, a * (0.55 + 0.45 * billow) * smoothstep(1.0, 0.8, r)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _ensure_meshes() -> void:
	if _flame_mesh != null:
		return
	var noise := FastNoiseLite.new()
	noise.seed = 24
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var img := noise.get_seamless_image(96, 96)
	img.generate_mipmaps()
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://assets/shaders/flame.gdshader")
	fm.set_shader_parameter("noise_tex", ImageTexture.create_from_image(img))
	_flame_mesh = QuadMesh.new()
	# Taller than wide, and standing on the point it burns from.
	_flame_mesh.size = Vector2(0.95, 1.35)
	_flame_mesh.center_offset = Vector3(0.0, 0.42, 0.0)
	_flame_mesh.material = fm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = puff_texture()
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	_smoke_mesh = QuadMesh.new()
	_smoke_mesh.material = sm


func _init(flame_size: float = 0.25, with_smoke: bool = false, shadows: bool = false) -> void:
	size = flame_size
	_ensure_meshes()
	_noise_phase += 1.7
	_phase = _noise_phase

	_flames = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = size * 0.45
	pm.direction = Vector3.UP
	pm.spread = 14.0
	# A great fire throws its tongues up; a torch's stand on the wick, one in
	# another, or they are leaves in the air above it.
	var great := smoothstep(0.25, 0.5, size)
	pm.initial_velocity_min = lerpf(size * 2.5, 1.2 * sqrt(size * 4.0), great)
	pm.initial_velocity_max = lerpf(size * 6.0, 2.2 * sqrt(size * 4.0), great)
	pm.gravity = Vector3(0.0, lerpf(1.2, 2.2, great), 0.0)
	pm.scale_min = size * lerpf(2.0, 1.5, great)
	pm.scale_max = size * lerpf(3.4, 2.6, great)
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.55))
	sc.add_point(Vector2(0.25, 1.0))
	sc.add_point(Vector2(1.0, 0.1))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.55, 0.0))
	ramp.set_color(1, Color(0.5, 0.06, 0.0, 0.0))
	ramp.add_point(0.12, Color(1.0, 0.78, 0.32, 0.9))
	ramp.add_point(0.5, Color(1.0, 0.38, 0.06, 0.65))
	ramp.add_point(0.8, Color(0.75, 0.14, 0.02, 0.3))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	pm.turbulence_enabled = size > 0.6
	pm.turbulence_noise_strength = 0.6
	_flames.process_material = pm
	_flames.draw_pass_1 = _flame_mesh
	_flames.amount = clampi(int(10 + size * 26.0), 10, 90)
	_flames.lifetime = lerpf(0.5, 0.55 + size * 0.5, great)
	_flames.preprocess = 1.0
	_flames.randomness = 0.4
	_flames.visibility_aabb = AABB(Vector3(-size * 3.0, -size, -size * 3.0), Vector3(size * 6.0, size * 10.0 + 3.0, size * 6.0))
	_flames.visibility_range_end = 60.0 + size * 160.0
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flames)

	if with_smoke:
		_smoke = GPUParticles3D.new()
		var sp := ParticleProcessMaterial.new()
		sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		sp.emission_sphere_radius = size * 0.6
		sp.direction = Vector3(0.25, 1.0, 0.1)
		sp.spread = 12.0
		# From a lamp a thin thread that is soon gone, from a house a column.
		var much := minf(size, 1.0)
		sp.initial_velocity_min = 0.7 + 0.9 * much
		sp.initial_velocity_max = 1.3 + 1.9 * much
		sp.gravity = Vector3(0.5, 0.6, 0.2)
		sp.scale_min = 0.2 + size * 2.0
		sp.scale_max = 0.4 + size * 3.8
		# No two puffs are turned alike, and each turns as it goes.
		sp.angle_min = -180.0
		sp.angle_max = 180.0
		sp.angular_velocity_min = -14.0
		sp.angular_velocity_max = 14.0
		var ssc := Curve.new()
		# It widens as it goes up, puff into puff: far off, small ones stand
		# as dots on the sky.
		ssc.max_value = SMOKE_WIDENS
		ssc.add_point(Vector2(0.0, 0.5))
		ssc.add_point(Vector2(1.0, SMOKE_WIDENS))
		var ssct := CurveTexture.new()
		ssct.curve = ssc
		sp.scale_curve = ssct
		var sramp := Gradient.new()
		sramp.set_color(0, Color(0.25, 0.14, 0.08, 0.0))
		sramp.set_color(1, Color(0.05, 0.05, 0.05, 0.0))
		var thick := lerpf(0.4, 1.0, smoothstep(0.05, 0.6, size))
		sramp.add_point(0.15, Color(0.15, 0.11, 0.085, 0.36 * thick))
		sramp.add_point(0.6, Color(0.075, 0.068, 0.062, 0.2 * thick))
		var srt := GradientTexture1D.new()
		srt.gradient = sramp
		sp.color_ramp = srt
		_smoke.process_material = sp
		_smoke.draw_pass_1 = _smoke_mesh
		_smoke.amount = clampi(int(24 + size * 12.0), 24, 60)
		_smoke.lifetime = 2.6 + 3.2 * much + 0.2 * size
		_smoke.preprocess = 3.0
		_smoke.position = Vector3(0.0, size * 1.6, 0.0)
		_smoke.visibility_aabb = AABB(Vector3(-size * 8.0, -size, -size * 8.0), Vector3(size * 16.0 + 8.0, size * 14.0 + 22.0, size * 16.0 + 8.0))
		_smoke.visibility_range_end = 450.0
		_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_smoke)

	light = OmniLight3D.new()
	# Paler than the flame itself, or skin by firelight goes the colour of brick.
	light.light_color = Color(1.0, 0.75, 0.5)
	_base_energy = 1.4 + size * 4.5
	light.light_energy = _base_energy
	light.omni_range = 7.0 + size * 22.0
	light.omni_attenuation = 1.3
	light.position = Vector3(0.0, size * 1.2 + 0.1, 0.0)
	light.shadow_enabled = shadows
	light.shadow_bias = 0.08
	light.distance_fade_enabled = true
	light.distance_fade_begin = 70.0 + size * 120.0
	light.distance_fade_length = 30.0
	light.light_volumetric_fog_energy = 1.4
	add_child(light)
	if Game.lite:
		# Fewer sparks, and lamps that fade out sooner.
		_flames.amount = maxi(9, _flames.amount / 2)
		_flames.visibility_range_end = minf(_flames.visibility_range_end, 55.0 + size * 60.0)
		light.shadow_enabled = false
		light.distance_fade_begin = 42.0 + size * 30.0
		light.distance_fade_length = 12.0
		if _smoke != null:
			_smoke.amount = maxi(12, _smoke.amount * 2 / 3)


## Makes it the flame of something that is carried: it stays on what burns,
## stands up however that is held, and leans back as it is run with. (A flame
## that stands still leaves its tongues in the air behind it when it is moved.)
func carry() -> void:
	_carried = true
	_flames.local_coords = true
	# Tongues that stand on the wood, one in another, not sparks that leave it.
	var pm := _flames.process_material as ParticleProcessMaterial
	pm.spread = 10.0
	pm.scale_min = size * 2.6
	pm.scale_max = size * 4.4
	_flames.amount = 9 if Game.lite else 16
	_flames.lifetime = 0.5
	# Its light falls on him who holds it from a hand's breadth away: as much
	# as before four metres off, and his clothes are not burnt out white.
	light.omni_attenuation = 0.6
	give(0.45)


func _lean(delta: float) -> void:
	var by := get_parent() as Node3D
	global_basis = Basis.from_scale(by.global_basis.get_scale() if by != null else Vector3.ONE)
	if _was != Vector3.INF and delta > 0.0:
		_goes = _goes.lerp(((global_position - _was) / delta).limit_length(LEAN_MOST), 1.0 - exp(-LEAN_QUICK * delta))
	_was = global_position
	(_flames.process_material as ParticleProcessMaterial).gravity = Vector3(0.0, 1.2, 0.0) - _goes * LEAN


## Gives [param times] the light it had.
func give(times: float) -> void:
	_base_energy *= times
	light.light_energy = _base_energy


## How high it burns, from out (0) to all it has (1).
func burn(k: float) -> void:
	if (k > 0.01) != _lit:
		set_lit(k > 0.01)
	_flames.amount_ratio = clampf(k, 0.05, 1.0)
	if _smoke != null:
		_smoke.amount_ratio = clampf(k, 0.05, 1.0)
	_strength = k


## Lets it burn over all of a thing rather than in one place: [param radius]
## metres to each side and [param high] up and down, with [param more] times
## the flames. They stay on what burns, tongue beside tongue.
func spread(radius: float, high: float, more: float = 1.0) -> void:
	_cling(Vector3(radius, high, radius), size * 1.7, size * 3.4, int(_flames.amount * more))


## Sets fire to [param tree] (a mesh of [method Props.tree_mesh]) from
## [param after] seconds on: it runs through the crown in [param takes]
## seconds, the leaves go black and thin, and smoke stands over it.
func take_tree(tree: MeshInstance3D, after: float = 0.0, takes: float = 3.0) -> void:
	var box := tree.mesh.get_aabb()
	var by := tree.scale.x
	var wide := maxf(box.size.x, box.size.z) * by
	global_position = tree.global_position + Vector3(0, (box.position.y + box.size.y * 0.52) * by, 0)
	_cling(Vector3(box.size.x * 0.3, box.size.y * 0.24, box.size.z * 0.3) * by, wide * 0.17, wide * 0.42, 56 if Game.lite else 110)
	light.position = Vector3(0, 0, 0)
	light.omni_range = wide * 3.0
	if _smoke != null:
		var sp := _smoke.process_material as ParticleProcessMaterial
		sp.emission_sphere_radius = wide * 0.3
		sp.scale_min = wide * 0.7
		sp.scale_max = wide * 1.2
		_smoke.amount = 26 if Game.lite else 54
		_smoke.position = Vector3(0, box.size.y * 0.3 * by, 0)
	var leaves := Props.leaf_material().duplicate() as ShaderMaterial
	tree.set_surface_override_material(tree.mesh.get_surface_count() - 1, leaves)
	_flames.amount_ratio = 0.0
	if _smoke != null:
		_smoke.amount_ratio = 0.0
	_base_energy = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_flames, "amount_ratio", 1.0, takes).set_delay(after)
	if _smoke != null:
		tw.tween_property(_smoke, "amount_ratio", 1.0, takes).set_delay(after)
	tw.tween_property(self, "_base_energy", 7.0, takes).set_delay(after)
	tw.tween_method(func(k: float) -> void: leaves.set_shader_parameter("scorch", k), 0.0, 1.0, takes * 2.2).set_delay(after + takes * 0.3)


## Flames that keep to the box of [param half] sides about the fire, from
## [param small] to [param large] metres, [param count] of them; and embers
## going up from it.
func _cling(half: Vector3, small: float, large: float, count: int) -> void:
	var pm := _flames.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = half
	pm.spread = 30.0
	pm.initial_velocity_min = 0.1 * large
	pm.initial_velocity_max = 0.35 * large
	pm.gravity = Vector3(0.0, 0.35 * large, 0.0)
	pm.scale_min = small
	pm.scale_max = large
	pm.turbulence_enabled = false
	var grows := Curve.new()
	grows.add_point(Vector2(0.0, 0.35))
	grows.add_point(Vector2(0.3, 1.0))
	grows.add_point(Vector2(0.75, 0.9))
	grows.add_point(Vector2(1.0, 0.45))
	var tex := CurveTexture.new()
	tex.curve = grows
	pm.scale_curve = tex
	_flames.amount = maxi(count, 4)
	_flames.lifetime = 0.8 + 0.12 * large
	_flames.visibility_aabb = AABB(-half, half * 2.0).grow(large * 2.0)
	_flames.visibility_range_end = maxf(_flames.visibility_range_end, 160.0)
	_flames.add_child(_embers(half, large))


static func _embers(half: Vector3, large: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = half
	pm.direction = Vector3.UP
	pm.spread = 26.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4 + 0.8 * large
	pm.gravity = Vector3(0.5, 0.7, 0.2)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.4
	pm.turbulence_noise_scale = 4.0
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	pm.color_ramp = Impact.ember_ramp()
	p.process_material = pm
	p.draw_pass_1 = Impact.ember_mesh()
	p.amount = 10 if Game.lite else 26
	p.lifetime = 2.6
	p.preprocess = 0.4
	p.visibility_aabb = AABB(-half, half * 2.0).grow(9.0)
	p.visibility_range_end = 70.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _process(delta: float) -> void:
	if not _lit:
		return
	if _carried:
		_lean(delta)
	var t := Time.get_ticks_msec() * 0.001 + _phase
	var f := 0.82 + 0.12 * sin(t * 11.0) + 0.08 * sin(t * 23.7 + 1.3) + 0.06 * sin(t * 5.3 + 2.1)
	light.light_energy = _base_energy * f * _strength


## Lights or douses the flame.
func set_lit(on: bool) -> void:
	_lit = on
	_flames.emitting = on
	if _smoke != null:
		_smoke.emitting = on
	light.visible = on
