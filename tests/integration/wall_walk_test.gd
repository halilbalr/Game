extends TestCase
## Walking along a wall that curves, pressing into it: he goes on along it.
## (Godot's own step stops a body dead when it meets a second wall in one
## step, and the inside of the citadel's wall is a second wall at every seam.)


class Yard:
	var root: Node3D
	var player: Player


## A yard with a wall on its south side, made of flats 2 m long, each turned
## [param bend] degrees further in, and ground that slopes toward it.
func _yard(bend: float) -> Yard:
	var y := Yard.new()
	y.root = Node3D.new()
	tree.root.add_child(y.root)
	var faces := PackedVector3Array()
	_quad(faces, Vector3(30, 3, -30), Vector3(-30, 3, -30), Vector3(-30, -3, 30), Vector3(30, -3, 30))
	var at := Vector3(2.0, -2.0, 0.0)
	var way := Vector3(-1.0, 0.0, 0.0)
	for i in 12:
		var on := at + way * 2.0
		_quad(faces, at + Vector3(0, 6, 0), on + Vector3(0, 6, 0), on, at)
		at = on
		way = way.rotated(Vector3.UP, deg_to_rad(-bend))
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	y.root.add_child(body)
	var battle := Battlefield.new()
	y.root.add_child(battle)
	y.player = Player.new()
	y.player.battle = battle
	y.player.configure("odysseus", Data.characters["roles"]["odysseus"])
	y.root.add_child(y.player)
	y.player.bot_control = true
	battle.player = y.player
	y.player.global_position = Vector3(0.0, 0.15, -0.4)
	return y


func _quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	faces.append_array([a, b, c, a, c, d])


## Facing west along the wall, the stick forward and to the left: into it.
func _press_along(y: Yard, seconds: float) -> float:
	y.player.rotation.y = PI * 0.5
	await frames(12)
	var from := y.player.global_position
	Input.action_press(&"move_forward")
	Input.action_press(&"move_left")
	await frames(int(seconds * 60.0))
	Input.action_release(&"move_forward")
	Input.action_release(&"move_left")
	var gone := y.player.global_position - from
	return Vector2(gone.x, gone.z).length()


func test_he_goes_along_a_curving_wall_when_pressed_into_it() -> void:
	for bend: float in [0.0, 5.0, 9.0]:
		# Arrange
		var y := _yard(bend)
		# Act
		var gone := await _press_along(y, 2.0)
		# Assert: at a slant of 45 degrees, most of a walk's 4 m/s times cos 45.
		check(gone > 3.0, "bend %.0f: he went %.2f m in 2 s" % [bend, gone])
		y.root.queue_free()
		await frames(1)


func test_nearly_straight_into_it_he_still_slips_along() -> void:
	# Arrange: 80 degrees off the way the wall runs.
	var y := _yard(9.0)
	y.player.rotation.y = PI * 0.5 + deg_to_rad(80.0)
	await frames(12)
	var from := y.player.global_position
	# Act
	Input.action_press(&"move_forward")
	await frames(90)
	Input.action_release(&"move_forward")
	# Assert: a sixth of a walk's pace is left along the wall.
	var gone := Vector2(y.player.global_position.x - from.x, y.player.global_position.z - from.z).length()
	check(gone > 0.6, "he went %.2f m in 1.5 s" % gone)
	y.root.queue_free()
	await frames(1)


func test_a_corner_still_holds_him() -> void:
	# Arrange: the wall turns back on him.
	var y := _yard(95.0)
	# Act
	var gone := await _press_along(y, 1.5)
	# Assert: to the corner, not through it.
	check(gone < 2.4, "he went %.2f m" % gone)
	check(y.player.global_position.y > -3.0, "and stands on the ground")
	y.root.queue_free()
	await frames(1)


func test_a_soldier_goes_along_it_too() -> void:
	# Arrange: his way lies through the wall, slantwise.
	var y := _yard(9.0)
	var man := y.player.battle.spawn("trojan_spearman", Vector3(0.0, 0.15, -0.4), 0.0, {"engage_range": 0.0})
	y.player.global_position = Vector3(20, 0.2, -20)
	await frames(6)
	var from := man.global_position
	# Act
	man.set_goal(Vector3(-20.0, 0.0, 16.0), 1.0)
	await frames(180)
	# Assert
	var gone := Vector2(man.global_position.x - from.x, man.global_position.z - from.z).length()
	check(gone > 4.0, "he went %.2f m in 3 s" % gone)
	y.root.queue_free()
	await frames(1)
