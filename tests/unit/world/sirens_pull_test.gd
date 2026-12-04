extends TestCase
## The song's drift on the ship: none while he keeps his eyes away, then a
## pull toward the Sirens' shore that grows with his longing.

const Sirens := preload("res://src/missions/mission_sirens.gd")


func test_song_pull_is_zero_while_longing_is_below_threshold() -> void:
	# Arrange / Act
	var none := Sirens.song_pull(0.0, 0.0)
	var at_threshold := Sirens.song_pull(Sirens.PULL_FROM, 0.0)
	# Assert
	check(none.length() < 0.0001, "no drift at no longing (%.3f)" % none.length())
	check(at_threshold.length() < 0.0001, "no drift at the threshold (%.3f)" % at_threshold.length())


func test_song_pull_at_full_longing_drags_ship_toward_sirens() -> void:
	# Arrange: the ship in the channel, east of the meadow.
	# Act
	var pull := Sirens.song_pull(1.0, 0.0)
	# Assert
	check(is_equal_approx(pull.x, -Sirens.SONG_PULL), "full pull westward at full longing (%.2f)" % pull.x)
	check(is_zero_approx(pull.y) and is_zero_approx(pull.z), "the pull is sideways only")


func test_song_pull_grows_with_longing() -> void:
	# Arrange / Act
	var half := absf(Sirens.song_pull(0.7, 0.0).x)
	var full := absf(Sirens.song_pull(1.0, 0.0).x)
	# Assert
	check(half > 0.0 and half < full, "half longing pulls less than full (%.2f vs %.2f)" % [half, full])


func test_song_pull_points_back_east_when_ship_is_west_of_meadow() -> void:
	# Arrange: the ship has drifted west of the Sirens' island.
	# Act
	var pull := Sirens.song_pull(1.0, -300.0)
	# Assert
	check(pull.x > 0.0, "the pull is eastward, toward the meadow (%.2f)" % pull.x)
