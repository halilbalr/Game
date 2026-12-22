extends TestCase
## Body armour lies outside what is worn under it: seen from above and from
## the side a man in bronze shows bronze at the shoulders, and no ragged
## patches of the tunic coming through.

const BRONZE := ["menelaus", "diomedes", "hector", "patroclus", "paris_armed"]


## Every triangle of [param mesh], moved by [param xf], as [is tunic, a, b, c].
func _triangles(mesh: Mesh, xf: Transform3D) -> Array:
	var out := []
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		# The cloak over his back lies outside his armour, as it should.
		var under: bool = mesh.surface_get_material(i) == Mats.get_mat(&"figure")
		for k in range(0, index.size(), 3):
			out.append([under, xf * v[index[k]], xf * v[index[k + 1]], xf * v[index[k + 2]]])
	return out


## What a ray meets first: 1 the tunic, 0 what is worn over it, -1 nothing.
func _first(tris: Array, from: Vector3, dir: Vector3) -> int:
	var best := INF
	var what := -1
	for t: Array in tris:
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, dir, t[1], t[2], t[3])
		if hit != null and from.distance_to(hit) < best:
			best = from.distance_to(hit)
			what = 1 if t[0] else 0
	return what


func _man(id: String) -> Humanoid:
	var h := Humanoid.new()
	tree.root.add_child(h)
	h.setup(id, Data.characters["outfits"][id], 0, "")
	return h


func test_the_corslet_covers_the_shoulders_to_the_collar() -> void:
	for id: String in BRONZE:
		# Arrange
		var h := _man(id)
		var tris := _triangles(h._torso.mesh, Transform3D.IDENTITY)
		var fit: Dictionary = h.look["fit"]
		var neck: Array = (fit["trunk"] as Array).back()
		# Act: looked down on, between the collar and the shoulders' ends.
		var cloth := 0
		var seen := 0
		for ix in 9:
			for iz in 7:
				var at := Vector3(lerpf(-0.19, 0.19, ix / 8.0), 1.0, lerpf(-0.07, 0.05, iz / 6.0))
				if Vector2(at.x, at.z - float(neck[5])).length() < float(neck[1]) + 0.03:
					continue
				var what := _first(tris, at, Vector3.DOWN)
				seen += 1
				if what == 1:
					cloth += 1
		# Assert
		check(seen > 20, "%s: looked at %d places" % [id, seen])
		eq(cloth, 0, "%s: places where cloth shows" % id)
		h.free()


func test_no_sleeve_comes_through_a_shoulder_guard() -> void:
	for id: String in BRONZE:
		# Arrange
		var h := _man(id)
		var body := _triangles(h._torso.mesh, Transform3D.IDENTITY)
		var sleeve: Mesh = null
		for c in h._arm_r.get_children():
			if c is MeshInstance3D and sleeve == null:
				sleeve = (c as MeshInstance3D).mesh
		var joint: Vector3 = h._arm_r.position
		for swing: float in [-35.0, 0.0, 35.0]:
			var tris := body + _triangles(sleeve, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(swing)), joint))
			# Act: looked at from outside and above, all round the shoulder.
			var cloth := 0
			for up: float in [5.0, 25.0, 45.0, 70.0]:
				for round_him in 9:
					var a := lerpf(-90.0, 90.0, round_him / 8.0)
					var d := Vector3(cos(deg_to_rad(a)) * cos(deg_to_rad(up)), sin(deg_to_rad(up)), sin(deg_to_rad(a)) * cos(deg_to_rad(up)))
					if joint.x < 0.0:
						d.x = -d.x
					if _first(tris, joint + d * 0.6, -d) == 1:
						cloth += 1
			# Assert
			eq(cloth, 0, "%s, the arm swung %.0f degrees: places where the sleeve shows" % [id, swing])
		h.free()


func test_neither_tunic_nor_kilt_shows_at_a_bronze_waist() -> void:
	for id: String in BRONZE:
		# Arrange: what he wears on his trunk and his hips, together.
		var h := _man(id)
		var tris := _triangles(h._torso.mesh, Transform3D.IDENTITY)
		var hips := _triangles((h._body.get_child(0) as MeshInstance3D).mesh, Transform3D(Basis.IDENTITY, -h._spine.position))
		tris.append_array(hips)
		# Act: looked at all round, level with the waist.
		var cloth := 0
		for y: float in [-0.045, -0.03, -0.015, 0.0, 0.015, 0.03, 0.05]:
			for a in 24:
				var d := Vector3(cos(a * TAU / 24.0), 0.0, sin(a * TAU / 24.0))
				if _first(tris, Vector3(0, y, 0) + d * 1.0, -d) == 1:
					cloth += 1
		# Assert
		eq(cloth, 0, "%s: places where cloth shows" % id)
		h.free()
