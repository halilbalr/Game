extends TestCase
## The moods a face can show and how a line's mood is read from its words.


func test_every_mood_is_a_whole_face_a_face_can_make() -> void:
	for mood: StringName in FaceExpression.MOODS:
		# Arrange / Act
		var f := FaceExpression.preset(mood)
		# Assert
		eq(f.size(), FaceExpression.SIZE, "%s has all five numbers" % mood)
		var clamped := FaceExpression.clamp_face(f.duplicate())
		eq(clamped, f, "%s is within what a face can do" % mood)


func test_an_unknown_mood_is_a_still_face() -> void:
	near(FaceExpression.strength(FaceExpression.preset(&"no_such_mood")), 0.0, 0.0001)


func test_words_of_grief_anger_and_kinship_tell_their_moods() -> void:
	# Arrange / Act / Assert: lines from the missions.
	eq(FaceExpression.guess("Achilles killed my father. Do not make your son an orphan and your wife a widow."), &"sad")
	eq(FaceExpression.guess("You are a fool, stranger."), &"angry")
	eq(FaceExpression.guess("Brother. I have kept you waiting."), &"warm")
	eq(FaceExpression.guess("Menelaus? Menelaus, my husband. Are you there?"), &"pleading")


func test_stops_tell_the_mood_when_no_word_does() -> void:
	eq(FaceExpression.guess("More of them, on the left! Hold steady!"), &"urgent")
	eq(FaceExpression.guess("Who goes there?"), &"surprised")


func test_only_whole_words_count() -> void:
	# "son" is not in "song", nor "fool" in "foolhardy"-free text.
	check(FaceExpression.guess("They sing a long song of Troy tonight in the town below the walls.") != &"warm")


func test_blend_goes_from_one_face_to_another() -> void:
	# Arrange
	var a := FaceExpression.preset(&"neutral")
	var b := FaceExpression.preset(&"glad")
	# Act
	var half := FaceExpression.blend(a, b, 0.5)
	# Assert
	near(half[FaceExpression.SMILE], b[FaceExpression.SMILE] * 0.5, 0.0001)
