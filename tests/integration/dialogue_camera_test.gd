extends TestCase
## The dialogue close-up never outlives its scene: when it is cut short (a
## skip, a scripted shot) the scene's end still gives the player back the
## controls, so the touch stick works again.


func _mission() -> Mission:
	var m := Mission.new()
	m.cinema = Cinema.new()
	tree.root.add_child(m.cinema)
	return m


## What [method Mission._frame_speaker] does once it has its picture.
func _film(m: Mission) -> void:
	m.cinematic = true
	m._framed = true
	m.cinema.sequence([{"from": Vector3(0, 1.6, -2), "look_from": Vector3(0, 1.6, 0), "to": Vector3(0, 1.6, -1.5),
		"look_to": Vector3(0, 1.6, 0), "fov": 40.0, "seconds": 3.0}])


func test_a_skipped_close_up_hands_the_controls_back_at_the_scene_end() -> void:
	# Arrange: a close-up rolling in a scene.
	var m := _mission()
	m._scene = true
	_film(m)
	check(m.cinematic, "the close-up holds the screen")
	# Act: Skip cuts the camera, then the scene closes.
	m.cinema.cut()
	m.scene_end()
	# Assert
	check(not m.cinematic, "the controls are back after the scene")
	m.cinema.queue_free()
	m.free()


func test_a_close_up_replaced_by_a_scripted_shot_still_ends_with_the_scene() -> void:
	# Arrange
	var m := _mission()
	m._scene = true
	_film(m)
	# Act: a scripted shot takes over and ends, then the scene closes.
	m.cinema.shot(Vector3(5, 5, 5), Vector3.ZERO, Vector3(4, 4, 4), Vector3.ZERO, 1.0)
	m.cinema.cut()
	m.scene_end()
	# Assert
	check(not m.cinematic, "the controls are back after the scene")
	m.cinema.queue_free()
	m.free()
