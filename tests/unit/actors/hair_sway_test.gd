extends TestCase
## Hair that hangs from a moving head (see HairSway), and the values each
## mesh carries of its own where the renderer has no room for them.

const FRAME := 1.0 / 60.0


func _most() -> float:
	return float(Data.tune("hair.sway", {})["most"])


func test_the_ends_are_left_behind_and_then_swing_on() -> void:
	# Arrange
	var sway := HairSway.new()
	var at := Vector3.ZERO
	sway.step(FRAME, at, Vector3.ZERO)
	# Act: he starts forward.
	for i in 8:
		at += Vector3.FORWARD * 4.0 * FRAME
		sway.step(FRAME, at, Vector3.ZERO)
	# Assert
	check(sway.out.z > 0.01, "left behind him as he starts (%.3f)" % sway.out.z)
	# Act: and stops.
	for i in 40:
		at += Vector3.FORWARD * 4.0 * FRAME
		sway.step(FRAME, at, Vector3.ZERO)
	var furthest := 0.0
	for i in 30:
		sway.step(FRAME, at, Vector3.ZERO)
		furthest = minf(furthest, sway.out.z)
	check(furthest < -0.01, "thrown on ahead as he stops (%.3f)" % furthest)
	# Assert: and hangs still at last.
	for i in 180:
		sway.step(FRAME, at, Vector3.ZERO)
	near(sway.out.length(), 0.0, 0.001, "it comes to rest")


func test_it_never_flies_off_his_head() -> void:
	# Arrange
	var sway := HairSway.new()
	sway.step(FRAME, Vector3.ZERO, Vector3.ZERO)
	# Act and assert: shaken to and fro, at long frames and short.
	for i in 200:
		var dt := 0.1 if i % 7 == 0 else FRAME
		var out := sway.step(dt, Vector3(0.4 * sin(i * 0.9), 0.2 * cos(i * 1.7), 0.0), Vector3(8.0, 0.0, 0.0))
		check(out.length() <= _most() + 1e-4 and out.is_finite(), "held to its length (%.3f)" % out.length())


func test_set_down_elsewhere_it_hangs_still() -> void:
	# Arrange
	var sway := HairSway.new()
	sway.step(FRAME, Vector3.ZERO, Vector3.ZERO)
	# Act
	var out := sway.step(FRAME, Vector3(40.0, 0.0, 3.0), Vector3.ZERO)
	# Assert
	eq(out, Vector3.ZERO)


func test_a_mesh_drawn_with_one_material_all_over_gets_its_own_value() -> void:
	# Arrange: as in a browser, where meshes carry no values of their own.
	var was: int = Mats._per_instance
	Mats._per_instance = 0
	var shared := ShaderMaterial.new()
	shared.shader = Mats.shader("hair.gdshader")
	var two: Array[MeshInstance3D] = []
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = shared
		two.append(mi)
	# Act
	Mats.set_own(two[0], &"swing", Vector3(0.01, 0.0, 0.0))
	var own := two[0].material_override as ShaderMaterial
	Mats.set_own(two[0], &"swing", Vector3(0.02, 0.0, 0.0))
	# Assert
	eq((two[0].get_active_material(0) as ShaderMaterial).get_shader_parameter("swing"), Vector3(0.02, 0.0, 0.0), "what is drawn has it")
	check(two[0].material_override == own, "one copy, not one each time")
	check(two[1].material_override == shared and shared.get_shader_parameter("swing") == null, "the other is untouched")
	Mats._per_instance = was
	for mi in two:
		mi.free()
