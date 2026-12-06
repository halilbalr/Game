extends TestCase
## Scylla (src/sea/scylla.gd): her necks are drawn from outside, each head
## sits where her strike puts it with its neck running into its skull, and a
## strike takes the men it is given off their benches, alive, and ends with
## every head back in the dark.

## Far enough from the ship for a head to strike from on high.
const MOUTH := Vector3(80.0, 62.0, -25.0)
## Process frames a hurried strike may take before the test gives up.
const STRIKE_FRAMES := 900


func _scylla() -> Scylla:
	var s := Scylla.new()
	tree.root.add_child(s)
	s.setup(MOUTH, Vector3.LEFT)
	return s


## The neck shader's frame at one point of a curve heading [param tng]:
## its right (from [param side], square to the curve) and its back. A copy
## of scylla_neck.gdshader's vertex(), so the drawn winding can be checked.
func _frame(tng: Vector3, side: Vector3) -> Array[Vector3]:
	var rt := (side - tng * side.dot(tng)).normalized()
	return [rt, rt.cross(tng)]


func test_neck_triangles_are_drawn_facing_out() -> void:
	# Arrange: a straight neck along +X, as the shader bends the tube mesh.
	# Godot draws a face whose corners run clockwise seen from in front, so
	# a drawn face's (b - a) x (c - a) points into the neck.
	var mesh := Scylla.tube_mesh(8)
	var arrays := mesh.surface_get_arrays(0)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tng := Vector3.RIGHT
	var f := _frame(tng, Vector3.FORWARD)
	var placed := PackedVector3Array()
	for uv in uvs:
		var a := uv.y * TAU
		placed.append(tng * uv.x * 20.0 + f[0] * cos(a) + f[1] * sin(a))
	var inward := 0
	# Act
	for k in range(0, idx.size(), 3):
		var a := placed[idx[k]]
		var b := placed[idx[k + 1]]
		var c := placed[idx[k + 2]]
		var mid := (a + b + c) / 3.0
		var out := mid - tng * mid.dot(tng)
		if (b - a).cross(c - a).dot(out) < 0.0:
			inward += 1
	# Assert
	eq(inward, idx.size() / 3, "every face drawn from outside the neck")


func test_a_posed_head_sits_at_its_tip_with_the_neck_inside_it() -> void:
	# Arrange
	var s := _scylla()
	var tip := Vector3(20.0, 22.0, -5.0)
	var fwd := Vector3(-0.6, -0.8, 0.0).normalized()
	# Act
	s.pose(2, tip, fwd, 0.6)
	# Assert
	var head := s.heads[2]
	check(head.global_position.is_equal_approx(tip), "the back of the skull at the tip")
	check((-head.global_basis.z.normalized()).dot(fwd) > 0.99, "the snout along the way it points")
	var m := (s.get_node("Neck2") as MeshInstance3D).material_override as ShaderMaterial
	var end: Vector3 = m.get_shader_parameter("p3")
	check(end.distance_to(tip) < Scylla.HEAD_LENGTH * Scylla.HEAD_SCALE * 0.3,
		"the neck ends inside the skull (%.2f m from its back)" % end.distance_to(tip))
	var root: Vector3 = m.get_shader_parameter("p0")
	check(root.distance_to(MOUTH) < 8.0, "the neck leaves from inside her cave")
	s.queue_free()


func test_a_strike_takes_its_men_alive_and_ends_in_the_dark() -> void:
	# Arrange: two men of the crew to be taken.
	var ship := Ship.new()
	tree.root.add_child(ship)
	await frames(2)
	var before := ship.rowers.size()
	var men: Array = ship.rowers.slice(before - 2)
	var s := _scylla()
	var taken: Array[Humanoid] = []
	var struck := [0]
	s.seized.connect(func(man: Humanoid) -> void: taken.append(man))
	s.struck.connect(func() -> void: struck[0] += 1)
	# Act: hurried, so it is over quickly.
	s.attack(ship, men, 40.0)
	var held_after_bite := false
	var n := 0
	while s.is_running() and n < STRIKE_FRAMES:
		await tree.process_frame
		n += 1
		if taken.size() == 2 and not held_after_bite:
			# Lifted off the deck: no longer one of the crew, and in her jaws.
			held_after_bite = men.all(func(m: Variant) -> bool: return is_instance_valid(m) and (m as Humanoid).stance == &"seized")
	# Assert
	check(not s.is_running(), "the strike is over (%d frames)" % n)
	eq(taken.size(), 2, "each head took its man")
	eq(struck[0], 1, "struck once, when the last jaws closed")
	check(held_after_bite, "the men were held alive in her jaws")
	eq(ship.rowers.size(), before - 2, "two benches left empty")
	eq((ship.get("_lost") as Dictionary).size(), 2, "their oars trail alongside")
	check(not s.visible, "every head back in the dark")
	ship.queue_free()
	s.queue_free()
	await frames(2)
	check(is_equal_approx(Engine.time_scale, 1.0), "the world at its own pace after her")
