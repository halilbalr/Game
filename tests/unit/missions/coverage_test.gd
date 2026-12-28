extends TestCase
## How dialogue is filmed (src/missions/coverage.gd).

const KINDS: Array[StringName] = [&"two", &"over", &"close", &"medium", &"react", &"low", &"hero"]


func _man(at: Vector3, ahead: Vector3, scale: float = 1.0) -> Dictionary:
	return {"head": at + Vector3(0, 1.6 * scale, 0), "scale": scale, "ahead": ahead}


func test_the_pictures_of_a_line_fill_it() -> void:
	for turn in 4:
		for seconds: float in [2.0, 4.5, 6.0, 9.0, 16.0]:
			for apart: float in [0.5, 2.0, 7.0, INF]:
				for giant: bool in [false, true]:
					var whole := 0.0
					for part: Array in Coverage.plan(turn, seconds, &"neutral", apart, giant):
						check(part[0] in KINDS, "%s is a picture" % part[0])
						whole += float(part[1])
					near(whole, 1.0, 0.001, "turn %d, %.0f s, %.1f m" % [turn, seconds, apart])


func test_a_talk_opens_on_both_and_a_long_line_shows_the_one_who_listens() -> void:
	eq(Coverage.plan(0, 6.0, &"neutral", 2.0)[0][0], &"two", "the first line opens on the two of them")
	var kinds: Array = Coverage.plan(1, 10.0, &"neutral", 2.0).map(func(p: Array) -> StringName: return p[0])
	check(&"react" in kinds and &"close" in kinds and &"over" in kinds, "a long line is cut (%s)" % str(kinds))
	eq(Coverage.plan(2, 3.0, &"angry", 2.0)[0][0], &"close", "strong feeling is seen near")
	for part: Array in Coverage.plan(1, 10.0, &"neutral", INF):
		check(not part[0] in [&"over", &"react", &"two"], "nobody listens, nobody is shown listening")


func test_the_camera_never_crosses_the_line_between_them() -> void:
	# Arrange: two men facing each other along Z.
	var a := _man(Vector3.ZERO, Vector3(0, 0, -1))
	var b := _man(Vector3(0, 0, -2.4), Vector3(0, 0, 1))
	for side: float in [1.0, -1.0]:
		var want := signf(Coverage.frame(&"two", a, b, side)["from"].x)
		for kind: StringName in [&"two", &"over", &"close", &"medium", &"react"]:
			# Act: A speaks, then B answers from the other end of the line.
			var first := Coverage.frame(kind, a, b, side)
			var answer := Coverage.frame(kind, b, a, -side)
			# Assert
			for shot: Dictionary in [first, answer]:
				eq(signf(shot["from"].x), want, "%s stays on its side" % kind)
				eq(signf(shot["to"].x), want, "%s stays on its side as it moves" % kind)


func test_whoever_a_picture_is_of_is_in_it() -> void:
	var a := _man(Vector3.ZERO, Vector3(0, 0, -1))
	var b := _man(Vector3(0, 0, -2.4), Vector3(0, 0, 1))
	for kind: StringName in [&"two", &"over", &"close", &"medium", &"react", &"hero"]:
		var shot := Coverage.frame(kind, a, b, 1.0)
		var seen: Array = [b] if kind == &"react" else ([a, b] if kind == &"two" else [a])
		for who: Dictionary in seen:
			for end: String in ["from", "to"]:
				var eye: Vector3 = shot[end]
				var look: Vector3 = (shot["look_" + end] as Vector3) - eye
				var off := rad_to_deg(look.angle_to((who["head"] as Vector3) - eye))
				# Within the half height of the picture (the width is greater).
				var wide := 1.7 if kind == &"two" else 1.0
				check(off < float(shot["fov"]) * 0.5 * wide, "%s %s: his face is in it (%.0f of %.0f deg)" % [kind, end, off, float(shot["fov"]) * 0.5 * wide])


func test_a_helmets_bowl_and_the_chin_under_it_are_in_a_close_picture() -> void:
	# Arrange: 7 cm of bronze over a head that is 12 cm from its middle to its
	# crown, and 14 to the chin.
	var a := _man(Vector3.ZERO, Vector3(0, 0, -1))
	a["hat"] = 0.07
	var bare := Coverage.frame(&"close", _man(Vector3.ZERO, Vector3(0, 0, -1)), {}, 1.0)
	# Act
	var shot := Coverage.frame(&"close", a, {}, 1.0)
	# Assert
	for end: String in ["from", "to"]:
		var eye: Vector3 = shot[end]
		var look: Vector3 = (shot["look_" + end] as Vector3) - eye
		var half := tan(deg_to_rad(float(shot["fov"]) * 0.5)) * Coverage.BARS * look.length()
		var middle := (shot["look_" + end] as Vector3).y - (a["head"] as Vector3).y
		check(middle + half > 0.12 + 0.06, "%s: seen %.2f m up" % [end, middle + half])
		check(middle - half < -0.14, "%s: seen %.2f m down" % [end, middle - half])
	check(float(shot["fov"]) < float(bare["fov"]) + 6.0, "and the face is still near")


func test_over_the_shoulder_the_shoulder_is_in_front_and_to_one_side() -> void:
	var a := _man(Vector3.ZERO, Vector3(0, 0, -1))
	var b := _man(Vector3(0, 0, -2.4), Vector3(0, 0, 1))
	var shot := Coverage.frame(&"over", a, b, 1.0)
	var eye: Vector3 = shot["from"]
	var look: Vector3 = ((shot["look_from"] as Vector3) - eye).normalized()
	var to_b: Vector3 = (b["head"] as Vector3) - eye
	check(to_b.dot(look) > 0.6, "the listener stands before the lens")
	var off := rad_to_deg(look.angle_to(to_b))
	check(off > 10.0 and off < 30.0, "at the edge of the picture (%.0f deg)" % off)
	check(float(shot["near"]) > 0.0 and float(shot["focus"]) > float(shot["near"]), "the focus is pulled past him")


func test_the_camera_keeps_clear_of_one_who_stands_close() -> void:
	# Arrange: a man at another's knees, and two at arm's length.
	for apart: float in [0.75, 1.0, 1.2, 1.6, 2.4]:
		for low: float in [0.0, -0.8]:
			var a := _man(Vector3(0, low, 0), Vector3(0, 0, -1))
			var b := _man(Vector3(0, 0, -apart), Vector3(0, 0, 1))
			for kind: StringName in [&"close", &"medium", &"react"]:
				# Act
				var shot := Coverage.frame(kind, a, b, 1.0)
				# Assert
				var other: Vector3 = (a if kind == &"react" else b)["head"]
				for end: String in ["from", "to"]:
					var off: Vector3 = (shot[end] as Vector3) - other
					check(Vector2(off.x, off.z).length() > 0.9, "%s %s at %.1f m: %.2f m from him" % [kind, end, apart, Vector2(off.x, off.z).length()])
					if kind == &"react":
						continue
					# And his shoulder is not before the face.
					var him := Vector2(other.x, other.z)
					var face := Vector2((a["head"] as Vector3).x, (a["head"] as Vector3).z)
					var past := Geometry2D.get_closest_point_to_segment(him, face, Vector2((shot[end] as Vector3).x, (shot[end] as Vector3).z)).distance_to(him)
					check(past > 0.5, "%s %s at %.1f m: seen %.2f m past the middle of him" % [kind, end, apart, past])


func test_a_shield_before_the_face_hides_it() -> void:
	var head := Vector3(0, 0.9, 0)
	var from := Vector3(0.6, 1.8, -2.4)
	check(Coverage.hides(Vector3(0.3, 1.3, -1.2), 0.45, from, head), "held between the camera and him")
	check(not Coverage.hides(Vector3(-0.6, 1.0, -1.2), 0.45, from, head), "held on the other side")
	check(not Coverage.hides(Vector3(-0.1, 0.6, 0.6), 0.45, from, head), "held behind him")


func test_somebody_standing_in_the_way_is_seen() -> void:
	check(Coverage.in_the_way(Vector3(0, 1.6, 3), Vector3(0, 1.6, 0), Vector3(0.1, 1.6, 1.5)), "in between")
	check(not Coverage.in_the_way(Vector3(0, 1.6, 3), Vector3(0, 1.6, 0), Vector3(1.2, 1.6, 1.5)), "beside")
	check(Coverage.in_the_way(Vector3(0, 1.6, 3), Vector3(0, 1.6, 0), Vector3(0.0, 1.6, 3.1)), "or where the camera is")


func test_a_shaft_before_the_face_crosses_it_and_one_beside_or_behind_does_not() -> void:
	# Arrange: a camera 1.4 m before a face at eye height.
	var head := Vector3(0, 1.6, 0)
	var from := Vector3(0, 1.6, -1.4)
	# Assert
	check(Coverage.crosses(Vector3(0.05, 0, -0.4), Vector3(0.05, 2.4, -0.4), from, head), "upright, right before him")
	check(not Coverage.crosses(Vector3(0.4, 0, -0.4), Vector3(0.4, 2.4, -0.4), from, head), "an arm's length to the side")
	check(not Coverage.crosses(Vector3(0.05, 0, 0.3), Vector3(0.05, 2.4, 0.3), from, head), "behind his head")


func test_a_long_word_from_nobody_there_ends_on_the_heros_face() -> void:
	# Assert
	eq(Coverage.over_hero(4.0).size(), 1)
	var long := Coverage.over_hero(14.0)
	eq(long.size(), 2)
	eq(long[1][0], &"close")
	near(float(long[0][1]) + float(long[1][1]), 1.0, 0.001)


func test_a_picture_of_two_holds_both_heads_when_one_sits_low() -> void:
	# Arrange: one on a stool, the other on her knees before him.
	for low: float in [0.0, -0.4, -0.75]:
		for apart: float in [0.9, 1.2, 1.8]:
			var a := _man(Vector3(0, 0, 0), Vector3(0, 0, -1))
			var b := _man(Vector3(0, low, -apart), Vector3(0, 0, 1))
			# Act
			var shot := Coverage.frame(&"two", a, b, 1.0)
			# Assert
			var cam := Transform3D(Basis.IDENTITY, shot["from"]).looking_at(shot["look_from"], Vector3.UP)
			var edge := tan(deg_to_rad(float(shot["fov"])) * 0.5) * Coverage.BARS
			for who: Dictionary in [a, b]:
				for bit: float in [0.16, -0.12]:
					var seen: Vector3 = cam.affine_inverse() * ((who["head"] as Vector3) + Vector3(0, bit, 0))
					check(absf(seen.y / -seen.z) < edge, "%.1f m apart, %.2f m lower: %.2f of the picture's half height" % [apart, -low, absf(seen.y / -seen.z) / edge])
