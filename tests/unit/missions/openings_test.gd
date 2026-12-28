extends TestCase
## How every episode opens: in a scene, so that it can be skipped and has its
## letterbox, and with the picture lit again when it is over. (The fight at
## the ships was once played on a black screen from its opening on; the bot,
## which sees nothing, played it to the end.)


func test_every_opening_is_a_scene_and_leaves_the_picture_lit() -> void:
	var n := 0
	for file in DirAccess.get_files_at("res://src/missions"):
		if not file.begins_with("mission_") or not file.ends_with(".gd"):
			continue
		var script := FileAccess.get_file_as_string("res://src/missions/" + file)
		var at := script.find("await card(")
		# (The walk through the city has no scene.)
		if at < 0 or file == "mission_roam.gd":
			continue
		n += 1
		var before := script.substr(script.rfind("\nfunc ", at), at - script.rfind("\nfunc ", at))
		check(before.contains("scene_begin()"), "%s opens in a scene" % file)
		var next := script.find("await ", at + 10)
		check((before + script.substr(at, next - at)).contains("hud.fade(0.0"), "%s has its light again" % file)
	eq(n, 13, "every episode was looked at")
