extends TestCase
## The rules that make one blow flow into the next, and what a shove does
## (Combat; "flow" in assets/data/tuning.json).

const CFG := {"follow_share": 0.36, "follow_share_held": 0.62, "step_in_range": 1.7, "step_in_speed": 6.2,
	"step_in_stand": 0.62, "slam_speed": 2.6, "slam_stagger": 1.5, "slam_damage": 16.0, "bowl_stagger": 1.0}


func test_a_chain_comes_round_again_after_its_last_blow() -> void:
	eq(Combat.combo_step(2, 0.5, false, 4), 3, "the fourth blow")
	eq(Combat.combo_step(3, 0.5, false, 4), 0, "and round again")


func test_the_next_blow_may_follow_once_this_one_has_landed_and_swung_on() -> void:
	# Arrange: a blow landing at 0.3 s, over at 0.8.
	check(not Combat.can_follow(0.29, 0.3, 0.8, false, CFG), "not before it lands")
	check(not Combat.can_follow(0.4, 0.3, 0.8, false, CFG), "nor while it still swings on")
	check(Combat.can_follow(0.49, 0.3, 0.8, false, CFG), "well before it is over")
	check(not Combat.can_follow(0.49, 0.3, 0.8, true, CFG), "later when a shield stopped it")
	check(Combat.can_follow(0.62, 0.3, 0.8, true, CFG))


func test_he_steps_in_only_as_far_as_the_blow_needs() -> void:
	near(Combat.step_in(1.0, 1.8, 0.3, CFG), 0.0, 0.001, "near enough already")
	near(Combat.step_in(5.0, 1.8, 0.3, CFG), 0.0, 0.001, "too far for a step")
	var v := Combat.step_in(2.0, 1.8, 0.3, CFG)
	near(2.0 - v * 0.3, 1.8 * 0.62, 0.01, "it leaves him at a good striking distance")
	check(Combat.step_in(3.4, 1.8, 0.1, CFG) <= 6.2, "never faster than a man lunges")


func test_the_first_blow_follows_his_feet() -> void:
	var sword: Dictionary = Data.moves["sets"]["sword"]
	eq(Combat.move_for(sword, 0, false, false, false, Vector2(1, 0)), "backhand", "stepping right")
	eq(Combat.move_for(sword, 0, false, false, false, Vector2(0, 1)), "point", "giving ground, the point keeps him off")
	eq(Combat.move_for(sword, 0, false, false, false, Vector2(0, -1)), "slash", "going forward")
	eq(Combat.move_for(sword, 1, false, false, false, Vector2(1, 0), "backhand"), "undercut", "and the chain does not strike it twice")


func test_a_man_thrown_into_a_wall_is_hurt_and_into_a_man_only_stumbles() -> void:
	var wall := Combat.slam(5.0, true, CFG)
	var man := Combat.slam(5.0, false, CFG)
	check(float(wall["damage"]) > 0.0 and float(wall["stagger"]) > float(man["stagger"]))
	near(float(man["damage"]), 0.0, 0.001)
	check(Combat.slam(1.0, true, CFG).is_empty(), "a gentle bump is nothing")
