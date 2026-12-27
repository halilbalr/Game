extends TestCase
## The browser's light (web_light.gdshaderinc, coding.gdshaderinc): its
## renderer lays the sun over the sky's light in the wrong coding, and every
## surface has to put that right for itself.

const SHADERS := "res://assets/shaders/"
## The sky's light on a white card, up and sideways, measured in the Vulkan
## renderer (linear).
const MEASURED := {
	"day": [Vector3(0.12, 0.2, 0.45), Vector3(0.16, 0.21, 0.33)],
	"dawn": [Vector3(0.25, 0.19, 0.27), Vector3(0.3, 0.19, 0.2)],
	"evening": [Vector3(0.22, 0.19, 0.28), Vector3(0.27, 0.19, 0.18)],
}


func _code(file: String) -> String:
	return FileAccess.get_file_as_string(SHADERS + file)


func test_every_lit_surface_puts_the_browsers_sun_right() -> void:
	var seen := 0
	for file in DirAccess.get_files_at(SHADERS):
		if not file.ends_with(".gdshader"):
			continue
		var code := _code(file)
		if not "shader_type spatial" in code or "unshaded" in code or file == "dark.gdshader":
			continue
		for part in ["figure_light.gdshaderinc", "skin_light.gdshaderinc", "leaf_look.gdshaderinc"]:
			if part in code:
				code += _code(part)
		seen += 1
		check("web_light.gdshaderinc" in code, "%s includes the browser's light" % file)
		check("#define WEB_LIGHT" in code or "WEB_SUN_APART" in code, "%s ends its light() with it" % file)
	check(seen > 15, "the shaders were found")


func test_no_surface_mixes_colours_as_the_screen_codes_them() -> void:
	for file in DirAccess.get_files_at(SHADERS):
		if not file.ends_with(".gdshader") or "shader_type canvas_item" in _code(file):
			continue
		for line in _code(file).split("\n"):
			var l := line.strip_edges()
			if l.begins_with("ALBEDO = ") or l.begins_with("EMISSION = "):
				check("web_out(" in l or "OUTPUT_IS_SRGB" in l or "screen_tex" in l, "%s hands its colour over coded: %s" % [file, l])


func test_the_skys_light_is_told_as_it_is() -> void:
	var a := Atmosphere.new()
	for hour: String in MEASURED:
		a.apply(hour, 1, false)
		for i in 2:
			var told := a.sky_light([Vector3.UP, Vector3.RIGHT][i])
			var is_so: Vector3 = MEASURED[hour][i]
			check(told.distance_to(is_so) < is_so.length() * 0.2, "%s, %s: told %s, is %s" % [hour, ["up", "sideways"][i], told, is_so])
	a.free()


func test_the_graphics_option_reaches_the_shadows() -> void:
	var a := Atmosphere.new()
	var reach: Array[float] = []
	for q in 3:
		a.apply("day", q, true, Game.LITE_TIERS[q])
		reach.append(a.sun.directional_shadow_max_distance)
	check(reach[0] < reach[1] and reach[1] < reach[2], "each step up casts farther: %s" % [reach])
	a.free()
