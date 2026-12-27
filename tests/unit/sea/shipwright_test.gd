extends TestCase
## The ships' carpentry (Shipwright): nothing inside a hull sticks out through
## her planking, her skins face the way they should, and one drawn up on land
## has her keel on the ground.


## Every corner of [param mesh]'s built surface, with its normal and stuff.
func _corners(mesh: ArrayMesh) -> Array:
	return mesh.surface_get_arrays(0)


func test_the_planking_faces_out_and_its_lining_in() -> void:
	# Arrange
	var a := _corners(Shipwright.hull(true, true))
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normal: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tone: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var out := 0
	var wrong := 0
	# Act: the tarred skin amidships, clear of posts and keel.
	for i in at.size():
		if absf(at[i].z) < 6.0 and tone[i].a > 0.98 and absf(at[i].x) > 1.2 and absf(at[i].y) < 0.9:
			out += 1
			if normal[i].x * at[i].x < 0.0:
				wrong += 1
	# Assert
	check(out > 100, "the outer skin is there (%d corners)" % out)
	# (A few are the backs of the strakes laid on it.)
	check(float(wrong) / maxf(out, 1.0) < 0.2, "it faces out to sea (%d of %d turned in)" % [wrong, out])


func test_decks_and_thwarts_stay_inside_the_hull() -> void:
	for k in Ship.OARS_A_SIDE:
		var z := Ship.station_z(k) - 0.55
		for y: float in [0.12, 0.45, 0.72]:
			var half := Shipwright.room(z, y)
			check(half < Ship._half_beam(z / Ship.LENGTH + 0.5), "room at %.1f, %.2f is within the beam" % [z, y])
	# Nothing below the gunwale lies farther out than the outer skin, but the
	# steering oar on the quarter and the stiffening strakes.
	var a := _corners(Shipwright.hull(true, false))
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var stray := 0
	for p in at:
		var v := p.z / Ship.LENGTH + 0.5
		if v < 0.03 or v > 0.62 or p.y > Ship._sheer(v) - 0.1:
			continue
		var low := Ship._hull_point(0.5, v, 0.0).y
		var c := pow(clampf((Ship._sheer(v) - p.y) / (Ship._sheer(v) - low), 0.0, 1.0), 1.0 / 1.4)
		if absf(p.x) > Ship._half_beam(v) * sqrt(1.0 - c * c) + 0.13:
			stray += 1
	eq(stray, 0, "corners outside the planking")


func test_a_ship_drawn_up_rests_on_her_keel() -> void:
	var box := Props.ship_mesh(false).get_aabb()
	check(box.position.y > -0.2 and box.position.y < 0.1, "her lowest point is at the ground (%.2f)" % box.position.y)
	check(box.size.z > Ship.LENGTH and box.size.z < Ship.LENGTH + 3.0, "she is as long as at sea (%.1f)" % box.size.z)
