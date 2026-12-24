extends TestCase
## The run from the pit to the ship (src/missions/mission_hades.gd): the dead
## behind him press but can be outrun, and the cold they bring passes off.

const Hades := preload("res://src/missions/mission_hades.gd")
const STEP := 1.0 / 60.0
const WAY: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.0, 30.0), Vector2(40.0, 30.0)]


func _chase() -> Dictionary:
	return Data.mission("hades")["tuning"]["chase"]


func _way() -> PackedVector2Array:
	return PackedVector2Array(WAY)


func test_metres_along_the_way_and_back_again() -> void:
	near(Hades.along(_way(), Vector2(3.0, 12.0)), 12.0, 0.001, "beside the first stretch")
	near(Hades.along(_way(), Vector2(10.0, 34.0)), 40.0, 0.001, "round the corner")
	for far: float in [0.0, 7.0, 30.0, 45.5, 70.0]:
		near(Hades.along(_way(), Hades.point_along(_way(), far)), far, 0.001, "%.1f m along" % far)
	check(Hades.point_along(_way(), -5.0).distance_to(Vector2(0.0, -5.0)) < 0.001, "before the start, straight on")


## Runs from the pit at [param pace] m/s; returns the coldest he was.
func _run(pace: float) -> float:
	var cfg := _chase()
	var him := 0.0
	var front := -float(cfg["front_lead"])
	var cold := 0.0
	var worst := 0.0
	while him < 90.0:
		him += pace * STEP
		front = Hades.front_after(front, him, STEP, cfg)
		cold = Hades.cold_after(cold, him - front, STEP, cfg)
		worst = maxf(worst, cold)
		if cold >= 1.0:
			break
	return worst


func test_he_who_runs_gets_away_and_he_who_lingers_does_not() -> void:
	var player: Dictionary = Data.tuning["player"]
	near(_run(float(player["sprint_speed"])), 0.0, 0.0, "running, they never come near")
	check(_run(float(player["walk_speed"])) < 1.0, "even at a walk he can just get away from the front")
	check(_run(1.5) >= 1.0, "standing about, he is taken")


func test_the_front_never_falls_out_of_mind() -> void:
	var cfg := _chase()
	near(Hades.front_after(0.0, 80.0, STEP, cfg), 80.0 - float(cfg["front_give"]), 0.001, "it is never further behind than this")


func test_the_cold_passes_off() -> void:
	var cfg := _chase()
	var cold := 0.8
	for i in 600:
		cold = Hades.cold_after(cold, 20.0, STEP, cfg)
	near(cold, 0.0, 0.0001, "ten seconds clear of them and he is warm")


func test_no_one_touch_is_the_end_of_him() -> void:
	var cfg := _chase()
	check(float(cfg["touch"]) * 3.0 < 1.0, "three touches in a row do not take him")
