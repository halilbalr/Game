extends TestCase
## The volumetric clouds (CloudLayer, from SunshineClouds2): where they are
## drawn, how a preset sets them, and the noise they are made of.


func test_the_clouds_are_drawn_only_where_they_can_be_computed() -> void:
	check(not CloudLayer.wanted(false, true, false, false, 2), "switched off in tuning.json: none")
	check(not CloudLayer.wanted(true, false, false, false, 2), "no RenderingDevice (headless): none")
	check(not CloudLayer.wanted(true, true, true, false, 2), "the browser's Compatibility renderer: none")
	check(not CloudLayer.wanted(true, true, false, true, 2), "a phone: none")
	check(not CloudLayer.wanted(true, true, false, false, 0), "Low graphics: none")
	check(CloudLayer.wanted(true, true, false, false, 1), "a desktop at Medium: drawn")
	check(CloudLayer.wanted(true, true, false, false, 2), "a desktop at High: drawn")


func test_a_cloudier_preset_covers_more_of_the_sky() -> void:
	var clear := CloudLayer.coverage_for(0.0)
	var day := CloudLayer.coverage_for(0.42)
	var overcast := CloudLayer.coverage_for(1.0)
	check(clear < day and day < overcast, "coverage rises with the preset (%f, %f, %f)" % [clear, day, overcast])
	near(CloudLayer.coverage_for(2.0), overcast, 1e-6, "no more than overcast")
	check(overcast <= 1.0 and clear >= 0.0, "a threshold within [0, 1]")


func test_lower_graphics_draw_the_clouds_coarser() -> void:
	check(CloudLayer.resolution_for(1) > CloudLayer.resolution_for(2), "Medium coarser than High")
	check(CloudLayer.resolution_for(0) >= CloudLayer.resolution_for(1), "Low no finer than Medium")
	check(CloudLayer.resolution_for(9) == CloudLayer.resolution_for(2), "past High, as High")


func test_cloud_drift_wraps_where_the_noise_repeats() -> void:
	# Arrange: a position far past the half span on every axis.
	var half := 1000.0
	# Act
	var p := CloudLayer.wrap_drift(Vector3(2500.0, -1800.0, 999.0), half)
	# Assert
	near(p.x, 500.0, 1e-3, "x wrapped")
	near(p.y, 200.0, 1e-3, "y wrapped")
	near(p.z, 999.0, 1e-3, "z inside the span kept")


func test_the_dither_spreads_evenly_through_every_slice() -> void:
	# Each slice should cover [0, 1) with no clumping: count values per tenth.
	for z in [0, 17, 63]:
		var bins := PackedInt32Array()
		bins.resize(10)
		var outside := 0
		for y in CloudNoise.DITHER_SIZE:
			for x in CloudNoise.DITHER_SIZE:
				var d := CloudNoise.dither_value(x, y, z)
				if d < 0.0 or d >= 1.0:
					outside += 1
				bins[clampi(int(d * 10.0), 0, 9)] += 1
		check(outside == 0, "slice %d: %d values outside [0, 1)" % [z, outside])
		var per := CloudNoise.DITHER_SIZE * CloudNoise.DITHER_SIZE / 10.0
		for b in 10:
			check(absf(bins[b] - per) < per * 0.1, "slice %d, tenth %d holds %d of about %d" % [z, b, bins[b], int(per)])


func test_the_curl_swirls_without_drifting_or_clipping() -> void:
	# Arrange
	var n := CloudNoise.CURL_SIZE
	var fields: Array[PackedFloat32Array] = []
	for k in 3:
		fields.append(CloudNoise.potential_field(n, 11 + k))
	# Act
	var sum := Vector3.ZERO
	var clipped := 0
	for z in range(0, n, 2):
		for y in range(0, n, 2):
			for x in range(0, n, 2):
				var c := CloudNoise.curl_at(fields, n, x, y, z)
				sum += c
				if absf(c.x) > 1.0 or absf(c.y) > 1.0 or absf(c.z) > 1.0:
					clipped += 1
	# Assert
	var count := float(n * n * n) / 8.0
	check((sum / count).length() < 0.05, "no drift on average (%s)" % str(sum / count))
	check(clipped / count < 0.1, "few voxels clip when packed (%.2f)" % (clipped / count))


func test_without_a_device_the_sky_paints_its_own_clouds() -> void:
	# Headless has no RenderingDevice, as the browser has none.
	var atmo := Atmosphere.new()
	atmo.apply("day", 2)
	check(atmo.clouds == null, "no volume")
	near(float(atmo.sky_material.get_shader_parameter("cloud_cover")), float(Atmosphere.PRESETS["day"]["clouds"]), 1e-6, "the sky's clouds kept")
	atmo.free()
