extends TestCase
## One hour going over into another (Atmosphere.mixed): the voyage out of the
## sunset into the land without a sun.


func test_it_begins_and_ends_in_the_hours_themselves() -> void:
	var a: Dictionary = Atmosphere.PRESETS["dusk"]
	var b: Dictionary = Atmosphere.PRESETS["erebus"]
	eq(Atmosphere.mixed(a, b, 0.0), a, "from the one")
	eq(Atmosphere.mixed(a, b, 1.0), b, "to the other")


func test_the_light_never_jumps() -> void:
	for pair: Array in [["evening", "dusk"], ["dusk", "erebus"]]:
		var a: Dictionary = Atmosphere.PRESETS[pair[0]]
		var b: Dictionary = Atmosphere.PRESETS[pair[1]]
		var was := Atmosphere.mixed(a, b, 0.0)
		for i in range(1, 201):
			var now := Atmosphere.mixed(a, b, i / 200.0)
			for key: String in ["sun_energy", "fog_density", "exposure", "ambient"]:
				if now.has(key) and was.has(key) and now[key] is float:
					var span := maxf(absf(float(a[key])), absf(float(b[key])))
					check(absf(float(now[key]) - float(was[key])) <= span * 0.03 + 0.0001,
						"%s to %s: %s at %d" % [pair[0], pair[1], key, i])
			# Two suns far apart: the one is out before the other is lit.
			var turned := (now["sun_dir"] as Vector3).normalized().angle_to((was["sun_dir"] as Vector3).normalized())
			var apart := (a["sun_dir"] as Vector3).normalized().angle_to((b["sun_dir"] as Vector3).normalized()) > 0.7
			if turned > (0.0001 if apart else 0.1):
				check(float(now["sun_energy"]) < 0.1, "%s to %s: the sun only leaps when it is out" % pair)
			was = now


func test_under_a_roof_the_shade_is_the_fires_and_outside_the_nights_again() -> void:
	# Arrange
	var air := Atmosphere.new()
	tree.root.add_child(air)
	air.apply("night")
	var night := air.env.ambient_light_color
	# Act / Assert
	air.shelter(AchillesHut.SHADE, 1.0)
	check(air.env.ambient_light_color.r > air.env.ambient_light_color.b, "warm by the fire")
	near(air.env.ambient_light_color.get_luminance(), night.get_luminance(), 0.02, "and no brighter than the night")
	air.shelter(AchillesHut.SHADE, 0.0)
	eq(air.env.ambient_light_color, night, "blue again out of doors")
	air.queue_free()
