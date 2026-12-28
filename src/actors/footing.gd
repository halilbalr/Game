class_name Footing
extends RefCounted
## Takes a walking body's step so that a wall turns it and does not stop it.
## Godot's own step halts a body on the ground dead when it meets a second
## wall in one step; the inside of a curving wall is a second wall at every
## seam, and a man pressing slantwise along it stood there as if held. The
## walls just met are remembered for a moment and the pace into them is taken
## off before the step, so he goes on along them.

## How long a wall is remembered once it is no longer touched (s).
const REMEMBERED := 0.12
## A face steeper than this is a wall: the most its normal may point up.
const WALL_UP := 0.64

var _walls: Array[Vector3] = []
var _left: float = 0.0


## Moves [param body] by its velocity for one physics step of [param delta]
## seconds, in the place of [method CharacterBody3D.move_and_slide].
func step(body: CharacterBody3D, delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_walls.clear()
	if not _walls.is_empty():
		body.velocity = along(body.velocity, _walls)
	var asked := body.velocity
	body.move_and_slide()
	if not body.is_on_wall() or not body.is_on_floor():
		return
	var met: Array[Vector3] = []
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		for j in hit.get_collision_count():
			var n := hit.get_normal(j)
			if absf(n.y) < WALL_UP:
				met.append(Vector3(n.x, 0.0, n.z).normalized())
	if met.is_empty():
		return
	_walls = met
	_left = REMEMBERED
	var on := along(asked, met)
	body.velocity.x = on.x
	body.velocity.z = on.z


## What is left of [param pace] beside [param walls] (the level normals of
## each): nothing into any of them, all of it along or away. In a corner
## that no way leads out of, nothing but its fall.
static func along(pace: Vector3, walls: Array[Vector3]) -> Vector3:
	var out := pace
	for again in 2:
		for n in walls:
			var into := out.x * n.x + out.z * n.z
			if into < 0.0:
				out -= n * into
	for n in walls:
		if out.x * n.x + out.z * n.z < -0.02 * maxf(pace.length(), 1.0):
			return Vector3(0.0, pace.y, 0.0)
	return out


## A way that rises more than this for each metre along is gone up from its
## foot, and how near he comes to that (m).
const STEEP := 0.3
const AT_FOOT := 0.4


## Which point of [param way] a man at [param pos] makes for, from the one he
## made for last ([param at]): the first he is not already within
## [param reach] metres of, or past on the way to the next. Heights are left
## out: the walking mesh can lie a metre over the ground on a slope, and a
## man who had to touch each point would tread round the first for ever. But
## where the way goes up steeply from a point (a plank, a stair) he comes right
## up to it: from beside it he would walk against its side.
static func next_on(way: PackedVector3Array, at: int, pos: Vector3, reach: float) -> int:
	while at < way.size() - 1:
		var gone := Vector2(pos.x - way[at].x, pos.z - way[at].z)
		var on := Vector2(way[at + 1].x - way[at].x, way[at + 1].z - way[at].z)
		if on.length() <= 0.01:
			# (A way may give the same point twice.)
			at += 1
			continue
		if way[at + 1].y - way[at].y > on.length() * STEEP:
			if gone.length() > AT_FOOT and absf(gone.cross(on.normalized())) > AT_FOOT:
				break
		elif gone.length() > reach:
			var ahead := gone.dot(on.normalized())
			var beside := absf(gone.cross(on.normalized()))
			# (At a corner he is past only what he has come up to as well.)
			var from := at - 1
			while from > 0 and way[from].is_equal_approx(way[at]):
				from -= 1
			var come := at == 0 or gone.dot(Vector2(way[at].x - way[from].x, way[at].z - way[from].z)) >= 0.0
			if ahead <= 0.0 or not come or beside > maxf(reach, 1.2) * 1.5:
				break
		at += 1
	return at
