extends TestCase
## How a line plays over a face: its phrases and their feelings, where the
## voice rests, how a listener answers, how the eyes behave, and how deep a
## face folds.

const LINE := "Hector, you are my father now. Do not make your wife a widow! Will you not stay?"


func test_a_line_is_cut_at_its_stops_and_fills_its_time() -> void:
	# Act
	var line := FaceActing.phrases(LINE, &"sad", 8.0)
	# Assert
	eq(line.size(), 3, "three sentences, the short 'Hector,' going with the first")
	near(float(line[0]["from"]), 0.0, 0.0001)
	near(float(line[-1]["to"]), 8.0, 0.0001, "the last runs to the end")
	for i in range(1, line.size()):
		near(float(line[i]["from"]), float(line[i - 1]["to"]), 0.0001, "phrase %d follows on the one before" % i)


func test_each_phrase_wears_what_its_own_words_say() -> void:
	# Act
	var line := FaceActing.phrases(LINE, &"stern", 8.0)
	# Assert
	eq(line[0]["mood"], &"stern", "plain words keep the line's own feeling")
	eq(line[1]["mood"], &"sad", "'widow' is grief")
	eq(line[2]["mood"], &"pleading", "'will you not' begs")
	check(float(line[1]["weight"]) > float(line[0]["weight"]), "and a cry bears harder")


func test_a_battle_cry_does_not_smile_at_a_friend() -> void:
	# Act
	var line := FaceActing.phrases("Stand, my friend, stand by me!", &"fierce", 3.0)
	# Assert
	for p: Dictionary in line:
		eq(p["mood"], &"fierce", "the rage holds through the gentler words")


func test_the_joins_move_to_where_the_voice_rests() -> void:
	# Arrange: ten steps a second; the voice rests from 2.0 to 2.4 s.
	var track := "7".repeat(20) + "0".repeat(4) + "7".repeat(26)
	# Act / Assert
	near(FaceActing.rest_near(track, 10, 2.6), 2.2, 0.06, "the rest nearby is found")
	near(FaceActing.rest_near(track, 10, 4.0), 4.0, 0.0001, "with none near, the time stands")
	near(FaceActing.rest_near("", 10, 1.5), 1.5, 0.0001, "nor is there one without a track")


func test_a_line_is_cut_where_the_voice_rests_not_where_the_letters_do() -> void:
	# Arrange: by its letters the first of the two ends at 4.0 s, but the
	# voice draws breath from 4.4 to 4.8.
	var text := "Stay with me here. Stay with me here."
	var track := "7".repeat(44) + "0".repeat(4) + "7".repeat(32)
	var plain := FaceActing.phrases(text, &"sad", 8.0)
	# Act
	var line := FaceActing.phrases(text, &"sad", 8.0, track, 10)
	# Assert
	eq(line.size(), 2)
	check(absf(float(plain[0]["to"]) - 4.6) > 0.3, "without the voice it is cut elsewhere (%.2f)" % plain[0]["to"])
	near(float(line[0]["to"]), 4.6, 0.06, "the face changes in the breath")
	near(float(line[1]["from"]), float(line[0]["to"]), 0.0001)


func test_a_phrase_is_found_by_the_time() -> void:
	# Arrange
	var line := FaceActing.phrases(LINE, &"sad", 8.0)
	# Act / Assert
	eq(FaceActing.phrase_at(line, 0.1), 0)
	eq(FaceActing.phrase_at(line, 7.9), 2)
	eq(FaceActing.phrase_at(line, 8.5), -1, "after the line there is none")


func test_a_feeling_comes_on_with_the_words_and_eases_before_the_next() -> void:
	# Arrange
	var phrase := {"from": 1.0, "to": 4.0, "mood": &"sad", "weight": 1.0}
	# Act / Assert
	check(FaceActing.swell(phrase, 1.0) < FaceActing.swell(phrase, 1.5), "it grows as he begins")
	near(FaceActing.swell(phrase, 2.0), 1.0, 0.01, "is full as he says it")
	check(FaceActing.swell(phrase, 3.95) < 0.85, "and is let go at the end")


func test_a_blink_shuts_the_eyes_and_opens_them_slower() -> void:
	near(FaceActing.blink(0.0), 0.0, 0.0001)
	near(FaceActing.blink(0.1), 1.0, 0.01, "shut within a tenth of a second")
	check(FaceActing.blink(0.17) > 0.2, "still opening after the shutting took as long")
	near(FaceActing.blink(FaceActing.BLINK), 0.0, 0.0001)


func test_every_mood_has_an_answer_and_a_way_with_the_eyes() -> void:
	for mood: StringName in FaceExpression.MOODS:
		check(FaceActing.ANSWERS.has(mood), "%s is answered" % mood)
		check(FaceExpression.MOODS.has(FaceActing.ANSWERS[mood][0]), "with a face there is")
		check(FaceActing.EYES.has(mood), "%s has its look" % mood)
	check(FaceActing.EYES[&"angry"][0] < FaceActing.EYES[&"sad"][0], "the angry stare, the grieving look away")
	check((FaceActing.EYES[&"sad"][1] as Vector2).y < -0.2, "at the ground")


func test_a_trembling_face_never_shakes_past_its_measure() -> void:
	var widest := 0.0
	for i in 600:
		widest = maxf(widest, absf(FaceActing.tremor(i / 60.0, 1.7)))
	check(widest > 0.3 and widest <= 1.0, "it trembles (%.2f)" % widest)


func test_anger_folds_the_brows_and_fear_the_forehead() -> void:
	# Act
	var angry := FaceActing.creases(FaceExpression.preset(&"angry"))
	var afraid := FaceActing.creases(FaceExpression.preset(&"afraid"))
	var still := FaceActing.creases(FaceExpression.preset(&"neutral"))
	# Assert
	check(angry.y > 0.6 and angry.x < 0.1, "two lines between the brows, a smooth forehead")
	check(afraid.x > 0.6, "lines across the forehead")
	eq(still, Vector4.ZERO, "none on a face at rest")


## In sorrow the brows go up at their inner ends and are not drawn down: with
## them knit and lowered the women's faces looked furious as they grieved.
func test_grief_does_not_look_like_anger() -> void:
	for who: String in ["ino", "anticleia", "andromache", "priam"]:
		var one := Humanoid.new()
		tree.root.add_child(one)
		one.setup(who, Data.characters["outfits"][who], 0, "")
		one.set_process(false)
		var seen := {}
		for mood: StringName in [&"sad", &"moved", &"angry"]:
			one._face = FaceExpression.preset(mood)
			one._shape_mouth()
			seen[mood] = [one._mh_sent[MHBody.S_BROWS_DOWN], float(one._jaw_mats[0].get_shader_parameter("brow_lift"))]
		var body: String = one.look["body"]
		for mood: StringName in [&"sad", &"moved"]:
			check(seen[mood][0] < 0.1, "%s, %s: the brows are not drawn down (%.2f)" % [who, mood, seen[mood][0]])
			check(seen[mood][1] > MHBody.brow_lift(body, 0.0) + 1.5, "%s, %s: their inner ends go up (%.1f mm)" % [who, mood, seen[mood][1]])
		check(seen[&"angry"][0] > 0.6, "%s, angry: they are drawn down (%.2f)" % [who, seen[&"angry"][0]])
		check(seen[&"angry"][1] < MHBody.brow_lift(body, 0.0) - 0.8, "%s, angry: their inner ends with them (%.1f mm)" % [who, seen[&"angry"][1]])
		one.queue_free()
		await frames(1)
