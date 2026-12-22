extends TestCase
## The walkable ground: the insides of houses, which no way leads into, are
## no part of it.


## A square of ground of [param size] metres with its corner at [param at].
func _square(mesh: NavigationMesh, at: Vector3, size: float) -> void:
	var points := mesh.vertices
	var a := points.size()
	points.append_array([at, at + Vector3(size, 0, 0), at + Vector3(size, 0, size), at + Vector3(0, 0, size)])
	mesh.vertices = points
	mesh.add_polygon(PackedInt32Array([a, a + 1, a + 2, a + 3]))


## Whether any of the ground of [param mesh] lies at [param at].
func _has(mesh: NavigationMesh, at: Vector3) -> bool:
	for i in mesh.get_polygon_count():
		for k in mesh.get_polygon(i):
			if mesh.vertices[k].is_equal_approx(at):
				return true
	return false


func test_a_house_nobody_can_enter_is_no_walkable_ground() -> void:
	# Arrange: a street of two squares that share a side, the floor within a
	# house beside it, and the roof over that.
	var mesh := NavigationMesh.new()
	mesh.vertices = PackedVector3Array([Vector3(0, 0, 0), Vector3(20, 0, 0), Vector3(20, 0, 20), Vector3(0, 0, 20),
		Vector3(40, 0, 0), Vector3(40, 0, 20)])
	mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	mesh.add_polygon(PackedInt32Array([1, 4, 5, 2]))
	_square(mesh, Vector3(5, 0.2, 21), 6.0)
	_square(mesh, Vector3(5, 3.4, 21), 7.0)
	# Act
	Walkable.drop_sealed(mesh, func(_x: float, _z: float) -> float: return 0.0)
	# Assert
	eq(mesh.get_polygon_count(), 3, "one of the four is gone")
	check(not _has(mesh, Vector3(5, 0.2, 21)), "the floor within the house")
	check(_has(mesh, Vector3(5, 3.4, 21)), "the roof (and so a wall's walk) stays")
	check(_has(mesh, Vector3(0, 0, 0)) and _has(mesh, Vector3(40, 0, 0)), "and the whole street")


func test_ground_joined_to_the_rest_stays_however_small() -> void:
	# Arrange: a wide square and a narrow doorstep along its side.
	var mesh := NavigationMesh.new()
	mesh.vertices = PackedVector3Array([Vector3(0, 0, 0), Vector3(20, 0, 0), Vector3(20, 0, 20), Vector3(0, 0, 20),
		Vector3(21, 0, 0), Vector3(21, 0, 20)])
	mesh.add_polygon(PackedInt32Array([1, 4, 5, 2]))
	mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	# Act
	Walkable.drop_sealed(mesh, func(_x: float, _z: float) -> float: return 0.0)
	# Assert
	eq(mesh.get_polygon_count(), 2)
