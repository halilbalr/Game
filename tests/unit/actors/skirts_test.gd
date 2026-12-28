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


## A man in plate, whose kilt is not draped cloth: a thigh he lifts takes the
## kilt and the bronze over it along, and does not come through them.
func test_the_kilt_under_plate_goes_with_a_lifted_thigh() -> void:
	# Arrange
	var man := Humanoid.new()
	tree.root.add_child(man)
	man.setup("hector", Data.characters["outfits"]["hector"], 0, "")
	man.settle()
	var kilt := man.find_child("Kilt", true, false) as MeshInstance3D
	check(kilt != null, "he wears a kilt under his plate")
	if kilt == null:
		return
	# Act: the way it reaches before him as he stands, and on one knee.
	var ahead := func() -> float:
		var most := 0.0
		for s in kilt.mesh.get_surface_count():
			for p in Humanoid.posed(kilt, s, 3):
				most = maxf(most, -(man.global_transform.affine_inverse() * p).z)
		return most
	var standing: float = ahead.call()
	man.stance = &"kneel"
	for i in 30:
		man._process(0.05)
	var kneeling: float = ahead.call()
	# Assert
	check(kneeling > standing + 0.07, "on one knee his kilt lies over his thigh (%.2f m before him, %.2f standing)" % [kneeling, standing])
	man.queue_free()


## Under a cloak the cloth behind goes no further back than the cloak hangs.
func test_skirts_stay_within_the_cloak() -> void:
	# Arrange
	var s := Skirts.new()
	s.behind = 0.1
	# Act: one leg far back, as in a stride.
	for i in 40:
		s.step(0.03, Vector3(0.4, 0.0, 0.0), Vector3(-0.6, 0.0, 0.0), 0.0, -0.4, Vector3.DOWN, Vector3.ZERO)
	# Assert
	var least := 0.0
	for i in Skirts.AROUND:
		if cos(TAU * i / Skirts.AROUND) < -0.3:
			least = minf(least, s.angles[i].x)
	check(least >= -0.1001, "it stays within the cloak (%.2f)" % least)
	check(s.angles[0].x > 0.3, "before him it goes with the leg (%.2f)" % s.angles[0].x)
