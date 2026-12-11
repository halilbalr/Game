extends TestCase
## The photographed world materials: the Poly Haven sets on disk
## (assets/polyhaven/, fetched by tools/polyhaven/fetch.py) and how Mats
## hands them to the architectural, ground and island shaders.

const SETS_JSON := "res://assets/polyhaven/sets.json"
const WORLD := [&"limestone", &"ashlar", &"mudbrick", &"plaster", &"plaster_fine", &"roof",
	&"rubble", &"paving", &"wood", &"wood_dark", &"wood_pale", &"wood_red", &"wood_door"]


func _sets() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(SETS_JSON))


func test_every_set_is_on_disk_with_a_size_and_a_mean_colour() -> void:
	var sets := _sets()
	check(sets.size() >= 11, "the eleven sets listed (%d)" % sets.size())
	for name: String in sets:
		var s: Dictionary = sets[name]
		for map in ["albedo", "normal", "arm"]:
			check(ResourceLoader.exists("res://assets/polyhaven/%s/%s.jpg" % [name, map]), "%s has its %s map" % [name, map])
		check(float(s["size_m"]) > 0.5, "%s covers a real size (%s m)" % [name, s["size_m"]])
		var mean: Array = s["mean_albedo"]
		check(mean.size() == 3, "%s has a mean colour" % name)
		for c in mean:
			check(float(c) > 0.0 and float(c) < 1.0, "%s's mean colour lies in (0, 1)" % name)
		check(str(s["url"]).begins_with("https://polyhaven.com/a/"), "%s names where it came from" % name)


func test_a_set_gives_the_shader_its_three_maps_its_size_and_its_mean() -> void:
	var sets := _sets()
	var p := Mats.photo_params("photo", "limestone", 2.0)
	check(p.get("photo_albedo") is Texture2D, "the colour map")
	check(p.get("photo_normal") is Texture2D, "the normal map")
	check(p.get("photo_arm") is Texture2D, "the occlusion and roughness map")
	near(float(p.get("photo_size", 0.0)), 2.0, 1e-6, "drawn at the size asked for")
	var mean: Array = sets["limestone"]["mean_albedo"]
	var got: Vector3 = p.get("photo_mean", Vector3.ZERO)
	near(got.x, float(mean[0]), 1e-4, "its mean colour, red")
	near(got.z, float(mean[2]), 1e-4, "its mean colour, blue")
	var own := Mats.photo_params("grass", "grass")
	near(float(own.get("grass_size", 0.0)), float(sets["grass"]["size_m"]), 1e-6, "size 0: the size it was photographed at")
	check(own.has("grass_albedo") and not own.has("photo_albedo"), "named for the shader's slot")


func test_a_missing_set_leaves_the_material_procedural() -> void:
	check(Mats.photo_params("photo", "no_such_set").is_empty(), "no parameters for a set not on disk")
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/stone_wall.gdshader")
	check(not Mats.apply_photo(m, {"photo": ["no_such_set", 0.0]}), "not applied")
	check(m.get_shader_parameter("use_photo") != true, "still procedural")


func test_every_world_material_is_drawn_from_its_photographs() -> void:
	Mats.reset()
	for key: StringName in WORLD:
		var m := Mats.get_mat(key) as ShaderMaterial
		check(m.get_shader_parameter("use_photo") == true, "%s is photographed" % key)
		check(m.get_shader_parameter("photo_albedo") is Texture2D, "%s has its colour map" % key)
	var ground := Mats.get_mat(&"ground") as ShaderMaterial
	check(ground.get_shader_parameter("use_photo") == true, "the ground is photographed")
	for layer in ["grass", "earth", "scree"]:
		check(ground.get_shader_parameter(layer + "_normal") is Texture2D, "the ground's %s layer" % layer)
	var moving := Mats.all_local()[&"wood"] as ShaderMaterial
	check(moving.get_shader_parameter("use_photo") == true, "the copies for moving things keep their photographs")
	Mats.reset()


func test_the_islands_are_drawn_from_grass_cliff_and_sand() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/island.gdshader")
	check(Mats.apply_photo(m, Mats.ISLAND_PHOTO), "applied")
	for layer in ["grass", "cliff", "sand"]:
		check(m.get_shader_parameter(layer + "_albedo") is Texture2D, "the islands' %s" % layer)
	check(m.get_shader_parameter("use_photo") == true, "switched on")


## The browser's renderer (Compatibility) hands a shader a colour picture as
## stored, in sRGB; Forward+ and Mobile hand it linear. The sets' mean colours
## are linear, so a picture divided by its mean in the browser came out about
## 2.5 times too bright, and the photographed city drew white. Every division
## by a mean goes through photo_ratio(), which moves the mean into the space
## the renderer reads pictures in.
func test_every_picture_is_divided_by_its_mean_in_the_renderers_colour_space() -> void:
	var dir := "res://assets/shaders/"
	var common := FileAccess.get_file_as_string(dir + "world_common.gdshaderinc")
	var at := common.find("vec3 photo_ratio(")
	check(at >= 0, "world_common has photo_ratio()")
	var ratio := common.substr(at, common.find("\n}", at) - at) if at >= 0 else ""
	check(ratio.contains("#if CURRENT_RENDERER == RENDERER_COMPATIBILITY"), "photo_ratio() treats the browser's renderer apart")
	check(ratio.contains("photo_srgb(mean)"), "and there moves the mean into sRGB")
	var tone_at := common.find("vec3 photo_tone(")
	check(common.substr(tone_at, common.find("\n}", tone_at) - tone_at).contains("photo_ratio("), "photo_tone() divides through photo_ratio()")
	var direct := RegEx.create_from_string("/\\s*max\\(\\s*\\w*mean")
	for f in DirAccess.get_files_at(dir):
		if not (f.ends_with(".gdshader") or f.ends_with(".gdshaderinc")):
			continue
		var src := FileAccess.get_file_as_string(dir + f).replace(ratio, "")
		check(direct.search(src) == null, "%s divides by a mean only through photo_ratio()" % f)
