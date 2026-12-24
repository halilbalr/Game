class_name Props
extends RefCounted
## Dressing for the city: trees, storage jars, awnings, torches and hearth
## fires. Repeated objects are drawn with MultiMesh.

const TREE_KINDS := {
	# trunk height, trunk radius, crown radius, crown height offset, leaf colour, blobs
	"olive": {"trunk": 2.0, "radius": 0.28, "crown": 2.3, "leaf": Color(0.36, 0.42, 0.30), "blobs": 6, "leaf_size": 1.1, "squash": 0.75},
	"oak": {"trunk": 3.4, "radius": 0.5, "crown": 4.6, "leaf": Color(0.17, 0.27, 0.10), "blobs": 9, "leaf_size": 1.7, "squash": 0.8},
	"fig": {"trunk": 1.3, "radius": 0.2, "crown": 2.1, "leaf": Color(0.24, 0.38, 0.14), "blobs": 5, "leaf_size": 1.3, "squash": 0.7},
	"tamarisk": {"trunk": 1.0, "radius": 0.12, "crown": 1.6, "leaf": Color(0.38, 0.45, 0.36), "blobs": 5, "leaf_size": 0.9, "squash": 1.1},
	# The dark flame of the Mediterranean cypress, and the flat-topped pine.
	"cypress": {"trunk": 1.0, "radius": 0.2, "crown": 1.15, "leaf": Color(0.1, 0.19, 0.09), "blobs": 11, "leaf_size": 0.75, "squash": 4.2},
	"pine": {"trunk": 5.2, "radius": 0.3, "crown": 3.8, "leaf": Color(0.19, 0.29, 0.12), "blobs": 9, "leaf_size": 1.5, "squash": 0.38},
	# The groves of Persephone (Odyssey 10.510): tall black poplars, and
	# willows ("weep": how far their switches hang, m).
	# "column": how high a crown as narrow as a flame goes above the trunk, m.
	"poplar": {"trunk": 2.4, "radius": 0.24, "crown": 1.25, "leaf": Color(0.13, 0.145, 0.125), "blobs": 11, "leaf_size": 0.6, "squash": 1.5,
		"bark": Color(0.42, 0.41, 0.39), "column": 8.5},
	"willow": {"trunk": 2.7, "radius": 0.36, "crown": 2.7, "leaf": Color(0.21, 0.23, 0.19), "blobs": 5, "leaf_size": 0.8, "squash": 0.6,
		"bark": Color(0.36, 0.34, 0.31), "weep": 2.9},
}

static var _leaf_material: ShaderMaterial

## Leaves take both their outline and their shading from the alpha channel
## of one small generated texture. (Its colour channels read as black under
## the mobile renderer, so they are not used.)
const LEAF_SHADER := "shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;
// How far fire has had it: 0 green, 1 black and thin (Fire.take_tree).
uniform float scorch : hint_range(0.0, 1.0) = 0.0;
varying vec3 where;
void vertex() {
	// The crown breathes in the wind, and each spray flutters at its edge.
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float slow = sin(TIME * 1.1 + at.x * 0.35 + at.z * 0.27);
	float quick = sin(TIME * 4.3 + at.x * 2.1 + at.y * 2.7 + UV.x * 5.0);
	where = VERTEX;
	VERTEX += vec3(0.05 * slow + 0.018 * quick, 0.014 * quick, 0.03 * slow - 0.012 * quick);
}
void fragment() {
	float a = texture(leaf_tex, UV).a;
	// Burnt, the paler leaves are gone and the rest are coal, glowing here and there.
	if (a < 0.4 + 0.44 * scorch) {
		discard;
	}
	vec3 col = COLOR.rgb * 0.78 * mix(0.7, 1.12, clamp((a - 0.7) / 0.3, 0.0, 1.0));
	float patch_ = 0.5 + 0.5 * sin(where.x * 2.3 + 1.7 * sin(where.y * 1.9)) * sin(where.z * 2.6 + where.y * 1.3);
	float burnt = smoothstep(0.0, 0.35, scorch * 1.35 - patch_ * 0.35);
	col = mix(col, vec3(0.05, 0.035, 0.025), burnt * 0.94);
	EMISSION = vec3(1.6, 0.38, 0.05) * burnt * smoothstep(0.72, 1.0, patch_ * (0.86 + 0.14 * sin(TIME * 3.0 + where.x * 5.0)));
	ALBEDO = OUTPUT_IS_SRGB ? pow(col, vec3(1.0 / 2.2)) : col;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	//BACKLIGHT
}
"


static func _leaf_texture() -> ImageTexture:
	var size := 256
	var img := Image.create(size, size, true, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# A spray of small leaves, thicker toward the middle, so the card's square
	# edge is never filled out.
	for i in 330:
		var c := Vector2(size, size) * 0.5 + Vector2.from_angle(rng.randf() * TAU) * (size * 0.47) * pow(rng.randf(), 0.62)
		var ang := rng.randf() * TAU
		var len := rng.randf_range(6.5, 10.5)
		var wid := len * rng.randf_range(0.3, 0.45)
		var shade := rng.randf_range(0.62, 1.0)
		var dir := Vector2(cos(ang), sin(ang))
		var perp := dir.orthogonal()
		for y in range(int(c.y - len), int(c.y + len) + 1):
			for x in range(int(c.x - len), int(c.x + len) + 1):
				if x < 0 or y < 0 or x >= size or y >= size:
					continue
				var p := Vector2(x, y) - c
				var u := p.dot(dir) / len
				var v := p.dot(perp) / wid
				if u * u + v * v < 1.0:
					# Alpha above 0.7 is leaf; how far above is how bright.
					var rib := 1.0 - 0.25 * absf(v)
					img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.7 + 0.3 * shade * rib))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func leaf_material() -> ShaderMaterial:
	if _leaf_material == null:
		var sh := Shader.new()
		# Light through the leaf on desktops; the mobile renderer has no such term.
		sh.code = LEAF_SHADER if Game.lite else LEAF_SHADER.replace("//BACKLIGHT", "BACKLIGHT = vec3(0.35, 0.42, 0.15);")
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("leaf_tex", _leaf_texture())
		_leaf_material = m
	return _leaf_material


## Builds one tree mesh: bent trunk, a few limbs, and a crown of leaf cards
## whose normals point away from the crown centre so it shades as a volume.
static func tree_mesh(kind: String, seed_value: int) -> ArrayMesh:
	var k: Dictionary = TREE_KINDS[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var bark: Color = k.get("bark", Color(0.9, 0.85, 0.78) if kind == "olive" else Color.WHITE)
	var trunk_h: float = k["trunk"]
	var r: float = k["radius"]
	var crown: float = k["crown"]
	# Trunk in three leaning sections.
	var p := Vector3.ZERO
	var lean := Vector3(rng.randf_range(-0.2, 0.2), 1.0, rng.randf_range(-0.2, 0.2)).normalized()
	var limbs: Array[Vector3] = []
	for i in 3:
		var seg_h := trunk_h / 3.0
		var up := lean
		var side := up.cross(Vector3.RIGHT).normalized()
		var basis := Basis(side.cross(up).normalized(), up, side)
		gb.cylinder(&"wood", p, r * (1.0 - i * 0.2), r * (1.0 - (i + 1) * 0.2), seg_h * 1.04, 8, bark, false, false, basis)
		p += up * seg_h
		lean = (lean + Vector3(rng.randf_range(-0.25, 0.25), 0.3, rng.randf_range(-0.25, 0.25))).normalized()
	var top := p
	# Limbs reaching into the crown.
	for i in 4:
		var ang := TAU * i / 4.0 + rng.randf_range(-0.4, 0.4)
		var dir := Vector3(cos(ang), rng.randf_range(0.5, 0.9), sin(ang)).normalized()
		var side := dir.cross(Vector3.UP).normalized()
		var basis := Basis(side.cross(dir).normalized(), dir, side)
		var length := crown * rng.randf_range(0.6, 0.9)
		if k.has("column"):
			# The stem goes on up through the crown.
			if i == 0:
				gb.cylinder(&"wood", top - Vector3(0.0, 0.1, 0.0), r * 0.5, r * 0.1, float(k["column"]) * 0.96, 6, bark, false, false, Basis.IDENTITY)
			continue
		gb.cylinder(&"wood", top - dir * 0.2, r * 0.42, r * 0.12, length, 6, bark, false, false, basis)
		limbs.append(top + dir * length)
	# Crown.
	var leaf: Color = k["leaf"]
	var centre := top + Vector3(0, crown * 0.45, 0)
	var squash: float = k["squash"]
	var blobs: int = k["blobs"]
	var leaf_size: float = k["leaf_size"]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for bi in blobs:
		var bc := centre
		if bi < limbs.size():
			bc = limbs[bi]
		else:
			bc = centre + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.8) * squash, rng.randf_range(-1, 1)) * crown * 0.55
		var br := crown * rng.randf_range(0.42, 0.62)
		if k.has("column"):
			# One above another up the stem, widest a third of the way.
			var v := (bi + 0.3) / blobs
			var wide := (0.45 + 1.65 * v) if v < 0.33 else 1.0 - 0.80 * smoothstep(0.33, 1.0, v)
			bc = top + Vector3(rng.randf_range(-0.3, 0.3) * wide, v * float(k["column"]), rng.randf_range(-0.3, 0.3) * wide)
			br = crown * wide * rng.randf_range(0.7, 0.95)
			centre = Vector3(top.x, bc.y - 0.3, top.z)
		for qi in 13:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1) * squash, rng.randf_range(-1, 1))
			if d.length() < 0.05:
				continue
			d = d.normalized() * br * rng.randf_range(0.45, 1.0)
			var qc := bc + d
			var nrm := (qc - centre).normalized()
			var ax := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
			var u := ax.cross(nrm)
			if u.length() < 0.1:
				u = Vector3.RIGHT
			u = u.normalized()
			var v := u.cross(ax.lerp(nrm, 0.5).normalized()).normalized()
			var s := leaf_size * rng.randf_range(0.75, 1.25)
			var shade := rng.randf_range(0.75, 1.15) * (0.8 + 0.3 * clampf((qc.y - centre.y) / crown + 0.5, 0.0, 1.0))
			var col := Color(leaf.r * shade, leaf.g * shade, leaf.b * shade)
			var corners: Array[Vector3] = [qc - u * s - v * s, qc + u * s - v * s, qc + u * s + v * s, qc - u * s + v * s]
			var cuv: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				verts.append(corners[idx])
				norms.append(nrm)
				uvs.append(cuv[idx])
				cols.append(col)
	if k.has("weep"):
		_weep(rng, centre, crown, float(k["weep"]), leaf, verts, norms, uvs, cols)
	var mesh := gb.build_mesh(Mats.all_local())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, leaf_material())
	return mesh


## A willow's switches, hung from the crown's edge almost to the ground.
static func _weep(rng: RandomNumberGenerator, centre: Vector3, crown: float, fall: float, leaf: Color,
		verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, cols: PackedColorArray) -> void:
	for i in 110:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(0.12, 1.0))
		var out := Vector3(cos(a), 0.0, sin(a))
		var top := centre + out * r * crown * 1.12 + Vector3(0.0, crown * 0.5 * (1.0 - r * r) + rng.randf_range(-0.2, 0.3), 0.0)
		var length := fall * rng.randf_range(0.55, 1.1) * (0.55 + 0.45 * r)
		var side := out.rotated(Vector3.UP, PI * 0.5 + rng.randf_range(-0.8, 0.8)) * rng.randf_range(0.16, 0.3)
		var mid := top + out * 0.16 - Vector3(0.0, length * 0.45, 0.0)
		var end := top + out * 0.2 - Vector3(0.0, length, 0.0)
		var nrm := (out + Vector3(0.0, 0.35, 0.0)).normalized()
		var shade := rng.randf_range(0.7, 1.2)
		var rows: Array = [[top, 0.0, 0.8], [mid, 0.5, 1.0], [end, 1.0, 0.55]]
		for j in 2:
			var p: Array = rows[j]
			var q: Array = rows[j + 1]
			var pts: Array[Vector3] = [p[0] - side * p[2], p[0] + side * p[2], q[0] + side * q[2], q[0] - side * q[2]]
			var at: Array[Vector2] = [Vector2(0.1, p[1]), Vector2(0.9, p[1]), Vector2(0.9, q[1]), Vector2(0.1, q[1])]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				verts.append(pts[idx])
				norms.append(nrm)
				uvs.append(at[idx])
				var dim := shade * (1.0 - 0.35 * at[idx].y)
				cols.append(Color(leaf.r * dim, leaf.g * dim, leaf.b * dim))


## A pithos: the shoulder-high storage jar found sunk into Troy VIIa floors.
static func pithos_mesh() -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.30, 0.22),
		Vector2(0.40, 0.55), Vector2(0.42, 0.80), Vector2(0.36, 1.02), Vector2(0.25, 1.14),
		Vector2(0.24, 1.22), Vector2(0.30, 1.27), Vector2(0.27, 1.29), Vector2(0.20, 1.24)])
	gb.lathe(&"tint", Transform3D.IDENTITY, profile, 14, Color(0.62, 0.36, 0.22))
	# Rope-pattern bands.
	for y: float in [0.5, 0.86]:
		gb.cylinder(&"tint", Vector3(0, y, 0), 0.425, 0.425, 0.035, 14, Color(0.52, 0.30, 0.18), false, false)
	return gb.build_mesh(Mats.all())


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
	_multimesh(world, pithos_mesh(), jars, "Pithoi", 140.0)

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


## One beached ship of the Achaean fleet: black-pitched hull, curved stern
## and prow, mast lowered. Local -Z is the bow.
static func ship_mesh(red_bow: bool) -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var pitch := Color(0.075, 0.065, 0.06)
	var bow := Color(0.5, 0.11, 0.07) if red_bow else pitch
	# Ribs: z, width scale, keel rise.
	var ribs: Array = [[-10.5, 0.1, 2.0], [-8.0, 0.55, 0.6], [-4.0, 0.92, 0.08], [0.0, 1.0, 0.0],
		[4.0, 0.94, 0.06], [8.0, 0.6, 0.6], [10.5, 0.14, 2.3]]
	var half_beam := 1.75
	var depth := 1.55
	var steps := 7
	for i in ribs.size() - 1:
		var a: Array = ribs[i]
		var b: Array = ribs[i + 1]
		var col := bow if i == 0 else pitch
		for k in steps:
			var a0 := PI + PI * k / steps
			var a1 := PI + PI * (k + 1) / steps
			var p0 := Vector3(cos(a0) * half_beam * a[1], depth + a[2] * 0.5 + sin(a0) * depth * (1.0 - a[2] * 0.25), a[0])
			var p1 := Vector3(cos(a1) * half_beam * a[1], depth + a[2] * 0.5 + sin(a1) * depth * (1.0 - a[2] * 0.25), a[0])
			var q0 := Vector3(cos(a0) * half_beam * b[1], depth + b[2] * 0.5 + sin(a0) * depth * (1.0 - b[2] * 0.25), b[0])
			var q1 := Vector3(cos(a1) * half_beam * b[1], depth + b[2] * 0.5 + sin(a1) * depth * (1.0 - b[2] * 0.25), b[0])
			var mid := (p0 + q1) * 0.5
			gb.quad_h(&"tint_2s", p0, p1, q1, q0, Vector3(mid.x, mid.y - depth, 0.0), col, false)
	# Stern post curving up and over; prow post with its horn.
	gb.frustum(&"tint", Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 2.3, 10.2)), Vector2(0.3, 0.5), Vector2(0.16, 0.2), 2.6, pitch, false)
	gb.frustum(&"tint", Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 4.4, 11.4)), Vector2(0.16, 0.2), Vector2(0.1, 0.1), 1.3, pitch, false)
	gb.frustum(&"tint", Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 2.1, -10.2)), Vector2(0.3, 0.5), Vector2(0.18, 0.22), 2.0, bow, false)
	# Thwarts and the lowered mast.
	var wood := Color(0.36, 0.26, 0.16)
	for z: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		gb.box(&"tint", Transform3D(Basis.IDENTITY, Vector3(0, depth + 0.05, z)), Vector3(half_beam * 1.8, 0.1, 0.35), wood, false, 0)
	gb.cylinder(&"tint", Vector3(0.4, depth + 0.3, 7.0), 0.13, 0.09, 13.0, 6, wood, false, true, Basis(Vector3.RIGHT, -PI * 0.5))
	return gb.build_mesh(Mats.all())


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
