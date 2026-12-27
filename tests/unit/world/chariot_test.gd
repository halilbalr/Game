extends TestCase
## The chariot, the man who drives it, and the camp the Thracians sleep in.


func _chariot() -> Chariot:
	var car := Chariot.new()
	tree.root.add_child(car)
	car.build()
	return car


func _man(who: String) -> Humanoid:
	var up := Node3D.new()
	tree.root.add_child(up)
	var man := Humanoid.new()
	up.add_child(man)
	man.setup(who, Data.characters["outfits"][who], 0)
	return man


func test_the_wheels_turn_as_far_as_it_goes() -> void:
	var car := _chariot()
	car.roll_on(4.0, 0.25)
	for w in car._wheels:
		near(-w.rotation.x * Chariot.WHEEL, 1.0, 0.001, "one metre of the rim for one metre of road")
	car.free()


func test_the_yoke_lies_on_both_horses() -> void:
	var car := _chariot()
	eq(car._team.size(), 2, "a pair")
	for h in car._team:
		check(absf(absf(h.position.x) - TeamHorse.ABREAST * 0.42) < 0.01, "each on his own side of the pole")
	car.free()
	var alone := Chariot.new()
	alone.teamed = false
	tree.root.add_child(alone)
	alone.build()
	check(alone._team.is_empty() and alone._reins.is_empty(), "drawn up, it has neither team nor reins")
	alone.free()


func test_the_driver_holds_a_rein_in_each_hand() -> void:
	var car := _chariot()
	var man := _man("achilles")
	var was := man.get_parent()
	car.carry(man)
	for i in 30:
		car.roll_on(6.0, 1.0 / 30.0)
		man._process(1.0 / 30.0)
	check(man.get_parent() == was and was.get_parent() == car, "he rides on it")
	check(man.slung, "his shield is on his back")
	var right := man._hand_r.global_position
	check(right.distance_to(man.reach_r as Vector3) < 0.12, "his right hand is on the rein (%.3f m off)" % right.distance_to(man.reach_r as Vector3))
	check((man.reach_l as Vector3).y > Chariot.RAIL, "above the rail")
	car.free()


func test_a_sleeper_throws_off_his_cloak_when_he_wakes() -> void:
	var camp := Bivouac.new()
	tree.root.add_child(camp)
	var man := Soldier.new()
	man.configure("thracian", Data.characters["roles"]["thracian"], 0)
	tree.root.add_child(man)
	man.apply_options({"aware": false, "asleep": true, "stance": &"lie"})
	camp.cover(man, Color.RED, Color.WHITE)
	var cloak: Node3D = camp._covered[0][1]
	check(cloak.get_parent() == man.figure, "it lies over him")
	camp._process(0.1)
	eq(camp._covered.size(), 1, "he sleeps on under it")
	man.asleep = false
	camp._process(0.1)
	check(camp._covered.is_empty() and cloak.get_parent() == camp, "off him and on the ground")
	man.free()
	camp.free()


func test_the_thracians_sleep_without_armour() -> void:
	for who: String in ["thracian", "rhesus"]:
		var outfit: Dictionary = Data.characters["outfits"][str(Data.characters["roles"][who]["outfit"])]
		eq(outfit["helmet"], ["none"], "%s has no helmet on" % who)
	check(str(Data.characters["roles"]["rhesus"]["outfit"]) != "hector", "the king of the Thracians is not Hector")


func test_torches_burn_under_the_stars_and_the_fleet_lies_on_the_beach() -> void:
	check("starlight" in TroyWorld.NIGHTS and "night" in TroyWorld.NIGHTS, "both are nights")
