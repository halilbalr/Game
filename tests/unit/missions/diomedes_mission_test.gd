extends TestCase
## Diomedes' day as its data and its men have it.


func _man(role: String, options: Dictionary = {}) -> Soldier:
	var man := Soldier.new()
	man.configure(role, Data.characters["roles"][role], 0)
	tree.root.add_child(man)
	man.apply_options(options)
	return man


func test_pandarus_fights_with_the_bow_he_speaks_of() -> void:
	var man := _man("pandarus")
	eq(man.figure.weapon_kind, "bow")
	check(man.figure.bow != null, "a bow that is drawn")
	man.free()


func test_he_goes_for_his_quarry_past_a_nearer_foe() -> void:
	# Arrange: his quarry fifty metres off, another foe at his elbow.
	var battle := Battlefield.new()
	tree.root.add_child(battle)
	var quarry := _man("trojan_spearman")
	quarry.global_position = Vector3(0.0, 0.0, -50.0)
	var man := _man("pandarus", {"quarry": quarry, "engage_range": 60.0})
	man.battle = battle
	# Act
	man.call("_choose_target")
	# Assert
	eq(man.target, quarry)
	check(float(Data.characters["roles"]["pandarus"]["farthest"]) >= 50.0, "his arrows go as far as he stands")
	for n: Node in [man, quarry, battle]:
		n.free()


func test_the_stone_and_the_robe_are_things_with_a_shape() -> void:
	for kind: StringName in [&"stone", &"robe"]:
		var mesh := Tools.mesh(kind)
		check(mesh != null and mesh.get_aabb().size.length() > 0.3, "%s has a shape" % kind)
	# (A stone he can get both hands about: 0.41 m between his palms.)
	near(Tools.mesh(&"stone").get_aabb().size.x, 0.41, 0.12)
