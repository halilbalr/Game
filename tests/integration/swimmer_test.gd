extends TestCase
## Odysseus in the sea (Odyssey 5.313-453): his head is over the water whether
## he treads it or swims, he goes where he is sent, and rides the wave he is on.


func _in_the_sea(swell: float) -> Array:
	var sea := Sea.new()
	tree.root.add_child(sea)
	sea.swell = swell
	var swimmer := Swimmer.new()
	swimmer.sea = sea
	swimmer.ground = func(_x: float, _z: float) -> float: return -30.0
	tree.root.add_child(swimmer)
	var player := Player.new()
	player.configure("odysseus", Data.characters["roles"]["odysseus"])
	tree.root.add_child(player)
	swimmer.enter(player, "odysseus_spent", Vector3(20.0, 0.0, 5.0), 0.4)
	return [sea, swimmer, player]


## How far his mouth is over the water there (m).
func _clear(sea: Sea, swimmer: Swimmer) -> float:
	var mouth := swimmer.figure.handhold(&"mouth").global_position
	return mouth.y - sea.height(mouth.x, mouth.z)


func test_his_face_is_over_the_water_when_he_rests_in_it() -> void:
	# Arrange
	var made := _in_the_sea(0.9)
	var worst := INF
	var under := 0
	# Act
	await frames(20)
	for i in 180:
		await frames(1)
		var clear := _clear(made[0], made[1])
		worst = minf(worst, clear)
		if clear < 0.0:
			under += 1
	# Assert: a little water over the mouth now and then, never over the eyes.
	check(worst > -0.07, "his mouth is never deep under (%.2f m)" % worst)
	check(under < 45, "and seldom under at all (%d of 180)" % under)
	for n: Node in made:
		n.queue_free()
	await frames(1)


func test_he_swims_where_he_is_sent_with_his_head_clear() -> void:
	# Arrange
	var made := _in_the_sea(0.9)
	var swimmer: Swimmer = made[1]
	var to := swimmer.global_position + swimmer.forward() * 40.0
	var before := swimmer.global_position.distance_to(to)
	swimmer.autopilot_to = to
	# Act
	var under := 0
	await frames(60)
	for i in 240:
		await frames(1)
		if _clear(made[0], swimmer) < -0.05:
			under += 1
	# Assert
	var gained := before - swimmer.global_position.distance_to(to)
	check(gained > 3.0, "he gets on (%.1f m)" % gained)
	check(under < 60, "his mouth is mostly clear of it (%d of 240 under)" % under)
	var told: Vector4 = (made[0] as Sea)._mat.get_shader_parameter("bather")
	check(told.z > 0.5, "and the sea is stirred round him (%.2f)" % told.z)
	swimmer.leave()
	eq((made[0] as Sea)._mat.get_shader_parameter("bather"), Vector4.ZERO, "until he is out of it")
	for n: Node in made:
		n.queue_free()
	await frames(1)
