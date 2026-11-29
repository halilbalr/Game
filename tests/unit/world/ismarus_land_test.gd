extends TestCase
## The coast of Ismarus: where the ship lies, and the ways the Cicones come
## down to the line and the men fall back to the ship.

const Ismarus := preload("res://src/missions/mission_ismarus.gd")


## The steepest rise between [param a] and [param b], metres per metre.
func _steepest(isle: Island, a: Vector2, b: Vector2) -> float:
	var worst := 0.0
	var steps := int(a.distance_to(b))
	var last := isle.height(a.x, a.y)
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		var h := isle.height(p.x, p.y)
		worst = maxf(worst, absf(h - last) / (a.distance_to(b) / steps))
		last = h
	return worst


func test_the_ship_lies_afloat_and_the_strand_is_just_above_the_sea() -> void:
	# Arrange / Act
	var isle: Island = Ismarus.land()
	# Assert
	check(isle.height(Ismarus.SHIP_AT.x, Ismarus.SHIP_AT.z) < -4.0, "deep water under the ship (%.1f m)" % isle.height(Ismarus.SHIP_AT.x, Ismarus.SHIP_AT.z))
	var board := isle.height(Ismarus.BOARD.x, Ismarus.BOARD.y)
	check(board > 0.2 and board < 1.6, "the strand where they board, just above the sea (%.1f m)" % board)
	check(isle.height(Ismarus.OUT.x, Ismarus.OUT.z) < -10.0, "open sea where they row to")


func test_the_cicones_can_walk_down_to_the_line_and_the_men_back_to_the_ship() -> void:
	# Arrange
	var isle: Island = Ismarus.land()
	var ways := {
		"from the hills": [Ismarus.HILLS, Ismarus.LINE], "round the west flank": [Ismarus.FLANK_W, Ismarus.LINE],
		"round the east flank": [Ismarus.FLANK_E, Ismarus.LINE], "back to the ship": [Ismarus.LINE, Ismarus.BOARD],
		"from the camp to the line": [Ismarus.CAMP, Ismarus.LINE],
	}
	# Act / Assert: nowhere steeper than a man walks up (about 27 degrees).
	for way: String in ways:
		var pair: Array = ways[way]
		var steep := _steepest(isle, pair[0], pair[1])
		check(steep < 0.5, "%s: steepest %.2f m per m" % [way, steep])
