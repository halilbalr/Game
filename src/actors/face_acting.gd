class_name FaceActing
extends RefCounted
## How a line plays over a face: it is cut into its phrases, each with the
## feeling its own words carry, laid along the recording so that the face
## changes where the voice does. Also how a listener takes what he hears,
## where a speaker's eyes go, and the small unsteadiness of strong feeling.
## Pure functions of time, unit-tested in
## tests/unit/actors/face_acting_test.gd; [Humanoid] plays them on
## [FaceExpression]'s numbers.

## The stops that end a phrase, and how long each is held, in letters.
const STOPS := {".": 7.0, "!": 7.0, "?": 7.0, ":": 5.0, ";": 5.0, ",": 3.0}
## A phrase shorter than this (letters) goes with the one after it.
const SHORT := 9
## Seconds a face takes to come into a phrase's feeling.
const RISE := 0.28

## How one who hears a feeling answers it with his own face: the mood he
## takes, and how strongly.
const ANSWERS := {
	&"neutral": [&"neutral", 0.0],
	&"warm": [&"warm", 0.7],
	&"glad": [&"glad", 0.6],
	&"sad": [&"sad", 0.65],
	&"pleading": [&"sad", 0.55],
	&"angry": [&"stern", 0.9],
	&"scornful": [&"angry", 0.55],
	&"stern": [&"stern", 0.5],
	&"afraid": [&"urgent", 0.7],
	&"moved": [&"warm", 0.7],
	&"urgent": [&"surprised", 0.45],
	&"surprised": [&"surprised", 0.4],
	&"pain": [&"sad", 0.8],
	&"fierce": [&"stern", 1.0],
}

## How a speaker's eyes behave in each mood: [share of the time they leave
## the other's face, where they go then (x to either side, y up; radians)].
## The angry stare a man down; grief looks at the ground.
const EYES := {
	&"neutral": [0.26, Vector2(0.28, -0.06)],
	&"warm": [0.2, Vector2(0.2, -0.1)],
	&"glad": [0.2, Vector2(0.24, 0.05)],
	&"sad": [0.45, Vector2(0.14, -0.3)],
	&"pleading": [0.1, Vector2(0.1, -0.16)],
	&"angry": [0.03, Vector2(0.1, 0.0)],
	&"scornful": [0.34, Vector2(0.36, 0.1)],
	&"stern": [0.1, Vector2(0.2, -0.05)],
	&"afraid": [0.5, Vector2(0.4, 0.02)],
	&"moved": [0.12, Vector2(0.12, -0.12)],
	&"urgent": [0.24, Vector2(0.36, 0.0)],
	&"surprised": [0.12, Vector2(0.2, 0.05)],
	&"pain": [0.6, Vector2(0.12, -0.28)],
	&"fierce": [0.02, Vector2(0.06, 0.0)],
}

## How much the face shakes with a feeling (the chin, the brows).
const SHAKES := {&"sad": 1.0, &"pain": 0.9, &"moved": 0.8, &"afraid": 0.7, &"pleading": 0.45, &"angry": 0.3}

## The parts of a face that answer first (see [FaceExpression]).
const QUICK := [FaceExpression.BROW_RAISE, FaceExpression.BROW_INNER, FaceExpression.BROW_KNIT, FaceExpression.LID, FaceExpression.SKEW]

## How wide each mood opens the mouth to speak, against a plain voice.
const VOICE := {&"fierce": 1.5, &"angry": 1.3, &"urgent": 1.25, &"pain": 1.2, &"afraid": 1.15, &"glad": 1.1, &"sad": 0.85, &"stern": 0.95, &"scornful": 0.9}

## Moods that hold through a whole line whatever its gentler words are: a
## man shouting to a "friend" in a fight does not smile.
const HOLDS := [&"fierce", &"urgent", &"angry", &"pain", &"afraid", &"moved"]
const HARD := [&"angry", &"afraid", &"scornful", &"stern", &"pain", &"fierce"]

## How long a blink takes (s).
const BLINK := 0.26


## The phrases of [param text], spoken over [param seconds] in [param mood]
## on the whole: [{"from", "to", "mood", "weight"}, …], the times in seconds.
## A phrase whose own words name a feeling wears it; one that cries out or
## asks bears harder. With the line's lip [param track] (see
## [method Sfx.lip_level]) the joins are moved to where the voice rests.
static func phrases(text: String, mood: StringName, seconds: float, track: String = "", rate: int = 30) -> Array:
	var cut: Array = []
	var whole := 0.0
	var start := 0
	for i in text.length():
		var c := text[i]
		var ends := i == text.length() - 1
		if not ends and not (STOPS.has(c) and text[i + 1] in [" ", "'", "\""]):
			continue
		var words := text.substr(start, i + 1 - start).strip_edges()
		if words.length() < SHORT and not ends and not c in ["!", "?"]:
			continue
		start = i + 1
		if words == "":
			continue
		var length := words.length() + float(STOPS.get(c, 0.0))
		cut.append({"words": words, "length": length})
		whole += length
	var out: Array = []
	var at := 0.0
	for p: Dictionary in cut:
		var words: String = p["words"]
		var own := FaceExpression.cue(words)
		if mood in HOLDS and not own in HARD:
			own = &""
		var to := at + seconds * float(p["length"]) / whole
		if out.size() < cut.size() - 1:
			to = rest_near(track, rate, to)
		out.append({"from": at, "to": maxf(to, at + 0.05), "mood": own if own != &"" else mood,
			"weight": 1.2 if words.ends_with("!") else (1.05 if words.ends_with("?") else 0.95)})
		at = maxf(to, at + 0.05)
	if not out.is_empty():
		out[-1]["to"] = seconds
	return out


## The middle of the voice's rest nearest [param seconds] in a lip track, or
## [param seconds] itself when it does not rest within 0.7 s of it.
static func rest_near(track: String, rate: int, seconds: float) -> float:
	var best := seconds
	var best_d := 0.7
	var run := 0
	for i in range(maxi(int((seconds - 0.9) * rate), 0), mini(int((seconds + 0.9) * rate), track.length())):
		if track.unicode_at(i) - 48 <= 2:
			run += 1
			continue
		if run >= maxi(int(0.12 * rate), 2):
			var middle := (i - run * 0.5) / float(rate)
			if absf(middle - seconds) < best_d:
				best_d = absf(middle - seconds)
				best = middle
		run = 0
	return best


## Which phrase is being spoken [param t] seconds in, or -1 after the last.
static func phrase_at(line: Array, t: float) -> int:
	for i in line.size():
		if t < float(line[i]["to"]):
			return i
	return -1


## How strongly a phrase's feeling shows [param t] seconds in: it comes on
## with the first words, is full as they are said, and is let go a little
## before the next.
static func swell(phrase: Dictionary, t: float) -> float:
	var length := float(phrase["to"]) - float(phrase["from"])
	var up := smoothstep(0.0, minf(RISE, length * 0.4), t - float(phrase["from"]))
	var over := smoothstep(length * 0.65, length, t - float(phrase["from"]))
	return float(phrase["weight"]) * lerpf(0.55, 1.0, up) * lerpf(1.0, 0.78, over)


## The tremor of a strong feeling, -1 to 1: quick and never even.
static func tremor(t: float, seed: float) -> float:
	return (sin(t * 47.0 + seed) + 0.7 * sin(t * 61.0 + seed * 2.3)) / 1.7 * (0.5 + 0.5 * sin(t * 2.7 + seed))


## How far shut the lids are [param t] seconds into a blink: down in a
## twelfth of a second, up again in twice that.
static func blink(t: float) -> float:
	if t <= 0.0 or t >= BLINK:
		return 0.0
	return smoothstep(0.0, 0.08, t) if t < 0.11 else 1.0 - smoothstep(0.11, BLINK, t)


## How deep the face [param f] (see [FaceExpression]) cuts its folds, for
## skin.gdshader: across the forehead, between the brows, beside the
## mouth, over the bridge of the nose (0 to 1 each).
static func creases(f: PackedFloat32Array) -> Vector4:
	var raised := maxf(f[FaceExpression.BROW_RAISE], 0.0)
	var inner := f[FaceExpression.BROW_INNER]
	return Vector4(
		clampf(0.75 * raised + 0.45 * maxf(inner, 0.0), 0.0, 1.0),
		clampf(0.7 * f[FaceExpression.BROW_KNIT] + 0.25 * maxf(-inner, 0.0), 0.0, 1.0),
		clampf(0.75 * maxf(f[FaceExpression.SMILE], 0.0) + 0.6 * f[FaceExpression.SNEER] + 0.7 * f[FaceExpression.GRIMACE]
			+ 0.3 * maxf(-f[FaceExpression.SMILE], 0.0), 0.0, 1.0),
		clampf(0.9 * f[FaceExpression.SNEER], 0.0, 1.0))


## The lesser folds of the same face: beside the eyes, on the chin, beside
## the chin and under the eyes (0 to 1 each).
static func creases_low(f: PackedFloat32Array) -> Vector4:
	var smiling := maxf(f[FaceExpression.SMILE], 0.0)
	var narrowed := maxf(-f[FaceExpression.LID], 0.0)
	return Vector4(
		clampf(0.8 * smiling + 0.6 * narrowed + 0.4 * f[FaceExpression.GRIMACE], 0.0, 1.0),
		clampf(0.9 * f[FaceExpression.CHIN], 0.0, 1.0),
		clampf(0.8 * maxf(-f[FaceExpression.SMILE], 0.0) + 0.5 * f[FaceExpression.GRIMACE], 0.0, 1.0),
		clampf(0.5 * smiling + 0.7 * narrowed + 0.4 * f[FaceExpression.SNEER], 0.0, 1.0))
