class_name Handwork
extends RefCounted
## The deeds the hero's hands do when he uses something: each a few moments
## of assets/data/handwork.json, played from the press of Use to its end.
##
## A deed has keys in time for the left hand ("l"), the right ("r"), the thing
## he holds in them ("thing", of the kind "prop") and his body ("body": when,
## nod, lean and push). A key says where: "v" before his eyes (metres: right,
## up, back), "a" from the anchor, what he does it to, in the same directions
## but level, or "p" on the thing itself; "b" which way the back of the hand
## faces, "c" how far it is closed, "g" how far it is a fist round the thing's
## own shaft (its Z: see [method Viewmodel._aim_shaft]), "r" how the thing is turned. The deed is
## done to its object at "contact"; the rest is his hands coming away. "near"
## is how close he steps to the anchor, "eye" how low he stoops for it (metres
## over his feet) and "over" how far his eyes stay above it all the same,
## "look" how long his eyes are on it. See also [method says].
## [codeblock]
## var now := Handwork.at(&"take", 0.6, camera_from_anchor)
## arm.position = now["l"]["at"]
## [/codeblock]

const FILE := "res://assets/data/handwork.json"

static var _deeds: Dictionary = {}


## Every deed there is, by its name.
static func all() -> Dictionary:
	if _deeds.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		_deeds = (read as Dictionary).get("deeds", {}) if read is Dictionary else {}
	return _deeds


static func has(kind: StringName) -> bool:
	return kind != &"" and all().has(String(kind))


## True when the deed [param kind] says so: "free" (he may walk on meanwhile),
## "touch" (his hands lie on another's body, and are drawn at their true depth),
## "turned" (its anchor's own turn counts, not only where it is from him),
## "ahead" (he holds his head straight for it, whoever speaks to him),
## "stays" (he stays down as long as he is at it).
static func says(kind: StringName, what: String) -> bool:
	return bool((all().get(String(kind), {}) as Dictionary).get(what, false))


## A number of the deed [param kind] ("seconds", "contact", "near", "eye").
static func number(kind: StringName, key: String, otherwise: float = 0.0) -> float:
	return float((all().get(String(kind), {}) as Dictionary).get(key, otherwise))


static func seconds(kind: StringName) -> float:
	return number(kind, "seconds")


## When it is done to its object (seconds from its start).
static func contact(kind: StringName) -> float:
	return number(kind, "contact", seconds(kind))


## What he holds in it, or &"".
static func prop(kind: StringName) -> StringName:
	return StringName(str((all().get(String(kind), {}) as Dictionary).get("prop", "")))


## The sounds of it: [[when, name], …].
static func beats(kind: StringName) -> Array:
	return (all().get(String(kind), {}) as Dictionary).get("beats", [])


## The frame the keys from an anchor are given in: at [param hold], level and
## turned the way [param eye] sees it, or as the thing itself is turned (see
## [method says]).
static func anchor_frame(kind: StringName, eye: Vector3, hold: Transform3D) -> Transform3D:
	if says(kind, "turned"):
		return hold.orthonormalized()
	var to := hold.origin - eye
	return Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.z)), hold.origin)


## The deed [param t] seconds in, in the camera's space. [param anchor] takes
## a point given from the anchor (level, his right and ahead) to the camera's
## space. {"thing": Transform3D, "shown": bool, "l" and "r": {"at", "back",
## "close", "grip"} or absent, "body": Vector3(nod, lean, push)}
## [param was] is where the thing lay before he took it up, if it was in the
## world already: in the deed's "lift" time ([from, to]) it goes from there to
## where the keys have it.
static func at(kind: StringName, t: float, anchor: Transform3D, was: Variant = null) -> Dictionary:
	var deed: Dictionary = all().get(String(kind), {})
	var out := {"thing": Transform3D.IDENTITY, "shown": false, "body": Vector3.ZERO}
	var body: Array = deed.get("body", [])
	if not body.is_empty():
		out["body"] = _body(body, t)
	var thing: Array = deed.get("thing", [])
	if not thing.is_empty():
		var turned := _turned(thing, t, anchor)
		var place := _mixed(thing, t, func(k: Dictionary) -> Vector3: return _point(k, anchor, Transform3D.IDENTITY))
		var now := Transform3D(Basis(turned), place)
		if was is Transform3D and deed.has("lift"):
			var lift: Array = deed["lift"]
			now = (was as Transform3D).orthonormalized().interpolate_with(now, smoothstep(float(lift[0]), float(lift[1]), t))
		out["thing"] = now
		out["shown"] = float(_before(thing, t, "show", 1.0)) > 0.5
	var held: Transform3D = out["thing"]
	for side: String in ["l", "r"]:
		var keys: Array = deed.get(side, [])
		if keys.is_empty():
			continue
		var back := _mixed(keys, t, func(k: Dictionary) -> Vector3:
			var b := _v(k.get("b", [0, 1, 0]))
			if k.has("a"):
				return (anchor.basis * b).normalized()
			return (held.basis * b).normalized() if k.has("p") else b.normalized())
		out[side] = {
			"at": _mixed(keys, t, func(k: Dictionary) -> Vector3: return _point(k, anchor, held)),
			"back": back.normalized() if back.length() > 0.01 else Vector3.UP,
			"close": _mixed(keys, t, func(k: Dictionary) -> Vector3: return Vector3(float(k.get("c", 0.3)), 0.0, 0.0)).x,
			"grip": clampf(_mixed(keys, t, func(k: Dictionary) -> Vector3: return Vector3(float(k.get("g", 0.0)), 0.0, 0.0)).x, 0.0, 1.0),
		}
	return out


static func _v(a: Variant) -> Vector3:
	var list: Array = a
	return Vector3(float(list[0]), float(list[1]), float(list[2]))


## Where a key says, in the camera's space.
static func _point(k: Dictionary, anchor: Transform3D, held: Transform3D) -> Vector3:
	if k.has("a"):
		return anchor * _v(k["a"])
	if k.has("p"):
		return held * _v(k["p"])
	return _v(k.get("v", [0, 0, 0]))


## What the keys say at [param t], run through smoothly: at rest at the first
## and the last, and through those between without a stop.
static func _mixed(keys: Array, t: float, read: Callable) -> Vector3:
	var n := keys.size()
	var i := 0
	while i < n - 1 and t >= float((keys[i + 1] as Dictionary)["t"]):
		i += 1
	if i >= n - 1:
		return read.call(keys[n - 1])
	var a: Vector3 = read.call(keys[i])
	var b: Vector3 = read.call(keys[i + 1])
	var ta := float((keys[i] as Dictionary)["t"])
	var tb := float((keys[i + 1] as Dictionary)["t"])
	if t <= ta:
		return a
	var k := (t - ta) / (tb - ta)
	# The rate through each key: the mean of the rates to either side, and none
	# where the way turns back on itself.
	var out := _rate(keys, i, read) * (tb - ta)
	var into := _rate(keys, i + 1, read) * (tb - ta)
	var k2 := k * k
	var k3 := k2 * k
	return a * (2.0 * k3 - 3.0 * k2 + 1.0) + out * (k3 - 2.0 * k2 + k) + b * (3.0 * k2 - 2.0 * k3) + into * (k3 - k2)


## How the thing is turned at [param t]: by the shortest way from key to key.
static func _turned(keys: Array, t: float, anchor: Transform3D) -> Quaternion:
	var i := 0
	while i < keys.size() - 1 and t >= float((keys[i + 1] as Dictionary)["t"]):
		i += 1
	var a := _turn_of(keys[i], anchor)
	if i >= keys.size() - 1:
		return a
	var from := float((keys[i] as Dictionary)["t"])
	var b := _turn_of(keys[i + 1], anchor)
	return a.slerp(b, smoothstep(0.0, 1.0, (t - from) / (float((keys[i + 1] as Dictionary)["t"]) - from)))


static func _turn_of(k: Dictionary, anchor: Transform3D) -> Quaternion:
	var q := Quaternion.from_euler(_v(k.get("r", [0, 0, 0])))
	return anchor.basis.get_rotation_quaternion() * q if k.has("a") else q


static func _rate(keys: Array, i: int, read: Callable) -> Vector3:
	if i <= 0 or i >= keys.size() - 1:
		return Vector3.ZERO
	var before: Dictionary = keys[i - 1]
	var here: Dictionary = keys[i]
	var after: Dictionary = keys[i + 1]
	var at: Vector3 = read.call(here)
	var a := (at - (read.call(before) as Vector3)) / (float(here["t"]) - float(before["t"]))
	var b := ((read.call(after) as Vector3) - at) / (float(after["t"]) - float(here["t"]))
	var out := Vector3.ZERO
	for axis in 3:
		if a[axis] * b[axis] > 0.0:
			# (The harmonic mean: it never runs past the keys.)
			out[axis] = 2.0 * a[axis] * b[axis] / (a[axis] + b[axis])
	return out


## A value that holds from one key that names it to the next.
static func _before(keys: Array, t: float, what: String, otherwise: float) -> float:
	var now := otherwise
	for k: Dictionary in keys:
		if float(k["t"]) > t:
			break
		if k.has(what):
			now = float(k[what])
	return now


static func _body(keys: Array, t: float) -> Vector3:
	var as_keys: Array = []
	for k: Array in keys:
		as_keys.append({"t": k[0], "v": [k[1], k[2], k[3]]})
	return _mixed(as_keys, t, func(k: Dictionary) -> Vector3: return _v(k["v"]))
