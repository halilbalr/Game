extends TestCase
## The look of the dead (src/actors/shade.gd): what is put into the figures'
## own shaders, and what a blade finds of one of them.


func test_every_cloth_and_skin_can_be_worn_by_the_dead() -> void:
	for key: StringName in Mats.FIGURE:
		# Arrange
		var src := Mats.get_mat(key)
		# Act
		var own := Shade.cloth(src) as ShaderMaterial
		# Assert
		check(own != null and own != src, "%s: a copy of his own" % key)
		if own == null:
			continue
		var code := own.shader.code
		check("shade.gdshaderinc" in code, "%s: the dead man's look is in it" % key)
		check(code.find("shade_drift") < code.find("void fragment() {"), "%s: he drifts in vertex()" % key)
		check(code.rfind("shade_alpha") > code.find("void fragment() {"), "%s: and goes to mist in fragment()" % key)
		check(code.count("{") == code.count("}"), "%s: still whole" % key)


func test_the_living_keep_their_own_look() -> void:
	var before := (Mats.get_mat(&"tint") as ShaderMaterial).shader.code
	Shade.cloth(Mats.get_mat(&"tint"))
	eq((Mats.get_mat(&"tint") as ShaderMaterial).shader.code, before, "the shared material is not touched")


func test_a_line_is_put_in_at_the_end_of_the_function_named() -> void:
	var code := "void vertex() {\n\tif (a) {\n\t\tb = 1.0;\n\t}\n}\n\nvoid fragment() {\n\tc = 2.0;\n}\n"
	var out := Shade._at_end(code, "void vertex() {", "\tx = 3.0;\n")
	eq(out, "void vertex() {\n\tif (a) {\n\t\tb = 1.0;\n\t}\n\tx = 3.0;\n}\n\nvoid fragment() {\n\tc = 2.0;\n}\n")
	eq(Shade._at_end(code, "void light() {", "x"), code, "no such function, nothing changed")


func test_the_mist_trails_behind_and_not_too_far() -> void:
	near(Shade.trail_of(Vector3.ZERO).length(), 0.0, 0.0, "standing, it hangs under him")
	check(Shade.trail_of(Vector3(0.0, 0.0, -1.0)).z > 0.0, "going ahead, it lies behind")
	near(Shade.trail_of(Vector3(0.0, 5.0, 0.0)).length(), 0.0, 0.0, "rising and falling do not draw it out")
	check(Shade.trail_of(Vector3(0.0, 0.0, -40.0)).length() <= 1.2 + 0.001, "however fast he goes")


func test_a_blade_goes_through_what_there_is_of_him() -> void:
	# Arrange
	var tree := Engine.get_main_loop() as SceneTree
	var s := Shade.of("achaean", 1)
	tree.root.add_child(s)
	var told := []
	s.struck = func(who: Shade) -> void: told.append(who)
	# Act
	var whole := s.receive_hit(null, 40.0, 1.2, Vector3.FORWARD, "sword")
	s.gather = 0.1
	var mist := s.receive_hit(null, 40.0, 1.2, Vector3.FORWARD, "sword")
	# Assert
	check(whole.get("mist", false), "it goes through him")
	check(not whole.get("killed", true), "and does not kill the dead")
	eq(told, [s], "he is told once")
	check(mist.is_empty(), "mist cannot be struck")
	s.queue_free()


func test_only_the_heros_own_side_meets_the_dead() -> void:
	# Arrange
	var tree := Engine.get_main_loop() as SceneTree
	var field := Battlefield.new()
	var hero := Player.new()
	hero.side = &"achaean"
	field.player = hero
	tree.root.add_child(field)
	var s := Shade.of("trojan", 2)
	field.add_child(s)
	field.others.append(s)
	# Act, Assert
	check(s in field.enemies_of(&"achaean"), "his sword can find him")
	check(not s in field.enemies_of(&"trojan"), "nobody else's can")
	hero.free()
	field.queue_free()
