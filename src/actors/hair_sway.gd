class_name HairSway
extends RefCounted
## The hair's own weight: where its loose ends are while the head they hang
## from moves. A point tied to the head by a spring, dragged on by the air;
## what lies nearer the root follows more closely (see hair.gdshader).
##
## [codeblock]
## var sway := HairSway.new()
## var out := sway.step(delta, ends_at, wind)   # world, metres
## [/codeblock]

## Farther than this from one frame to the next he was put elsewhere (m).
const SET_DOWN := 0.6
## The longest step the spring is taken in (s).
const STEP := 1.0 / 60.0

## How far the ends are out from where they would hang (world, m).
var out := Vector3.ZERO

var _was := Vector3.INF
var _held := Vector3.ZERO
var _vel := Vector3.ZERO


## Moves the ends on by [param delta] s, the head having carried the place
## they hang at to [param hangs], in [param air] (the wind, m/s). Returns
## [member out].
func step(delta: float, hangs: Vector3, air: Vector3) -> Vector3:
	if delta <= 0.0:
		return out
	if _was == Vector3.INF or hangs.distance_to(_was) > SET_DOWN:
		_was = hangs
		_held = Vector3.ZERO
		_vel = Vector3.ZERO
		out = Vector3.ZERO
		return out
	var goes := (hangs - _was) / delta
	var cfg: Dictionary = Data.tune("hair.sway", {})
	var pull := float(cfg.get("pull", 95.0))
	var damp := float(cfg.get("damp", 9.0))
	var drag := float(cfg.get("drag", 0.9))
	var most := float(cfg.get("most", 0.06))
	# The head carries the hair with it; what it has not yet picked up of the
	# head's speed is what throws it out behind.
	var left := minf(delta, 0.1)
	_vel -= goes - _held
	_held = goes
	while left > 0.0:
		var dt := minf(left, STEP)
		left -= dt
		_vel += (-out * pull - _vel * damp + (air - goes) * drag) * dt
		out += _vel * dt
	if out.length() > most:
		out = out.normalized() * most
		_vel = _vel.slide(out.normalized())
	_was = hangs
	return out
