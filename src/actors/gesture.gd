class_name Gesture
extends RefCounted
## What a speaker does with his hands and his body: a handful of gestures for
## each mood, chosen one after another as he talks, each flowing into the
## next. Pure functions of time, unit-tested in
## tests/unit/actors/gesture_test.gd; laid on a figure by [Humanoid].

## Seconds a gesture lasts, on the whole, and the share of it spent coming
## from the one before.
const EVERY := 2.3
const FLOW := 0.32

## Each gesture: [right arm, right elbow, left arm, left elbow, spine, head,
## turn of the body]. Arms as [Humanoid.Pose]: x forward and up, z outward to
## his right; spine x is + back, head x + up, the turn + to his left.
const MADE := {
	# At rest, the weight on one leg.
	&"still": [Vector3(0.12, 0.0, 0.1), 0.3, Vector3(0.1, 0.0, -0.1), 0.25, Vector3(0.0, 0.0, 0.03), Vector3.ZERO, 0.03],
	# An open hand held out.
	&"open": [Vector3(0.62, 0.0, 0.32), 0.95, Vector3(0.12, 0.0, -0.1), 0.3, Vector3(-0.04, -0.05, 0.0), Vector3(-0.02, 0.05, 0.05), -0.05],
	# Both hands out: so it stands.
	&"offer": [Vector3(0.6, 0.0, 0.34), 1.0, Vector3(0.6, 0.0, -0.34), 1.0, Vector3(-0.03, 0.0, 0.0), Vector3(-0.03, 0.0, 0.06), 0.0],
	# The arm out straight at the man.
	&"point": [Vector3(1.38, 0.0, 0.04), 0.12, Vector3(0.05, 0.0, -0.16), 0.35, Vector3(-0.12, 0.14, 0.0), Vector3(-0.06, -0.1, 0.0), 0.12],
	# A fist shaken before the chest.
	&"fist": [Vector3(0.95, 0.0, 0.16), 1.65, Vector3(0.0, 0.0, -0.2), 0.5, Vector3(-0.12, 0.06, 0.0), Vector3(-0.08, 0.0, 0.0), 0.05],
	# The hand laid on the heart.
	&"heart": [Vector3(0.62, 0.0, -0.42), 1.85, Vector3(0.1, 0.0, -0.08), 0.3, Vector3(-0.06, 0.05, 0.02), Vector3(-0.12, 0.08, 0.05), 0.04],
	# The hand toward the brow, the head sunk ([method under_chin] keeps it
	# from hiding his face).
	&"brow": [Vector3(1.28, 0.0, -0.3), 2.15, Vector3(0.18, 0.0, 0.1), 0.6, Vector3(-0.2, 0.0, 0.03), Vector3(-0.34, 0.12, 0.05), 0.06],
	# The arm swept out over the land.
	&"sweep": [Vector3(1.15, 0.0, 0.85), 0.35, Vector3(0.1, 0.0, -0.12), 0.35, Vector3(0.03, -0.2, 0.0), Vector3(0.04, -0.28, 0.0), -0.16],
	# Turned half away, the hand up between them.
	&"refuse": [Vector3(0.1, 0.0, 0.14), 0.35, Vector3(1.0, 0.0, -0.22), 0.75, Vector3(0.05, 0.16, 0.0), Vector3(-0.02, 0.3, -0.05), 0.2],
	# Both hands held out to him, leaning after them.
	&"plead": [Vector3(1.05, 0.0, 0.12), 0.75, Vector3(1.05, 0.0, -0.12), 0.75, Vector3(-0.18, 0.0, 0.0), Vector3(0.12, 0.0, 0.08), 0.0],
	# The arm flung up, to the gods or to his men.
	&"raise": [Vector3(2.35, 0.0, 0.32), 0.4, Vector3(0.1, 0.0, -0.24), 0.4, Vector3(0.1, 0.05, 0.0), Vector3(0.2, 0.0, 0.0), 0.0],
	# The back of the hand: be off.
	&"dismiss": [Vector3(0.85, 0.0, 0.62), 0.55, Vector3(0.05, 0.0, -0.12), 0.3, Vector3(0.06, -0.12, 0.03), Vector3(0.1, -0.16, 0.07), -0.1],
	# The arms wrapped about himself.
	&"clutch": [Vector3(0.68, 0.0, -0.5), 1.7, Vector3(0.6, 0.0, 0.46), 1.7, Vector3(-0.16, 0.0, 0.0), Vector3(-0.16, 0.1, 0.05), 0.05],
	# The hands spread wide.
	&"spread": [Vector3(0.75, 0.0, 0.85), 0.4, Vector3(0.75, 0.0, -0.85), 0.4, Vector3(0.05, 0.0, 0.0), Vector3(0.1, 0.0, 0.0), 0.0],
}

## What a mood does, in the order it is drawn from.
const OF := {
	&"neutral": [&"open", &"still", &"offer"],
	&"warm": [&"open", &"heart", &"offer", &"still"],
	&"glad": [&"spread", &"open", &"heart"],
	&"sad": [&"brow", &"heart", &"still", &"clutch"],
	&"pleading": [&"plead", &"heart", &"offer", &"plead"],
	&"angry": [&"point", &"fist", &"dismiss", &"fist"],
	&"scornful": [&"dismiss", &"still", &"spread", &"refuse"],
	&"stern": [&"still", &"open", &"point", &"refuse"],
	&"afraid": [&"clutch", &"refuse", &"plead"],
	&"moved": [&"plead", &"heart", &"offer"],
	&"urgent": [&"sweep", &"point", &"raise", &"offer"],
	&"surprised": [&"refuse", &"offer", &"spread"],
	&"pain": [&"clutch", &"brow"],
	&"fierce": [&"fist", &"raise", &"point"],
}


## The gesture made [param t] seconds into a line spoken in [param mood], by
## a figure with its own [param seed]: {"was", "now", "k"}, the one before,
## this one, and how far (0 to 1) he has come from the one to the other.
static func at(mood: StringName, seed: float, t: float) -> Dictionary:
	var made: Array = OF.get(mood, OF[&"neutral"])
	# No two people beat time together, and no gesture is as long as the last.
	var beat := maxf(t, 0.0) / (EVERY * (0.88 + 0.24 * _roll(seed, 3.0)))
	var n := int(beat)
	var k := clampf((beat - n) / FLOW, 0.0, 1.0)
	return {"was": _nth(made, seed, n - 1), "now": _nth(made, seed, n), "k": k * k * (3.0 - 2.0 * k)}


## The lengths of an arm (m): shoulder to elbow, elbow to fingertips; how far the
## shoulder and the chin stand over the spine's joint, and how much lower a hand
## held out before him has to be for each radian the head is bowed (m).
const UPPER := 0.27
const LOWER := 0.44
const SHOULDER := 0.42
const CHIN := 0.52
const SINKS := 0.4


## The lift of an arm ([param arm], radians from hanging) bent [param fore] at
## the elbow, brought down as far as it takes to keep the hand below the chin
## of a head bowed by [param bowed]: a hand before the mouth hides what the
## face says. An arm flung up past the head is left alone by [param past], 0 to 1.
static func under_chin(arm: float, fore: float, bowed: float, past: float = 0.0) -> float:
	var top := CHIN - SINKS * maxf(bowed, 0.0)
	if past >= 1.0 or _height(arm, fore) <= top:
		return arm
	var low := minf(-0.35, arm)
	var high := arm
	for i in 10:
		var mid := (low + high) * 0.5
		if _height(mid, fore) > top:
			high = mid
		else:
			low = mid
	return lerpf(low, arm, clampf(past, 0.0, 1.0))


static func _height(arm: float, fore: float) -> float:
	return SHOULDER - UPPER * cos(arm) - LOWER * cos(arm + fore)


## The [param n]-th gesture of a line: never the same twice running. Before
## the first he stands still.
static func _nth(made: Array, seed: float, n: int) -> StringName:
	if n < 0:
		return &"still"
	var i := int(_roll(seed, 11.0) * made.size())
	return made[(i + n) % made.size()]


static func _roll(seed: float, salt: float) -> float:
	return fposmod(sin(seed * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


## A nod of one who listens (radians, down): a small one every few seconds,
## at his own times.
static func nod(seed: float, t: float) -> float:
	var beat := fposmod(t / (3.1 + 1.7 * _roll(seed, 5.0)) + _roll(seed, 7.0), 1.0)
	return 0.09 * sin(beat / 0.16 * PI) if beat < 0.16 else 0.0
