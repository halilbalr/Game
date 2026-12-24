extends TestCase
## The rules men fight by together (src/combat/tactics.gd).

var cfg: Dictionary = {}


func _cfg() -> Dictionary:
	return Data.tuning.get("tactics", {})


func test_men_waiting_round_an_enemy_spread_evenly_and_never_wider_than_the_arc() -> void:
	# Arrange / Act
	var two := Tactics.ring_angles(2, 0.0, 0.75, 2.2)
	var many := Tactics.ring_angles(9, 0.0, 0.75, 2.2)
	# Assert
	near(two[1] - two[0], 0.75, 0.001, "two men a step apart")
	near(two[0] + two[1], 0.0, 0.001, "either side of the middle")
	for a in many:
		check(absf(a) <= 2.2 + 0.001, "within the arc (%.2f)" % a)
	near(many[1] - many[0], many[8] - many[7], 0.001, "evenly spaced")


func test_each_man_keeps_the_place_in_the_ring_he_stands_nearest() -> void:
	# Arrange: three men at bearings left, middle and right of a facing of 0.
	var bearings := PackedFloat32Array([-1.0, 0.1, 1.2])
	# Act / Assert
	eq(Tactics.ring_index(-1.0, bearings, 0.0), 0, "the leftmost takes the first place")
	eq(Tactics.ring_index(0.1, bearings, 0.0), 1, "the middle one the middle")
	eq(Tactics.ring_index(1.2, bearings, 0.0), 2, "the rightmost the last")


func test_men_share_out_enemies_and_guard_their_leader() -> void:
	var c := _cfg()
	# Arrange / Act / Assert
	check(Tactics.target_score(4.0, 0, false, c) < Tactics.target_score(6.0, 0, false, c), "nearer is better")
	check(Tactics.target_score(4.0, 3, false, c) > Tactics.target_score(6.0, 0, false, c), "one pressed by three is worth less than a free one a little further")
	near(Tactics.target_score(4.0, 1, false, c), 4.0, 0.001, "a second man on him costs nothing")
	check(Tactics.target_score(9.0, 0, true, c) < Tactics.target_score(5.0, 0, false, c), "one at the leader's throat comes first")


func test_nerve_drains_when_outnumbered_or_badly_hurt_and_returns_when_not() -> void:
	var c := _cfg()
	# Arrange / Act
	var outnumbered := Tactics.nerve_drift(1.0, 0, 3, 1.0, 1.0, 1.0, c)
	var hurt := Tactics.nerve_drift(1.0, 2, 2, 0.2, 1.0, 1.0, c)
	var even := Tactics.nerve_drift(0.5, 2, 2, 1.0, 1.0, 1.0, c)
	var hard := Tactics.nerve_drift(1.0, 0, 3, 1.0, 2.0, 1.0, c)
	# Assert
	check(outnumbered < 1.0, "outnumbered three to none, it drains (%.2f)" % outnumbered)
	check(hurt < 1.0, "badly hurt, it drains (%.2f)" % hurt)
	check(even > 0.5, "at even odds and whole, it comes back (%.2f)" % even)
	check(hard > outnumbered, "a harder man loses less (%.2f against %.2f)" % [hard, outnumbered])
	near(Tactics.nerve_drift(0.01, 0, 9, 0.1, 1.0, 5.0, c), 0.0, 0.0001, "never below nothing")


func test_low_nerve_falters_and_lower_breaks() -> void:
	var c := _cfg()
	# Act / Assert
	eq(Tactics.mood_for(0.8, c), &"steady", "steady")
	eq(Tactics.mood_for(0.2, c), &"falter", "gives ground")
	eq(Tactics.mood_for(0.05, c), &"rout", "runs")
	check(Tactics.nerve_shock(true, 1.0, c) > Tactics.nerve_shock(false, 1.0, c), "a captain's fall shakes men more than a comrade's")


func test_a_practised_man_reads_a_blow_wound_up_and_a_raw_one_does_not() -> void:
	var c := _cfg()
	# Act / Assert
	eq(Tactics.answer_to_windup(1.0, false, 0.3, c), &"step_back", "no shield: he steps back")
	eq(Tactics.answer_to_windup(1.0, true, 0.1, c), &"guard", "with a shield, often he gets it up")
	eq(Tactics.answer_to_windup(0.1, true, 0.3, c), &"", "a raw man does not see it coming")


func test_followers_walk_two_by_two_beside_and_behind_the_leader() -> void:
	# Arrange / Act
	var slots: Array[Vector3] = []
	for i in 6:
		slots.append(Tactics.formation_slot(i, 1.7))
	# Assert
	for p in slots:
		check(p.z > 0.5, "behind him (z %.1f)" % p.z)
		check(absf(p.x) > 0.8, "to one side, not at his heels (x %.1f)" % p.x)
	check(signf(slots[0].x) != signf(slots[1].x), "the first two on either side")
	check(slots[2].z > slots[0].z, "the next pair a rank further back")


func test_a_man_out_of_the_picture_is_told_on_the_side_he_is_on() -> void:
	var look := Basis.IDENTITY  # (looking along -z, his right is +x)
	var half := deg_to_rad(50.0)
	check(Tactics.beyond_view(Vector3.ZERO, look, Vector3(0.5, 0, -3), half) == Vector2.ZERO, "one before him is in the picture")
	var right := Tactics.beyond_view(Vector3.ZERO, look, Vector3(3, 0, 0), half)
	check(right.x > 0.9 and absf(right.y) < 0.1, "one at his right is told at the right (%s)" % right)
	var left := Tactics.beyond_view(Vector3.ZERO, look, Vector3(-3, 0, 0.5), half)
	check(left.x < -0.9 and left.y > 0.0, "one at his left and a little behind, at the left and lower (%s)" % left)
	var back := Tactics.beyond_view(Vector3.ZERO, look, Vector3(0.1, 0, 3), half)
	check(back.y > 0.9, "one behind him, at the bottom (%s)" % back)
	var turned := Tactics.beyond_view(Vector3.ZERO, Basis(Vector3.UP, PI), Vector3(3, 0, 0), half)
	check(turned.x < -0.9, "turned about, the same man is at his left (%s)" % turned)
