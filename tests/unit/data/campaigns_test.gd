extends TestCase
## The missions are told as two poems, the Iliad and the Odyssey
## (assets/data/campaigns.json, src/core/campaign.gd).


func _data() -> Dictionary:
	return Data.campaigns


func test_every_episode_is_in_exactly_one_poem() -> void:
	# Arrange
	var seen := {}
	# Act
	for p: String in Campaign.poems(_data()):
		for m: Dictionary in Campaign.poem(_data(), p)["missions"]:
			check(not seen.has(m["id"]), "%s is told once" % m["id"])
			seen[str(m["id"])] = p
	# Assert: all of the game's missions but the walk through the city.
	for id: String in Game.MISSIONS:
		eq(seen.has(id), id != "roam", "%s is in a poem" % id)
	eq(seen.size(), Game.MISSIONS.size() - 1, "and nothing else is")


func test_each_episode_names_a_book_of_its_own_poem() -> void:
	for p: String in Campaign.poems(_data()):
		var name := "Iliad" if p == "iliad" else "Odyssey"
		for m: Dictionary in Campaign.poem(_data(), p)["missions"]:
			check(str(m["book"]).begins_with(name + " "), "%s: %s" % [m["id"], m["book"]])
			check(str(m["name"]) != "" and str(m["note"]) != "", "%s has a name and a note" % m["id"])


func test_the_horse_and_the_voyage_are_the_odyssey_and_the_war_the_iliad() -> void:
	for id: String in ["duel", "diomedes", "rhesus", "ships", "gate", "achilles"]:
		eq(Campaign.poem_of(_data(), id), "iliad", id)
	for id: String in ["horse", "ismarus", "cyclops", "hades", "sirens", "raft", "ithaca"]:
		eq(Campaign.poem_of(_data(), id), "odyssey", id)
	eq(Campaign.poem_of(_data(), "roam"), "", "the walk is in neither")


func test_each_episode_leads_to_the_next_and_the_last_to_none() -> void:
	eq(Campaign.next_after(_data(), "duel"), "diomedes")
	eq(Campaign.next_after(_data(), "gate"), "achilles")
	eq(Campaign.next_after(_data(), "achilles"), "", "the end of the Iliad")
	eq(Campaign.next_after(_data(), "horse"), "ismarus")
	eq(Campaign.next_after(_data(), "cyclops"), "hades")
	eq(Campaign.next_after(_data(), "hades"), "sirens")
	eq(Campaign.next_after(_data(), "sirens"), "raft")
	eq(Campaign.next_after(_data(), "raft"), "ithaca")
	eq(Campaign.next_after(_data(), "ithaca"), "", "the end of the Odyssey")
	eq(Campaign.next_after(_data(), "roam"), "", "nothing follows the walk")


func test_a_poem_is_taken_up_at_its_first_untold_episode() -> void:
	eq(Campaign.resume(_data(), "iliad", {}), "duel")
	eq(Campaign.resume(_data(), "iliad", {"duel": {}, "rhesus": {}}), "diomedes", "a gap is told first")
	eq(Campaign.resume(_data(), "odyssey", {"duel": {}}), "horse", "the other poem's do not count")
	var all := {"duel": {}, "diomedes": {}, "rhesus": {}, "ships": {}, "gate": {}, "achilles": {}}
	eq(Campaign.resume(_data(), "iliad", all), "duel", "told to the end, it begins again")
	eq(Campaign.told(_data(), "iliad", {"duel": {}, "horse": {}}), Vector2i(1, 6))


func test_what_is_told_is_remembered_and_the_best_feats_kept() -> void:
	# Arrange
	var was: Dictionary = Game.told.duplicate(true)
	Game.told = {}
	# Act
	Game.tell("duel", 2, 3)
	Game.tell("duel", 1, 3)
	# Assert
	eq(int(Game.told["duel"]["feats"]), 2, "a worse telling does not lose a feat")
	eq(int(Game.told["duel"]["of"]), 3)
	Game.told = was
