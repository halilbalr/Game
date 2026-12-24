extends TestCase
## The run round the walls (Chase): Hector can be kept in sight and never
## caught on the plain, and is turned from the gate by a man who cuts in on
## the wall side, and by nobody else.

const GATE := Vector3.ZERO


func _cfg() -> Dictionary:
	return Data.mission("achilles")["tuning"]["chase"]


## Runs both men at their speeds over straight ground, the hunter to
## [param aim] (a Callable given the run): what happened, and the time taken.
func _run(chase: Chase, him: Vector3, hunter: Vector3, aim: Callable, limit: float = 120.0) -> Array:
	var dt := 1.0 / 30.0
	var t := 0.0
	var nearest := INF
	var farthest := 0.0
	var sprint: float = Data.tuning["player"]["sprint_speed"]
	while t < limit:
		t += dt
		him = him.move_toward(chase.heading(), chase.speed(him, hunter) * dt)
		hunter = hunter.move_toward(aim.call(him), sprint * dt)
		nearest = minf(nearest, him.distance_to(hunter))
		farthest = maxf(farthest, him.distance_to(hunter))
		var now := chase.step(him, hunter)
		if now in [&"in", &"turned", &"over"]:
			return [now, t, nearest, farthest]
	return [&"", t, nearest, farthest]


func test_on_the_plain_he_is_never_caught_and_never_lost() -> void:
	var chase := Chase.new(GATE, _cfg())
	chase.add_leg(Vector3(400, 0, 0))
	var out := _run(chase, Vector3(12, 0, 0), Vector3.ZERO, func(him: Vector3) -> Vector3: return him)
	check(out[0] == &"over", "he runs the leg to its end")
	check(out[2] > 4.0, "never within reach of a blow (%.1f m)" % out[2])
	check(out[3] < 20.0, "nor out of sight (%.1f m)" % out[3])


func test_he_waits_for_a_man_who_has_fallen_behind() -> void:
	var cfg := _cfg()
	check(Chase.pace(60.0, cfg) < float(Data.tuning["player"]["walk_speed"]), "even a walking man closes on him from far off")
	check(Chase.pace(3.0, cfg) > float(Data.tuning["player"]["sprint_speed"]), "and a running one does not from near")


## The dash as the mission lays it: out from the wall, and round to the gate.
func _swing() -> Chase:
	var chase := Chase.new(GATE, _cfg())
	chase.add_leg(Vector3(45, 0, 45), "", true)
	chase.add_leg(GATE, "", true)
	chase.add_leg(Vector3(0, 0, 90))
	return chase


func test_cutting_in_on_the_wall_side_turns_him() -> void:
	# He swings out from the wall and back to the gate; the hunter who runs
	# straight for it is there first, the one who only follows him is not.
	var cut := _run(_swing(), Vector3(30, 0, 85), Vector3(24, 0, 95), func(_him: Vector3) -> Vector3: return GATE)
	check(cut[0] == &"turned", "a man who makes for the gate himself turns him (%s)" % cut[0])
	var tail := _run(_swing(), Vector3(30, 0, 85), Vector3(24, 0, 112), func(him: Vector3) -> Vector3: return him)
	check(tail[0] == &"in", "a man who only runs after him does not (%s)" % tail[0])
	# Behind him and no nearer the gate, on the same line, he is not turned.
	check(Chase.verdict(Vector3(0, 0, 40), Vector3(0, 0, 50), GATE, _cfg()) == &"", "a man behind him turns nobody")
	check(Chase.verdict(Vector3(20, 0, 40), Vector3(0, 0, 38), GATE, _cfg()) == &"turned", "a man nearer the gate does")
	check(Chase.verdict(Vector3(0, 0, 4), Vector3(0, 0, 14), GATE, _cfg()) == &"in", "and he can be too late")
	check(Chase.verdict(Vector3(0, 0, 90), Vector3(0, 0, 2), GATE, _cfg()) == &"", "nobody is turned by a man he cannot see")


func test_turned_once_he_leaves_the_gate_altogether() -> void:
	var chase := _swing()
	check(chase.step(Vector3(40, 0, 60), Vector3(20, 0, 50)) == &"turned", "he is turned on the way out")
	check(not chase.dashing() and chase.heading() == Vector3(0, 0, 90), "and runs on along the wall, not to the gate")


func test_the_legs_follow_one_another() -> void:
	var chase := Chase.new(GATE, _cfg())
	chase.add_leg(Vector3(50, 0, 0), "one")
	chase.add_leg(GATE, "", true)
	chase.add_leg(Vector3(0, 0, 50))
	check(chase.step(Vector3(49, 0, 0), Vector3(80, 0, 0)) == &"leg" and chase.dashing(), "then he makes for the gate")
	check(chase.step(Vector3(20, 0, 10), Vector3(5, 0, 0)) == &"turned" and not chase.dashing(), "is turned from it")
	check(chase.step(Vector3(0, 0, 48), Vector3(0, 0, 30)) == &"over" and chase.is_over(), "and stops at the end")
