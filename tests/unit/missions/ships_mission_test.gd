extends TestCase
## The fight at the ships as its data and its stage have it.


func test_every_line_the_script_speaks_is_there_and_recorded() -> void:
	var data := Data.mission("ships")
	var script := FileAccess.get_file_as_string("res://src/missions/mission_ships.gd")
	var spoken := RegEx.new()
	spoken.compile("(?:speak|speak_over|_speak_flag)\\(\"([a-z_]+)\"")
	var n := 0
	for m in spoken.search_all(script):
		var key := m.get_string(1)
		n += 1
		check((data["lines"] as Dictionary).has(key), "line %s" % key)
		check(ResourceLoader.exists("res://assets/audio/voice/ships/%s.wav" % key), "voice of %s" % key)
	check(n >= 20, "the script speaks (%d lines)" % n)


func test_every_word_and_objective_the_script_shows_is_there() -> void:
	var data := Data.mission("ships")
	var script := FileAccess.get_file_as_string("res://src/missions/mission_ships.gd")
	for pair: Array in [["[^_]text\\(\"([a-z_]+)\"", "text"], ["[^_.]objective\\(\"([a-z_0-9]+)\"", "objectives"]]:
		var found := RegEx.new()
		found.compile(pair[0])
		for m in found.search_all(script):
			check((data[pair[1]] as Dictionary).has(m.get_string(1)), "%s %s" % [pair[1], m.get_string(1)])


func test_men_with_fire_stop_beside_the_sterns_within_reach_of_a_pike() -> void:
	# The place a man throws from, measured from the rail nearest to it.
	var reach := float(Data.weapons["pike"]["reach"])
	var eye := FightingShip.DECK_Y + 1.75
	for i in MissionShips.SPOTS.size():
		var x := MissionShips.SPOTS[i]
		var best := INF
		for ship in 3:
			var off := x - (ship - 1) * MissionShips.APART
			var from := Vector3(clampf(off, -1.2, 1.2), eye, MissionShips.SHIP_Z - 7.6)
			best = minf(best, from.distance_to(Vector3(off, 1.2, MissionShips.SPOT_Z)))
		check(best < reach + 0.3, "spot %d: %.1f m from the nearest rail" % [i, best])


func test_the_ground_under_the_ships_is_level_and_dry() -> void:
	var isle := MissionShips.land()
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [96.0, 104.0, 112.0]:
			var h := isle.height(x, z)
			check(h > 0.5 and h < 1.4, "ground at (%.0f, %.0f) is %.2f m" % [x, z, h])
	check(isle.height(0.0, 150.0) < 0.0, "the sea is before their bows")


func test_the_way_up_to_the_decks_goes_by_the_foot_of_the_plank() -> void:
	# Arrange: the strand as it is built, and one who has fallen beside a plank.
	var m: SeaMission = MissionShips.new()
	m.sea_world = SeaWorld.new()
	tree.root.add_child(m.sea_world)
	m.sea_world.setup("day")
	m.build_islands()
	var map: RID = m.sea_world.get_world_3d().navigation_map
	# (The map is made ready beside the game, a few frames after the bake.)
	for i in 90:
		await frames(1)
		if not NavigationServer3D.map_get_path(map, m.call("_foot", 1.0), m.call("deck", 1, 0.0, 3.0), true).is_empty():
			break
	for side: float in [-1.0, 1.0]:
		var foot: Vector3 = m.call("_foot", side)
		for along: float in [-1.9, 1.9]:
			var from := foot + Vector3(-side * 1.6, 0.0, along)
			# Act
			var path := NavigationServer3D.map_get_path(map, from, m.call("deck", 1, 0.0, 3.0), true)
			# Assert: he comes on to it from its end, not up over its side.
			var end := INF
			for i in path.size() - 1:
				end = minf(end, Geometry3D.get_closest_point_to_segment(foot, path[i], path[i + 1]).distance_to(foot))
			check(not path.is_empty() and path[-1].distance_to(m.call("deck", 1, 0.0, 3.0)) < 1.5, "there is a way up")
			check(end < 1.0, "from beside the plank (%s) he goes round to its foot: %.1f m from it at the nearest" % [str(from.round()), end])
	m.sea_world.queue_free()
	m.free()
	await frames(2)

func test_the_planks_are_walked_down_as_well_as_up() -> void:
	# Arrange: the strand, and bodies as broad and as nimble as the hero's, at
	# the head and at the foot of either plank.
	var m: SeaMission = MissionShips.new()
	m.sea_world = SeaWorld.new()
	tree.root.add_child(m.sea_world)
	m.sea_world.setup("day")
	m.build_islands()
	var y: float = m.fleet[1].position.y + FightingShip.DECK_Y
	var walkers: Array = []
	for side: float in [-1.0, 1.0]:
		for across: float in [-0.6, 0.0, 0.6]:
			var deck := Vector3(side * MissionShips.APART, y + 0.05, MissionShips.SHIP_Z - 3.0 + across)
			var sand := Vector3(side * (MissionShips.APART + 8.4), 0.0, deck.z)
			sand.y = m.sea_world.ground_height(sand.x, sand.z) + 0.1
			for way: Array in [["down", deck, sand], ["up", sand, deck]]:
				var man := _walker()
				m.sea_world.add_child(man)
				man.global_position = way[1]
				walkers.append([man, way[0], way[2], signf(way[2].x - way[1].x), way[1]])
	# Act: they walk straight on, and do not jump.
	for i in 240:
		await tree.physics_frame
		for w: Array in walkers:
			var man: CharacterBody3D = w[0]
			man.velocity = Vector3(w[3] * 3.0, man.velocity.y - 0.3, 0.0)
			man.move_and_slide()
	# Assert
	for w: Array in walkers:
		var at: Vector3 = (w[0] as Node3D).global_position
		check((at.x - (w[2] as Vector3).x) * float(w[3]) > -0.4, "%s the plank from %s he comes to %s" % [w[1], w[4], at])
	m.sea_world.queue_free()
	m.free()
	await frames(2)


## A body like the hero's (see Player), that nothing but the world stops.
func _walker() -> CharacterBody3D:
	var man := CharacterBody3D.new()
	var round_him := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.76
	round_him.shape = shape
	round_him.position.y = 0.88
	man.add_child(round_him)
	man.floor_snap_length = 0.45
	man.floor_max_angle = deg_to_rad(50.0)
	man.collision_layer = 0
	man.collision_mask = 1
	return man


func test_he_who_falls_between_two_hulls_climbs_up_by_a_rope() -> void:
	# Arrange: two of the ships, as they lie, and a man on the sand between them.
	var left := FightingShip.new()
	var middle := FightingShip.new(true)
	for one: FightingShip in [left, middle]:
		tree.root.add_child(one)
		one.rotation.y = PI
	left.position = Vector3(-MissionShips.APART, 0, 0)
	var brink := left.rope(-1.0)
	check(brink.x > -MissionShips.APART and brink.x < -MissionShips.APART * 0.5, "the rope hangs into the gap: %.2f" % brink.x)
	# Act and assert: the way the deed carries him, and the hands with him.
	near(MissionShips.climbing(brink, Vector3(brink.x + 0.9, 0, brink.z + 0.4), 0.0, 1.0, 0.0).y, 0.0, 0.01, "from the sand")
	var last := 0.0
	for i in 22:
		var at := MissionShips.climbing(brink, Vector3(brink.x + 0.9, 0, brink.z + 0.4), 0.0, 1.0, i * 0.1)
		check(at.y >= last - 0.001, "always upward (%.1f s)" % (i * 0.1))
		last = at.y
	var end := MissionShips.climbing(brink, Vector3(brink.x + 0.9, 0, brink.z + 0.4), 0.0, 1.0, Handwork.contact(&"climb_rope"))
	check(end.y >= brink.y, "onto the deck: %.2f over %.2f" % [end.y, brink.y])
	check(end.x < brink.x - 0.5, "well in from her side")
	left.queue_free()
	middle.queue_free()
	await frames(1)


func test_he_who_falls_outside_the_ships_finds_his_way_up_the_plank() -> void:
	# Arrange: men on the sand under either plank, beside it and far from it.
	var m: SeaMission = MissionShips.new()
	m.sea_world = SeaWorld.new()
	tree.root.add_child(m.sea_world)
	m.sea_world.setup("day")
	m.build_islands()
	var men: Array = []
	for side: float in [-1.0, 1.0]:
		for off: Vector2 in [Vector2(2.6, 0.0), Vector2(2.6, 0.9), Vector2(3.4, -0.6), Vector2(3.0, 2.2), Vector2(4.0, -5.0), Vector2(9.0, 3.0)]:
			var man := _walker()
			m.sea_world.add_child(man)
			var at := Vector3(side * (MissionShips.APART + off.x), 0.0, MissionShips.SHIP_Z - 3.0 + off.y)
			at.y = m.sea_world.ground_height(at.x, at.z) + 0.1
			man.global_position = at
			men.append([man, at])
	# Act: each goes where he is told until he is aboard, a quarter of a minute.
	var y: float = m.fleet[1].position.y + FightingShip.DECK_Y
	for i in 900:
		await tree.physics_frame
		for one: Array in men:
			var man: CharacterBody3D = one[0]
			if man.global_position.y > y - 0.3 and absf(man.global_position.x) < MissionShips.APART + 1.5:
				continue
			var way: Vector3 = m.by_the_plank(man.global_position) - man.global_position
			way.y = 0.0
			way = way.limit_length(1.0) * 3.2
			man.velocity = Vector3(way.x, man.velocity.y - 0.3, way.z)
			man.move_and_slide()
	# Assert
	for one: Array in men:
		var at: Vector3 = (one[0] as Node3D).global_position
		check(at.y > y - 0.3 and absf(at.x) < MissionShips.APART + 1.5, "from %s he comes to %s" % [one[1], at])
	m.sea_world.queue_free()
	m.free()
	await frames(2)
