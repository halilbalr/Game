class_name Coverage
extends RefCounted
## How a line of dialogue is filmed: which pictures it is cut into, and where
## the camera stands for each. Follows the grammar of film: an exchange opens
## on both people, goes over the listener's shoulder to the speaker, in close
## as the line goes on, and on a long line across to the one who listens; the
## camera stays on one side of the line between them the whole scene through,
## so that nobody seems to change places. Pure functions, unit-tested in
## tests/unit/missions/coverage_test.gd; the shots are rolled by [Mission] on
## [Cinema].

## Moods that want the face near.
const STRONG: Array[StringName] = [&"angry", &"sad", &"afraid", &"pain", &"fierce", &"pleading"]
## The nearest and farthest (m, for people of common size) that two people
## can be taken in one picture, or one over the shoulder of the other.
const NEAREST := 0.9
const FARTHEST_TWO := 5.5
const FARTHEST_OVER := 11.0
## The nearest (m, for one of common size) the camera comes to the one who
## listens, when the picture is of the other alone.
const CLEAR := 0.98
## How far out his shoulder and elbow come, as a share of that.
const SHOULDER := 0.58
## As far from straight before a face (radians) as it is ever filmed.
const PROFILE := 1.2
## How much of the picture's height the black bars leave.
const BARS := 0.74


## The pictures a line is cut into, as [[kind, share of the line], …]. Kinds:
## &"two" (both, from the side), &"over" (the speaker, over the listener's
## shoulder), &"close" (his face), &"medium" (to the waist), &"react" (the
## listener's face), &"low" (a giant, from beside the one he speaks to).
## [param turn] counts the lines of the scene from 0, [param apart] is how
## far the two stand from each other (m; INF when nobody listens), and
## [param giant] is true for a speaker much taller than his listener.
static func plan(turn: int, seconds: float, mood: StringName, apart: float, giant: bool = false) -> Array:
	var strong := mood in STRONG
	if giant:
		return [[&"low", 1.0]] if seconds < 6.0 else [[&"low", 0.55], [&"close", 0.45]]
	if apart > FARTHEST_OVER or apart < NEAREST:
		if seconds < 5.0:
			return [[&"close" if strong or turn % 2 == 1 else &"medium", 1.0]]
		return [[&"medium", 0.45], [&"close", 0.55]]
	if turn == 0 and seconds > 4.0 and apart <= FARTHEST_TWO:
		if seconds >= 9.0:
			return [[&"two", 0.3], [&"over", 0.35], [&"close", 0.35]]
		return [[&"two", 0.4], [&"over", 0.6]]
	if seconds >= 8.0:
		return [[&"over", 0.38], [&"close", 0.37], [&"react", 0.25]] if turn % 2 == 0 \
			else [[&"close", 0.42], [&"react", 0.23], [&"over", 0.35]]
	if seconds >= 5.0:
		return [[&"over", 0.48], [&"close", 0.52]]
	return [[&"close" if strong or turn % 2 == 1 else &"over", 1.0]]


## Where the camera goes for one picture. [param who] and [param to] are the
## speaker and the listener, each {"head": Vector3, "scale": float,
## "ahead": the way he faces, and, where he wears one, "hat": how high (m) his
## helmet's bowl stands over a bare head}; [param to] may be empty. [param side] is 1 or
## -1, the side of the line between them the scene is filmed from. Returns
## {"from", "look_from", "to", "look_to", "fov", "focus", "near"}: the focus
## is the distance (m) held sharp, and "near" that of the shoulder the
## picture starts on (0 for none), from which the focus is pulled.
static func frame(kind: StringName, who: Dictionary, to: Dictionary, side: float) -> Dictionary:
	var s := float(who["scale"])
	var head: Vector3 = who["head"]
	var a: Vector3 = who["ahead"]
	var apart := 0.0
	if not to.is_empty():
		var line: Vector3 = to["head"] - head
		line.y = 0.0
		apart = line.length()
		if apart > 0.05:
			a = line / apart
	a.y = 0.0
	a = a.normalized() if a.length() > 0.01 else Vector3.FORWARD
	var b := a.cross(Vector3.UP) * side
	# How near the listener's axis a picture of the speaker alone may come.
	var room := CLEAR * float(to.get("scale", 1.0)) if apart > 0.05 else 0.0
	var up := Vector3.UP
	match kind:
		&"two":
			var other: Vector3 = to["head"]
			var mid := (head + other) * 0.5
			var off := apart * 0.8 + 1.5
			var from := mid + b * off - a * 0.45 - up * 0.1
			var there := mid + b * (off - 0.35) + a * 0.3 - up * 0.16
			# Wide enough for both, side by side and one above the other.
			var tall := absf(head.y - other.y) * 0.5 + 0.26 + 0.2 * maxf(s, float(to["scale"]))
			var fov := rad_to_deg(2.0 * atan(maxf((apart * 0.5 + 0.7) / 1.6, tall / BARS) / off))
			return _shot(from, mid - up * 0.26, there, mid - up * 0.2, clampf(fov, 24.0, 54.0), off)
		&"over":
			var other: Vector3 = to["head"]
			var ls := float(to["scale"])
			var from := other + (a * 1.25 + b * 0.8 + up * 0.04) * ls
			var there := other + (a * 1.1 + b * 0.72 + up * 0.02) * ls
			var dist := from.distance_to(head)
			var look := head - b * 0.05 * dist - up * 0.06 * s
			var shot := _shot(from, look, there, look, clampf(rad_to_deg(2.0 * atan(0.5 * s / dist)), 20.0, 34.0), dist)
			shot["near"] = 1.3 * ls
			return shot
		&"react":
			if to.is_empty():
				return frame(&"close", who, to, side)
			# From the same side of the line as every other picture.
			return frame(&"close", to, who, -side)
		&"medium":
			var look := head - up * 0.3 * s - b * 0.1 * s
			return _shot(head + _beside(Vector2(2.2, 1.15) * s, apart, room, a, b) - up * 0.2 * s, look,
				head + _beside(Vector2(1.95, 1.0) * s, apart, room, a, b) - up * 0.18 * s, look, 36.0, 2.4 * s)
		&"low":
			# From beside the one he speaks to, looking up into his face.
			var eye: Vector3 = to["head"] if not to.is_empty() else head + a * 3.0 * s - up * 1.2 * s
			var ls := float(to["scale"]) if not to.is_empty() else 1.0
			var from := eye + (a * 1.5 + b * 0.8 - up * 0.2) * ls
			var there := eye + (a * 1.2 + b * 0.7 - up * 0.3) * ls
			return _shot(from, head - up * 0.35 * s, there, head - up * 0.1 * s, 50.0, from.distance_to(head))
		&"hero":
			# Round him slowly, from low in front: the one the story is about.
			var shot := _shot(head + (a * 2.5 + b * 1.5 - up * 0.55) * s, head - up * 0.2 * s,
				head + (a * 1.5 + b * 2.3 - up * 0.3) * s, head - up * 0.16 * s, 38.0, 2.8 * s)
			shot["pivot"] = head
			return shot
		_:
			# The face fills the picture: eyes in its upper third.
			# A helmet's bowl is in it too, over a face as large as may be.
			var hat := float(who.get("hat", 0.0))
			var look := head + up * (hat * 0.5 - 0.045) * s - b * 0.045 * s
			var fov := rad_to_deg(2.0 * atan(tan(deg_to_rad(23.0 * 0.5)) + hat * 0.5 / (1.35 * BARS)))
			return _shot(head + _beside(Vector2(1.36, 0.62) * s, apart, room, a, b) - up * 0.02 * s, look,
				head + _beside(Vector2(1.16, 0.5) * s, apart, room, a, b) - up * 0.01 * s, look, fov, 1.4 * s)


## A place for the camera [param at] metres (ahead, to the side) from a face,
## swung round toward his profile until it is [param room] metres clear of the
## one who stands [param apart] before him, and sees past his shoulder: a man
## at another's knees is not filmed from inside him, nor from behind his arm.
static func _beside(at: Vector2, apart: float, room: float, a: Vector3, b: Vector3) -> Vector3:
	var swung := at
	var stands := Vector2(apart, 0.0)
	while room > 0.0 and swung.angle() < PROFILE:
		var past := Geometry2D.get_closest_point_to_segment(stands, Vector2.ZERO, swung).distance_to(stands)
		if swung.distance_to(stands) >= room and past >= room * SHOULDER:
			break
		swung = swung.rotated(0.06)
	return a * swung.x + b * swung.y


static func _shot(from: Vector3, look_from: Vector3, to: Vector3, look_to: Vector3, fov: float, focus: float) -> Dictionary:
	return {"from": from, "look_from": look_from, "to": to, "look_to": look_to, "fov": fov, "focus": focus, "near": 0.0}


## Pictures for a line nobody present speaks, heard by the hero: one slow
## turn about him, and for a longer line his face after it.
static func over_hero(seconds: float) -> Array:
	return [[&"hero", 1.0]] if seconds < 7.0 else [[&"hero", 0.5], [&"close", 0.5]]


## Whether a shaft from [param a] to [param b] crosses a face at
## [param head] seen from [param from]: nearer than [param room] metres to
## the line of sight, somewhere before the face.
static func crosses(a: Vector3, b: Vector3, from: Vector3, head: Vector3, room: float = 0.13) -> bool:
	var near := Geometry3D.get_closest_points_between_segments(from, head, a, b)
	return near[0].distance_to(near[1]) < room and near[0].distance_to(from) < from.distance_to(head) - 0.02


## Whether a round shield of [param radius] with its middle at [param middle]
## hides a face at [param head] from [param from].
static func hides(middle: Vector3, radius: float, from: Vector3, head: Vector3) -> bool:
	var line := head - from
	var k := (middle - from).dot(line) / maxf(line.length_squared(), 0.0001)
	return k > -0.1 and k < 0.94 and (from + line * clampf(k, 0.0, 1.0)).distance_to(middle) < radius + 0.06


## True when a point of the picture's line of sight, from [param from] to
## [param head], passes within [param room] metres of [param other]: somebody
## stands in the way.
static func in_the_way(from: Vector3, head: Vector3, other: Vector3, room: float = 0.34) -> bool:
	var line := head - from
	var k := clampf((other - from).dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 0.92)
	return (from + line * k).distance_to(other) < room
