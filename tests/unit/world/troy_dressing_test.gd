extends TestCase
## The plain and the town dressed: meadows and the leavings of battle before
## the Scaean Gate, pots and vines at the houses, lamplit windows at night.


## The origins of a list of placements.
func _at(xfs: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for xf: Transform3D in xfs:
		out.append(xf.origin)
	return out


func test_meadows_flower_and_spent_arms_lie_before_the_scaean_gate() -> void:
	# Arrange / Act
	var meadows := Clutter.meadow_spots(1.0)
	var arms := _at(Clutter.spent_arms(1.0))
	var gate: Vector2 = TroyLayout.places()["scaean_gate"]
	var flowers := _at(meadows[0]) + _at(meadows[1])
	# Assert
	check(flowers.size() > 2000, "meadows of flowers on the plain (%d clumps)" % flowers.size())
	check(arms.size() > 150, "spears and arrows in the ground (%d)" % arms.size())
	var near := 0
	for p in flowers:
		if Vector2(p.x, p.z).distance_to(gate) < 260.0:
			near += 1
	check(near > flowers.size() * 0.5, "most meadows lie before the gate (%d of %d)" % [near, flowers.size()])
	var far := 0.0
	for p in arms:
		far = maxf(far, Vector2(p.x, p.z).distance_to(gate))
	check(far < 175.0, "the spent arms lie before the gate (furthest %.0f m)" % far)
	var inside := 0
	for p in flowers + arms:
		if TroyLayout.in_lower_town(p.x, p.z) or TroyLayout.in_citadel(p.x, p.z):
			inside += 1
	eq(inside, 0, "none inside the walls")


func test_a_phone_gets_fewer_of_them() -> void:
	# Arrange / Act
	var full := Clutter.meadow_spots(1.0)
	var light := Clutter.meadow_spots(0.35)
	# Assert
	var a := (full[0] as Array).size() + (full[1] as Array).size()
	var b := (light[0] as Array).size() + (light[1] as Array).size()
	check(b < a * 0.5, "a phone draws about a third as many meadow clumps (%d of %d)" % [b, a])


func test_houses_get_pots_by_the_door_and_vines_up_the_front() -> void:
	# Arrange: forty houses in a row, doors in the middle of their fronts.
	var houses: Array = []
	for i in 40:
		houses.append({"pos": Vector3(-300.0 + i * 12.0, 0.0, -400.0), "yaw": 0.0, "w": 8.0, "d": 7.0, "h": 3.2, "door": 0.0})
	# Act
	var kinds := Clutter.house_spots(houses, 1.0)
	# Assert
	var pots := _at(kinds["planter"])
	var vines := _at(kinds["vine"])
	check(pots.size() >= 8 and vines.size() >= 5, "pots (%d) and vines (%d) at the houses" % [pots.size(), vines.size()])
	for p in pots + vines:
		var from_door := absf(fposmod(p.x + 300.0 + 6.0, 12.0) - 6.0)
		check(from_door > 0.9, "nothing in a doorway (%.2f m from the door)" % from_door)


func test_lamps_burn_in_the_windows_only_at_night() -> void:
	# Arrange
	var atmo := Atmosphere.new()
	tree.root.add_child(atmo)
	var dark := Mats.get_mat(&"dark") as ShaderMaterial
	# Act / Assert
	atmo.apply("night", 1)
	check(float(dark.get_shader_parameter("window_glow")) > 1.0, "lit at night")
	atmo.apply("day", 1)
	near(float(dark.get_shader_parameter("window_glow")), 0.0, 0.0001, "dark by day")
	atmo.free()
