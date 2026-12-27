extends TestCase
## The paths of the hero's blows (src/combat/blow_path.gd): each starts where
## the hand is, passes where it lands, and comes home, without a jump.

const TIMES := Vector3(0.24, 0.12, 0.4)
const STEP := 1.0 / 60.0


func _rest() -> Dictionary:
	return {"pos": Vector3(0.29, -0.29, -0.46), "rot": Quaternion.from_euler(Vector3(0.95, 0.12, -0.12))}


func test_every_blow_starts_where_the_hand_is_and_comes_home() -> void:
	# Arrange
	var from := {"pos": Vector3(-0.2, -0.3, -0.25), "rot": Quaternion.from_euler(Vector3(0.2, 1.4, 0.3))}
	for blow: StringName in BlowPath.PATHS:
		# Act
		var first := BlowPath.at(blow, 0.0, TIMES, from, _rest())
		var last := BlowPath.at(blow, TIMES.x + TIMES.y + TIMES.z, TIMES, from, _rest())
		# Assert
		near((first["pos"] as Vector3).distance_to(from["pos"]), 0.0, 0.001, "%s starts from the hand" % blow)
		near((last["pos"] as Vector3).distance_to(_rest()["pos"]), 0.0, 0.001, "%s comes home" % blow)


func test_every_blow_is_where_it_lands_when_it_lands() -> void:
	for blow: StringName in BlowPath.PATHS:
		var there := BlowPath.at(blow, TIMES.x + TIMES.y * BlowPath.LANDS_AT, TIMES, _rest(), _rest())
		var land := BlowPath.place(blow, BlowPath.LAND)
		near((there["pos"] as Vector3).distance_to(land["pos"]), 0.0, 0.002, "%s lands" % blow)
		check((there["rot"] as Quaternion).angle_to(land["rot"]) < 0.02, "%s is turned to land" % blow)


func test_no_blow_jumps_from_one_frame_to_the_next() -> void:
	for blow: StringName in BlowPath.PATHS:
		var worst := 0.0
		var was := BlowPath.at(blow, 0.0, TIMES, _rest(), _rest())
		var t := 0.0
		while t < TIMES.x + TIMES.y + TIMES.z:
			t += STEP * 0.25
			var now := BlowPath.at(blow, t, TIMES, _rest(), _rest())
			worst = maxf(worst, (now["pos"] as Vector3).distance_to(was["pos"]))
			was = now
		# A quarter of a frame: at the fastest a hand moves some 12 m/s.
		check(worst < 0.06, "%s moves smoothly (worst step %.3f m)" % [blow, worst])


func test_the_blade_crosses_the_middle_of_the_view_as_it_lands() -> void:
	# The point of the weapon, a forearm's length and more ahead of the hand,
	# is where he looks: he sees his own blow land.
	for blow: StringName in BlowPath.PATHS:
		if String(blow).ends_with("plunge") or blow == &"throw" or blow == &"low_thrust":
			continue
		var land := BlowPath.place(blow, BlowPath.LAND)
		var tip: Vector3 = land["pos"] + (land["rot"] as Quaternion) * Vector3(0.0, 0.0, -0.55)
		check(absf(tip.x / -tip.z) < 0.25 and absf(tip.y / -tip.z) < 0.45,
			"%s: the point is seen near the middle (%.2f, %.2f)" % [blow, tip.x / -tip.z, tip.y / -tip.z])


func test_the_sword_chain_flows_each_blow_ending_near_where_the_next_is_drawn() -> void:
	# Arrange
	var chain := [&"slash", &"backhand", &"undercut", &"chop", &"slash"]
	var rest: Vector3 = _rest()["pos"]
	for i in chain.size() - 1:
		# Act
		var spent: Vector3 = BlowPath.place(chain[i], BlowPath.SPENT)["pos"]
		var next: Vector3 = BlowPath.place(chain[i + 1], BlowPath.WIND)["pos"]
		# Assert: no further than going home first would have been.
		check(spent.distance_to(next) <= spent.distance_to(rest) + rest.distance_to(next),
			"%s flows into %s" % [chain[i], chain[i + 1]])
		check(spent.distance_to(next) < 0.55, "%s to %s is one movement (%.2f m)" % [chain[i], chain[i + 1], spent.distance_to(next)])


func test_the_body_goes_with_the_blow_and_comes_back() -> void:
	for blow: StringName in BlowPath.PATHS:
		var landed := BlowPath.body(blow, TIMES.x + TIMES.y * BlowPath.LANDS_AT, TIMES)
		var after := BlowPath.body(blow, 2.0, TIMES)
		check(absf(landed[0]) + absf(landed[1]) + absf(landed[2]) > 0.01, "%s is felt" % blow)
		check(landed[3] > 0.0, "%s carries him in" % blow)
		near(absf(after[0]) + absf(after[1]) + absf(after[2]) + absf(after[3]), 0.0, 0.0001, "%s leaves him upright" % blow)
		# Nobody is made sick: never more than some five degrees.
		for i in 3:
			check(absf(landed[i]) < 0.09, "%s turns the view gently" % blow)
