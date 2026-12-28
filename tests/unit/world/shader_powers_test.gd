extends TestCase
## No shader raises to a power what may come out a hair under nothing: at the
## edge of a triangle a black vertex colour is read as -0.0000001, its power is
## no number at all, and the glow blows that one pixel up to a white flash.

## What is laid between the vertices, or measured between two directions.
const MAY_BE_UNDER: Array[String] = ["COLOR", "1.0 - ndh", "1.0 - ndv", "1.0 - dot("]


func test_no_power_is_taken_of_what_may_be_negative() -> void:
	var looked := 0
	for file in DirAccess.get_files_at("res://assets/shaders"):
		if not (file.ends_with(".gdshader") or file.ends_with(".gdshaderinc")):
			continue
		var text := FileAccess.get_file_as_string("res://assets/shaders/" + file)
		var stage := "fragment"
		for line in text.split("\n"):
			if line.begins_with("void "):
				stage = line.get_slice(" ", 1).get_slice("(", 0)
			var from := line.find("pow(")
			while from >= 0:
				looked += 1
				var base := line.substr(from + 4)
				# (A vertex reads its own colour as it was given.)
				if stage != "vertex":
					for under in MAY_BE_UNDER:
						check(not base.begins_with(under), "%s: pow(%s" % [file, base.left(40)])
				from = line.find("pow(", from + 4)
	check(looked > 60, "every power in the shaders is looked at (%d)" % looked)


func test_light_square_on_a_surface_is_no_more_than_full() -> void:
	# (Taken from 1 and raised to a power, a hair over full would be no number.)
	var text := FileAccess.get_file_as_string("res://assets/shaders/web_light.gdshaderinc")
	check(text.contains("float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);"), "the engine's own light, as it is done in a browser")
