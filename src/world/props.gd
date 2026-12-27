class_name Props
extends RefCounted
## Dressing for the city: trees, storage jars, awnings, torches and hearth
## fires. Repeated objects are drawn with MultiMesh.

## The leaves' material, shared by every tree ([Arbor]).
static func leaf_material() -> ShaderMaterial:
	return Arbor.leaf_material()


## One tree, its foot at the origin ([method Arbor.tree]).
static func tree_mesh(kind: String, seed_value: int) -> ArrayMesh:
	return Arbor.tree(kind, seed_value)


static func _multimesh(parent: Node3D, mesh: Mesh, xforms: Array[Transform3D], node_name: String,
		range_end: float = 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	if range_end > 0.0:
		mmi.visibility_range_end = range_end
	parent.add_child(mmi)
	return mmi


## Adds awnings and stalls to the static builder (call before commit).
static func build_awnings(b: GeoBuilder, info: Dictionary) -> void:
	var dyes: Array[Color] = [Color(0.62, 0.16, 0.10), Color(0.80, 0.70, 0.50), Color(0.72, 0.52, 0.16),
		Color(0.20, 0.28, 0.42), Color(0.84, 0.80, 0.70)]
	for a: Dictionary in info["awnings"]:
		var xf: Transform3D = a["xf"]
		var w: float = a["w"]
		var col := dyes[int((a["hue"] as float) * dyes.size()) % dyes.size()]
		var depth := 2.2
		var back_y := 2.7
		var front_y := 2.15
		var stall: bool = a.get("stall", false)
		if stall:
			back_y = 2.6
			for sx: float in [-1.0, 1.0]:
				b.cylinder(&"wood", xf * Vector3(sx * w * 0.5, 0, 0), 0.05, 0.045, back_y, 6)
		for sx: float in [-1.0, 1.0]:
			b.cylinder(&"wood", xf * Vector3(sx * w * 0.5, 0, depth), 0.05, 0.045, front_y, 6)
		var c0 := Color(col.r, col.g, col.b, 0.0)
		var c1 := Color(col.r, col.g, col.b, 1.0)
		# Two strips so the cloth sags in the middle.
		var mid_y := (back_y + front_y) * 0.5 - 0.14
		b.quad_h(&"cloth_sway", xf * Vector3(-w * 0.5, back_y, 0.02), xf * Vector3(w * 0.5, back_y, 0.02),
			xf * Vector3(w * 0.5, mid_y, depth * 0.5), xf * Vector3(-w * 0.5, mid_y, depth * 0.5), Vector3.UP, c0, false, c1)
		b.quad_h(&"cloth_sway", xf * Vector3(-w * 0.5, mid_y, depth * 0.5), xf * Vector3(w * 0.5, mid_y, depth * 0.5),
			xf * Vector3(w * 0.5, front_y, depth), xf * Vector3(-w * 0.5, front_y, depth), Vector3.UP, c1, false, c0)
		if stall:
			b.box(&"wood", xf.translated_local(Vector3(0, 0.82, depth * 0.5)), Vector3(w * 0.9, 0.08, 1.1), Color.WHITE, true, 0)
			for sx: float in [-1.0, 1.0]:
				b.box(&"wood", xf.translated_local(Vector3(sx * w * 0.4, 0.4, depth * 0.5)), Vector3(0.1, 0.8, 1.0), Color.WHITE, false, 8)
			info["pithoi"].append(xf * Vector3(w * 0.5 + 0.6, 0.0, depth * 0.4))


## Adds the wooden torch posts along the streets (call before commit).
static func build_torch_posts(b: GeoBuilder, info: Dictionary) -> void:
	for p: Vector3 in info.get("torch_posts", []):
		b.cylinder(&"wood_dark", p - Vector3(0, 0.3, 0), 0.07, 0.055, 2.5, 6)
		b.cylinder(&"bronze_dull", p + Vector3(0, 2.12, 0), 0.09, 0.15, 0.2, 8)


## Places instanced props and the torch and hearth fires. Returns the fires.
static func place(world: Node3D, info: Dictionary, quality: int) -> Array[Fire]:
	var by_kind: Dictionary = {}
	for t: Dictionary in info["trees"]:
		var kind: String = t["kind"]
		var variant := "%s_%d" % [kind, absi(int((t["pos"] as Vector3).x * 7.0)) % 3]
		if not by_kind.has(variant):
			by_kind[variant] = []
		var s: float = t["scale"]
		var basis := Basis(Vector3.UP, (t["pos"] as Vector3).x * 1.7).scaled(Vector3(s, s, s))
		by_kind[variant].append(Transform3D(basis, (t["pos"] as Vector3) - Vector3(0, 0.15, 0)))
	for variant: String in by_kind:
		var kind := variant.get_slice("_", 0)
		var xfs: Array[Transform3D] = []
		xfs.assign(by_kind[variant])
		_multimesh(world, tree_mesh(kind, variant.hash()), xfs, "Trees_" + variant)

	var jars: Array[Transform3D] = []
	for i in (info["pithoi"] as Array).size():
		var p: Vector3 = info["pithoi"][i]
		var s := 0.8 + 0.35 * absf(sin(i * 12.9898))
		var y := TroyLayout.height(p.x, p.z) - 0.04
		jars.append(Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3(s, s, s)), Vector3(p.x, maxf(y, p.y - 0.3), p.z)))
	Pottery.stand(world, jars, ["pithos"], "Pithoi", 140.0)

	var fires: Array[Fire] = []
	for p: Vector3 in info["torches"]:
		var f := Fire.new(0.16)
		f.position = p
		world.add_child(f)
		fires.append(f)
	for h: Dictionary in info["hearths"]:
		var f := Fire.new(0.42, false, quality >= 2)
		f.position = h["pos"]
		world.add_child(f)
		fires.append(f)
	return fires


## One of the black ships drawn up on land: her keel on the ground, the prow at
## -Z, the bows red if [param red_bow].
static func ship_mesh(red_bow: bool) -> ArrayMesh:
	return Shipwright.hull(false, red_bow)


## A camp hut: timber walls under reed thatch, as Homer describes the
## lodge of Achilles (Iliad 24.448-456).
static func hut_mesh() -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var timber := Color(0.38, 0.28, 0.18)
	var thatch := Color(0.62, 0.54, 0.32)
	gb.box(&"tint", Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0)), Vector3(4.6, 2.2, 6.4), timber, false, 8 | 4)
	for sx: float in [-1.0, 1.0]:
		gb.quad_h(&"tint_2s", Vector3(sx * 2.7, 1.9, -3.6), Vector3(sx * 2.7, 1.9, 3.6), Vector3(0, 3.7, 3.6), Vector3(0, 3.7, -3.6),
			Vector3(sx, 1, 0), thatch.darkened(0.1 if sx > 0 else 0.0), false)
	for sz: float in [-1.0, 1.0]:
		gb.poly(&"tint_2s", [Vector3(-2.3, 2.2, sz * 3.2), Vector3(2.3, 2.2, sz * 3.2), Vector3(0, 3.7, sz * 3.2)] as Array[Vector3],
			Vector3(0, 0, sz), timber.darkened(0.15), false)
	return gb.build_mesh(Mats.all())


## The way to the sea from the city, and how far off the ships are drawn up.
const CAMP_SEAWARD := Vector2(-0.75, -0.66)
const CAMP_DISTANCE := 1168.0


## The middle of the line of ships on the strand (see [method build_camp]).
static func strand() -> Vector3:
	var p := CAMP_SEAWARD.normalized() * CAMP_DISTANCE
	return Vector3(p.x, maxf(TroyLayout.height(p.x, p.y), TroyLayout.SEA_Y), p.y)


## The Achaean camp on the shore of the Hellespont: ships drawn up stern to
## land, huts behind them, and the wall and ditch of Iliad 7. Scenery only.
static func build_camp(world: Node3D) -> Node3D:
	var camp := Node3D.new()
	camp.name = "AchaeanCamp"
	world.add_child(camp)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1250
	var sea := CAMP_SEAWARD.normalized()
	var along := Vector2(sea.y, -sea.x)
	var base := sea * CAMP_DISTANCE
	var yaw := atan2(-sea.x, -sea.y)
	var black: Array[Transform3D] = []
	var red: Array[Transform3D] = []
	for row in 2:
		for i in 34:
			var t := (i - 16.5) * 21.0 + rng.randf_range(-3.0, 3.0)
			var p := base + along * t - sea * (row * 30.0 + rng.randf_range(0.0, 6.0))
			var y := maxf(TroyLayout.height(p.x, p.y), TroyLayout.SEA_Y + 0.2) - 0.25
			var basis := Basis(Vector3.UP, yaw + rng.randf_range(-0.08, 0.08)) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.12, 0.12))
			var xf := Transform3D(basis, Vector3(p.x, y, p.y))
			if (i + row) % 7 == 0:
				red.append(xf)
			else:
				black.append(xf)
	_multimesh(camp, ship_mesh(false), black, "Ships")
	_multimesh(camp, ship_mesh(true), red, "ShipsRedBowed")
	var huts: Array[Transform3D] = []
	for i in 120:
		var t := rng.randf_range(-360.0, 360.0)
		var back := rng.randf_range(75.0, 150.0)
		var p := base + along * t - sea * back
		var y := TroyLayout.height(p.x, p.y) - 0.1
		huts.append(Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.4, 0.4)), Vector3(p.x, y, p.y)))
	_multimesh(camp, hut_mesh(), huts, "Huts")
	# Wall and towers on the landward side.
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var earth := Color(0.52, 0.44, 0.32)
	for i in 38:
		var t := (i - 18.5) * 20.0
		var p := base + along * t - sea * 185.0
		var y := TroyLayout.height(p.x, p.y)
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y - 0.5, p.y))
		gb.frustum(&"tint", xf, Vector2(21.0, 5.0), Vector2(20.5, 2.2), 3.6, earth, false)
		if i % 5 == 2:
			gb.frustum(&"tint", xf, Vector2(6.0, 6.5), Vector2(5.0, 5.0), 6.2, earth.darkened(0.08), false)
	var mi := MeshInstance3D.new()
	mi.name = "CampWall"
	mi.mesh = gb.build_mesh(Mats.all())
	camp.add_child(mi)
	return camp
