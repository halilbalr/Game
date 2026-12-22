extends TestCase
## The white team of Rhesus: horses with legs that carry them. A foot on the
## ground stays where it was set down while the horse goes over it, no hoof
## sinks into the turf or hangs over it, and two led by one man go abreast.


func _horse() -> TeamHorse:
	var h := TeamHorse.new()
	tree.root.add_child(h)
	h.build()
	return h


## The sole of leg [param i], in the world.
func _sole(h: TeamHorse, i: int) -> Vector3:
	return h._knees[i].to_global(Vector3(0.0, -(TeamHorse.HOCK if i < 2 else TeamHorse.KNEE), 0.0))


func test_standing_he_has_four_feet_on_the_ground() -> void:
	var h := _horse()
	for f in 40:
		h.go(0.0, 0.05)
	for i in 4:
		near(_sole(h, i).y, 0.0, 0.01, "foot %d" % i)
	h.free()


func test_a_foot_set_down_stays_while_he_passes_over_it() -> void:
	for pace: float in [1.4, 4.4]:
		# Arrange: well under way.
		var h := _horse()
		for f in 120:
			h.position.z -= pace / 60.0
			h.go(pace, 1.0 / 60.0)
		# Act
		var slid := 0.0
		var lowest := 1.0
		var highest := 0.0
		var down := 0
		for f in 240:
			var was: Array[Vector3] = []
			for i in 4:
				was.append(_sole(h, i))
			h.position.z -= pace / 60.0
			h.go(pace, 1.0 / 60.0)
			for i in 4:
				var now := _sole(h, i)
				lowest = minf(lowest, now.y)
				highest = maxf(highest, now.y)
				if was[i].y < 0.01 and now.y < 0.01:
					down += 1
					slid = maxf(slid, absf(now.z - was[i].z) * 60.0)
		# Assert
		check(down > 200, "at %.1f m/s his feet are on the ground (%d)" % [pace, down])
		check(slid < 0.35 * pace, "at %.1f m/s a standing foot slides %.2f m/s" % [pace, slid])
		check(lowest > -0.03, "at %.1f m/s no hoof digs in (%.3f)" % [pace, lowest])
		check(highest > 0.08, "at %.1f m/s they are lifted (%.3f)" % [pace, highest])
		h.free()


func test_two_led_by_one_man_go_abreast_and_stop_short_of_him() -> void:
	# Arrange: both from the picket line, the man off to one side.
	var a := _horse()
	var b := _horse()
	a.position = Vector3(1.1, 0.0, 0.0)
	b.position = Vector3(-1.1, 0.0, 0.0)
	var man := Vector3(6.0, 0.0, -3.0)
	var nearest := INF
	# Act: he walks off, then stands.
	for f in 900:
		if f < 500:
			man += Vector3(0.3, 0.0, -1.0).normalized() * 3.0 / 60.0
		TeamHorse.lead([b, a] as Array[TeamHorse], man, 4.6, 2.6, 1.0 / 60.0)
		if f > 200:
			nearest = minf(nearest, a.position.distance_to(b.position))
	# Assert
	check(nearest > 0.75, "never inside each other (%.2f m)" % nearest)
	for h: TeamHorse in [a, b]:
		var off := h.position.distance_to(man)
		check(off > 2.0 and off < 3.6, "%.2f m behind him" % off)
		check((-h.basis.z).angle_to(man - h.position) < 0.5, "his head toward him")
		check(h._pace < 0.1, "and standing")
	a.free()
	b.free()
