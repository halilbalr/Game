class_name Blood
extends RefCounted
## Blood effects: a spray where a blow lands and a pool where a man falls.
## Respects the "blood" option.

static var _spray_mesh: QuadMesh
static var _stump_mesh: SphereMesh
static var _pool_material: StandardMaterial3D
static var _pool_mesh: PlaneMesh


static func _ensure() -> void:
	if _spray_mesh != null:
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.albedo_color = Color(0.32, 0.01, 0.01)
	m.roughness = 0.35
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.6, Color(1, 1, 1, 0.9))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	m.albedo_texture = t
	_spray_mesh = QuadMesh.new()
	_spray_mesh.size = Vector2(0.07, 0.07)
	_spray_mesh.material = m

	_pool_material = StandardMaterial3D.new()
	_pool_material.albedo_color = Color(0.22, 0.008, 0.008, 0.92)
	_pool_material.roughness = 0.18
	_pool_material.metallic_specular = 0.7
	_pool_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pool_material.albedo_texture = t
	_pool_mesh = PlaneMesh.new()
	_pool_mesh.size = Vector2(1.0, 1.0)
	_pool_mesh.material = _pool_material


## The raw end where a head or arm was cut off (see Humanoid.sever).
static func stump_mesh() -> SphereMesh:
	if _stump_mesh == null:
		_stump_mesh = SphereMesh.new()
		_stump_mesh.radius = 0.052
		_stump_mesh.height = 0.05
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36, 0.03, 0.03)
		m.roughness = 0.35
		_stump_mesh.material = m
	return _stump_mesh


## Draws each blood effect once, out of sight just in front of [param eye],
## so its shaders are compiled behind the loading screen rather than at the
## first blow (a browser compiles a shader the first time it is drawn).
static func warm_up(parent: Node, eye: Camera3D) -> void:
	if not Game.settings.get("blood", true) or eye == null:
		return
	var at := eye.global_position - eye.global_basis.z * 1.5
	var drops := spray(parent, at, Vector3.UP, 0.1)
	var stump := MeshInstance3D.new()
	stump.mesh = stump_mesh()
	stump.scale = Vector3.ONE * 0.05
	parent.add_child(stump)
	stump.global_position = at
	fountain(stump, 0.1)
	free_after_cover([drops, stump])


## Frees [param nodes] (a warm-up) once the two frames the loading screen
## still covers have been drawn (see Game.start_mission), so the drops and
## sparks thrown to compile their shaders are never seen in front of the eye.
static func free_after_cover(nodes: Array) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	for i in 2:
		await tree.process_frame
	for n: Variant in nodes:
		if is_instance_valid(n):
			(n as Node).queue_free()


## Blood on [param mi], round [param at] (in its own space) and reaching
## [param reach] metres from there; 0 wipes it clean. Nothing with the
## "blood" option off.
static func stain(mi: MeshInstance3D, at: Vector3, reach: float) -> void:
	if mi == null or not Game.settings.get("blood", true):
		reach = 0.0
	if mi != null:
		Mats.set_own(mi, &"stain", Vector4(at.x, at.y, at.z, reach))


## A burst of blood at [param pos], thrown along [param dir].
static func spray(parent: Node, pos: Vector3, dir: Vector3, amount: float = 1.0) -> GPUParticles3D:
	if not Game.settings.get("blood", true):
		return null
	_ensure()
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	pm.spread = 38.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 4.6
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	pm.color = Color(0.9, 0.9, 0.9, 1.0)
	p.process_material = pm
	p.draw_pass_1 = _spray_mesh
	p.amount = int(18 * amount)
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.92
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(1.6).timeout.connect(p.queue_free)
	return p


## A pool that spreads on the ground under a body.
static func pool(parent: Node, pos: Vector3, size: float = 1.3) -> void:
	if Water.depth_at(pos) > float(Data.tune("water.splash_from", 0.08)):
		# In the river there is no pool: the stream takes it, as the sea does.
		if River.depth_at(pos) > 0.0:
			River.here.bleed(pos, size)
		return
	if not Game.settings.get("blood", true):
		return
	_ensure()
	var mi := MeshInstance3D.new()
	mi.mesh = _pool_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var y := pos.y
	# Lie on the terrain when over open ground; otherwise keep the given height.
	var ground := TroyLayout.height(pos.x, pos.z)
	if absf(ground - pos.y) < 0.6:
		y = ground
	mi.global_position = Vector3(pos.x, y + 0.045, pos.z)
	mi.rotation.y = randf() * TAU
	mi.scale = Vector3(0.15, 1.0, 0.15)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(size * randf_range(0.8, 1.2), 1.0, size * randf_range(0.7, 1.1)), 5.0) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	mi.add_to_group(&"blood_pools")
	var pools := parent.get_tree().get_nodes_in_group(&"blood_pools")
	if pools.size() > 60:
		pools[0].queue_free()


## Blood pumping from a wound for [param seconds] (a severed neck or arm):
## spurts thrown out along the wound's +Y, following it as the body falls.
static func fountain(wound: Node3D, seconds: float = 1.2) -> void:
	if not Game.settings.get("blood", true) or not wound.is_inside_tree():
		return
	_ensure()
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 22.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 3.4
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	pm.color = Color(0.9, 0.9, 0.9, 1.0)
	p.process_material = pm
	p.draw_pass_1 = _spray_mesh
	p.amount = 48
	p.lifetime = 0.8
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wound.add_child(p)
	p.emitting = true
	# Bound to the emitter's own methods, so a wound gone first (a body
	# cleared away) takes these with it rather than leaving them to call a
	# freed node.
	var tree := wound.get_tree()
	tree.create_timer(seconds).timeout.connect(p.set.bind(&"emitting", false))
	tree.create_timer(seconds + 1.0).timeout.connect(p.queue_free)
