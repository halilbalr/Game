extends TestCase
## Sheep with legs that carry them: whoever moves one need only move it, and
## its feet keep step; one at the grass reaches it, one at rest lies on the
## ground and not in it.


func _sheep(kind: Sheep.Kind = Sheep.Kind.EWE) -> Sheep:
	var s := Sheep.new()
	s.raise(kind)
	tree.root.add_child(s)
	s.set_process(false)
	return s


func test_every_kind_stands_on_four_feet() -> void:
	for kind: Sheep.Kind in [Sheep.Kind.EWE, Sheep.Kind.RAM, Sheep.Kind.LAMB]:
		var s := _sheep(kind)
		for f in 30:
			s.live(0.05)
		for i in 4:
			near(s.sole(i).y, 0.0, 0.01, "kind %d, foot %d" % [kind, i])
		s.free()


func test_a_foot_set_down_stays_while_it_passes_over_it() -> void:
	for pace: float in [0.9, 2.8]:
		# Arrange: moved by hand, and well under way.
		var s := _sheep()
		for f in 120:
			s.position.z -= pace / 60.0
			s.live(1.0 / 60.0)
		# Act
		var slid := 0.0
		var highest := 0.0
		var down := 0
		for f in 180:
			var before: Array[Vector3] = []
			for i in 4:
				before.append(s.sole(i))
			s.position.z -= pace / 60.0
			s.live(1.0 / 60.0)
			for i in 4:
				var now := s.sole(i)
				highest = maxf(highest, now.y)
				if before[i].y < 0.002 and now.y < 0.002:
					down += 1
					slid = maxf(slid, absf(now.z - before[i].z))
		# Assert
		check(down > 200, "its feet are on the ground at %.1f m/s (%d)" % [pace, down])
		check(slid < 0.012, "and stay where they were set (%.3f m a frame at most)" % slid)
		check(highest > 0.04, "and are lifted between (%.2f m)" % highest)
		s.free()


func test_one_set_down_elsewhere_did_not_run_there() -> void:
	var s := _sheep()
	s.live(0.02)
	s.position = Vector3(40.0, 0.0, 0.0)
	s.live(0.02)
	near(s.pace, 0.0, 0.01, "its pace")
	s.free()


func test_at_the_grass_its_nose_is_down_in_it() -> void:
	# Arrange
	var s := _sheep()
	for f in 60:
		s.live(0.05)
	var up := s.muzzle().y
	# Act
	s._graze = 1.0
	s._next = 99.0
	for f in 100:
		s.live(0.05)
	# Assert
	check(up > 0.8, "standing it holds its head up (%.2f m)" % up)
	check(s.muzzle().y < 0.22 and s.muzzle().y > 0.0, "grazing its nose is at the grass (%.2f m)" % s.muzzle().y)
	s.free()


func test_at_rest_it_lies_on_the_ground_and_not_in_it() -> void:
	var s := _sheep()
	s.mood = Sheep.Mood.REST
	for f in 60:
		s.live(0.05)
	var belly := s._at(Sheep.BODY, Vector3(0.0, 0.425, 0.0)).y
	check(belly > -0.03 and belly < 0.14, "the belly is on the ground (%.2f m)" % belly)
	for i in 4:
		check(s.sole(i).y > -0.04, "foot %d is not under it (%.2f m)" % [i, s.sole(i).y])
	s.free()


func test_every_point_of_its_skin_hangs_wholly_on_its_bones() -> void:
	for kind: Sheep.Kind in [Sheep.Kind.EWE, Sheep.Kind.RAM, Sheep.Kind.LAMB]:
		var arrays := Sheep._mesh(kind).surface_get_arrays(0)
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var worst := 0.0
		for v in weights.size() / 4:
			worst = maxf(worst, absf(weights[v * 4] + weights[v * 4 + 1] + weights[v * 4 + 2] + weights[v * 4 + 3] - 1.0))
		check(worst < 0.01, "kind %d: the weights add up to one (%.3f off at most)" % [kind, worst])
