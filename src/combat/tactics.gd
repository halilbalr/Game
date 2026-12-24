class_name Tactics
extends RefCounted
## How men fight together rather than one by one: where a man waiting his
## turn stands round his enemy, which enemy he takes on, how close he keeps,
## when his nerve breaks, and where a follower walks beside his leader.
## Pure functions on plain values, so that each can be tested alone; Soldier
## calls them from its think step, five times a second. The numbers live in
## assets/data/tuning.json, section "tactics".
##
## Yaws follow Godot's: a yaw [code]y[/code] points along
## [code]Vector3(-sin(y), 0, -cos(y))[/code], as a node facing -Z turned by it.


## The direction a yaw points along, flat.
static func dir_of(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## The yaw that points along [param dir].
static func yaw_of(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


## Bearings (yaws, seen from the enemy) for [param n] men waiting their
## turn round an enemy who faces [param facing]: across his front and
## out round his flanks, [param step] apart, the arc never wider than
## [param max_arc] either side of his front. The more there are, the further
## round they go, so that a crowd surrounds a man instead of queueing at him.
## [codeblock]
## var yaws := Tactics.ring_angles(4, hero_yaw, 0.7, 2.6)
## [/codeblock]
static func ring_angles(n: int, facing: float, step: float, max_arc: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if n <= 0:
		return out
	var s := step if n < 2 else minf(step, max_arc * 2.0 / (n - 1))
	for i in n:
		out.append(wrapf(facing + (i - (n - 1) * 0.5) * s, -PI, PI))
	return out


## The man's place in that ring: [param others] are the bearings, from the
## enemy, of every man waiting round him, this one included at
## [param mine]. Men keep the order they stand in, so that no two cross.
static func ring_index(mine: float, others: PackedFloat32Array, facing: float) -> int:
	var rel := wrapf(mine - facing, -PI, PI)
	var below := 0
	for o in others:
		if wrapf(o - facing, -PI, PI) < rel - 1e-5:
			below += 1
	return below


## How much a man wants an enemy [param dist] metres off as his target
## (lower is better): one already pressed by [param pressing] of his side
## counts for less beyond the first two, and one within reach of his leader
## ([param threatens_leader]) for more. So men share out their enemies and
## followers guard the man they follow.
static func target_score(dist: float, pressing: int, threatens_leader: bool, cfg: Dictionary) -> float:
	var crowd := float(cfg.get("crowd_penalty", 3.0)) * maxf(pressing - 1, 0)
	var guard := float(cfg.get("guard_bonus", 6.0)) if threatens_leader else 0.0
	return dist + crowd - guard


## How far from his enemy a man in the fight keeps (m): a spearman at the
## reach of his spear, a swordsman inside it; both sway in and out with a
## rhythm of their own ([param phase], radians).
static func strike_distance(reach: float, spear: bool, phase: float) -> float:
	var keep := reach * (0.86 if spear else 0.7)
	return keep + 0.22 * sin(phase)


## A man's nerve after [param dt] seconds: it drains while his side is
## outnumbered close about him and while he is badly hurt, and comes back
## while neither. [param grit] is how hard a man he is (1 an ordinary
## soldier; less for men who are no soldiers, more for picked troops).
static func nerve_drift(nerve: float, allies_near: int, enemies_near: int, health_frac: float, grit: float,
		dt: float, cfg: Dictionary) -> float:
	var change := 0.0
	var odds := enemies_near - allies_near
	if odds > 0:
		change -= float(cfg.get("outnumbered_drain", 0.05)) * odds / grit
	elif enemies_near <= allies_near:
		change += float(cfg.get("nerve_recover", 0.05)) * grit
	if health_frac < float(cfg.get("hurt_below", 0.35)):
		change -= float(cfg.get("hurt_drain", 0.06)) / grit
	return clampf(nerve + change * dt, 0.0, 1.0)


## The blow to a man's nerve when a comrade falls near him ([param captain]:
## the man who led them).
static func nerve_shock(captain: bool, grit: float, cfg: Dictionary) -> float:
	return float(cfg.get("captain_down_shock" if captain else "ally_down_shock", 0.35 if captain else 0.1)) / grit


## What a man does with the nerve he has: stands and fights, falters (gives
## ground, facing the enemy, shield up), or breaks and runs.
static func mood_for(nerve: float, cfg: Dictionary) -> StringName:
	if nerve < float(cfg.get("rout_below", 0.1)):
		return &"rout"
	if nerve < float(cfg.get("falter_below", 0.3)):
		return &"falter"
	return &"steady"


## What a practised man does when the enemy in front of him winds up a
## blow: steps back out of it, gets his shield up, or neither. [param roll]
## is a random number in 0..1.
static func answer_to_windup(skill: float, has_shield: bool, roll: float, cfg: Dictionary) -> StringName:
	var chance := skill * float(cfg.get("read_windup", 0.75))
	if roll >= chance:
		return &""
	return &"guard" if has_shield and roll < chance * 0.5 else &"step_back"


## Where follower [param i] keeps beside and behind his leader, in the
## leader's frame (x to his right, +z behind him, as the leader faces -z): a
## loose wedge, two by two, [param spacing] apart, so that men walk with
## him and not in a file at his heels.
static func formation_slot(i: int, spacing: float) -> Vector3:
	var rank := i / 2 + 1
	var side := 1.0 if i % 2 == 0 else -1.0
	return Vector3(side * spacing * (0.6 + 0.5 * rank), 0.0, 0.9 + rank * spacing * 0.8)


## Where at the edge of the picture a man at [param at] is, when he who looks
## from [param eye] with [param view] cannot see him: x to the right, y down
## (a man behind him is below), of length 1. Zero when he is in the picture,
## which reaches [param half_view] radians to either side.
static func beyond_view(eye: Vector3, view: Basis, at: Vector3, half_view: float) -> Vector2:
	var to := at - eye
	var ahead := -view.z
	var off := wrapf(atan2(ahead.z, ahead.x) - atan2(to.z, to.x), -PI, PI)
	if absf(off) <= half_view:
		return Vector2.ZERO
	# (His right is where the angle falls.) At the side it stands level; it
	# sinks to the bottom of the picture as he comes round behind.
	return Vector2(-sin(off), maxf(-cos(off), 0.0)).normalized()
