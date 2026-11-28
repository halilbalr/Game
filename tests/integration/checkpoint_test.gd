extends TestCase
## Checkpoints: the last named point a player reached is kept; a death
## offers to go back to it, and a mission started from it plays itself
## quickly up to that point and hands over there.


func test_marks_reached_in_play_become_the_checkpoint() -> void:
	# Arrange
	Game.checkpoint = {}
	var m := Mission.new()
	m.id = "gate"
	# Act
	m.mark("andromache")
	m.mark("battle")
	# Assert
	eq(Game.checkpoint.get("mission", ""), "gate")
	eq(Game.checkpoint.get("mark", ""), "battle", "the latest point reached")
	m.free()
	Game.checkpoint = {}


func test_a_mission_resumed_plays_itself_to_the_checkpoint_then_hands_over() -> void:
	# Arrange: started again from "battle".
	Game.checkpoint = {"mission": "gate", "mark": "battle"}
	var m := Mission.new()
	m.id = "gate"
	m.resume_at = "battle"
	m.autoplay = true
	# Act / Assert: an earlier point passes by without stopping or saving.
	m.mark("andromache")
	check(m.autoplay, "still playing itself before the checkpoint")
	eq(Game.checkpoint.get("mark", ""), "battle", "an earlier point is not saved while catching up")
	m.mark("battle")
	check(not m.autoplay, "the player has it from the checkpoint on")
	m.mark("patroclus")
	eq(Game.checkpoint.get("mark", ""), "patroclus", "and further points are saved again")
	m.free()
	Game.checkpoint = {}


func test_a_death_offers_the_checkpoint_first_when_there_is_one() -> void:
	# Arrange
	var m := Mission.new()
	m.id = "gate"
	Game.checkpoint = {}
	# Act
	var without := m.end_choices()
	Game.checkpoint = {"mission": "gate", "mark": "battle"}
	var with := m.end_choices()
	Game.checkpoint = {"mission": "horse", "mark": "exit"}
	var other := m.end_choices()
	# Assert
	check(not without.keys().has("From the last checkpoint"), "nothing to go back to at first")
	eq(str(with.keys()[0]), "From the last checkpoint", "the checkpoint comes first")
	check(not other.keys().has("From the last checkpoint"), "another mission's checkpoint is no use here")
	m.free()
	Game.checkpoint = {}
