extends TestCase
## The data files agree with each other and with the scripts that read them.

const DIR := "res://assets/data/"
## Every episode with a script and lines of its own.
const EPISODES := ["duel", "diomedes", "rhesus", "ships", "gate", "achilles",
	"horse", "ismarus", "cyclops", "hades", "sirens", "raft", "ithaca"]


func _json(file: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + file))
	return parsed if parsed is Dictionary else {}


func test_every_data_file_parses() -> void:
	for file: String in ["tuning.json", "weapons.json", "characters.json", "codex.json", "missions/horse.json",
			"missions/gate.json", "missions/roam.json", "missions/duel.json", "missions/diomedes.json", "missions/rhesus.json"]:
		check(not _json(file).is_empty(), file)


func test_every_role_names_an_outfit_and_weapons_that_exist() -> void:
	var chars := _json("characters.json")
	var weapons := _json("weapons.json")
	var outfits: Dictionary = chars["outfits"]
	for role_id: String in chars["roles"]:
		var role: Dictionary = chars["roles"][role_id]
		check(outfits.has(role["outfit"]), "%s outfit %s" % [role_id, role["outfit"]])
		# The hero's side and those he fights: Trojans, the Cicones of Ismarus, the suitors; and the
		# dead, who are on nobody's side and are never spawned as soldiers (see Shade).
		check(str(role["side"]) in ["achaean", "trojan", "cicone", "suitor", "shade"], "%s side" % role_id)
		if str(role["side"]) == "shade":
			check(bool(role.get("civilian", false)), "%s: nobody is set to kill the dead" % role_id)
		check(float(role["health"]) > 0.0, "%s health" % role_id)
		for w: String in role["weapons"]:
			check(weapons.has(w), "%s weapon %s" % [role_id, w])


func test_every_weapon_has_the_numbers_combat_reads() -> void:
	var weapons := _json("weapons.json")
	for id: String in weapons:
		var w: Dictionary = weapons[id]
		for key: String in ["name", "kind", "damage", "reach", "arc_deg", "windup", "strike", "recover", "stamina"]:
			check(w.has(key), "%s.%s" % [id, key])
		if bool(w.get("ranged", false)):
			# A bow: what its arrows do, and how it is drawn.
			eq(str(w["kind"]), "shoot", "%s kind" % id)
			for key: String in ["draw_time", "quick_draw", "arrow_damage", "arrow_speed", "quiver"]:
				check(float(w.get(key, 0.0)) > 0.0, "%s.%s" % [id, key])
			check(float(w["quick_draw"]) < 1.0, "%s: a tap looses before full draw" % id)
			check(float(w["reach"]) > 10.0, "%s reach" % id)
			continue
		check(str(w["kind"]) in ["thrust", "slash", "stab"], "%s kind" % id)
		# (A sea pike is three men long.)
		check(float(w["reach"]) > 0.5 and float(w["reach"]) < 5.0, "%s reach" % id)


func test_spear_outreaches_sword_outreaches_dagger() -> void:
	var w := _json("weapons.json")
	check(float(w["spear"]["reach"]) > float(w["sword"]["reach"]))
	check(float(w["sword"]["reach"]) > float(w["dagger"]["reach"]))
	check(float(w["dagger"]["windup"]) < float(w["sword"]["windup"]), "the dagger is quickest")


func test_no_iron_in_the_armoury() -> void:
	# Pillar 2 of the brief: a real Bronze Age.
	var text := FileAccess.get_file_as_string(DIR + "weapons.json").to_lower()
	check(not "iron" in text and not "steel" in text)


func _referenced_keys(script_path: String, call_name: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.new()
	re.compile(call_name + "\\(\"([a-z_0-9]+)\"")
	for m in re.search_all(FileAccess.get_file_as_string(script_path)):
		out.append(m.get_string(1))
	return out


func test_mission_scripts_only_speak_lines_that_exist() -> void:
	for id: String in EPISODES:
		var data := _json("missions/%s.json" % id)
		var path := "res://src/missions/mission_%s.gd" % id
		for key in _referenced_keys(path, "speak"):
			check((data["lines"] as Dictionary).has(key), "%s line '%s'" % [id, key])
		for key in _referenced_keys(path, "objective"):
			check((data["objectives"] as Dictionary).has(key), "%s objective '%s'" % [id, key])
		for key in _referenced_keys(path, "text"):
			check((data["text"] as Dictionary).has(key), "%s text '%s'" % [id, key])


func test_every_spoken_line_has_a_speaker_slot_and_text() -> void:
	for id: String in EPISODES:
		var lines: Dictionary = _json("missions/%s.json" % id)["lines"]
		for key: String in lines:
			var entry: Array = lines[key]
			eq(entry.size(), 2, "%s.%s" % [id, key])
			check(str(entry[1]).length() > 3, "%s.%s is empty" % [id, key])


func test_chronicle_places_have_a_name_and_text() -> void:
	var places: Dictionary = _json("codex.json")["places"]
	check(places.size() >= 15)
	for key: String in places:
		check(str(places[key]["name"]) != "" and str(places[key]["text"]).length() > 40, key)


func test_the_duel_speaks_its_turns_of_the_fight_from_lines_that_exist() -> void:
	# Arrange: the lines spoken as the sword fight turns (duel.json "tuning").
	var duel := _json("missions/duel.json")
	var lines: Dictionary = duel["lines"]
	var beats: Array = (duel["tuning"] as Dictionary)["beats"]
	var at := 1.0
	# Assert: each names a line, at a share of Paris's life that falls in turn,
	# above the share at which the sword breaks.
	check(beats.size() >= 2, "the fight turns at least twice")
	for beat: Array in beats:
		check(lines.has(str(beat[1])), "beat line '%s'" % beat[1])
		check(float(beat[0]) < at, "beat at %.2f comes after the one before" % float(beat[0]))
		at = float(beat[0])
	check(at > float(duel["tuning"]["shatter_at"]), "every beat comes before the sword breaks")


func test_every_line_has_its_voice_and_the_mouth_for_it() -> void:
	for id: String in EPISODES:
		var lines: Dictionary = _json("missions/%s.json" % id)["lines"]
		var lips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/voice/%s/lips.json" % id))
		for key: String in lines:
			check(FileAccess.file_exists("res://assets/audio/voice/%s/%s.wav" % [id, key]), "%s/%s.wav" % [id, key])
			check(lips.has(key), "%s: the lips of %s" % [id, key])


func test_no_episode_is_left_out() -> void:
	for poem: Dictionary in (_json("campaigns.json")["poems"] as Dictionary).values():
		for told: Dictionary in poem["missions"]:
			check(told["id"] in EPISODES, told["id"])


func test_every_effect_the_scripts_play_has_its_files() -> void:
	# Arrange: the effects index, and every sound id named in the scripts.
	var index: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/sfx/index.json"))
	check(index is Dictionary, "assets/audio/sfx/index.json parses")
	if not index is Dictionary:
		return
	var named := {}
	# Played directly, or as the beats of the hands' work (Viewmodel._every).
	var call := RegEx.create_from_string("(?:Sfx\\.play(?:_at)?\\(|_every\\([^,]+, )&\"([a-z_]+)\"")
	for path: String in _scripts("res://src"):
		for m: RegExMatch in call.search_all(FileAccess.get_file_as_string(path)):
			named[m.get_string(1)] = path
	# Those Sfx chooses itself, by weapon and by what a blow met.
	for id: String in ["whoosh_thrust", "whoosh_slash", "block", "stab", "hit_cut", "hit_pierce", "hit_head"]:
		named[id] = "src/core/sfx.gd"
	# Assert: each is listed, and every listed variant is on disk.
	check(named.size() > 15, "found the sound calls (%d)" % named.size())
	for id: String in named:
		check(index.has(id), "%s (played in %s) is not in the effects index" % [id, named[id]])
	for id: String in index:
		for i in int(index[id]):
			var file := "res://assets/audio/sfx/%s_%d.ogg" % [id, i + 1]
			check(ResourceLoader.exists(file), file)


func test_every_loop_a_screen_asks_for_exists() -> void:
	var call := RegEx.create_from_string("Sfx\\.(music|ambience)\\(&\"([a-z_]+)\"")
	var found := 0
	for path: String in _scripts("res://src"):
		for m: RegExMatch in call.search_all(FileAccess.get_file_as_string(path)):
			var dir := "music" if m.get_string(1) == "music" else "ambience"
			check(ResourceLoader.exists("res://assets/audio/%s/%s.ogg" % [dir, m.get_string(2)]),
				"%s asks for %s '%s'" % [path, dir, m.get_string(2)])
			found += 1
	check(found > 8, "found the music and ambience calls (%d)" % found)


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out


func test_every_line_mood_names_a_spoken_line_and_a_known_mood() -> void:
	for id: String in EPISODES:
		# Arrange
		var data := _json("missions/%s.json" % id)
		var lines: Dictionary = data["lines"]
		# Act / Assert
		for key: String in data.get("moods", {}):
			check(lines.has(key) and str(lines[key][0]) != "", "%s mood '%s' is for a spoken line" % [id, key])
			check(FaceExpression.MOODS.has(StringName(str(data["moods"][key]))), "%s mood '%s' is a known mood" % [id, data["moods"][key]])


func test_tuning_lookups_answer_the_same_when_asked_again() -> void:
	# Arrange / Act: asked twice (the second answer is remembered).
	var first: float = float(Data.tune("combat.hit_stop", -1.0))
	var again: float = float(Data.tune("combat.hit_stop", -1.0))
	# Assert
	near(first, float(Data.tuning["combat"]["hit_stop"]), 0.0001, "the value in the file")
	near(again, first, 0.0001, "the same the second time")
	near(float(Data.tune("combat.no_such_number", 7.0)), 7.0, 0.0001, "a missing number gives the fallback")
	near(float(Data.tune("combat.no_such_number", 3.0)), 3.0, 0.0001, "and each caller's own fallback")
