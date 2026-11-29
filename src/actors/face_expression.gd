class_name FaceExpression
extends RefCounted
## What a face shows: the set of the brows, the corners of the mouth and the
## opening of the eyes, as five numbers (see the index constants), and the
## moods that set them. Humanoid eases a face toward its mood and adds what
## speech and fighting put on top: a brow flash on a stressed syllable, a
## grimace in a blow, pain when struck. figure.gdshader moves the face.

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
const SIZE := 5

## Each mood as [brow raise, brow inner, knit, smile, lid].
const MOODS := {
	&"neutral": [0.0, 0.0, 0.0, 0.0, 0.0],
	&"warm": [0.15, 0.2, 0.0, 0.4, -0.15],
	&"glad": [0.3, 0.1, 0.0, 0.8, -0.25],
	&"sad": [-0.1, 0.85, 0.35, -0.55, -0.3],
	&"pleading": [0.35, 0.75, 0.3, -0.25, 0.25],
	&"angry": [-0.35, -1.0, 1.0, -0.35, 0.05],
	&"scornful": [0.25, -0.2, 0.2, 0.25, -0.4],
	&"stern": [-0.2, -0.35, 0.5, -0.15, 0.0],
	&"afraid": [0.7, 0.65, 0.45, -0.3, 0.75],
	&"urgent": [0.45, 0.2, 0.3, -0.1, 0.45],
	&"surprised": [0.9, 0.2, 0.0, 0.0, 0.65],
	&"pain": [-0.2, 0.6, 0.9, -0.65, -0.75],
	&"fierce": [-0.4, -0.9, 0.9, -0.3, 0.1],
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


## The mood a line most likely carries, from its words and its stops: a word
## of grief or anger names the mood; failing that, a cry with "!" is urgent,
## a question raises the brows, and a plain statement is stern.
static func guess(text: String) -> StringName:
	var t := text.to_lower()
	for cue: Array in CUES:
		for word: String in cue[1]:
			# Whole words only: "son" is not in "song".
			if RegEx.create_from_string("\\b" + word.replace("!", "") + "\\b").search(t) != null:
				return cue[0]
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
		f[i] = clampf(f[i], 0.0 if i == BROW_KNIT else -1.0, 1.0)
	return f


## How far a face is from still (the largest of its five numbers).
static func strength(f: PackedFloat32Array) -> float:
	var m := 0.0
	for v in f:
		m = maxf(m, absf(v))
	return m
