extends TestCase
## The grass underfoot ([Meadow]): where it grows, how much of it is drawn,
## and that it is spread evenly.


func test_grass_grows_on_the_plain_and_not_in_the_town_or_the_river() -> void:
	# Arrange
	var img := Meadow.field().get_image()
	var at := func(x: float, z: float) -> Color:
		return img.get_pixel(int((x - Terrain.FINE.position.x) / Terrain.CELL), int((z - Terrain.FINE.position.y) / Terrain.CELL))
	# Act
	var town: Color = at.call(0.0, 0.0)
	var plain: Color = at.call(-520.0, 150.0)
	var bed: Color = at.call(TroyLayout.scamander_x(60.0), 60.0)
	# Assert
	eq(town.g, 0.0, "none in the citadel")
	check(plain.g > 0.5, "thick out on the plain (%.2f)" % plain.g)
	eq(bed.g, 0.0, "none in the Scamander")


func test_the_field_is_as_high_as_the_ground() -> void:
	# Arrange
	var img := Meadow.field().get_image()
	# Assert
	for spot: Vector2i in [Vector2i(10, 20), Vector2i(150, 90), Vector2i(300, 200)]:
		var x := Terrain.FINE.position.x + spot.x * Terrain.CELL
		var z := Terrain.FINE.position.y + spot.y * Terrain.CELL
		near(img.get_pixelv(spot).r, TroyLayout.height(x, z), 0.001)


func test_tufts_are_spread_evenly_over_the_square() -> void:
	# Act
	var places := Meadow.spread(1000, 40.0)
	# Assert: a quarter of them, near enough, in each quarter of it.
	eq(places.size(), 1000)
	var quarters := [0, 0, 0, 0]
	for p in places:
		check(p.x >= 0.0 and p.x <= 40.0 and p.y >= 0.0 and p.y <= 40.0)
		quarters[int(p.x >= 20.0) + 2 * int(p.y >= 20.0)] += 1
	for q: int in quarters:
		check(absi(q - 250) < 35, "%d in a quarter" % q)


func test_a_phone_draws_a_fraction_of_a_computers_grass() -> void:
	for q in 3:
		var full := Meadow.measure(q, false)
		var lite := Meadow.measure(q, true)
		check(int(lite["tufts"]) * 4 < int(full["tufts"]), "quality %d" % q)
		check(not lite["curved"] and full["curved"], "one triangle a blade on a phone")
	# A blade's triangles, counted.
	eq(Meadow.tuft(6, false).surface_get_array_len(0), 6 * 3)
	eq(Meadow.tuft(6, true).surface_get_array_len(0), 6 * 9)
