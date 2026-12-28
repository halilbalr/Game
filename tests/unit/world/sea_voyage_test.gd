extends TestCase
## The sea levels: the water surface, the islands' ground and the cave.

const RAFT := preload("res://src/missions/mission_raft.gd")


func test_sea_height_stays_within_the_summed_amplitudes() -> void:
	var sea := Sea.new()
	var most := 0.0
	for w: Array in Sea.WAVES:
		most += float(w[3])
	for i in 40:
		sea.time = i * 0.37
		var h := sea.height(i * 13.1 - 200.0, i * 7.3 + 50.0)
		check(absf(h) <= most + 1e-4, "height %f at step %d" % [h, i])
	sea.free()


func test_the_drawn_waves_are_the_waves_the_ship_rides() -> void:
	# Arrange: the shader's wave table (W0, W1, ...) and Sea.WAVES.
	var text := FileAccess.get_file_as_string("res://assets/shaders/sea.gdshader")
	var re := RegEx.create_from_string("const vec4 W(\\d) = vec4\\(([^)]*)\\);")
	var drawn := {}
	for m: RegExMatch in re.search_all(text):
		drawn[int(m.get_string(1))] = Array(m.get_string(2).split(",")).map(func(v: String) -> float: return float(v))
	# Act / Assert
	check(drawn.size() == Sea.WAVES.size(), "as many waves drawn (%d) as ridden (%d)" % [drawn.size(), Sea.WAVES.size()])
	for i in Sea.WAVES.size():
		var w: Array = Sea.WAVES[i]
		var d: Array = drawn.get(i, [0.0, 0.0, 0.0, 0.0])
		for k in 4:
			near(float(d[k]), float(w[k]), 1e-4, "wave %d, value %d" % [i, k])
	check(text.contains("wave(W%d, p)" % (Sea.WAVES.size() - 1)), "the last wave is summed in the shader")


func test_sea_height_is_flat_without_swell() -> void:
	var sea := Sea.new()
	sea.swell = 0.0
	sea.time = 12.5
	near(sea.height(31.0, -77.0), 0.0, 1e-6)
	sea.free()


func test_the_sea_lies_down_and_goes_in_under_a_river() -> void:
	# Arrange: the Phaeacians' river, and the swell off their shore.
	var course: PackedVector3Array = RAFT.course()
	var up := Vector2(course[0].x, course[0].z)
	var sea := Sea.new()
	sea.swell = 1.3
	sea.set_inlet(RAFT.MOUTH, up, 11.0)
	# Act / Assert: no crest stands over the river, from bank to bank.
	for i in 60:
		sea.time = i * 0.71
		for p in course:
			if p.y < 0.03:
				continue
			for off: float in [-7.0, 0.0, 7.0]:
				var h := sea.height(p.x, p.z + off)
				check(h < p.y - 0.1, "at %.0f, %.0f: the sea at %.2f, the river at %.2f" % [p.x, off, h, p.y])
	# And out at sea it is as it was.
	var open := Sea.new()
	open.swell = 1.3
	open.time = sea.time
	near(sea.height(2000.0, -872.0), open.height(2000.0, -872.0), 1e-4, "out at sea")
	# The shader gives way as the script does.
	var text := FileAccess.get_file_as_string("res://assets/shaders/sea.gdshader")
	for said: String in ["smoothstep(-14.0, 1.0, along) * side", "0.35 * calm + 2.4 * smoothstep(5.0, 30.0, along) * side"]:
		check(text.contains(said), "drawn as it is reckoned: %s" % said)
	sea.free()
	open.free()


func test_whirlpool_sinks_the_water_deepest_at_its_eye() -> void:
	var sea := Sea.new()
	sea.swell = 0.0
	sea.vortex = Vector4(-50.0, -950.0, 60.0, 9.0)
	near(sea.height(-50.0, -950.0), -9.0, 1e-4, "eye")
	var mid := sea.height(-20.0, -950.0)
	var edge := sea.height(70.0, -950.0)
	check(mid < edge and mid > -9.0, "funnel deepens toward the eye (%f, %f)" % [mid, edge])
	near(sea.height(800.0, -950.0), 0.0, 0.05, "far off")
	sea.free()


func test_island_flats_hold_their_height() -> void:
	var isle := Island.new(Vector2.ZERO, Vector2(250.0, 195.0), 58.0, 11)
	isle.flats.append([Vector2(40.0, 108.0), 22.0, 14.0])
	near(isle.height(40.0, 108.0), 14.0, 1e-4, "middle of the flat")
	near(isle.height(55.0, 115.0), 14.0, 1e-4, "inside its radius")


func test_island_sinks_below_the_sea_past_its_coast() -> void:
	var isle := Island.new(Vector2(-420.0, 640.0), Vector2(120.0, 90.0), 20.0, 3)
	check(isle.height(-420.0, 640.0) > 0.0, "the middle is dry land")
	check(isle.height(-420.0 + 200.0, 640.0) < 0.0, "out past the coast is sea")
	eq(isle.height(-400.0, 610.0), isle.height(-400.0, 610.0), "deterministic")


func test_cave_doorway_is_wide_enough_to_walk_through() -> void:
	# The shell's two sides at the doorway, at a man's height.
	var gap := asin(Cave.DOOR_W * 0.5 / Cave.R)
	var left := Cave.shell(-gap, 1.0, 0.0)
	var right := Cave.shell(gap, 1.0, 0.0)
	check(left.distance_to(right) > 5.0, "door width %f" % left.distance_to(right))
	check(Cave.DOOR_H > 2.5, "door height")


func test_sea_floor_falls_away_below_the_strand() -> void:
	# Arrange: an island and a bearing from its middle out to sea.
	var isle := Island.new(Vector2.ZERO, Vector2(120.0, 90.0), 20.0, 3)
	var under := 0
	# Act / assert: once under water, the bottom is never a shallow bar near the surface.
	for i in 120:
		var h := isle.height(i * 1.5, 0.0)
		if h < 0.0:
			under += 1
			check(h < -0.6, "at %.0f m the bottom is %.2f m, a bar the troughs would show" % [i * 1.5, h])
	check(under > 10, "the bearing reaches open water")


## On an island's shore a man stands in the sea as he would in a river; on the
## dry beach, on a deck over the bottom, or where no sea is, he does not.
func test_the_sea_can_be_waded_along_a_shore() -> void:
	# Arrange
	var world := SeaWorld.new()
	world.sea = Sea.new()
	world.sea.swell = 0.0
	world.islands.append(Island.new(Vector2.ZERO, Vector2(120.0, 90.0), 20.0, 3))
	SeaWorld.here = world
	# Act: out from the middle to the first ground 0.6 m under.
	var x := 0.0
	while x < 400.0 and world.ground_height(x, 0.0) > -0.6:
		x += 0.25
	var foot := Vector3(x, world.ground_height(x, 0.0), 0.0)
	# Assert
	check(Water.depth_at(foot) >= 0.6, "%.2f m of sea over his feet" % Water.depth_at(foot))
	near(Water.surface_at(foot), 0.0, 1e-4, "and its face is where the sea is")
	near(Water.depth_at(Vector3(0.0, world.ground_height(0.0, 0.0), 0.0)), 0.0, 1e-6, "none inland")
	near(Water.depth_at(Vector3(x, foot.y + 0.58, 0.0)), 0.0, 1e-6, "none for one on a plank over it")
	SeaWorld.here = null
	near(Water.depth_at(foot), 0.0, 1e-6, "and none where there is no sea")
	world.sea.free()
	world.free()
