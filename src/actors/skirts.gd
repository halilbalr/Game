class_name Skirts
extends RefCounted
## How the skirts of a tunic or a robe go with the legs inside them: eight
## bones round the hips, and for a robe eight more at the knees, each swinging
## like a hung cloth. In front a thigh that comes forward lifts the cloth, behind
## one that goes back does; between steps it hangs, lags after its wearer and
## goes with the wind; under one who sits it lies along his thighs and falls
## from his knees; under one who kneels it is folded beneath him. Pure numbers
## (angles in, angles out), stepped by [Humanoid] and unit-tested in
## tests/unit/skirts_test.gd.

const AROUND := 8
## How stiffly the cloth comes back to where it hangs, and how soon it is still.
const PULL := 95.0
const DRAG := 11.0
## How far cloth is kept off a thigh that lifts it (radians).
const CLEAR := 0.05

## Whether there is a hem below the knee to swing.
var long: bool = false
## Each bone's angles now: x forward, y outward (to his right, as rotation.z),
## the hems' measured from the upright of his hips, not from the bone above.
var angles: PackedVector2Array = PackedVector2Array()
var _speeds: PackedVector2Array = PackedVector2Array()
## How far back the cloth behind him may swing (radians): under a cloak no
## further than that hangs from him.
var behind: float = INF
## The length of his shin with the foot, and of the hem from the knee (m).
var shin: float = 0.47
var hem: float = 0.38


## [param size] is how he measures against a grown man (see [method
## MHBody.size_of]).
func _init(is_long: bool = false, size: float = 1.0) -> void:
	long = is_long
	shin *= size
	hem *= size
	angles.resize(AROUND * 2)
	_speeds.resize(AROUND * 2)


## One step of [param delta] seconds. [param thigh_l] and [param thigh_r] are
## the thighs' turns (Euler, x forward), [param knee_l] and [param knee_r] the
## knees' (negative bends back); [param down] is which way is down and
## [param air] the wind over him less his own going, both in the space of his
## hips; [param knee_high] is how high the knees are off the ground (m). With
## [param at_once] it hangs there without swinging.
func step(delta: float, thigh_l: Vector3, thigh_r: Vector3, knee_l: float, knee_r: float, down: Vector3, air: Vector3,
		knee_high: float = INF, at_once: bool = false) -> void:
	# On his back or his face the cloth lies on him, wherever down is.
	var hangs := smoothstep(0.35, 0.7, -down.y)
	var hung := Vector2(atan2(-down.z, maxf(-down.y, 0.2)), atan2(down.x, maxf(-down.y, 0.2))) * hangs
	hung += Vector2(clampf(-air.z * 0.05, -0.5, 0.5), clampf(air.x * 0.04, -0.35, 0.35)) * hangs
	var seated := smoothstep(0.75, 1.15, minf(thigh_l.x, thigh_r.x)) * hangs
	for i in AROUND * (2 if long else 1):
		var low := i >= AROUND
		var way := TAU * (i % AROUND) / AROUND
		var ahead := cos(way)
		var left := clampf(0.5 + sin(way) * 0.9, 0.0, 1.0)
		# The leg this part of the cloth lies on: his left, his right, or in
		# the middle whichever lifts it more (though over a thigh that is up
		# level it falls away toward the other).
		var a := thigh_l
		var b := thigh_r
		if low:
			a = Vector3(thigh_l.x + knee_l, 0.0, thigh_l.z)
			b = Vector3(thigh_r.x + knee_r, 0.0, thigh_r.z)
		var leg := lerpf(b.x, a.x, left)
		var middle := 1.0 - absf(2.0 * left - 1.0)
		leg = lerpf(leg, maxf(a.x, b.x) if ahead > 0.0 else minf(a.x, b.x),
			middle * absf(ahead) * lerpf(0.75, 0.45, smoothstep(0.7, 1.3, maxf(a.x, b.x))))
		var out := lerpf(b.z, a.z, left)
		var front := maxf(ahead, 0.0)
		var back := maxf(-ahead, 0.0)
		var side := 1.0 - absf(ahead)
		var want := front * maxf(hung.x, leg) + back * minf(hung.x, leg) + side * (hung.x * 0.45 + leg * 0.55)
		# On a seat the cloth behind is held under him; lying, all round.
		var held := maxf(1.0 - hangs, seated if not low else 0.0)
		want = lerpf(want, leg, held)
		# To the side it lies on a leg held out, and hangs past one held in.
		var off_side := sin(way)
		var lies := minf(hung.y, out) if off_side > 0.3 else maxf(hung.y, out) if off_side < -0.3 else hung.y * 0.4 + out * 0.6
		var aside := lerpf(lies, out, 1.0 - hangs)
		var now := angles[i]
		if at_once or delta > 0.2:
			now = Vector2(want, aside)
			_speeds[i] = Vector2.ZERO
		else:
			var steps := 1 if delta < 0.024 else 2 if delta < 0.05 else 5
			var dt := delta / steps
			var v := _speeds[i]
			for s in steps:
				v += ((Vector2(want, aside) - now) * PULL - v * DRAG) * dt
				now += v * dt
			_speeds[i] = v
		# Never through the leg.
		var off := CLEAR * smoothstep(0.05, 0.35, absf(leg))
		if ahead > 0.3 and now.x < leg + off:
			now.x = leg + off
			_speeds[i].x = maxf(_speeds[i].x, 0.0)
		elif ahead < -0.3 and now.x > leg - off and seated < 0.5 and leg < 0.0:
			now.x = leg - off
			_speeds[i].x = minf(_speeds[i].x, 0.0)
		if ahead < -0.3 and now.x < -behind:
			now.x = -behind
			_speeds[i].x = maxf(_speeds[i].x, 0.0)
		if low and hangs > 0.5 and knee_high < hem:
			# A hem that would go into the ground lies back along it instead.
			var most := acos(clampf(knee_high / hem, 0.0, 1.0))
			now.x = minf(now.x, -most) if leg < 0.35 else maxf(now.x, most)
		angles[i] = now


## Gives the skeleton's skirt bones, from [param first] on, the angles.
func pose(sk: Skeleton3D, first: int) -> void:
	for i in AROUND:
		var a := angles[i]
		sk.set_bone_pose_rotation(first + i, Quaternion.from_euler(Vector3(a.x, 0.0, a.y)))
		if long:
			var h := angles[AROUND + i]
			sk.set_bone_pose_rotation(first + AROUND + i, Quaternion.from_euler(Vector3(h.x - a.x, 0.0, h.y - a.y)))
