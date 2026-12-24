extends TestCase
## Optional feats on the end card: the score counts the feats still held, and
## every mission's feats table names only text (no empty labels).


func test_feats_score_counts_held_feats() -> void:
	# Arrange
	var held := {"unseen": true, "spare_watch": false, "steady": true}
	# Act
	var score := Mission.feats_score(held)
	# Assert
	check(score == Vector2i(2, 3), "two of three held (%s)" % str(score))


func test_feats_score_of_no_feats_is_zero_of_zero() -> void:
	# Arrange / Act
	var score := Mission.feats_score({})
	# Assert
	check(score == Vector2i(0, 0), "nothing to score (%s)" % str(score))


func test_every_feats_table_has_text() -> void:
	# Arrange
	var ids := ["horse", "gate", "ithaca", "rhesus", "cyclops", "sirens", "ismarus", "duel", "diomedes", "achilles", "hades"]
	for id: String in ids:
		# Act
		var feats: Dictionary = Data.mission(id).get("feats", {})
		# Assert
		check(not feats.is_empty(), "%s has feats" % id)
		for key: String in feats:
			check(str(feats[key]).length() > 3, "%s feat '%s' has text" % [id, key])
