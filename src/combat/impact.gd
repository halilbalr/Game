class_name Impact
extends RefCounted
## What a blow or a fall throws into the air: sparks where bronze meets
## bronze (a blade on a shield, on stone), and a burst of dust where a body
## strikes the ground. Particles built in code, like [Blood].
##   Impact.sparks(battle, shield_point, toward_attacker)
##   Impact.dust(battle, feet, 1.0)
## In the river a fall throws up water instead (see [method splash]).

static var _spark_mesh: QuadMesh
## A soft round puff, white at its heart (for any billowing spray or dust).
static var _soft: GradientTexture2D
static var _dust_mesh: QuadMesh
static var _spark_ramp: GradientTexture1D
static var _dust_ramp: GradientTexture1D
static var _drop_mesh: QuadMesh
static var _drop_ramp: GradientTexture1D
static var _ring_mesh: QuadMesh
static var _ring_tex: ImageTexture
static var _sheet_mesh: QuadMesh
static var _grow: CurveTexture
static var _shrink: CurveTexture


## A handful of drops of all sizes, each longer than it is broad (white, the
## shape in the alpha). The same every time.
static func _spatter() -> ImageTexture:
	var wide := 48
	var high := 72
	var img := Image.create(wide, high, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 15:
		# Few great ones, many small.
		var r := lerpf(1.0, 5.2, pow(rng.randf(), 2.6))
		var long := r * rng.randf_range(1.5, 2.6)
		var at := Vector2(rng.randf_range(r + 1.0, wide - r - 1.0), rng.randf_range(long + 1.0, high - long - 1.0))
		for y in range(int(at.y - long), int(at.y + long) + 1):
			for x in range(int(at.x - r), int(at.x + r) + 1):
				var d := Vector2((x + 0.5 - at.x) / r, (y + 0.5 - at.y) / long).length()
				var a := clampf((1.0 - d) * 1.8, 0.0, 1.0)
				if a > 0.0:
					img.set_pixel(x, y, Color(1, 1, 1, maxf(img.get_pixel(x, y).a, a)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _ensure() -> void:
	if _spark_mesh != null:
		return
	var soft := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 32
	soft.height = 32
	_soft = soft
	# A spark: a hot point, drawn as light (it lights nothing else). A point,
	# not a streak along its flight: the sparks a man sees most fly at him,
	# and a streak seen end on is nothing.
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = soft
	sm.disable_receive_shadows = true
	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2(0.04, 0.04)
	_spark_mesh.material = sm
	var sg := Gradient.new()
	sg.set_color(0, Color(1.0, 0.97, 0.8, 1.0))
	sg.set_color(1, Color(0.9, 0.25, 0.04, 0.0))
	sg.add_point(0.35, Color(1.0, 0.72, 0.28, 1.0))
	_spark_ramp = GradientTexture1D.new()
	_spark_ramp.gradient = sg
	# Dust: soft, lit like the ground it rose from.
	var dm := StandardMaterial3D.new()
	# The sun shines through it: seen against a low sun it is gold, not the
	# colour of the sky behind the eye. (Shading by the vertex has no such term.)
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	dm.backlight_enabled = true
	dm.backlight = Color(0.55, 0.55, 0.55)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.billboard_keep_scale = true
	dm.vertex_color_use_as_albedo = true
	dm.albedo_texture = Fire.puff_texture()
	dm.disable_receive_shadows = true
	_dust_mesh = QuadMesh.new()
	_dust_mesh.size = Vector2(0.35, 0.35)
	_dust_mesh.material = dm
	var dg := Gradient.new()
	# Paler than the ground it rose from, as dust in the air is.
	dg.set_color(0, Color(0.86, 0.73, 0.54, 0.0))
	dg.set_color(1, Color(0.86, 0.73, 0.54, 0.0))
	dg.add_point(0.1, Color(0.88, 0.75, 0.56, 0.6))
	dg.add_point(0.5, Color(0.86, 0.73, 0.55, 0.32))
	_dust_ramp = GradientTexture1D.new()
	_dust_ramp.gradient = dg
	# Water thrown up: grey-white drops that fall back, lit as the day is. Each
	# quad is a handful of them, drawn out the way they fly; one that comes
	# right at the eye fades before it fills the view.
	var wm := dm.duplicate() as StandardMaterial3D
	wm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wm.albedo_texture = _spatter()
	wm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	wm.distance_fade_min_distance = 0.35
	wm.distance_fade_max_distance = 1.3
	_drop_mesh = QuadMesh.new()
	_drop_mesh.size = Vector2(0.17, 0.26)
	_drop_mesh.material = wm
	# And by the sheet, for what a crag throws up.
	var tm := wm.duplicate() as StandardMaterial3D
	tm.albedo_texture = Ship.thrown_water()
	tm.distance_fade_min_distance = 1.5
	tm.distance_fade_max_distance = 6.0
	_sheet_mesh = QuadMesh.new()
	_sheet_mesh.size = Vector2(1.0, 1.7)
	_sheet_mesh.material = tm
	var wg := Gradient.new()
	wg.set_color(0, Color(0.93, 0.96, 0.96, 0.85))
	wg.set_color(1, Color(0.8, 0.86, 0.86, 0.0))
	wg.add_point(0.55, Color(0.88, 0.92, 0.92, 0.6))
	_drop_ramp = GradientTexture1D.new()
	_drop_ramp.gradient = wg
	# And the ring that runs out from it over the water.
	# Three broken ripples, one within the other, soft on both sides: never
	# a hoop. (Drawn point by point, once.)
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var at := Vector2(x + 0.5, y + 0.5) / size * 2.0 - Vector2.ONE
			var r := at.length()
			var way := at.angle()
			var out := 0.0
			for k in 3:
				var here := 0.9 - 0.21 * k + 0.018 * sin(way * (3.0 + k) + 1.7 * k) + 0.012 * sin(way * 7.0 - k)
				var gaps := 0.5 + 0.5 * sin(way * (2.0 + k) + 2.4 * k) * sin(way * (5.0 - k) + k)
				out += exp(-pow((r - here) / 0.035, 2.0)) * gaps * (1.0 - 0.28 * k)
			out *= smoothstep(1.0, 0.94, r)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(out, 0.0, 1.0)))
	_ring_tex = ImageTexture.create_from_image(img)
	_ring_mesh = QuadMesh.new()
	_ring_mesh.orientation = PlaneMesh.FACE_Y
	_grow = CurveTexture.new()
	var gc := Curve.new()
	gc.add_point(Vector2(0.0, 0.35))
	gc.add_point(Vector2(1.0, 1.0))
	_grow.curve = gc
	_shrink = CurveTexture.new()
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.25))
	_shrink.curve = sc


## Sparks at [param pos], thrown back along [param dir] (toward the blow's
## source) and falling. [param amount] scales how many.
static func sparks(parent: Node, pos: Vector3, dir: Vector3, amount: float = 1.0) -> GPUParticles3D:
	if parent == null or not parent.is_inside_tree():
		return null
	_ensure()
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	pm.spread = 55.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 6.5
	pm.gravity = Vector3(0, -9.8, 0)
	pm.damping_min = 1.0
	pm.damping_max = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.scale_curve = _shrink
	pm.color_ramp = _spark_ramp
	p.process_material = pm
	p.draw_pass_1 = _spark_mesh
	p.amount = maxi(int(float(Data.tune("impact.sparks", 22)) * amount), 4)
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.95
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	return p


## A burst of dust at [param pos] (on the ground), as a body strikes it;
## [param amount] about 1 for a man falling.
static func dust(parent: Node, pos: Vector3, amount: float = 1.0) -> GPUParticles3D:
	if parent == null or not parent.is_inside_tree():
		return null
	if Water.depth_at(pos) > float(Data.tune("water.splash_from", 0.08)):
		return splash(parent, pos, amount)
	_ensure()
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.4 * amount
	pm.gravity = Vector3(0, 0.15, 0)
	pm.damping_min = 0.8
	pm.damping_max = 1.6
	pm.scale_min = 0.8 * amount
	pm.scale_max = 2.2 * amount
	pm.scale_curve = _grow
	pm.color_ramp = _dust_ramp
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	p.process_material = pm
	p.draw_pass_1 = _dust_mesh
	p.amount = maxi(int(float(Data.tune("impact.dust", 14)) * amount), 4)
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.9
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(2.6).timeout.connect(p.queue_free)
	return p


## The dust that hangs behind what is driven or dragged over dry ground: it
## rises from [param from] for as long as that goes, spreads and thins out.
static func road_dust(from: Node3D) -> GPUParticles3D:
	_ensure()
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.7, 0.08, 0.7)
	pm.direction = Vector3.UP
	pm.spread = 65.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0.25, 0.1, 0.0)
	pm.damping_min = 0.4
	pm.damping_max = 0.9
	pm.scale_min = 4.0
	pm.scale_max = 10.0
	pm.scale_curve = _grow
	pm.color = Color(1.0, 1.0, 1.0, 0.55)
	pm.color_ramp = _dust_ramp
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	p.process_material = pm
	p.draw_pass_1 = _dust_mesh
	p.amount = int(Data.tune("impact.road_dust", 110)) / (2 if Game.lite else 1)
	p.lifetime = 4.5
	p.randomness = 0.4
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-45, -5, -45), Vector3(90, 15, 90))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	from.add_child(p)
	return p


## Water thrown up where something meets the river at [param pos] (any point
## under or on it): drops, and a ring running out over the water.
## [param amount] is about 0.25 for a wading step and 1 for a man falling.
static func splash(parent: Node, pos: Vector3, amount: float = 1.0) -> GPUParticles3D:
	if parent == null or not parent.is_inside_tree():
		return null
	_ensure()
	var top := pos
	if River.here != null:
		top.y = maxf(River.here.level_at(pos.z) + River.here.wave_at(pos.z), pos.y)
	else:
		top.y = Water.surface_at(pos)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.albedo_texture = _ring_tex
	m.albedo_color = Color(0.86, 0.91, 0.92, minf(0.2 + 0.25 * amount, 0.55))
	m.disable_receive_shadows = true
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = top + Vector3(0, 0.03, 0)
	ring.scale = Vector3.ONE * (0.4 + 0.5 * amount)
	var goes := 0.9 + 0.7 * amount
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3.ONE * (1.5 + 3.2 * amount), goes).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "position", ring.position + (River.downstream(pos.z) * 0.5 * goes if River.here != null else Vector3.ZERO), goes)
	tw.tween_property(m, "albedo_color:a", 0.0, goes)
	tw.chain().tween_callback(ring.queue_free)
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 0.18 + 0.25 * amount
	pm.emission_ring_inner_radius = 0.05
	pm.emission_ring_height = 0.05
	pm.direction = Vector3.UP
	pm.spread = 38.0
	pm.initial_velocity_min = 1.2 + 0.8 * amount
	pm.initial_velocity_max = 2.4 + 2.6 * amount
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.25
	pm.scale_max = 0.7 + 0.9 * amount
	pm.color_ramp = _drop_ramp
	p.process_material = pm
	p.draw_pass_1 = _drop_mesh
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.amount = maxi(int(float(Data.tune("impact.drops", 34)) * amount * (0.5 if Game.lite else 1.0)), 4)
	p.lifetime = 0.55 + 0.35 * minf(amount, 1.5)
	p.one_shot = true
	p.explosiveness = 0.92
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = top
	p.emitting = true
	p.get_tree().create_timer(p.lifetime + 1.0).timeout.connect(p.queue_free)
	return p


## Water thrown out of a jar from [param from] so that it comes down at
## [param to], and the steam where it does.
static func douse(parent: Node, from: Vector3, to: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	_ensure()
	var takes := 0.34
	var way := (to - from) / takes + Vector3(0, 4.9 * takes, 0)
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.07
	pm.direction = way.normalized()
	pm.spread = 9.0
	pm.initial_velocity_min = way.length() * 0.82
	pm.initial_velocity_max = way.length() * 1.12
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.9
	pm.scale_max = 2.6
	pm.color_ramp = _drop_ramp
	p.process_material = pm
	p.draw_pass_1 = _drop_mesh
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.amount = 70 if Game.lite else 160
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 0.72
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = from
	p.emitting = true
	var steam := dust(parent, to, 1.6)
	if steam != null:
		var pale := (steam.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
		pale.color = Color(1.5, 1.55, 1.6)
		pale.gravity = Vector3(0, 1.4, 0)
		steam.process_material = pale
	p.get_tree().create_timer(1.6).timeout.connect(p.queue_free)


## The sea thrown up where something huge falls into it at [param pos] (a crag:
## Odyssey 9.484): a crown of water flung outward, a column that rises out of
## the middle after it and falls back, drops over both, and rings of foam
## running out. [param size] 1 is for a stone a man's length across: the column
## stands about 10 m high.
static func plume(parent: Node, pos: Vector3, size: float = 1.0) -> GPUParticles3D:
	if parent == null or not parent.is_inside_tree():
		return null
	_ensure()
	var top := Vector3(pos.x, Water.surface_at(pos), pos.z)
	var rises: Array = Data.tune("impact.plume_rises", [9.0, 14.5])
	var many := float(Data.tune("impact.plume", 110)) * (0.45 if Game.lite else 1.0)
	# The crown first, low and wide; then the column, high and narrow.
	_thrown_up(parent, top, _sheet_mesh, many * 0.5, 1.0 * size, 46.0, 5.0 * sqrt(size), 9.0 * sqrt(size), 1.5 * size, 3.0 * size, 1.9)
	var column := _thrown_up(parent, top, _sheet_mesh, many, 0.8 * size, 9.0, float(rises[0]) * sqrt(size), float(rises[1]) * sqrt(size), 1.7 * size, 3.6 * size, 3.0)
	_thrown_up(parent, top, _drop_mesh, many * 1.6, 1.0 * size, 34.0, 4.0 * sqrt(size), 15.0 * sqrt(size), 2.0 * size, 6.0 * size, 2.6)
	for i in 3:
		_foam_ring(parent, top, 1.6 * size, (9.0 + 5.0 * i) * size, 2.2 + 0.9 * i, 0.75 - 0.18 * i)
	return column


## One burst of thrown water: [param mesh] thrown [param slow] to [param fast]
## m/s within [param spread] degrees of straight up, from a ring [param wide].
static func _thrown_up(parent: Node, at: Vector3, mesh: Mesh, many: float, wide: float, spread: float, slow: float, fast: float,
		small: float, large: float, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = wide
	pm.emission_ring_inner_radius = 0.0
	pm.emission_ring_height = 0.3
	pm.direction = Vector3.UP
	pm.spread = spread
	pm.initial_velocity_min = slow
	pm.initial_velocity_max = fast
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = small
	pm.scale_max = large
	pm.scale_curve = _grow
	pm.color_ramp = _drop_ramp
	p.process_material = pm
	p.draw_pass_1 = mesh
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.amount = maxi(int(many), 4)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.88
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := fast * life
	p.visibility_aabb = AABB(Vector3(-reach, -8.0, -reach), Vector3(reach * 2.0, reach + 8.0, reach * 2.0))
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(life + 1.2).timeout.connect(p.queue_free)
	return p


## A ring of foam on the water that runs out from [param from] to [param to]
## metres across in [param goes] seconds and is gone.
static func _foam_ring(parent: Node, top: Vector3, from: float, to: float, goes: float, strong: float) -> void:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.albedo_texture = _ring_tex
	m.albedo_color = Color(0.9, 0.95, 0.96, strong)
	m.disable_receive_shadows = true
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = top + Vector3(0, 0.15, 0)
	ring.scale = Vector3.ONE * from
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3.ONE * to, goes).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "albedo_color:a", 0.0, goes)
	tw.chain().tween_callback(ring.queue_free)


## Spray that a wave throws forward off its crest all the time it runs, along
## [param wide] metres of it to each side, thrown toward [param way]. Whoever
## has the wave keeps it on the crest, and sets amount_ratio by its height.
static func crest_spray(parent: Node, wide: float, way: Vector3) -> GPUParticles3D:
	_ensure()
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(wide, 0.12, 0.35)
	pm.direction = (way + Vector3.UP * 0.8).normalized()
	pm.spread = 32.0
	var speed: Array = Data.tune("impact.crest_speed", [2.5, 6.5])
	pm.initial_velocity_min = float(speed[0])
	pm.initial_velocity_max = float(speed[1])
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.35
	pm.scale_max = 1.7
	pm.color_ramp = _drop_ramp
	p.process_material = pm
	p.draw_pass_1 = _drop_mesh
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.amount = maxi(int(float(Data.tune("impact.crest_drops", 900)) * (0.35 if Game.lite else 1.0)), 8)
	p.lifetime = 0.9
	p.visibility_aabb = AABB(Vector3(-wide - 6.0, -4.0, -10.0), Vector3(wide * 2.0 + 12.0, 10.0, 20.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount_ratio = 0.0
	parent.add_child(p)
	return p


## A glowing point and how it dies, for embers over a fire.
static func ember_mesh() -> Mesh:
	_ensure()
	return _spark_mesh


static func ember_ramp() -> Texture2D:
	_ensure()
	return _spark_ramp


## The soft round puff the dust is drawn with, for other spray and mist.
static func soft_texture() -> Texture2D:
	_ensure()
	return _soft


## Draws each effect once just in front of [param eye], out of the way, so
## its shaders compile behind the loading screen (see [method Blood.warm_up]).
static func warm_up(parent: Node, eye: Camera3D) -> void:
	if eye == null:
		return
	var at := eye.global_position - eye.global_basis.z * 1.5
	# Drawn under the loading screen only: long enough to compile, never seen.
	# (All of it hangs on one node, for some are made of several parts.)
	var all := Node3D.new()
	parent.add_child(all)
	sparks(all, at, Vector3.UP, 0.1)
	dust(all, at, 0.1)
	splash(all, at, 0.1)
	plume(all, at, 0.1)
	Blood.free_after_cover([all])
