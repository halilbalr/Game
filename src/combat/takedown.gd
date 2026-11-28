class_name Takedown
extends RefCounted
## Silent takedowns: who can be taken, and the timeline of the act. Pure
## rules with no scene access, so they can be tested alone; the player, the
## soldier and the figure each play their part of it (see Player,
## Soldier.begin_takedown, Humanoid.taken).
##
## A man who has not seen the hero is seized from behind, a hand over his
## mouth, the blade put in, held while he fights it, and lowered to the
## ground without a sound. A sleeper is knelt over and silenced where he lies.

## How near the hero must be, on the ground (m).
const REACH := 2.0
## A standing man must be taken from behind: the hero within this angle of
## straight behind him (degrees either side).
const BEHIND_DEG := 65.0
## The hero must be looking at him: within this angle of the line of sight.
const AIM_DEG := 40.0

## Seconds of the act, by kind.
const SECONDS := {&"stand": 2.7, &"sleep": 2.1}
## The moments of the act, by kind, in seconds from its start:
## seize (the hand over the mouth), stab (the blade goes in), still (the
## struggle has ended), down (the body is on the ground).
const MOMENTS := {
	&"stand": {&"seize": 0.3, &"stab": 0.62, &"still": 1.5, &"down": 2.3},
	&"sleep": {&"seize": 0.4, &"stab": 0.56, &"still": 1.3, &"down": 1.7},
}


## True when a hero at [param hero_pos], looking along [param hero_aim], can
## take a man standing at [param victim_pos] facing [param victim_fwd]
## (flat unit vectors are fine; heights are ignored). Only a man who is not
## [param aware] of the hero, or is [param asleep], can be taken, and a
## waking one only from behind.
static func can_take(hero_pos: Vector3, hero_aim: Vector3, victim_pos: Vector3, victim_fwd: Vector3,
		aware: bool, asleep: bool) -> bool:
	if aware and not asleep:
		return false
	var to := Vector2(victim_pos.x - hero_pos.x, victim_pos.z - hero_pos.z)
	var dist := to.length()
	if dist > REACH or dist < 0.05:
		return false
	var aim := Vector2(hero_aim.x, hero_aim.z)
	if aim.length() < 0.01 or absf(aim.angle_to(to)) > deg_to_rad(AIM_DEG):
		return false
	if asleep:
		return true
	# From behind: the hero lies opposite to where the man faces.
	var fwd := Vector2(victim_fwd.x, victim_fwd.z)
	if fwd.length() < 0.01:
		return false
	var back := -fwd.normalized()
	return absf(back.angle_to(-to.normalized())) <= deg_to_rad(BEHIND_DEG)


## The kind of act for a man: &"sleep" for a sleeper, else &"stand".
static func kind_for(asleep: bool) -> StringName:
	return &"sleep" if asleep else &"stand"


## How long the act lasts (s).
static func seconds(kind: StringName) -> float:
	return float(SECONDS.get(kind, SECONDS[&"stand"]))


## When [param moment] falls in an act of [param kind] (s from its start).
static func at(kind: StringName, moment: StringName) -> float:
	return float((MOMENTS.get(kind, MOMENTS[&"stand"]) as Dictionary)[moment])


## 0 before [param a] seconds, 1 after [param b], eased between.
static func ease_in(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)


## How hard the man fights at [param t]: nothing before the seize, at its
## height just after the blade goes in, fading to nothing by "still".
static func struggle(kind: StringName, t: float) -> float:
	var rise := ease_in(t, at(kind, &"seize"), at(kind, &"seize") + 0.15)
	var fade := 1.0 - ease_in(t, at(kind, &"stab") + 0.15, at(kind, &"still"))
	return rise * fade
