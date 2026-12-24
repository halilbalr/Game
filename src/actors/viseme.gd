class_name Viseme
extends RefCounted
## The shapes a mouth makes for speech, and how one runs into the next.
## The recorded lines carry a track of nine letters, one per 1/30 s, as
## Rhubarb Lip Sync hears them (see tools/audio/make_lips.py): A lips shut
## (m, b, p), B teeth nearly together (k, s, t, ee), C open (eh, ae), D wide
## open (ah), E a little rounded (aw, er), F puckered (oo, w), G the lower lip
## to the upper teeth (f, v), H the tongue behind them (l), X at rest.
## Pure functions of the track and the time, unit-tested in
## tests/unit/audio/viseme_test.gd; [Humanoid] draws them.

## What a mouth's shape is made of, as places in the arrays below.
const JAW := 0
const WIDE := 1
const ROUND := 2
const PART := 3
const PRESS := 4
const BITE := 5
const TONGUE := 6
const POUT := 7
const SIZE := 8

## Each letter's shape: jaw, drawn wide, rounded, lips parted, pressed
## together, lip to teeth, tongue lifted, lips thrust out.
const SHAPES := {
	"A": [0.0, 0.0, 0.0, 0.0, 0.6, 0.0, 0.0, 0.0],
	"B": [0.13, 0.36, 0.0, 0.62, 0.0, 0.0, 0.0, 0.0],
	"C": [0.5, 0.18, 0.0, 0.6, 0.0, 0.0, 0.0, 0.0],
	"D": [0.95, 0.06, 0.0, 0.7, 0.0, 0.0, 0.0, 0.0],
	"E": [0.5, 0.0, 0.5, 0.35, 0.0, 0.0, 0.0, 0.3],
	"F": [0.2, 0.0, 0.95, 0.1, 0.0, 0.0, 0.0, 0.75],
	"G": [0.16, 0.08, 0.0, 0.2, 0.0, 1.0, 0.0, 0.0],
	"H": [0.36, 0.12, 0.0, 0.7, 0.0, 0.0, 1.0, 0.0],
	"X": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
}
## Shapes the ear hears if the eye does not see them: they are made in full
## however short they are, and the vowels round them give way.
const MUST := {"A": PRESS, "G": BITE}
## Seconds a shape is prepared before it sounds and let go after it.
const REACH := 0.085
## How near a shape that must be made comes in before it is all there.
const SNAP := 0.055


## The mouth [param seconds] into a [param track] of letters, [param rate] a
## second: each shape near that moment by how near it is. [param level] (0 to
## 1) is how loud the voice is: a loud vowel opens the jaw further.
static func at(track: String, rate: int, seconds: float, level: float = 0.6) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(SIZE)
	var n := track.length()
	if n == 0 or seconds < 0.0 or seconds > float(n) / rate:
		return out
	var here := seconds * rate
	var span := REACH * rate
	var total := 0.0
	var must := {"A": 0.0, "G": 0.0}
	for i in range(maxi(floori(here - span), 0), mini(ceili(here + span), n - 1) + 1):
		var letter := track[i]
		if not SHAPES.has(letter):
			continue
		var off := absf(i + 0.5 - here)
		var near := maxf(1.0 - off / span, 0.0)
		if near <= 0.0:
			continue
		total += near
		var shape: Array = SHAPES[letter]
		for k in SIZE:
			out[k] += float(shape[k]) * near
		if must.has(letter):
			must[letter] = maxf(must[letter], clampf(1.5 - off / (SNAP * rate), 0.0, 1.0))
	if total > 0.0:
		for k in SIZE:
			out[k] /= total
	out[JAW] *= lerpf(0.65, 1.2, clampf(level, 0.0, 1.0))
	for letter: String in must:
		var k: float = must[letter]
		if k > 0.0:
			var shape: Array = SHAPES[letter]
			for i in SIZE:
				out[i] = lerpf(out[i], float(shape[i]), k)
	return out


## The mouth of a cry or of a line with no letters: only how far it is open
## and how it is drawn (0 rounded, 1 drawn back).
static func plain(open: float, wide: float) -> PackedFloat32Array:
	var spread := (wide - 0.5) * 2.0
	var talk := clampf(open * 3.0, 0.0, 1.0)
	return PackedFloat32Array([open, maxf(spread, 0.0) * 0.5 * talk, maxf(-spread, 0.0) * 0.8 * talk, 0.5 * talk, 0.0, 0.0, 0.0, 0.0])


## A mouth made up for a line without a recording: syllables three or four a
## second, never evenly, of the commonest shapes. [param t] is the time and
## [param key] whose mouth it is.
static func babble(t: float, key: float) -> PackedFloat32Array:
	var track := ""
	for i in 18:
		var step := floori(t * 7.0) + (i / 6) - 1
		track += "BCAEBDFCGBCH"[posmod(hash(Vector2(step, floorf(key * 100.0))), 12)]
	return at(track, 42, fposmod(t * 7.0, 1.0) / 7.0 + 6.0 / 42.0, 0.5 + 0.3 * sin(t * 3.1 + key))
