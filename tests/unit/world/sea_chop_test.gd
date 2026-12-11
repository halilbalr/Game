extends TestCase
## The wind's chop on the sea (Sea.chop, from GodotOceanWaves): where it is
## drawn, the wave fields it is built from, and the swell left alone without it.


func _rows(count: int) -> Array:
	var rows := []
	for i in count:
		rows.append({"tile": 80.0 - 20.0 * i, "displacement": 0.5 - 0.1 * i, "normal": 1.0 - 0.2 * i,
			"wind": 6.0 + i, "direction": 10.0 * i, "fetch": 150.0, "swell": 0.8,
			"spread": 0.3, "detail": 1.0, "whitecap": 0.5, "foam": 4.0 - i})
	return rows


func test_the_chop_is_drawn_only_where_it_can_be_computed() -> void:
	check(not Sea.chop_wanted(false, false, 2), "no RenderingDevice (browser, headless): none")
	check(not Sea.chop_wanted(true, true, 2), "a phone: none")
	check(not Sea.chop_wanted(true, false, 0), "Low graphics: none")
	check(Sea.chop_wanted(true, false, 1), "a desktop at Medium: drawn")
	check(Sea.chop_wanted(true, false, 2), "a desktop at High: drawn")


func test_chop_cascades_follow_their_rows() -> void:
	# Arrange
	var rows := _rows(Sea.CHOP_CASCADES + 1)
	# Act
	var cascades := Sea.make_cascades(rows, 77)
	var again := Sea.make_cascades(rows, 77)
	# Assert
	check(cascades.size() == Sea.CHOP_CASCADES, "no more cascades than the shader reads (%d)" % cascades.size())
	for i in cascades.size():
		var c := cascades[i]
		var row: Dictionary = rows[i]
		near(c.tile_length.x, float(row["tile"]), 1e-5, "tile %d" % i)
		near(c.displacement_scale, float(row["displacement"]), 1e-5, "displacement %d" % i)
		near(c.normal_scale, float(row["normal"]), 1e-5, "normal %d" % i)
		near(c.wind_speed, float(row["wind"]), 1e-5, "wind %d" % i)
		near(c.foam_amount, float(row["foam"]), 1e-5, "foam %d" % i)
		check(c.spectrum_seed == again[i].spectrum_seed, "cascade %d draws the same sea every time" % i)
	check(cascades[0].spectrum_seed != cascades[1].spectrum_seed, "each cascade its own seed")
	check(absf(cascades[0].time - cascades[1].time) > 1.0, "and its own start time")


func test_chop_scales_give_the_shader_each_tile_and_scale() -> void:
	var cascades := Sea.make_cascades(_rows(2), 5)
	var scales := Sea.chop_scales(cascades)
	check(scales.size() == Sea.CHOP_CASCADES, "one entry per cascade the shader reads")
	for i in 2:
		near(scales[i].x, 1.0 / cascades[i].tile_length.x, 1e-6, "1 / tile %d" % i)
		near(scales[i].y, cascades[i].displacement_scale, 1e-6, "displacement %d" % i)
		near(scales[i].z, cascades[i].normal_scale, 1e-6, "normal %d" % i)
	check(scales[2] == Vector4.ZERO, "a cascade not there adds nothing")


func test_without_a_device_the_sea_is_the_swell_alone() -> void:
	# Headless has no RenderingDevice, as the browser has none.
	var sea := Sea.new()
	sea.time = 4.0
	var before := sea.height(12.0, -40.0)
	sea._ready()
	check(sea.chop == null, "no chop generator")
	var count: Variant = sea._mat.get_shader_parameter("fft_count")
	check(count == null or int(count) == 0, "the shader is told of no cascades (%s)" % str(count))
	near(sea.height(12.0, -40.0), before, 1e-6, "the swell ships ride is unchanged")
	sea.free()


func test_the_tuned_chop_is_one_the_fft_can_take() -> void:
	# The butterfly pass runs map_size / 2 / 64 groups and log2(map_size) stages.
	var size := int(Data.tune("ocean.map_size", 0))
	check(size >= 128 and (size & (size - 1)) == 0, "map size %d: a power of two, 128 or more" % size)
	var rows: Array = Data.tune("ocean.cascades", [])
	check(rows.size() >= 1 and rows.size() <= Sea.CHOP_CASCADES, "%d cascades" % rows.size())


func test_the_shader_reads_as_many_cascades_as_the_sea_makes() -> void:
	var text := FileAccess.get_file_as_string("res://assets/shaders/sea.gdshader")
	check(text.contains("uniform vec4 fft_scales[%d];" % Sea.CHOP_CASCADES), "fft_scales sized to Sea.CHOP_CASCADES")
	for i in Sea.CHOP_CASCADES:
		check(text.contains("vec3(wp.xz * fft_scales[%d].x, %d.0)" % [i, i]), "cascade %d displaces the water" % i)
		check(text.contains("vec3(chop_uv * fft_scales[%d].x, %d.0)" % [i, i]), "cascade %d tilts it" % i)
