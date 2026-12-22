class_name Meadow
extends MultiMeshInstance3D
## The grass underfoot on the plain of Troy: a carpet of tufts that follows
## the eye (meadow.gdshader), thick where the ground is grassy, thin where it
## is trodden, none in the town, on the roads or in the river. How much is
## drawn: "meadow" in tuning.json, by quality; a phone or a browser gets the
## lite row.

## How far under the plain's own level the ground may lie and still be dry:
## below it is the river's bed.
const DRY_ABOVE := TroyLayout.PLAIN_Y - 1.7


## Grows the carpet over [Terrain]'s walkable ground.
func grow(quality: int, lite: bool) -> void:
	name = "Meadow"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plan := measure(quality, lite)
	var count: int = plan["tufts"]
	visible = count > 0
	if count <= 0:
		return
	var side: float = plan["square"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tuft(int(plan["blades"]), bool(plan["curved"]))
	mm.instance_count = count
	var places := spread(count, side)
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, TAU * fposmod(i * 0.618034, 1.0)), Vector3(places[i].x, 0.0, places[i].y)))
	multimesh = mm
	# It is where the eye is, wherever that is: never out of sight.
	custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 800, 8000))
	var m: ShaderMaterial = Mats.get_mat(&"meadow")
	m.set_shader_parameter("field", field())
	m.set_shader_parameter("field_rect", Vector4(Terrain.FINE.position.x, Terrain.FINE.position.y, Terrain.CELL, Terrain.CELL))
	m.set_shader_parameter("square", side)
	material_override = m


## How many tufts are drawn, in how wide a square, and of how many blades.
static func measure(quality: int, lite: bool) -> Dictionary:
	var rows: Array = Data.tune("meadow.lite" if lite else "meadow.full", [])
	if rows.is_empty() or not bool(Data.tune("meadow.enabled", true)):
		return {"tufts": 0, "square": 1.0, "blades": 0, "curved": false}
	var row: Array = rows[clampi(quality, 0, rows.size() - 1)]
	return {"tufts": int(row[0]), "square": float(row[1]), "blades": int(row[2]), "curved": not lite}


## [param count] places spread evenly, but in no pattern, over a square of
## side [param side]: one in each cell of a grid, shaken.
static func spread(count: int, side: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var n := ceili(sqrt(float(count)))
	var cell := side / n
	var order: Array[int] = []
	order.assign(range(n * n))
	# Which cells go empty, when the count is no square number, is by chance.
	for i in n * n - count:
		order.remove_at(rng.randi() % order.size())
	for i in count:
		out[i] = Vector2((order[i] % n + rng.randf()) * cell, (order[i] / n + rng.randf()) * cell)
	return out


## The ground's height (red) and how much grass it carries (green), sampled
## as the terrain is.
static func field() -> ImageTexture:
	if _field == null:
		var w := int(Terrain.FINE.size.x / Terrain.CELL) + 1
		var h := int(Terrain.FINE.size.y / Terrain.CELL) + 1
		var data := PackedFloat32Array()
		data.resize(w * h * 2)
		for j in h:
			var z := Terrain.FINE.position.y + j * Terrain.CELL
			for i in w:
				var x := Terrain.FINE.position.x + i * Terrain.CELL
				var y := TroyLayout.height(x, z)
				data[(j * w + i) * 2] = y
				data[(j * w + i) * 2 + 1] = Terrain.blend_at(x, z).g if y > DRY_ABOVE else 0.0
		_field = ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGF, data.to_byte_array()))
	return _field


static var _field: ImageTexture


## A tuft: [param blades] leaning out from one root; [param curved] ones have
## a joint half way. UV.y is how far up the blade a point is.
static func tuft(blades: int, curved: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in blades:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / blades
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-out.z, 0.0, out.x) * rng.randf_range(0.008, 0.013)
		var root := out * rng.randf_range(0.02, 0.09)
		var height := rng.randf_range(0.2, 0.34)
		var lean := rng.randf_range(0.2, 0.6) * height
		var tip := root + out * lean + Vector3.UP * height
		if curved:
			var mid := root + out * lean * 0.3 + Vector3.UP * height * 0.58
			for p: Array in [[root - side, 0.0], [root + side, 0.0], [mid + side * 0.8, 0.58], [root - side, 0.0], [mid + side * 0.8, 0.58], [mid - side * 0.8, 0.58],
					[mid - side * 0.8, 0.58], [mid + side * 0.8, 0.58], [tip, 1.0]]:
				verts.append(p[0])
				uvs.append(Vector2(0.0, p[1]))
		else:
			for p: Array in [[root - side * 1.5, 0.0], [root + side * 1.5, 0.0], [tip, 1.0]]:
				verts.append(p[0])
				uvs.append(Vector2(0.0, p[1]))
	norms.resize(verts.size())
	norms.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
