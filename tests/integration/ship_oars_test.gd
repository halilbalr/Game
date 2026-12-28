extends TestCase
## The ship's oars and the men at them: every manned oar runs from its
## oarlock through the rower's two hands, at every point of the stroke.

const GRIP_TOLERANCE := 0.06
## How near the loom's middle a hand is that holds it (m), how far up the back
## of it looks, and how far apart two hands are that do not lie on each other.
const ON_LOOM := 0.03
const PALM_DOWN := 0.6
const HAND_WIDTH := 0.1
## The middle of the blade from the oarlock (m).
const BLADE_AT := 3.7


func _ship() -> Ship:
	var ship := Ship.new()
	tree.root.add_child(ship)
	return ship


## Lets the figures pose and the ship lay its oars: drawing frames, not physics ones.
func _settle(count: int) -> void:
	for i in count:
		await tree.process_frame


## Distance from the midpoint of a rower's hands to the line of his oar.
func _grip_error(ship: Ship, station: int) -> float:
	var hull: Node3D = ship.get("_hull")
	var rower: Humanoid = (ship.get("_manned") as Dictionary)[station]
	var g := rower.grip_points()
	var grip := hull.to_local((g[0] + g[1]) * 0.5)
	var xf := ship.oar_transform(station)
	var axis := xf.basis.x.normalized()
	var rel := grip - xf.origin
	return (rel - axis * rel.dot(axis)).length()


func test_every_manned_oar_passes_through_the_rowers_hands() -> void:
	var ship := _ship()
	var manned: Dictionary = ship.get("_manned")
	check(manned.size() >= 8, "the benches are manned (%d)" % manned.size())
	ship.set_physics_process(false)
	for phase: float in [0.0, 1.3, 2.6, 4.4]:
		for r in ship.rowers:
			r.row_phase = phase
			r.settle()
		await _settle(3)
		for station: int in manned:
			var err := _grip_error(ship, station)
			check(err < GRIP_TOLERANCE, "station %d at phase %.1f: hands %.3f m off the oar" % [station, phase, err])
	ship.queue_free()


func test_each_hand_lies_over_the_loom_the_back_of_it_up() -> void:
	# (Both used to be held as if about something upright, the oar going by
	# one of them.)
	var ship := _ship()
	var hull: Node3D = ship.get("_hull")
	ship.set_physics_process(false)
	for phase: float in [0.0, 1.3, 2.6, 4.4]:
		for r in ship.rowers:
			r.row_phase = phase
			r.settle()
		await _settle(3)
		for station: int in ship.get("_manned"):
			var rower: Humanoid = (ship.get("_manned") as Dictionary)[station]
			var xf := ship.oar_transform(station)
			var axis := xf.basis.x.normalized()
			var g := rower.grip_points()
			for i in 2:
				var rel := hull.to_local(g[i]) - xf.origin
				var off := (rel - axis * rel.dot(axis)).length()
				check(off < ON_LOOM, "station %d at phase %.1f: hand %d is %.3f m off the loom" % [station, phase, i, off])
				check(rower.hand_back(i == 0).y > PALM_DOWN, "station %d at phase %.1f: the back of hand %d looks up (%.2f)" % [station, phase, i, rower.hand_back(i == 0).y])
			check(g[0].distance_to(g[1]) > HAND_WIDTH, "station %d: one hand beside the other" % station)
	ship.queue_free()


func test_the_blade_is_drawn_through_the_water_and_goes_back_clear_of_it() -> void:
	var ship := _ship()
	ship.set_physics_process(false)
	var sea := ship.global_position.y
	var hull: Node3D = ship.get("_hull")
	for part: Array in [[0.0, true], [PI, false]]:
		for r in ship.rowers:
			r.row_phase = part[0]
			r.settle()
		await _settle(3)
		for station: int in ship.get("_manned"):
			var blade := hull.to_global(ship.oar_transform(station) * Vector3(BLADE_AT, 0.0, 0.0)).y - sea
			check(blade < -0.05 if part[1] else blade > 0.15, "station %d, %s: its blade %.2f m over the water" % [station, "the drive" if part[1] else "the recovery", blade])
			check(blade > -0.8, "station %d: no deeper than an oar goes (%.2f)" % [station, blade])
	ship.queue_free()


func test_an_oar_reaches_inboard_to_its_rowers_hands() -> void:
	var ship := _ship()
	await _settle(3)
	var hull: Node3D = ship.get("_hull")
	for station: int in ship.get("_manned"):
		var rower: Humanoid = (ship.get("_manned") as Dictionary)[station]
		var g := rower.grip_points()
		var reach := hull.to_local((g[0] + g[1]) * 0.5).distance_to(ship.oar_transform(station).origin)
		# The oar's handle reaches 1.3 m inboard of the oarlock.
		check(reach < 1.3, "station %d: hands %.2f m from the oarlock" % [station, reach])
	ship.queue_free()


func test_lost_rowers_let_their_oars_trail() -> void:
	var ship := _ship()
	await frames(2)
	var before := ship.rowers.size()
	ship.lose_rowers(2)
	await frames(2)
	eq(ship.rowers.size(), before - 2, "two men taken from the benches")
	var lost: Dictionary = ship.get("_lost")
	eq(lost.size(), 2, "their two oars trail")
	ship.queue_free()


func test_a_rower_taken_alive_leaves_his_oar_and_the_crew() -> void:
	# Arrange
	var ship := _ship()
	await frames(2)
	var before := ship.rowers.size()
	var man: Humanoid = ship.rowers.back()
	# Act: Scylla's jaws close on him.
	ship.release_rower(man)
	await frames(2)
	# Assert: off the crew and his bench, his hands off the oar, but still
	# in the world for whatever carries him off.
	eq(ship.rowers.size(), before - 1, "one man fewer at the oars")
	check(not ship.rowers.has(man), "he is no longer one of the crew")
	check(is_instance_valid(man) and man.is_inside_tree(), "he is still there, alive")
	eq((ship.get("_lost") as Dictionary).size(), 1, "his oar trails alongside")
	check(not (ship.get("_manned") as Dictionary).values().has(man), "his bench is empty")
	check(man.reach_l == null and man.reach_r == null, "his hands have let go")
	ship.queue_free()


func test_lens_water_never_holds_more_than_its_drops() -> void:
	var lens := LensWater.new()
	tree.root.add_child(lens)
	for i in 5:
		lens.splash(1.0)
	var drops: Array = lens.get("_drops")
	check(drops.size() <= LensWater.MAX_DROPS, "drops %d" % drops.size())
	check(drops.size() > 0, "a splash leaves drops")
	lens.queue_free()


func test_the_deck_grain_moves_with_the_ship() -> void:
	# Arrange: a material patterned in world space stays put while the ship
	# sails over it, so the planks would seem to slide along the deck.
	var mesh := Ship.hull_mesh()
	var world_bound: Array[String] = []
	# Act
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as ShaderMaterial
		if m == null or m.shader == null:
			continue
		var has_space := false
		for u: Dictionary in m.shader.get_shader_uniform_list():
			has_space = has_space or u["name"] == "local_space"
		# An unset parameter reads as null: the shader's default, world space.
		if has_space and m.get_shader_parameter("local_space") != true:
			world_bound.append(m.shader.resource_path.get_file())
	# Assert
	check(world_bound.is_empty(), "patterned in the world, not the hull: %s" % ", ".join(world_bound))


func test_a_ship_that_strikes_rock_is_fended_off_it() -> void:
	# Arrange: a wall of rock east of x = 3, the ship heading east toward it.
	var ship := _ship()
	ship.ground = func(x: float, _z: float) -> float: return 6.0 if x > 3.0 else -20.0
	ship.place(Vector3(-8.0, 0.0, 0.0), -PI * 0.5)
	ship.autopilot_to = Vector3(60.0, 0.0, 0.0)
	var pushed := [INF]
	ship.struck_rock.connect(func(_s: float) -> void:
		if pushed[0] == INF:
			pushed[0] = ship.drift.x)
	# Act
	for i in 240:
		await tree.physics_frame
	# Assert: the first blow sets her drifting back off the rock (west).
	check(pushed[0] != INF, "she reached the rock")
	check(pushed[0] < -0.5, "the crew fend her off (drift %.2f)" % pushed[0])
	ship.queue_free()
