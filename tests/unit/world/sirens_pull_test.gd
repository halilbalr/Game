extends TestCase
## The song's drift on the ship: none while he keeps his eyes away, then a
## pull toward the Sirens' shore that grows with his longing; and the view
## it draws his eyes to, narrowing on the Sirens until they fill it.

const Sirens := preload("res://src/missions/mission_sirens.gd")
## A Siren's height perched on her crag (m) at unit size: crouched, the
## hips half a man's height above her claws, her head about as much again.
const PERCHED := 1.4
## How far off the Sirens are abeam of them (m), for the view's tests; and
## where along the course (z) the ship is when the song begins.
const ABEAM := 109.0
const SONG_START_Z := 250.0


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


func test_song_view_narrows_all_the_way_only_with_full_longing_and_eyes_on_them() -> void:
	# Arrange: abeam of the Sirens, as narrow as the view goes there.
	var glass := Sirens.song_glass(ABEAM)
	# Act
	var full := Sirens.song_fov(75.0, glass, 1.0, Vector2.ZERO, ABEAM)
	var none := Sirens.song_fov(75.0, 75.0, 0.0, Vector2.ZERO, ABEAM)
	var aside := Sirens.song_fov(75.0, 75.0, 1.0, Vector2(0.6, 0.0), ABEAM)
	# Assert
	near(full, glass, 0.01, "full longing, eyes on them: the narrowest view")
	near(none, 75.0, 0.01, "no longing: his own view")
	check(aside > full + 30.0, "looking aside it narrows far less (%.1f vs %.1f)" % [aside, full])


func test_song_view_opens_again_when_they_slip_toward_its_edge() -> void:
	# Arrange: the view already narrow, the Sirens off its middle by most of
	# its half-height.
	var fov := Sirens.song_glass(ABEAM)
	var slipping := Vector2(deg_to_rad(fov * 0.5) * 0.85, 0.0)
	# Act
	var next := Sirens.song_fov(75.0, fov, 1.0, slipping, ABEAM)
	# Assert
	check(next > fov * 3.0, "it widens to keep them in sight (%.1f from %.1f)" % [next, fov])


func test_at_the_narrowest_the_sirens_fill_a_third_of_the_view_abeam_and_a_quarter_far_off() -> void:
	# Arrange: the Sirens perched on their crags, seen from the ship's
	# course (x = 0) abeam of their shore, and from where the song begins.
	var shore := Sirens.sirens_shore(Sirens.sirens_meadow())
	var tall: float = (Sirens.CRAGS.max() as float) + Siren.SIZE * PERCHED
	var abeam := absf(shore.x)
	var far := Vector2(shore.x, Sirens.SIRENS.y - SONG_START_Z).length()
	# Act: how much of the view's height they take at its narrowest.
	var near_share := tall / (2.0 * abeam * tan(deg_to_rad(Sirens.song_glass(abeam)) * 0.5))
	var far_share := tall / (2.0 * far * tan(deg_to_rad(Sirens.song_glass(far)) * 0.5))
	# Assert
	check(near_share >= 1.0 / 3.0, "abeam they fill %.0f%% of the view from %.0f m" % [near_share * 100.0, abeam])
	check(far_share >= 0.25, "far off they fill %.0f%% of it from %.0f m" % [far_share * 100.0, far])
