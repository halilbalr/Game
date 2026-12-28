class_name FaceExpression
extends RefCounted
## What a face shows: the set of the brows, the corners of the mouth, the
## opening of the eyes and the finer work of nose, lips and chin, as numbers
## (see the index constants), and the moods that set them. Humanoid eases a
## face toward its mood and adds what speech and fighting put on top: a brow
## flash on a stressed syllable, a grimace in a blow, pain when struck (see
## also [FaceActing]). figure.gdshader or blend shapes move the face.

## Brows raised (1) or lowered (-1).
const BROW_RAISE := 0
## The inner ends of the brows drawn up (1: sorrow, fear, pleading) or down
## (-1: anger).
const BROW_INNER := 1
## The brows drawn together (0 to 1).
const BROW_KNIT := 2
## The corners of the mouth drawn up and back (1) or down (-1).
const SMILE := 3
## The eyes opened wide (1) or narrowed (-1).
const LID := 4
## The nose wrinkled and the upper lip drawn up (0 to 1: anger, disgust).
const SNEER := 5
## The lips pressed together (0 to 1: held back, resolved).
const PRESS := 6
## The chin pushed up under the lower lip (0 to 1: grief, doubt).
const CHIN := 7
## The nostrils spread (0 to 1: rage, a breath drawn in).
const FLARE := 8
## One side against the other, his left (1) or right (-1): the brow lifted
## and the corner of the mouth drawn up on that side alone.
const SKEW := 9
## The corners drawn down and back over the teeth (0 to 1: fear, pain).
const GRIMACE := 10
const SIZE := 11
## Those that go either way from rest.
const BOTH_WAYS := [BROW_RAISE, BROW_INNER, SMILE, LID, SKEW]
## The first of them are all a sculpted face can show (figure.gdshader); a
## MakeHuman one shows every one (see [MHBody]).
const SCULPTED := 5

## Each mood as [brow raise, brow inner, knit, smile, lid, sneer, press,
## chin, flare, skew, grimace].
const MOODS := {
	&"neutral": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	&"warm": [0.15, 0.25, 0.0, 0.45, -0.2, 0.0, 0.0, 0.0, 0.0, 0.15, 0.0],
	&"glad": [0.3, 0.1, 0.0, 0.85, -0.35, 0.0, 0.0, 0.0, 0.1, 0.1, 0.0],
	&"sad": [0.3, 1.0, 0.12, -0.35, -0.2, 0.0, 0.1, 0.35, 0.05, 0.0, 0.0],
	&"pleading": [0.35, 0.9, 0.3, -0.2, 0.3, 0.0, 0.0, 0.25, 0.1, 0.0, 0.15],
	&"angry": [-0.35, -1.0, 1.0, -0.3, 0.1, 0.6, 0.15, 0.1, 0.8, 0.0, 0.1],
	&"scornful": [0.1, -0.3, 0.2, 0.1, -0.4, 0.35, 0.1, 0.2, 0.3, 0.8, 0.0],
	&"stern": [-0.25, -0.4, 0.55, -0.15, -0.05, 0.0, 0.35, 0.15, 0.2, 0.0, 0.0],
	&"afraid": [0.9, 1.0, 0.6, -0.35, 1.0, 0.0, 0.0, 0.1, 0.8, 0.0, 0.9],
	# (Joy and grief at once, and the eyes full: Odyssey 19.471.)
	&"moved": [0.7, 0.85, 0.1, 0.4, 0.3, 0.0, 0.0, 0.2, 0.15, 0.0, 0.0],
	&"urgent": [0.45, 0.2, 0.35, -0.05, 0.5, 0.1, 0.0, 0.0, 0.4, 0.0, 0.1],
	&"surprised": [0.95, 0.2, 0.0, 0.0, 0.75, 0.0, 0.0, 0.0, 0.2, 0.2, 0.0],
	&"pain": [-0.2, 0.7, 0.9, -0.4, -0.75, 0.7, 0.0, 0.2, 0.4, 0.0, 0.7],
	&"fierce": [-0.4, -0.95, 1.0, -0.15, 0.15, 0.85, 0.0, 0.0, 1.0, 0.0, 0.35],
}

## Words that tell a line's mood when its mission gives none (see [method
## guess]), strongest first.
const CUES := [
	[&"sad", ["grieve", "grieving", "weep", "weeps", "tears", "pity", "pitiful", "sorrow", "mourn", "widow", "orphan", "death of you", "alas"]],
	[&"afraid", ["afraid", "fear", "terror", "help me", "save me"]],
	[&"angry", ["fool", "coward", "curse", "wicked", "madman", "dog", "smash", "how dare"]],
	[&"pleading", ["please", "i beg", "suppliant", "answer me", "will you not", "are you there", "have you no"]],
	[&"scornful", ["boast", "weak", "nobody is"]],
	[&"glad", ["laugh", "glad", "joy", "rejoice", "ambrosia"]],
	[&"warm", ["friend", "my husband", "my wife", "brother", "son", "my good"]],
	[&"stern", ["must", "will not", "no man", "fated", "fate", "hold the"]],
]


static var _faces: Dictionary = {}
static var _cue_words: Array = []


## A mood's face (see [constant MOODS]); an unknown mood is a still face.
static func preset(mood: StringName) -> PackedFloat32Array:
	return PackedFloat32Array(MOODS.get(mood, MOODS[&"neutral"]))


## A mood's face, made once and shared: read it, never change it (for the
## figures' every frame; see [method copy_into] and [method mix_into]).
static func face_of(mood: StringName) -> PackedFloat32Array:
	var f: Variant = _faces.get(mood)
	if f == null:
		f = preset(mood)
		_faces[mood] = f
	return f


## Copies face [param src] into [param dst], in place.
static func copy_into(dst: PackedFloat32Array, src: PackedFloat32Array) -> void:
	for i in SIZE:
		dst[i] = src[i]


## Eases face [param a] toward [param b] by [param k] (0 to 1), in place.
static func mix_into(a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> void:
	for i in SIZE:
		a[i] = lerpf(a[i], b[i], k)


## The mood the words of [param text] name by themselves (see
## [constant CUES]), or none.
static func cue(text: String) -> StringName:
	if _cue_words.is_empty():
		for c: Array in CUES:
			# Whole words only: "son" is not in "song".
			_cue_words.append([c[0], RegEx.create_from_string("\\b(" + "|".join(PackedStringArray(c[1])) + ")\\b")])
	var t := text.to_lower()
	for c: Array in _cue_words:
		if (c[1] as RegEx).search(t) != null:
			return c[0]
	return &""


## The mood a line most likely carries, from its words and its stops: a word
## of grief or anger names the mood; failing that, a cry with "!" is urgent,
## a question raises the brows, and a plain statement is stern.
static func guess(text: String) -> StringName:
	var named := cue(text)
	if named != &"":
		return named
	var cries := text.count("!")
	var asks := text.count("?")
	if cries > 0 and cries >= asks:
		return &"urgent"
	if asks > 0:
		return &"surprised" if text.length() < 40 else &"pleading"
	return &"stern" if text.length() < 60 else &"neutral"


## [param a] eased toward [param b] by [param k] (0 to 1).
static func blend(a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(SIZE)
	for i in SIZE:
		out[i] = lerpf(a[i], b[i], k)
	return out


## The face clamped to what a face can do.
static func clamp_face(f: PackedFloat32Array) -> PackedFloat32Array:
	for i in SIZE:
		f[i] = clampf(f[i], -1.0 if i in BOTH_WAYS else 0.0, 1.0)
	return f


## How far a face is from still (the largest of its numbers).
static func strength(f: PackedFloat32Array) -> float:
	var m := 0.0
	for v in f:
		m = maxf(m, absf(v))
	return m
