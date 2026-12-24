class_name Combat
extends RefCounted
## Pure combat and stealth rules. No scene access, so every formula here is
## unit-tested (tests/unit/combat). Numbers come from assets/data/tuning.json.

## Fraction of a body blow each kind of armour turns aside.
const ARMOR := {
	"none": 0.0, "leather": 0.15, "linen": 0.2, "scale": 0.3, "bronze": 0.36, "bronze_gold": 0.42,
}


## Which part of a standing figure a blow at [param height] metres lands on.
## [param scale] is the figure's size relative to 1.72 m.
static func hit_zone(height: float, scale: float = 1.0, crouched: bool = false) -> StringName:
	var h := height / maxf(scale, 0.01)
	if crouched:
		h += 0.3
	if h >= 1.42:
		return &"head"
	if h < 0.72:
		return &"legs"
	return &"body"


## Protection given by an armour id (0 to 1).
static func armor_value(armor: String) -> float:
	return ARMOR.get(armor, 0.0)


## Damage dealt by one blow.
## [param roll] is a random number in 0..1; pass 0.5 for the mean.
static func damage(base: float, zone: StringName, armor: float, from_behind: bool, roll: float,
		cfg: Dictionary) -> float:
	var d := base
	match zone:
		&"head":
			d *= float(cfg.get("head_multiplier", 1.7))
		&"legs":
			d *= float(cfg.get("leg_multiplier", 0.8))
		_:
			d *= 1.0 - clampf(armor, 0.0, 0.9)
	if from_behind:
		d *= float(cfg.get("back_multiplier", 1.35))
	var spread := float(cfg.get("damage_spread", 0.12))
	d *= 1.0 + (clampf(roll, 0.0, 1.0) * 2.0 - 1.0) * spread
	return maxf(d, 0.0)


## True when a blow arriving from [param to_attacker] falls inside the arc a
## raised shield covers. Both vectors are flattened to the ground plane.
static func in_block_arc(defender_forward: Vector3, to_attacker: Vector3, arc_deg: float) -> bool:
	var f := Vector2(defender_forward.x, defender_forward.z)
	var t := Vector2(to_attacker.x, to_attacker.z)
	if f.length_squared() < 1e-6 or t.length_squared() < 1e-6:
		return true
	return rad_to_deg(absf(f.angle_to(t))) <= arc_deg * 0.5


## True when the attacker stands behind the defender.
static func is_behind(defender_forward: Vector3, to_attacker: Vector3) -> bool:
	var f := Vector2(defender_forward.x, defender_forward.z)
	var t := Vector2(to_attacker.x, to_attacker.z)
	if f.length_squared() < 1e-6 or t.length_squared() < 1e-6:
		return false
	return f.normalized().dot(t.normalized()) < -0.25


## How fast a watchman's suspicion rises, per second, for a player at
## [param distance] metres and [param angle_deg] off his line of sight.
## Returns 0 when the player is neither seen nor heard.
static func detection_gain(distance: float, angle_deg: float, crouched: bool, move_speed: float,
		line_of_sight: bool, asleep: bool, cfg: Dictionary) -> float:
	var gain := 0.0
	var rate := float(cfg.get("detect_rate", 0.85))
	var sleeper := float(cfg.get("sleeper_scale", 0.3))
	# Sight.
	if line_of_sight and not asleep:
		var view := float(cfg.get("view_range_crouched", 10.0)) if crouched else float(cfg.get("view_range", 21.0))
		var half := float(cfg.get("view_angle_deg", 100.0)) * 0.5
		if distance <= float(cfg.get("close_range", 2.0)) and angle_deg <= 120.0:
			gain = maxf(gain, rate * 3.0)
		elif distance <= view and angle_deg <= half:
			gain = maxf(gain, rate * (0.35 + 1.65 * (1.0 - distance / view)))
	# Hearing.
	var hear := float(cfg.get("hear_crouch", 1.5))
	if move_speed > 5.0:
		hear = float(cfg.get("hear_run", 13.0))
	elif move_speed > 0.6 and not crouched:
		hear = float(cfg.get("hear_walk", 6.0))
	elif move_speed <= 0.6:
		hear = 0.0
	if asleep:
		hear *= sleeper
	if hear > 0.0 and distance <= hear:
		gain = maxf(gain, rate * (0.8 + 2.0 * (1.0 - distance / hear)))
	return gain


## Aim assist: which of [param targets] (points to aim at) the view should
## favour. Picks the one nearest the line of sight [param fwd] from
## [param eye], within [param max_range] metres and [param cone_deg] of it,
## nearer men counting for a little more. The cone is measured side to side
## only: a man at arm's length stands well below the eye line, and that
## should not put him outside it. Returns -1 when none qualifies.
static func assist_pick(eye: Vector3, fwd: Vector3, targets: Array[Vector3], max_range: float, cone_deg: float) -> int:
	var best := -1
	var best_score := INF
	var half := deg_to_rad(cone_deg) * 0.5
	var flat_fwd := Vector3(fwd.x, 0.0, fwd.z)
	for i in targets.size():
		var to := targets[i] - eye
		var dist := to.length()
		if dist > max_range or dist < 0.2:
			continue
		var ang := flat_fwd.angle_to(Vector3(to.x, 0.0, to.z))
		if ang > half:
			continue
		var score := ang + dist / max_range * 0.15
		if score < best_score:
			best_score = score
			best = i
	return best


## Aim assist: the (yaw, pitch) turn in radians, toward a target seen at
## angles [param err] off the line of sight, for one step of
## [param delta] seconds pulling at [param rate] (share of the error per
## second), never faster than [param max_turn] rad/s and never past it.
static func assist_turn(err: Vector2, rate: float, max_turn: float, delta: float) -> Vector2:
	var step := err * clampf(rate * delta, 0.0, 1.0)
	return step.limit_length(max_turn * delta)


## A blow is heavy when Strike was held for [code]heavy_hold[/code] seconds
## or more before it was let go: slower, harder, and it breaks a guard.
static func is_heavy(held_seconds: float, cfg: Dictionary) -> bool:
	return held_seconds >= float(cfg.get("heavy_hold", 0.32))


## Which blow of a chain of [param length] this is, counted from 0. A light
## blow that follows a hit within the combo window carries the chain on, and
## after its last blow it comes round again; anything else starts anew.
static func combo_step(previous_step: int, window_left: float, heavy: bool, length: int = 3) -> int:
	if heavy or window_left <= 0.0:
		return 0
	return posmod(previous_step + 1, maxi(length, 1))


## True when the next blow may follow the one under way: [param t] seconds
## into it, once it has landed (at [param hit_at]) and a share of its
## recovery is over. A blow [param held_up] by a shield or a wall takes
## longer to bring round. This is what lets one blow flow into the next.
static func can_follow(t: float, hit_at: float, end: float, held_up: bool, cfg: Dictionary) -> bool:
	var share := float(cfg.get("follow_share_held", 0.62) if held_up else cfg.get("follow_share", 0.36))
	return t >= hit_at + (end - hit_at) * share


## How fast (m/s) he steps in as he strikes at a man [param distance] metres
## off with a weapon reaching [param reach], so that the blow, landing in
## [param seconds], finds him at a good distance. 0 when he is near enough,
## or too far for a step to help.
static func step_in(distance: float, reach: float, seconds: float, cfg: Dictionary) -> float:
	var stand := reach * float(cfg.get("step_in_stand", 0.62))
	if distance <= stand or distance > reach + float(cfg.get("step_in_range", 1.7)):
		return 0.0
	return minf((distance - stand) / maxf(seconds, 0.05), float(cfg.get("step_in_speed", 6.2)))


## Damage and wind-up multipliers for a blow: {"damage", "windup", "stamina"}.
## [param riposte] is true when it lands on a man reeling from a parry or bash.
static func blow(step: int, heavy: bool, riposte: bool, cfg: Dictionary) -> Dictionary:
	var dmg: Array = cfg.get("combo_damage", [0.95, 1.0, 1.08, 1.4])
	var wind: Array = cfg.get("combo_windup", [1.0, 0.8, 0.74, 0.82])
	var i := clampi(step, 0, mini(dmg.size(), wind.size()) - 1)
	var out := {"damage": float(dmg[i]), "windup": float(wind[i]), "stamina": 1.0}
	if heavy:
		out = {"damage": float(cfg.get("heavy_damage", 1.7)), "windup": float(cfg.get("heavy_windup", 1.45)),
			"stamina": float(cfg.get("heavy_stamina", 1.8))}
	if riposte:
		out["damage"] = float(out["damage"]) * float(cfg.get("riposte_damage", 1.5))
	return out


## What a raised shield does with a blow from the front: &"parry" when it
## was raised within the parry window (the attacker is thrown off balance),
## &"broken" when the blow is heavy (it drives through), else &"block".
static func guard(block_age: float, heavy: bool, cfg: Dictionary) -> StringName:
	if block_age <= float(cfg.get("parry_window", 0.24)):
		return &"parry"
	return &"broken" if heavy else &"block"


## How far (m) the hero's blow drives back a man it lands on: a step for a
## common one, more for a [param heavy] one and for a [param move] that throws
## its weight behind it ("push" in combat_moves.json), but never farther than
## he could be followed. Knobs: knockback, knockback_heavy, knockback_most.
static func knock_metres(move: Dictionary, heavy: bool, cfg: Dictionary) -> float:
	var metres := float(cfg.get("knockback", 0.9)) * float(move.get("push", 1.0))
	if heavy:
		metres *= float(cfg.get("knockback_heavy", 1.8))
	return minf(metres, float(cfg.get("knockback_most", 3.0)))


## What becomes of a man thrown back at [param speed] m/s who meets
## something: {"stagger", "damage"}. Against a [param wall] he is stunned and
## hurt; into another man both only stumble. {} when he is no longer going
## fast enough to be hurt by it.
static func slam(speed: float, wall: bool, cfg: Dictionary) -> Dictionary:
	if speed < float(cfg.get("slam_speed", 2.6)):
		return {}
	if not wall:
		return {"stagger": float(cfg.get("bowl_stagger", 1.0)), "damage": 0.0}
	return {"stagger": float(cfg.get("slam_stagger", 1.5)), "damage": float(cfg.get("slam_damage", 16.0))}


## The blow a weapon strikes now, as a key of "moves" in
## assets/data/combat_moves.json, from its [param set]: the finishing blow on
## a man who can be finished, the heavy blow, the running blow while the
## hero sprints, or else the [param step]-th blow of its chain. The first
## blow of a chain follows his feet: [param heading] is the way he moves
## (x to his right, y backward), and the set's "openers" name the blow for
## it. [param last] is the blow before: the chain never strikes it twice.
##   Combat.move_for(Data.moves["sets"]["sword"], 2, false, false, false) # "undercut"
static func move_for(set: Dictionary, step: int, heavy: bool, sprinting: bool, finishing: bool,
		heading: Vector2 = Vector2.ZERO, last: String = "") -> String:
	if finishing and set.has("finisher"):
		return str(set["finisher"])
	if heavy and set.has("heavy"):
		return str(set["heavy"])
	if sprinting and set.has("sprint"):
		return str(set["sprint"])
	var chain: Array = set.get("chain", [])
	if chain.is_empty():
		return ""
	if step <= 0:
		var openers: Dictionary = set.get("openers", {})
		var way := ""
		if heading.y > 0.5:
			way = "back"
		elif absf(heading.x) > 0.5:
			way = "right" if heading.x > 0.0 else "left"
		if openers.has(way):
			return str(openers[way])
	var i := posmod(step, chain.size())
	if step > 0 and str(chain[i]) == last:
		i = posmod(i + 1, chain.size())
	return str(chain[i])


## Where a blow lands on a man [param scale] times the usual height, given
## where the line of the blow meets him ([param natural], metres above his
## feet). A blow aimed at the head (an overhead chop, a thrust at the face)
## comes down on the head of any man it reaches above the hips; one aimed
## low goes for the legs; others land where they meet him.
static func aim_height(aim: String, natural: float, scale: float = 1.0) -> float:
	match aim:
		"head":
			return maxf(natural, 1.55 * scale) if natural >= 0.9 * scale else natural
		"legs":
			return minf(natural, 0.5 * scale)
	return natural


## The chance (0 to 1) that a blow is a critical hit: a small base chance,
## more on a man reeling (a riposte), for a heavy blow, from behind and on
## the head.
static func crit_chance(riposte: bool, heavy: bool, behind: bool, head: bool, cfg: Dictionary) -> float:
	var c := float(cfg.get("crit_chance", 0.08))
	if riposte:
		c += float(cfg.get("crit_riposte", 0.3))
	if heavy:
		c += float(cfg.get("crit_heavy", 0.12))
	if behind:
		c += float(cfg.get("crit_behind", 0.15))
	if head:
		c += float(cfg.get("crit_head", 0.1))
	return clampf(c, 0.0, 0.95)


## True when a man is open to a finishing blow: still alive, and reeling or
## with no more than [code]finish_health[/code] of his life left.
static func can_finish(health: float, max_health: float, reeling: bool, cfg: Dictionary) -> bool:
	if health <= 0.0:
		return false
	return reeling or health <= max_health * float(cfg.get("finish_health", 0.3))


## What a killing blow cuts off, as in the Iliad (11.146, Agamemnon "lopped
## off his arms with the sword and cut off his head"): &"head", &"arm_r",
## &"arm_l", or &"" for nothing. Only a cutting [param move] severs, and
## only as a finishing or critical blow. A finishing cut takes the head, and
## so does a critical one that lands there; otherwise a critical cut takes
## an arm, or now and then ([code]sever_head_share[/code] of [param roll])
## still the head. A forehand from the striker's right meets the victim's
## left arm (the shield arm); a backhand or a blow from above his right.
static func sever_part(move: Dictionary, zone: StringName, finisher: bool, crit: bool, roll: float, cfg: Dictionary) -> StringName:
	if not bool(move.get("cut", false)) or not (finisher or crit):
		return &""
	if finisher or zone == &"head" or roll < float(cfg.get("sever_head_share", 0.3)):
		return &"head"
	return &"arm_l" if str(move.get("from", "right")) == "right" else &"arm_r"


## The share of his pace a man keeps with [param depth] metres of water about
## his legs; [param slowest] is what is left of it out of his depth.
static func wade(depth: float, slowest: float, cfg: Dictionary) -> float:
	var from := float(cfg.get("wade_from", 0.12))
	return lerpf(1.0, slowest, smoothstep(from, float(cfg.get("wade_full", 1.1)), depth))
