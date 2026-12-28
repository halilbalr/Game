extends TestCase
## In a browser a shader with values of its own for each mesh is copied without
## them (Mats.shader). A copy lies in no folder: what it includes must be named
## by its whole path, or the copy does not compile and the thing is drawn bare.


func test_a_shader_that_is_copied_names_what_it_includes_by_its_whole_path() -> void:
	var looked := 0
	for file in DirAccess.get_files_at("res://assets/shaders"):
		if not (file.ends_with(".gdshader") or file.ends_with(".gdshaderinc")):
			continue
		var text := FileAccess.get_file_as_string("res://assets/shaders/" + file)
		if not "instance uniform" in text:
			continue
		for line in text.split("\n"):
			if line.begins_with("#include"):
				looked += 1
				check(line.contains("\"res://"), "%s: %s" % [file, line])
	check(looked >= 10, "every include of such a shader is looked at (%d)" % looked)
