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
		for way: Vector2 in [Vector2(-35.0, 0.0), Vector2.ZERO, Vector2(35.0, 0.0), Vector2(20.0, 25.0), Vector2(75.0, 10.0)]:
			# Swung forward, and lifted out from his side.
			var arm := Basis(Vector3.BACK, deg_to_rad(way.y) * signf(joint.x)) * Basis(Vector3.RIGHT, deg_to_rad(way.x))
			var tris := body + _triangles(sleeve, Transform3D(arm, joint))
			# Act: looked at from outside and above, all round the shoulder.
			var cloth := 0
			for up: float in [5.0, 25.0, 45.0, 70.0]:
				for round_him in 9:
					var a := lerpf(-90.0, 90.0, round_him / 8.0)
					var d := Vector3(cos(deg_to_rad(a)) * cos(deg_to_rad(up)), sin(deg_to_rad(up)), sin(deg_to_rad(a)) * cos(deg_to_rad(up)))
					if joint.x < 0.0:
						d.x = -d.x
					d = arm * d
					# (A hair beside the middle: a ray along the very joint of two
					# triangles can miss them both.)
					if _first(tris, joint + d * 0.6 + Vector3(0.0007, 0.0011, 0.0005), -d) == 1:
						cloth += 1
			# Assert
			eq(cloth, 0, "%s, the arm swung %.0f degrees and lifted %.0f: places where the sleeve shows" % [id, way.x, way.y])
		h.free()


func test_no_rag_of_the_tunic_hangs_out_over_a_corslet_of_hide_or_linen() -> void:
	# (The cloth in the pit of his arm came out through the hide, 6 cm below
	# its edge, as he reached for a man's ear.)
	for who: String in ["odysseus", "achaean", "trojan"]:
		var man := _man(who)
		var shape := Corslet.rings(man._mh, Corslet.OFF)
		for hands: Array in [[Vector3(-0.2, 1.12, -0.38), Vector3(0.2, 1.12, -0.38)], [Vector3(-0.18, 1.4, -0.55), Vector3(0.18, 1.4, -0.55)], [Vector3(-0.3, 0.95, -0.25), Vector3(0.35, 1.65, -0.3)]]:
			man.reach_l = man.to_global(hands[0])
			man.reach_r = man.to_global(hands[1])
			man.reach_weight = 1.0
			for i in 12:
				man._process(0.05)
			var breast := man._spine.global_transform.affine_inverse()
			var out := 0
			for p in Humanoid.posed(man._cloth):
				var here := breast * p
				var off := Corslet._share(shape, here)
				if here.y > 0.0 and here.y < Corslet.top(man._mh, here.x, here.z > 0.0) - 0.025 and off > 1.03 and off < 1.2:
					out += 1
			eq(out, 0, "%s, his hands at %s: cloth over his corslet" % [who, str(hands)])
		man.queue_free()
		await frames(1)


func test_a_shoulder_guard_has_an_inside() -> void:
	# With his arms lifted in prayer one looks into it, not out through it.
	for id: String in BRONZE:
		var h := _man(id)
		var tris: Array = []
		for c in h._arm_r.get_children():
			if c is MeshInstance3D and tris.is_empty():
				tris = _triangles((c as MeshInstance3D).mesh, Transform3D.IDENTITY)
		var faced := 0
		for a in 12:
			var d := Vector3(cos(a * TAU / 12.0 + 0.05), 0.0, sin(a * TAU / 12.0 + 0.05))
			var from := Vector3(0.0, -0.03, 0.0)
			faced += int(tris.any(func(t: Array) -> bool:
				var toward: Vector3 = (t[3] - t[1]).cross(t[2] - t[1])
				return toward.dot(d) < 0.0 and Geometry3D.ray_intersects_triangle(from, d, t[1], t[2], t[3]) != null))
		eq(faced, 12, "%s: the sides from which its hollow is seen" % id)
		h.free()


func test_neither_tunic_nor_kilt_shows_at_a_bronze_waist() -> void:
	for id: String in BRONZE:
		# Arrange: what he wears on his trunk and his hips, together.
		var h := _man(id)
		var tris := _triangles(h._torso.mesh, Transform3D.IDENTITY)
		var kilt := h.find_child("Kilt", true, false) as MeshInstance3D
		var hips := _triangles(kilt.mesh, Transform3D(Basis.IDENTITY, -MHBody.joint(str(h.look["body"]), "spine")))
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


func test_the_cloak_hangs_inside_the_shoulder_guards() -> void:
	for id: String in BRONZE:
		# Arrange
		var h := _man(id)
		var fit: Dictionary = h.look["fit"]
		var wide := 0.0
		for r: Array in fit["sleeve_l"]:
			if float(r[0]) > -0.05:
				wide = maxf(wide, float(r[1]))
		var joint := Vector3(absf(h._arm_r.position.x), h._arm_r.position.y, h._arm_r.position.z)
		# Act: the wool on his back, up where the guards are.
		var through := 0
		var seen := 0
		for i in h._torso.mesh.get_surface_count():
			var mat := h._torso.mesh.surface_get_material(i)
			if mat != Mats.get_mat(&"figure_2s"):
				continue
			for v: Vector3 in h._torso.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				seen += 1
				if (Vector3(absf(v.x), v.y, v.z) - joint).length() < wide:
					through += 1
		# Assert
		check(seen > 0 or h.look["cloak"] == null or not h.look["cloak"] is Array, "%s: his cloak was looked at" % id)
		eq(through, 0, "%s: corners of the cloak inside a shoulder guard" % id)
		h.free()


func test_neither_ear_nor_hair_comes_through_a_bronze_helmet() -> void:
	for id: String in ["menelaus", "diomedes", "hector", "paris_armed"]:
		# Arrange: the helmet, and the head and hair it is worn over.
		var h := _man(id)
		var tris := _triangles(h._gear.mesh, h._gear.transform)
		for t: Array in tris:
			t[0] = false
		for worn: MeshInstance3D in [h._head_mesh, h._hair]:
			for t: Array in _triangles(worn.mesh, worn.transform):
				t[0] = true
				tris.append(t)
		var fit := MHBody.sculpt_fit(h._mh)
		# Act: looked at from the side, from before and from behind, over where
		# the ears are (only what lies about them is asked, for speed). Farther
		# forward the cheek is bare, and farther back the neck.
		var through := 0
		for sx: float in [-1.0, 1.0]:
			var about := AABB(Vector3(minf(sx * 0.2, 0.0), 0.05, -0.08), Vector3(0.2, 0.13, 0.15))
			var near_ear := tris.filter(func(t: Array) -> bool:
				return about.intersects(AABB(t[1], Vector3.ZERO).expand(t[2]).expand(t[3])))
			for iy in 16:
				for iz in 14:
					for turn: float in [-0.45, 0.0, 0.45]:
						var ear := Vector3(sx * 0.075, lerpf(0.08, 0.14, iy / 15.0), lerpf(-0.012, 0.022, iz / 13.0))
						var way := Vector3(-sx, 0.0007, 0.0003).rotated(Vector3.UP, turn).normalized()
						if _first(near_ear, fit * (ear - way * 0.2), way) == 1:
							through += 1
		# Assert
		eq(through, 0, "%s in %s: places where the ear or the hair shows" % [id, h.look["helmet"]])
		h.free()
