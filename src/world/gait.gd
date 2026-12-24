class_name Gait
extends RefCounted
## The gait of a four-footed beast, worked out from how fast it goes: where
## each foot is in its stride, and how a leg of two bones bends to put it
## there. A foot on the ground stays where it was set down while the body
## passes over it. Pure arithmetic, shared by [TeamHorse] and [Sheep].

## When in the stride each leg leaves the ground (hind left, hind right, fore
## left, fore right): walking, each in its own beat; trotting, one fore with
## the other hind.
const WALK_BEAT := [0.0, 0.5, 0.25, 0.75]
const TROT_BEAT := [0.0, 0.5, 0.5, 1.0]


## Where the foot of leg [param i] is, [param stride] (0 to 1) through the
## stride: x metres ahead of where it stands at rest, y over the ground.
## [param trot] goes from a walk (0) to a trot (1), a foot is on the ground
## for [param stands] of the stride and sweeps back [param sweep] m in it, and
## is lifted [param lift] m between.
static func foot(i: int, stride: float, trot: float, stands: float, sweep: float, lift: float) -> Vector2:
	var beat := fposmod(stride + lerpf(WALK_BEAT[i], TROT_BEAT[i], trot), 1.0)
	if beat < stands:
		# Set down before him, and left behind as he passes over it.
		return Vector2(lerpf(0.5, -0.5, beat / stands) * sweep, 0.0)
	# Off the ground still going back with it, forward, and down again so.
	var k := (beat - stands) / (1.0 - stands)
	var back := -sweep / stands * (1.0 - stands)
	return Vector2(_hermite(-0.5 * sweep, 0.5 * sweep, back, back, k), pow(sin(k * PI), 0.75) * lift)


## How a leg hanging from [param hip] m over the ground bends so that its
## foot comes [param f] m ahead and [param lift] m up: x the height the hip
## must have (it slides down inside the body when the leg would not reach),
## y the angle of the upper bone from straight down (forward is positive), z
## that of the lower. [param high] and [param low] are the bones' lengths;
## [param way] is 1 for a knee, that bends forward, -1 for a hock.
static func bend(hip: float, high: float, low: float, f: float, lift: float, way: float) -> Vector3:
	var reach := (high + low) * 0.9995
	var y := minf(hip, lift + sqrt(maxf(reach * reach - f * f, 0.01)))
	var d := maxf(Vector2(f, y - lift).length(), absf(high - low) + 0.01)
	var to := atan2(f, y - lift)
	var a := acos(clampf((high * high + d * d - low * low) / (2.0 * high * d), -1.0, 1.0))
	var fold := PI - acos(clampf((high * high + low * low - d * d) / (2.0 * high * low), -1.0, 1.0))
	var upper := to + way * a
	return Vector3(y, upper, upper - way * fold)


## The curve from [param a] to [param b] that leaves at [param va] and comes in at [param vb].
static func _hermite(a: float, b: float, va: float, vb: float, k: float) -> float:
	var k2 := k * k
	var k3 := k2 * k
	return a * (2.0 * k3 - 3.0 * k2 + 1.0) + va * (k3 - 2.0 * k2 + k) + b * (3.0 * k2 - 2.0 * k3) + vb * (k3 - k2)
