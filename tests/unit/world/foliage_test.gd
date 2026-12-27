extends TestCase
## The living field and the marks a fight leaves: grass that parts round
## people, cloaks and crests that feel the wind, blood that shows where the
## blow went in and only when the option allows it.

var _blood_was: bool = true


func before_each() -> void:
	_blood_was = bool(Game.settings.get("blood", true))


func after_each() -> void:
	Game.settings["blood"] = _blood_was


func test_the_field_is_told_who_stands_in_it() -> void:
	# Act
	Clutter.part_grass([Vector4(1, 2, 3, 0.75), Vector4(4, 5, 6, 0.75)] as Array[Vector4])
	# Assert: both kinds of plant know, and the empty places part nothing.
	var plants := {"grass": Mats.get_mat(&"grass"), "bushes": Arbor.bush_material()}
	for key: String in plants:
		var at: PackedVector4Array = (plants[key] as ShaderMaterial).get_shader_parameter("walkers")
		eq(at.size(), 4)
		eq(at[0], Vector4(1, 2, 3, 0.75), "%s: the first" % key)
		eq(at[2].w, 0.0, "%s: nobody in the third place" % key)


func test_no_more_than_four_part_it() -> void:
	# Arrange
	var crowd: Array[Vector4] = []
	for i in 9:
		crowd.append(Vector4(i, 0, 0, 0.7))
	# Act
	Clutter.part_grass(crowd)
	# Assert
	var at: PackedVector4Array = (Mats.get_mat(&"grass") as ShaderMaterial).get_shader_parameter("walkers")
	eq(at.size(), 4)
	eq(at[3].x, 3.0)


func test_a_wound_shows_on_the_man_who_got_it_alone() -> void:
	# Arrange
	Game.settings["blood"] = true
	var a := MeshInstance3D.new()
	var b := MeshInstance3D.new()
	# Act
	Blood.stain(a, Vector3(0.1, 0.3, -0.1), 0.2)
	# Assert
	eq(a.get_instance_shader_parameter(&"stain"), Vector4(0.1, 0.3, -0.1, 0.2))
	eq(b.get_instance_shader_parameter(&"stain"), null, "the other is clean")
	a.free()
	b.free()


func test_no_blood_is_drawn_when_the_option_is_off() -> void:
	# Arrange
	Game.settings["blood"] = false
	var a := MeshInstance3D.new()
	# Act
	Blood.stain(a, Vector3.ZERO, 0.3)
	# Assert
	eq((a.get_instance_shader_parameter(&"stain") as Vector4).w, 0.0)
	a.free()


func test_cloak_and_crest_are_marked_for_the_wind() -> void:
	# Arrange: what the vertex alpha says a surface is (see Sculpt.KIND).
	var found := {}
	var look := Humanoid.resolve_look("menelaus", Data.characters["outfits"]["menelaus"], 0)
	# Act
	for mesh: ArrayMesh in [FigureMesh.torso(look, Mats.all()), FigureMesh.head(look, Mats.all())]:
		for i in mesh.get_surface_count():
			if (mesh.surface_get_material(i) as ShaderMaterial).shader.code.contains("blown"):
				for c: Color in mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]:
					found[int(floor(c.a * 10.0))] = true
	# Assert
	check(found.has(1), "his cloak")
	check(found.has(0), "his crest")


func test_the_plain_shaders_lose_only_the_per_instance_values() -> void:
	# The Compatibility renderer's copies (Mats.shader) are made by text.
	for file: String in ["figure.gdshader", "metal.gdshader"]:
		var code := (load("res://assets/shaders/" + file) as Shader).code
		check(code.contains("instance uniform vec4 stain"), "%s carries blood per mesh" % file)
		check(not code.replace("instance uniform", "uniform").contains("instance uniform"))


func test_a_shader_value_of_ones_own_has_the_same_place_in_every_shader() -> void:
	# A figure's mesh mixes cloth and bronze: a value both shaders know must
	# lie at the same index in each, or only one of them shows it.
	var places := {}
	var pattern := RegEx.create_from_string("instance uniform \\w+ (\\w+)( : instance_index\\((\\d+)\\))?")
	for file: String in ["figure.gdshader", "metal.gdshader"]:
		for m in pattern.search_all((load("res://assets/shaders/" + file) as Shader).code):
			var called := m.get_string(1)
			check(m.get_string(3) != "", "%s in %s has a place given" % [called, file])
			eq(places.get(called, m.get_string(3)), m.get_string(3), "%s in %s" % [called, file])
			places[called] = m.get_string(3)
	check(places.has("stain") and places.has("blown"))


func test_where_there_is_no_room_the_values_are_plain_ones() -> void:
	# Arrange
	var was := Mats._per_instance
	Mats._per_instance = 0
	Mats._plain.erase("figure.gdshader")
	# Act
	var code := Mats.shader("figure.gdshader").code
	# Assert
	check(not "instance uniform" in code and not "instance_index" in code, "nothing left of the per-mesh form")
	check("uniform vec4 stain = vec4(0.0)" in code)
	Mats._per_instance = was
	Mats._plain.erase("figure.gdshader")
