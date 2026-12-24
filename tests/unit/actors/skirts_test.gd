extends TestCase
## How the skirts of a tunic and a robe go with the legs in them (see Skirts).

const DOWN := Vector3(0, -1, 0)
const STILL := Vector3.ZERO


func _settled(long: bool, l: Vector3, r: Vector3, knee_l: float, knee_r: float, down := DOWN, knee_high := INF) -> Skirts:
	var s := Skirts.new(long)
	for i in 200:
		s.step(0.016, l, r, knee_l, knee_r, down, STILL, knee_high)
	return s


func test_standing_still_the_cloth_hangs_straight() -> void:
	var s := _settled(true, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
	for a in s.angles:
		check(a.length() < 0.02, "%.3f" % (a.length()))


func test_the_front_goes_with_the_thigh_that_comes_forward() -> void:
	# (Bone 0 is in front, 2 at his left, 4 behind, 6 at his right.)
	var s := _settled(false, Vector3(0.6, 0, 0), Vector3(-0.4, 0, 0), 0.0, 0.0)
	check(s.angles[1].x > 0.5, "%.3f" % s.angles[1].x)
	check(s.angles[0].x > 0.3, "%.3f" % s.angles[0].x)
	check(s.angles[7].x < 0.35, "%.3f" % s.angles[7].x)


func test_the_back_goes_with_the_thigh_that_goes_back() -> void:
	var s := _settled(false, Vector3(0.6, 0, 0), Vector3(-0.4, 0, 0), 0.0, 0.0)
	check(s.angles[5].x < -0.3, "%.3f" % s.angles[5].x)
	check(s.angles[3].x > -0.35 and s.angles[3].x < 0.1, "%.3f" % s.angles[3].x)


func test_no_leg_comes_through_however_fast_he_runs() -> void:
	var s := Skirts.new(false)
	for i in 400:
		var t := i * 0.016 * TAU * 1.6
		var l := Vector3(0.9 * sin(t), 0, 0)
		var r := Vector3(-0.9 * sin(t), 0, 0)
		s.step(0.016, l, r, -0.6, -0.6, DOWN, Vector3(0, 0, 6.0))
		check(s.angles[1].x >= l.x, "%.3f" % s.angles[1].x)
		check(s.angles[7].x >= r.x, "%.3f" % s.angles[7].x)


func test_it_lies_on_a_leg_held_out_to_the_side() -> void:
	# (Out to his left is a turn below nought about z.)
	var s := _settled(false, Vector3(0, 0, -0.35), Vector3.ZERO, 0.0, 0.0)
	check(s.angles[2].y < -0.3, "his left side goes out with it (%.2f)" % s.angles[2].y)
	check(absf(s.angles[6].y) < 0.05, "his right hangs (%.2f)" % s.angles[6].y)


func test_under_one_who_sits_it_lies_along_his_thighs_and_hangs_from_his_knees() -> void:
	var s := _settled(true, Vector3(1.5, 0, 0), Vector3(1.5, 0, 0), -1.5, -1.5)
	for i in Skirts.AROUND:
		check(s.angles[i].x > 1.2 and s.angles[i].x < 1.7, "bone %d of the seat stands at %.2f" % [i, s.angles[i].x])
	for i: int in [0, 1, 7]:
		check(absf(s.angles[Skirts.AROUND + i].x) < 0.2, "%.3f" % (absf(s.angles[Skirts.AROUND + i].x)))


func test_under_one_who_kneels_the_hem_lies_along_the_ground() -> void:
	# Thighs upright, shins flat behind him, his knees on the ground.
	var s := _settled(true, Vector3.ZERO, Vector3.ZERO, -1.5, -1.5, DOWN, 0.05)
	for i in Skirts.AROUND:
		check(s.angles[Skirts.AROUND + i].x < -1.2, "hem %d goes into the ground, at %.2f" % [i, s.angles[Skirts.AROUND + i].x])


func test_on_his_back_the_cloth_lies_on_his_legs() -> void:
	# Down is behind him: it must not hang out of his back.
	var s := _settled(true, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, Vector3(0, 0, 1))
	for a in s.angles:
		check(a.length() < 0.05, "%.3f" % (a.length()))


func test_it_lags_and_comes_to_rest() -> void:
	var s := _settled(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
	for i in 12:
		s.step(0.016, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, DOWN, Vector3(0, 0, 5.0))
	var blown := s.angles[4].x
	check(blown < -0.05, "%.3f" % blown)
	for i in 200:
		s.step(0.016, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, DOWN, STILL)
	check(absf(s.angles[4].x) < 0.01, "%.3f" % (absf(s.angles[4].x)))


func test_a_long_frame_does_not_throw_it_about() -> void:
	var s := Skirts.new(true)
	for dt: float in [0.05, 0.19, 0.4, 0.02, 0.1]:
		s.step(dt, Vector3(0.8, 0, 0), Vector3(-0.3, 0, 0), -0.4, -0.2, DOWN, STILL)
		for a in s.angles:
			check(a.length() < 1.6, "%.3f" % (a.length()))
