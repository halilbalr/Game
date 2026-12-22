extends TestCase
## The blows each weapon strikes, where they land, critical hits, finishing
## blows and what a killing cut takes off (Combat; combat_moves.json).

const CFG := {"crit_chance": 0.08, "crit_riposte": 0.3, "crit_heavy": 0.12, "crit_behind": 0.15, "crit_head": 0.1,
	"finish_health": 0.3, "sever_head_share": 0.3}
const SWORD := {"chain": ["slash", "backhand", "chop"], "heavy": "cleave", "sprint": "lunge", "finisher": "behead"}
const CUT := {"cut": true, "from": "right"}
const BACKHAND := {"cut": true, "from": "left"}
const THRUST := {"cut": false}


func test_a_chain_of_light_blows_strikes_each_blow_of_it_in_turn() -> void:
	eq(Combat.move_for(SWORD, 0, false, false, false), "slash")
	eq(Combat.move_for(SWORD, 1, false, false, false), "backhand")
	eq(Combat.move_for(SWORD, 2, false, false, false), "chop")
	eq(Combat.move_for(SWORD, 3, false, false, false), "slash", "past the end, round again")


func test_heavy_running_and_finishing_blows_are_their_own() -> void:
	eq(Combat.move_for(SWORD, 0, true, false, false), "cleave")
	eq(Combat.move_for(SWORD, 0, false, true, false), "lunge")
	eq(Combat.move_for(SWORD, 1, true, true, false), "cleave", "a heavy blow struck running is still heavy")
	eq(Combat.move_for(SWORD, 2, true, true, true), "behead", "a finishing blow comes before all")


func test_every_weapon_has_a_full_set_of_blows_that_exist() -> void:
	# Arrange: the data.
	var sets: Dictionary = Data.moves.get("sets", {})
	var moves: Dictionary = Data.moves.get("moves", {})
	for weapon: String in Data.weapons:
		if bool((Data.weapons[weapon] as Dictionary).get("ranged", false)):
			# A bow strikes no blows: it is drawn and loosed (see bow_test.gd).
			continue
		# Act / Assert
		check(sets.has(weapon), "%s has blows" % weapon)
		var set: Dictionary = sets.get(weapon, {})
		eq((set.get("chain", []) as Array).size(), 4, "%s strikes a chain of four" % weapon)
		for m: String in (set.get("openers", {}) as Dictionary).values():
			check(moves.has(m), "%s opener %s exists" % [weapon, m])
		for key: String in ["heavy", "sprint", "finisher", "ground"]:
			check(moves.has(str(set.get(key, ""))), "%s %s blow exists" % [weapon, key])
		for m: String in set.get("chain", []):
			check(moves.has(m), "%s chain blow %s exists" % [weapon, m])


func test_every_blow_animates_in_both_views() -> void:
	# Arrange: the figures strike the chain and heavy blows; the hero any.
	var moves: Dictionary = Data.moves.get("moves", {})
	for weapon: String in Data.moves.get("sets", {}):
		var set: Dictionary = Data.moves["sets"][weapon]
		for id: String in (set.get("chain", []) as Array) + [set.get("heavy", "")]:
			# Assert
			var anim := StringName(str(moves.get(id, {}).get("anim", "")))
			check(Humanoid.BLOWS.has(anim), "the figures can strike %s (%s)" % [id, anim])
	for id: String in moves:
		var anim := StringName(str(moves[id].get("anim", "")))
		check(BlowPath.PATHS.has(anim), "the hero's arm can strike %s (%s)" % [id, anim])


func test_a_blow_aimed_at_the_head_comes_down_on_it() -> void:
	near(Combat.aim_height("head", 1.1), 1.55, 0.001, "an overhead chop on a man's chest height lands on his head")
	near(Combat.aim_height("head", 0.5), 0.5, 0.001, "but not on a man it only reaches at the knees")
	near(Combat.aim_height("head", 1.7), 1.7, 0.001, "already on the head, it stays there")
	near(Combat.aim_height("head", 1.5, 1.5), 1.55 * 1.5, 0.001, "a giant's head is higher")
	near(Combat.aim_height("legs", 1.1), 0.5, 0.001)
	near(Combat.aim_height("body", 1.1), 1.1, 0.001)


func test_crits_are_likelier_on_a_reeling_man_from_behind_heavy_and_on_the_head() -> void:
	var base := Combat.crit_chance(false, false, false, false, CFG)
	near(base, 0.08, 0.0001)
	near(Combat.crit_chance(true, false, false, false, CFG), 0.38, 0.0001)
	near(Combat.crit_chance(false, true, true, true, CFG), 0.45, 0.0001)
	check(Combat.crit_chance(true, true, true, true, CFG) <= 0.95, "never certain")


func test_a_man_can_be_finished_when_reeling_or_nearly_spent() -> void:
	check(Combat.can_finish(15.0, 60.0, false, CFG), "a quarter of his life left")
	check(not Combat.can_finish(30.0, 60.0, false, CFG), "half his life left")
	check(Combat.can_finish(50.0, 60.0, true, CFG), "reeling, at any health")
	check(not Combat.can_finish(0.0, 60.0, true, CFG), "not the dead")


func test_a_finishing_cut_takes_the_head() -> void:
	eq(Combat.sever_part(CUT, &"body", true, true, 0.9, CFG), &"head")


func test_a_critical_cut_takes_an_arm_or_the_head_it_lands_on() -> void:
	eq(Combat.sever_part(CUT, &"head", false, true, 0.9, CFG), &"head", "on the head, the head")
	eq(Combat.sever_part(CUT, &"body", false, true, 0.9, CFG), &"arm_l", "a forehand meets his shield arm")
	eq(Combat.sever_part(BACKHAND, &"body", false, true, 0.9, CFG), &"arm_r", "a backhand his weapon arm")
	eq(Combat.sever_part(CUT, &"body", false, true, 0.1, CFG), &"head", "now and then still the head")


func test_only_a_critical_or_finishing_cut_severs() -> void:
	eq(Combat.sever_part(CUT, &"head", false, false, 0.0, CFG), &"", "an ordinary blow")
	eq(Combat.sever_part(THRUST, &"head", true, true, 0.0, CFG), &"", "a thrust cuts nothing off")
