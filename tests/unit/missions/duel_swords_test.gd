extends TestCase
## The sword fight in the duel ends when Paris is worn down to the mark where
## the sword breaks on his helmet, but never over a line still being spoken:
## a blow that takes him past the mark while he answers Menelaus leaves him
## fighting on at the mark until the line is heard to its end.

const DUEL := preload("res://src/missions/mission_duel.gd")
const MAX_HEALTH := 100.0
const SHATTER := 45.0


func _duel(health: float, speaking: bool) -> DUEL:
	var m: DUEL = DUEL.new()
	var paris := Soldier.new()
	paris.max_health = MAX_HEALTH
	paris.health = health
	m.paris = paris
	m._barking = speaking
	return m


func _free(m: DUEL) -> void:
	m.paris.free()
	m.free()


func test_the_fight_goes_on_while_paris_is_above_the_mark() -> void:
	# Arrange
	var m := _duel(SHATTER + 1.0, false)
	# Act / Assert
	check(not m._swords_done(SHATTER), "not yet worn down")
	_free(m)


func test_the_fight_ends_at_the_mark_when_nothing_is_being_said() -> void:
	# Arrange
	var m := _duel(SHATTER - 5.0, false)
	# Act / Assert
	check(m._swords_done(SHATTER), "worn down, and no line to wait for")
	_free(m)


func test_a_line_spoken_as_he_passes_the_mark_is_heard_to_its_end() -> void:
	# Arrange: a heavy blow takes him past the mark while he answers Menelaus.
	var m := _duel(SHATTER - 10.0, true)
	# Act
	var done_while_speaking: bool = m._swords_done(SHATTER)
	var held_at: float = m.paris.health
	m._barking = false
	var done_after: bool = m._swords_done(SHATTER)
	# Assert
	check(not done_while_speaking, "the sword does not break over his line")
	eq(held_at, SHATTER, "he fights on, held at the mark, no worse hurt")
	check(done_after, "and it breaks once the line is spoken")
	_free(m)
