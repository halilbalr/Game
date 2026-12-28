class_name Humanoid
extends Node3D
## An articulated figure built and animated in code: warrior, watchman or
## townsperson. Faces local -Z. The owner sets [member speed],
## [member crouching], [member blocking] and [member stance]; attacks and
## death are played with [method attack] and [method die].

const HIP_HEIGHT := 0.92
## Where a standing man's eyes are, and how much lower on one knee and bent
## over it (m): how far a deed's "eye" has him down.
const STANDING_EYE := 1.62
const STOOP_EYE := 0.62

## Joint angles for one frame.
class Pose:
	var body_y := 0.0
	var body_rot := Vector3.ZERO
	var spine := Vector3.ZERO
	var head := Vector3.ZERO
	var arm_l := Vector3(0.05, 0.0, -0.08)
	var fore_l := 0.15
	var arm_r := Vector3(0.05, 0.0, 0.08)
	var fore_r := 0.15
	var thigh_l := Vector3.ZERO
	var shin_l := 0.0
	var thigh_r := Vector3.ZERO
	var shin_r := 0.0
	var weapon_pitch := 0.0
	var weapon_yaw := 0.0
	var shield_pos := Vector3(-0.31, 0.12, -0.36)
	var shield_rot := Vector3(0.0, 0.62, 0.0)

	## Restores the neutral standing pose so one object can be reused every frame.
	func reset() -> void:
		body_y = 0.0
		body_rot = Vector3.ZERO
		spine = Vector3.ZERO
		head = Vector3.ZERO
		arm_l = Vector3(0.05, 0.0, -0.08)
		fore_l = 0.15
		arm_r = Vector3(0.05, 0.0, 0.08)
		fore_r = 0.15
		thigh_l = Vector3.ZERO
		shin_l = 0.0
		thigh_r = Vector3.ZERO
		shin_r = 0.0
		weapon_pitch = 0.0
		weapon_yaw = 0.0
		shield_pos = Vector3(-0.31, 0.12, -0.36)
		shield_rot = Vector3(0.0, 0.62, 0.0)

	## All angles and offsets zero: for a pose used as velocities.
	func zero() -> void:
		body_y = 0.0
		body_rot = Vector3.ZERO
		spine = Vector3.ZERO
		head = Vector3.ZERO
		arm_l = Vector3.ZERO
		fore_l = 0.0
		arm_r = Vector3.ZERO
		fore_r = 0.0
		thigh_l = Vector3.ZERO
		shin_l = 0.0
		thigh_r = Vector3.ZERO
		shin_r = 0.0
		weapon_pitch = 0.0
		weapon_yaw = 0.0
		shield_pos = Vector3.ZERO
		shield_rot = Vector3.ZERO

	## Moves toward [param to] as a damped spring would, carrying [param v]
	## (the rates of change) from step to step: limbs have weight, overshoot
	## a little and settle, instead of easing in without momentum.
	## [param w] is the spring's natural speed (rad/s), [param z] its damping
	## (1 critical, less springs past).
	## Long frames are taken in steps of at most 1/40 s: one step that long
	## of a stiff spring (a man bracing behind his shield) would overshoot
	## further each frame and fling the figure apart below about 25 fps.
	func spring(to: Pose, v: Pose, w: float, z: float, dt: float) -> void:
		var steps := maxi(1, ceili(dt / 0.025))
		var h := dt / steps
		for i in steps:
			_spring_step(to, v, w, z, h)

	func _spring_step(to: Pose, v: Pose, w: float, z: float, dt: float) -> void:
		var k := w * w
		var c := 2.0 * z * w
		v.body_y += (k * (to.body_y - body_y) - c * v.body_y) * dt
		body_y += v.body_y * dt
		v.body_rot += (k * (to.body_rot - body_rot) - c * v.body_rot) * dt
		body_rot += v.body_rot * dt
		v.spine += (k * (to.spine - spine) - c * v.spine) * dt
		spine += v.spine * dt
		v.head += (k * (to.head - head) - c * v.head) * dt
		head += v.head * dt
		v.arm_l += (k * (to.arm_l - arm_l) - c * v.arm_l) * dt
		arm_l += v.arm_l * dt
		v.fore_l += (k * (to.fore_l - fore_l) - c * v.fore_l) * dt
		fore_l += v.fore_l * dt
		v.arm_r += (k * (to.arm_r - arm_r) - c * v.arm_r) * dt
		arm_r += v.arm_r * dt
		v.fore_r += (k * (to.fore_r - fore_r) - c * v.fore_r) * dt
		fore_r += v.fore_r * dt
		v.thigh_l += (k * (to.thigh_l - thigh_l) - c * v.thigh_l) * dt
		thigh_l += v.thigh_l * dt
		v.shin_l += (k * (to.shin_l - shin_l) - c * v.shin_l) * dt
		shin_l += v.shin_l * dt
		v.thigh_r += (k * (to.thigh_r - thigh_r) - c * v.thigh_r) * dt
		thigh_r += v.thigh_r * dt
		v.shin_r += (k * (to.shin_r - shin_r) - c * v.shin_r) * dt
		shin_r += v.shin_r * dt
		v.weapon_pitch += (k * (to.weapon_pitch - weapon_pitch) - c * v.weapon_pitch) * dt
		weapon_pitch += v.weapon_pitch * dt
		v.weapon_yaw += (k * (to.weapon_yaw - weapon_yaw) - c * v.weapon_yaw) * dt
		weapon_yaw += v.weapon_yaw * dt
		v.shield_pos += (k * (to.shield_pos - shield_pos) - c * v.shield_pos) * dt
		shield_pos += v.shield_pos * dt
		v.shield_rot += (k * (to.shield_rot - shield_rot) - c * v.shield_rot) * dt
		shield_rot += v.shield_rot * dt

	func blend(to: Pose, t: float) -> void:
		body_y = lerpf(body_y, to.body_y, t)
		body_rot = body_rot.lerp(to.body_rot, t)
		spine = spine.lerp(to.spine, t)
		head = head.lerp(to.head, t)
		arm_l = arm_l.lerp(to.arm_l, t)
		fore_l = lerpf(fore_l, to.fore_l, t)
		arm_r = arm_r.lerp(to.arm_r, t)
		fore_r = lerpf(fore_r, to.fore_r, t)
		thigh_l = thigh_l.lerp(to.thigh_l, t)
		shin_l = lerpf(shin_l, to.shin_l, t)
		thigh_r = thigh_r.lerp(to.thigh_r, t)
		shin_r = lerpf(shin_r, to.shin_r, t)
		weapon_pitch = lerpf(weapon_pitch, to.weapon_pitch, t)
		weapon_yaw = lerpf(weapon_yaw, to.weapon_yaw, t)
		shield_pos = shield_pos.lerp(to.shield_pos, t)
		shield_rot = shield_rot.lerp(to.shield_rot, t)


static var _mesh_cache: Dictionary = {}
static var _frame: int = 0

## Horizontal speed in m/s, set by the owner; drives the walk cycle.
var speed: float = 0.0
## Which way the legs carry him against the way he faces (x to his right,
## y ahead), set by the owner: the steps go forward, to the side, or back.
var stride := Vector2(0.0, 1.0)
var crouching: bool = false
var blocking: bool = false
## One of: guard, idle, sentry, sit, lie, hide, hold_child, cheer, pray,
## row, tie, helm (both hands on a tiller: see [member reach_l]), bound
## (lashed to a mast: see [member drive]), seized (snatched up by the
## middle and carried off, kicking: see [Scylla]), spent (beaten down on one
## knee, heaving for breath), dragged (hauled along on his knees by the
## helmet, choking on its strap: Paris under Menelaus' hand), haul
## (walking backward, leaning against the weight of the man he drags),
## beseech (on his knees, both hands held out: see [member reach_l]), grieve
## (seated, the brow in his hand, shaking), carry (a man in his arms), borne
## (the man in them) and laid (out for burial); drift and drink (the dead: see
## [Shade]), embrace (arms opened and closed round someone: see [member
## drive]), cling (hung under the belly of a ram) and grope (blind, on his
## knees, feeling for what goes by: see [member reach_l]).
var stance: StringName = &"idle":
	set(v):
		if v != stance:
			_stance_t = 0.0
			if stance in [&"dying", &"wounded", &"grieve", &"beseech"]:
				# The hand comes away from the wound (the brow, his knees).
				reach_l = null
				reach_r = null
			if stance in OVER_A_BAR or stance == &"laid":
				_palms.clear()
		stance = v
		_set_hands()
## Seconds since [member stance] last changed (a struggle wears out).
var _stance_t: float = 0.0
var _mouth_anchor: Node3D
var _handholds: Dictionary = {}
var _small: Humanoid
var _small_t: float = 0.0
var _small_was: Transform3D = Transform3D.IDENTITY
## Each forearm twice: the hand closed round something, and the hand open at
## rest; the one that fits what he is doing is shown (see _set_hands).
var _fist_l: MeshInstance3D
var _open_l: MeshInstance3D
var _fist_r: MeshInstance3D
var _open_r: MeshInstance3D
## Stances whose hands lie over a level bar, and the way their backs look (in
## the world).
const OVER_A_BAR := [&"helm", &"row"]
const OVER_BAR := Vector3.UP
## The oar's handle through a stroke, from the bench he sits on (m): how far
## before him at the catch and at the finish, and how high as the blade is
## drawn through the water and as it goes back clear of it.
const HANDLE_OUT := Vector2(0.64, 0.2)
const HANDLE_UP := Vector2(0.70, 0.54)
## Stances whose hands hold something whatever he carries.
const GRIPPING := [&"row", &"tie", &"hold_child", &"stifled", &"guard", &"helm", &"rein", &"bound"]
## Resolved outfit choices for this figure.
var look: Dictionary = {}
var weapon_kind: String = ""

var _body: Node3D
var _spine: Node3D
var _head: Node3D
var _arm_l: Node3D
var _fore_l: Node3D
var _arm_r: Node3D
var _fore_r: Node3D
var _hand_r: Node3D
## The right wrist: the hand and what it holds turn here, so a weapon at any
## angle still lies in the fingers.
var _wrist_r: Node3D
var _bare_r: MeshInstance3D
var _grip_fist: MeshInstance3D
var _thigh_l: Node3D
var _shin_l: Node3D
var _thigh_r: Node3D
var _shin_r: Node3D
var _shield: Node3D
var _weapon: MeshInstance3D
var _head_mesh: MeshInstance3D
## The MakeHuman body this figure is drawn with (see MHBody), or "" for a
## figure sculpted whole in code.
var _mh: String = ""
var _skel: Skeleton3D
var _skin: MeshInstance3D
var _gear: MeshInstance3D
var _hair: MeshInstance3D
## His hair and his beard lock by lock (see HairGroom), for those near enough
## to see them; farther off [member _hair] is drawn in their place.
var _locks: MeshInstance3D
var _whiskers: MeshInstance3D
var _wrist_l: Node3D
var _hip_height: float = HIP_HEIGHT
var _upper_arm: float = 0.28
var _forearm: float = 0.3
## Where the right hand holds, from the elbow, the arm at rest.
var _hand_at := Vector3(0.0, -0.3, 0.0)
## Blend shapes of a MakeHuman face last sent, and whether any is set.
var _mh_sent := PackedFloat32Array()
var _mh_live: bool = false
var _mh_blink: float = 0.0
## How far each hand's fingers are closed (left, right), as last set.
var _curl := Vector2(-1.0, -1.0)
var _cur := Pose.new()
var _scratch := Pose.new()
## How fast each joint is moving (see Pose.spring).
var _vel := Pose.new()
## The body's motion in the world, for leaning into a start, a stop or a
## turn: last position and heading, velocity, and smoothed acceleration.
var _last_gp := Vector3.INF
var _last_yaw: float = 0.0
var _gv := Vector3.ZERO
var _gacc := Vector3.ZERO
var _yaw_rate: float = 0.0
var _phase: float = 0.0
## Rowing: the angle of the stroke, set by the ship (stance &"row").
var row_phase: float = 0.0
## How hard the stance is driven, set by whoever drives it: at &"helm" the
## turn asked of the tiller (-1 hard to port .. 1 hard to starboard), at
## &"bound" the strain against the ropes (0 .. 1).
var drive: float = 0.0
## Where his eyes go, overriding whoever he would watch (a world point, or
## null): Odysseus seen at his post looks where the player looks.
var look_point: Variant = null
## The veil about his chest, while he wears it (see [method bind_veil]).
var _band: MeshInstance3D
var _attack_kind: StringName = &""
var _attack_t: float = -1.0
var _attack_times := Vector3(0.3, 0.12, 0.5)
var _flinch: float = 0.0
var _flinch_zone: StringName = &""
## When the line he speaks began, and how far he is into listening (0 to 1).
var _talk_from: float = 0.0
var _hear_k: float = 0.0
## The name he goes by in this story, when his outfit has none ("Anticlus").
var called: String = ""
## Left out of the story's picture for now, a man of the crowd who stands
## before the lens (see [method Cinema.passes]); he can still be spoken for.
var passed_over: bool = false
## Stands with his arms at rest even when nobody speaks (see [method
## _apply_ease]).
var at_ease: bool = false
## His shield hangs on his back by its strap, and his left hand is free.
var slung: bool = false
## How high the seat under him is (metres), for the stances &"seated" and
## &"grieve": a chair, a stool, a bench. (&"sit" is on the ground.)
var seat_top: float = 0.46
## How far one who is &"seated" holds his right foot out before him for another
## to wash, 0 to 1.
var foot_out: float = 0.0
var _rise_pose: Pose = null
var _dying: bool = false
var _death_t: float = 0.0
var _death_forward: bool = false
var _death_seed: float = 0.0
## A fall, simulated: the body topples about its feet (then its knees, as
## they give) under gravity, toward [member _fall_dir] (his own space,
## level), by [member _tilt] radians, until it meets the ground at
## [member _rest_tilt] and bounces or settles.
var _fall_dir := Vector3.FORWARD
var _fall_axis := Vector3.RIGHT
var _tilt: float = 0.0
var _tilt_v: float = 0.0
var _rest_tilt: float = 1.53
var _crumple: float = 0.0
var _bounces: int = 0
var _fallen: bool = false
var _still_t: float = 0.0
var _fall_shift := Vector3.ZERO
var _fall_instant: bool = false
## Knocked off his feet but alive (see [method knock_down]): seconds since
## (-1 when he is not), how long he lies, and how long he takes to rise.
var _down_t: float = -1.0
var _down_for: float = 0.0
var _rise_for: float = 0.9
## A death played by the physics engine (see [Ragdoll]): wanted from the
## next frame (after any part is cut off), then followed until it rests.
## Off, every death plays the fall above.
static var ragdolls: bool = true
var _rag: Ragdoll = null
var _rag_wanted: bool = false
var _rag_push := Vector3.ZERO
## Gear knocked from dying hands, still tumbling or lying about.
static var _debris: Array[RigidBody3D] = []
## Cut off by a finishing or critical blow (see [method sever]): these parts
## fly free and the pose no longer moves them.
var _cut_head: bool = false
var _cut_arm_l: bool = false
var _cut_arm_r: bool = false
const DEBRIS_MAX := 24
var _lod_slot: int = 0
## Which way the last blow turned him (see [method flinch]).
var _flinch_twist: float = 0.0
## Time a figure animated on alternate frames has still to catch up.
var _skipped: float = 0.0
## The parts that cast shadows, and whether they do now (see _animate).
var _casters: Array[MeshInstance3D] = []
var _shadows_on: bool = true
## On a phone: figures further than this from the eye (m) cast no shadow,
## and those beyond [constant MIDDLE] animate every other frame.
const SHADOW_NEAR := 18.0
const MIDDLE := 12.0
## The most of one frame (s) a falling body's clock counts (see Ragdoll):
## about what the physics plays in a frame at its cap of steps.
const RAG_FRAME_MAX := 0.1
var _lids: MeshInstance3D
var _mouth: MeshInstance3D
var _blink_in: float = 0.0
var _talk_until: float = 0.0
var _look := Vector2.ZERO
var _talk_k: float = 0.0
var _seed: float = 0.0
## Speech on the face: how far the jaw is dropped (0-1) and how the lips are
## drawn (0 rounded, 1 wide), eased toward the voice's lip track.
var _jaw: float = 0.0
var _jaw_wide: float = 0.5
## The mouth as it is now, in [Viseme]'s parts; [member _jaw] and
## [member _jaw_wide] are read from it for the sculpted faces.
var _said := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
## While speaking or showing a feeling, the head wears copies of its
## materials that carry the jaw and the expression (figure.gdshader); they
## are taken off again when the face is still or far from the eye.
var _jaw_mats: Array[ShaderMaterial] = []
## What a redressed face goes back to when it is still (see [method redress]).
var _head_dress: Material
## What he feels now, from what he says (see [method speak_as]) or what is
## done to him: a mood of [FaceExpression].
var mood: StringName = &"neutral"
## The face as shown (see [FaceExpression]), eased toward the mood.
var _face := FaceExpression.preset(&"neutral")
## Where the eyes look within the head (yaw, pitch; radians), and where they
## jump to next: the eyes move in quick darts, never a slow glide.
var _gaze := Vector2.ZERO
var _gaze_to := Vector2.ZERO
var _gaze_in: float = 0.0
## A brow flash on a stressed syllable (1 at the stress, dying away), and
## whether the voice has dipped since the last one.
var _flash: float = 0.0
var _voice_dipped: bool = true
## How long the voice has been quiet: a pause between phrases, for a blink.
var _quiet_t: float = 0.0
## The line he is saying, phrase by phrase (see [method FaceActing.phrases]),
## when he began it (s), the phrase he is at, and what it makes his face
## show: read by those who hear him.
var _line: Array = []
var _line_from: float = 0.0
var _phrase: int = -1
var _shown: StringName = &"neutral"
## What he has heard in another's voice and taken in, what he hears now, and
## how long until that sinks in (s).
var _heard: StringName = &"neutral"
var _heard_now: StringName = &"neutral"
var _heard_in: float = 0.0
## Whom he speaks to: his eyes and head keep to him. Null for the hero.
var addressing: Humanoid
## Where his eyes rest in the world, or null for nowhere in particular.
var _eyes_to: Variant = null
## Tears on his cheeks, 0 to 1: they come with grief that lasts.
var tears: float = 0.0
var _tears_sent: float = 0.0
var _folds_sent := Vector4.ZERO
## The face's own clock (s), for the darts of the eyes.
var _face_t: float = 0.0
## Faces further than this from the eye (m, in the figure's own scale) keep
## still: no copies of materials for a face too far to read.
const FACE_NEAR := 9.0
const FACE_NEAR_LITE := 6.0
## Out of talk, a face nearer the eye than this (m) still moves its eyes.
const LIVELY_NEAR := 4.0
## How long a feeling stays on the face when the line is out (s).
const AFTERGLOW := 2.4
## How far above the head's joint the eyes are (m).
const EYE_UP := 0.11
## The face the mood asks for this frame (kept, not made anew each frame),
## and the numbers last sent to the face's materials.
var _want := FaceExpression.preset(&"neutral")
var _sent := PackedFloat32Array([-9.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _jaw_mesh: Mesh
var _mouth_rest := Vector3.ZERO
## A silent takedown under way on this figure (see [method taken]): seconds
## since it began, or -1; and its kind (see [Takedown]).
var _taken_t: float = -1.0
## Where his hands reach for in the world (null for none), set each frame by
## whatever he is grabbing at, or the thing itself (a Node3D), and how far that overrides his own pose (0-1).
## See [method _apply_reach].
var reach_l: Variant = null
var reach_r: Variant = null
var reach_weight: float = 0.0
## The bow in his hands, while he holds one (see [Archery]).
var bow: Archery
## The flame on the brand he carries, while he holds one.
var _brand: Fire
## How far his forward hand is on the shaft of a long pike (0 to 1).
var _lead_k: float = 0.0
## Whether the right hand is closed round something that is not a weapon (a
## staff: see [method Shade.lean_on_staff]).
## What his hands are doing (a deed of [Handwork], see [method perform]), how
## far into it he is (seconds), what it is done to, and the thing he holds in it.
var deed: StringName = &""
var deed_t: float = 0.0
## True while the deed is held where it is: he goes no further into it.
var deed_waits: bool = false
var _deed_at: Node3D
var _deed_thing: Node3D
var _deed_size: Vector3 = Vector3.ONE
## Where the thing lay when he began (or null).
var _deed_was: Variant = null
## While he works: whether weapon and shield were seen before (3) or not (2).
var _hand_free: Vector2i = Vector2i.ZERO
## What he laid by: his weapon, and whether he bore a shield.
var _laid_by: Array = []
var _deed_hold: Transform3D = Transform3D.IDENTITY
var _deed_now: Dictionary = {}
var _palms: Array = []
var _stoop: float = 0.0
var grasping: bool = false:
	set(v):
		grasping = v
		_set_hands()
## The arm's two bones (m, in his own scale): shoulder to elbow, elbow to grip.
const UPPER_ARM := 0.28
const FOREARM := 0.3
var _taken_kind: StringName = &""
var _tk_seized := Pose.new()
var _tk_knelt := Pose.new()
var _tk_laid := Pose.new()

## Every figure in the scene, for the voices to find their speaker.
static var everyone: Array[Humanoid] = []
## Harness: when true, time spent in the figures' frames is added up in
## [member prof] (microseconds; see src/debug/bench.gd).
static var profiling: bool = false
static var prof := {"figures": 0, "faces": 0, "soldiers": 0, "player": 0}
## What a figure near enough turns its head to watch (the player's eye).
static var watched: Node3D
## Who is speaking now, if anyone: listeners turn to him, and his mouth
## follows the voice that is playing (see Sfx.voice_level).
static var speaker: Humanoid
static var _speaker_voiced: bool = false
## False for a figure that should not turn to the hero: an enemy, whose
## eyes are his own business (see Soldier), or a sleeper.
var watching: bool = true
## Asleep: the eyes stay shut.
var sleeping: bool = false
## Stances in which a figure is free to turn its head to look at someone.
const LOOKING := [&"idle", &"sentry", &"sit", &"seated", &"wash", &"kneel", &"hold_child", &"pray", &"row", &"tie", &"cheer", &"perch",
	&"beseech", &"carry", &"drift", &"straddle"]
## Stances he is filmed in where they leave him, not where he stood before.
const SETTLED := [&"sit", &"seated", &"wash", &"kneel", &"lie", &"sprawled", &"curled", &"beseech", &"grieve", &"dying", &"laid", &"trailed",
	&"cling", &"grope", &"swim", &"straddle", &"hang"]


static func _pick(options: Variant, variant: int) -> Variant:
	if options is Array and not (options as Array).is_empty():
		var arr := options as Array
		return arr[posmod(variant, arr.size())]
	return options


static func _color(v: Variant, fallback: Color = Color.WHITE) -> Color:
	if v is Array and (v as Array).size() >= 3:
		var a := v as Array
		return Color(a[0], a[1], a[2])
	return fallback


## Resolves an outfit definition into concrete choices for [param variant].
static func resolve_look(outfit_id: String, outfit: Dictionary, variant: int) -> Dictionary:
	# Twelve looks to an outfit: enough that no two men in a rank match, few
	# enough that their sculpted meshes are built once and shared.
	variant = posmod(variant, 12)
	return {
		"id": outfit_id, "variant": variant,
		"skin": _color(_pick(outfit.get("skin", []), variant), Color(0.7, 0.5, 0.36)),
		"hair": _color(_pick(outfit.get("hair", []), variant + 1), Color(0.1, 0.07, 0.05)),
		"eyes": _color(_pick(outfit.get("eyes", []), variant), Color(0.34, 0.2, 0.1)),
		"tunic": _color(_pick(outfit.get("tunic", []), variant), Color(0.8, 0.74, 0.6)),
		"kilt": _color(_pick(outfit.get("kilt", []), variant + 1), Color(0.5, 0.2, 0.15)),
		"armor": str(_pick(outfit.get("armor", ["none"]), variant)),
		"helmet": str(_pick(outfit.get("helmet", ["none"]), variant)),
		"crest": _color(_pick(outfit.get("crest", []), variant), Color(0.1, 0.08, 0.07)),
		"greaves": bool(_pick(outfit.get("greaves", [false]), variant)),
		"shield": str(_pick(outfit.get("shield", ["none"]), variant)),
		"shield_hide": _color(_pick(outfit.get("shield_hide", []), variant), Color(0.42, 0.28, 0.18)),
		"beard": bool(_pick(outfit.get("beard", [false]), variant)),
		"cloak": _pick(outfit.get("cloak", [null]), variant),
		# What the pins of his cloak are of (a material): a poor man's are not gold.
		"pins": str(outfit.get("pins", "gold")),
		"robe": bool(outfit.get("robe", false)),
		"female": bool(outfit.get("female", false)),
		"long_hair": bool(outfit.get("long_hair", true)),
		# How hair and beard are worn (see HairGroom), or "" for as his sex and
		# years have it; and what is tied round his hair.
		"hair_style": str(_pick(outfit.get("hair_style", [""]), variant)),
		"beard_style": str(_pick(outfit.get("beard_style", [""]), variant)),
		"band": str(_pick(outfit.get("band", ["none"]), variant)),
		# Four faces to an outfit (see FigureMesh.face).
		"face": variant % 4,
		# What is his own in a MakeHuman body's face (see MHBody.trait_names).
		"traits": traits_of(outfit, variant),
		"cyclops": bool(outfit.get("cyclops", false)),
		"fleece": bool(outfit.get("fleece", false)),
		"blind": false,
		# A named character, sculpted finer (see Sculpt.hero).
		"named": bool(outfit.get("named", false)),
		# Old (for the choice of a MakeHuman body, see MHBody.pick), or the
		# one body the outfit is always drawn with.
		"old": bool(outfit.get("old", false)),
		"body": str(outfit.get("body", "")),
	}


## What the face of [param outfit]'s look number [param variant] has of its
## own: what the outfit says ("traits"), or one of the faces of the crowd
## ("faces" in characters.json; tune bodies.faces is how many are drawn).
static func traits_of(outfit: Dictionary, variant: int) -> Dictionary:
	if outfit.get("traits") is Dictionary:
		return outfit["traits"]
	var kind := ("old_" if bool(outfit.get("old", false)) else "") + ("women" if bool(outfit.get("female", false)) else "men")
	var pool: Array = (Data.characters.get("faces", {}) as Dictionary).get(kind, [])
	var many := mini(int(Data.tune("bodies.faces_phone" if Game.lite else "bodies.faces", 4)), pool.size())
	# (By threes, so that a man's face does not go with the colour of his hair.)
	return pool[(variant + variant / 3) % many] if many > 0 else {}


# --- assembly ---------------------------------------------------------------------

## What each part's shape and paint depend on: two figures whose looks agree
## on these share that part's mesh, so a rank of men costs a few builds.
const PART_INPUTS := {
	"head": ["id", "face", "skin", "hair", "crest", "helmet", "beard", "female", "long_hair", "blind", "body", "veil", "hair_style", "band"],
	"lids": ["id", "face", "skin", "hair", "female"],
	"mouth": [],
	"torso": ["tunic", "skin", "kilt", "armor", "cloak", "pins", "female", "body", "draped"],
	"pelvis": ["kilt", "robe", "armor", "body"],
	"pelvis_hung": ["kilt", "robe", "armor", "body"],
	"arm_u": ["skin", "robe", "kilt", "tunic", "armor", "body"],
	"arm_f": ["skin", "armor", "body"],
	"arm_f_l": ["armor", "body"],
	"arm_f_r": ["armor", "body"],
	"arm_f_open": ["skin", "armor"],
	"arm_f_bare": ["skin", "armor"],
	"fist": ["skin"],
	"leg_u": ["skin"],
	"leg_l": ["skin", "greaves", "body"],
}

## Sculpts every look of the given outfits now, so that nothing is built
## later, mid-fight, when a new wave of men comes on.
## [codeblock]Humanoid.warm(["achaean", "trojan"])[/codeblock]
static func warm(outfit_ids: Array) -> void:
	var outfits: Dictionary = Data.characters.get("outfits", {})
	for id: String in outfit_ids:
		for variant in 12:
			var h := Humanoid.new()
			h.setup(id, outfits.get(id, {}), variant, "spear" if variant % 2 == 0 else "sword")
			h.free()


## Milliseconds spent sculpting figure parts so far (for the harness).
static var build_ms: int = 0


static func _cached(look: Dictionary, part: String, builder: Callable) -> ArrayMesh:
	var key := part
	for field: String in PART_INPUTS[part]:
		var v: Variant = look.get(field)
		key += ":" + ((v as Color).to_html(false) if v is Color else str(v))
	var fineness := Sculpt.hero if look.get("named", false) else Sculpt.crowd
	key += ":%.2f" % fineness
	if not _mesh_cache.has(key):
		var t0 := Time.get_ticks_msec()
		_mesh_cache[key] = Sculpt.at_body(fineness, builder)
		build_ms += Time.get_ticks_msec() - t0
	return _mesh_cache[key]


func _cast_shadows(on: bool) -> void:
	_shadows_on = on
	for mi in _casters:
		if is_instance_valid(mi):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not shadow and Game.lite:
		# Forearms and shins are not worth a draw call across the field.
		mi.visibility_range_end = 60.0
	parent.add_child(mi)
	return mi


static func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Builds the figure for an outfit. [param weapon] is a weapon id or "".
func setup(outfit_id: String, outfit: Dictionary, variant: int, weapon: String = "") -> void:
	look = resolve_look(outfit_id, outfit, variant)
	_lod_slot = variant
	# A MakeHuman body where there is one for the look.
	var body := MHBody.pick(look) if MHBody.use() else ""
	if body != "":
		_setup_mh(body, weapon, variant)
		return
	_body = _joint(self, Vector3(0, HIP_HEIGHT, 0))
	_part(_body, _cached(look, "pelvis", FigureMesh.pelvis.bind(look, Mats.all())), Vector3.ZERO)
	_spine = _joint(_body, Vector3(0, 0.02, 0))
	_torso = _part(_spine, _cached(look, "torso", FigureMesh.torso.bind(look, Mats.all())), Vector3.ZERO)
	_head = _joint(_spine, Vector3(0, 0.575, 0))
	_head_mesh = _part(_head, _cached(look, "head", FigureMesh.head.bind(look, Mats.all())), Vector3.ZERO)
	# A touch larger than life, as a heroic figure is drawn, so faces read at a distance.
	_head_mesh.scale = Vector3.ONE * 1.15
	# Shut eyelids for a blink, and the open mouth of speech: hidden until wanted.
	_lids = _part(_head_mesh, _cached(look, "lids", FigureMesh.lids.bind(look, Mats.all())), Vector3.ZERO, false)
	_lids.visible = false
	_mouth_rest = FigureMesh.mouth_point(look)
	_mouth = _part(_head_mesh, _cached(look, "mouth", FigureMesh.mouth.bind(look, Mats.all())), _mouth_rest, false)
	_mouth.visible = false
	_seed = variant * 2.17 + 0.5
	_blink_in = 1.0 + fposmod(_seed, 4.0)
	var arm_u := _cached(look, "arm_u", FigureMesh.arm.bind(look, true, Mats.all()))
	var arm_f := _cached(look, "arm_f", FigureMesh.arm.bind(look, false, Mats.all()))
	var arm_open := _cached(look, "arm_f_open", FigureMesh.arm.bind(look, false, Mats.all(), true))
	_arm_l = _joint(_spine, Vector3(-0.205, 0.43, 0))
	_part(_arm_l, arm_u, Vector3.ZERO, false)
	_fore_l = _joint(_arm_l, Vector3(0, -0.28, 0))
	_fist_l = _part(_fore_l, arm_f, Vector3.ZERO, false)
	# The left hand is the right one mirrored, so its palm too faces the thigh.
	_open_l = _part(_fore_l, arm_open, Vector3.ZERO, false)
	_open_l.scale = Vector3(-1.0, 1.0, 1.0)
	_arm_r = _joint(_spine, Vector3(0.205, 0.43, 0))
	_part(_arm_r, arm_u, Vector3.ZERO, false)
	_fore_r = _joint(_arm_r, Vector3(0, -0.28, 0))
	_fist_r = _part(_fore_r, arm_f, Vector3.ZERO, false)
	_open_r = _part(_fore_r, arm_open, Vector3.ZERO, false)
	_bare_r = _part(_fore_r, _cached(look, "arm_f_bare", FigureMesh.arm.bind(look, false, Mats.all(), false, true)), Vector3.ZERO, false)
	_wrist_r = _joint(_fore_r, Vector3(0, -0.245, -0.01))
	_hand_r = _joint(_wrist_r, Vector3(0, -0.055, 0))
	_grip_fist = _part(_hand_r, _cached(look, "fist", FigureMesh.fist.bind(look, Mats.all())), Vector3.ZERO, false)
	var leg_u := _cached(look, "leg_u", FigureMesh.leg.bind(look, true, Mats.all()))
	var leg_l := _cached(look, "leg_l", FigureMesh.leg.bind(look, false, Mats.all()))
	_thigh_l = _joint(_body, Vector3(-0.088, -0.02, 0))
	_part(_thigh_l, leg_u, Vector3.ZERO)
	_shin_l = _joint(_thigh_l, Vector3(0, -0.44, 0))
	_part(_shin_l, leg_l, Vector3.ZERO, false)
	_thigh_r = _joint(_body, Vector3(0.088, -0.02, 0))
	_part(_thigh_r, leg_u, Vector3.ZERO)
	_shin_r = _joint(_thigh_r, Vector3(0, -0.44, 0))
	_part(_shin_r, leg_l, Vector3.ZERO, false)
	_shield = _joint(_spine, _cur.shield_pos)
	var shield_kind: String = look["shield"]
	if shield_kind != "none":
		_part(_shield, Gear.shield_mesh(shield_kind, look["shield_hide"], Mats.all()), Vector3.ZERO)
	_weapon = MeshInstance3D.new()
	_weapon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_r.add_child(_weapon)
	set_weapon(weapon)
	_phase = variant * 1.37
	_vel.zero()
	_set_hands()
	_apply(_cur)
	_casters.clear()
	_find_casters(self)
	_shadows_on = true


## Builds the figure on MakeHuman body [param body] (see MHBody): its
## joints where the body's are, its skin skinned to them, its clothes cut to
## it, its face moved by blend shapes.
func _setup_mh(body: String, weapon: String, variant: int) -> void:
	_mh = body
	look["body"] = body
	look["mh"] = true
	var draped := Garment.of(body, look)
	look["draped"] = draped
	look["veil"] = Garment.veil_of(body, look)
	var mats := Mats.all()
	var j := func(n: String) -> Vector3:
		return MHBody.joint(body, n)
	var hips: Vector3 = j.call("hips")
	hips.x = 0.0
	_hip_height = hips.y
	var info := MHBody.info(body)
	var fit: Dictionary = (info.get("fit", {}) as Dictionary).duplicate()
	var sh: Vector3 = j.call("arm_r") - j.call("spine")
	fit["shoulder"] = [sh.x, sh.y, sh.z]
	fit["knee_y"] = (j.call("shin_l") as Vector3).y - hips.y
	fit["ankle_y"] = (j.call("ankle_l") as Vector3).y - hips.y
	look["fit"] = fit
	_body = _joint(self, hips)
	var kilt: MeshInstance3D = null
	if draped == "":
		kilt = _part(self, _cached(look, "pelvis_hung", FigureMesh.pelvis_hung.bind(look, mats)), Vector3.ZERO)
		kilt.name = "Kilt"
	_spine = _joint(_body, j.call("spine") - hips)
	_torso = _part(_spine, _cached(look, "torso", FigureMesh.torso.bind(look, mats)), Vector3.ZERO)
	_head = _joint(_spine, j.call("head") - j.call("spine"))
	var mat := _skin_material()
	_head_mesh = _part(_head, MHBody.head_mesh(body, look.get("traits", {}), look.get("cyclops", false)), Vector3.ZERO)
	_head_mesh.material_override = mat
	_hair = _part(_head, MHBody.hair_mesh(body, look), Vector3.ZERO)
	_gear = _part(_head, _cached(look, "head", FigureMesh.head.bind(look, mats)), Vector3.ZERO)
	_gear.transform = MHBody.sculpt_fit(body)
	if Game.mobile or Game.web:
		# On a phone or in a browser only the body, the head and what is worn
		# on it cast a shadow: the clothes and hair lie within the body's own,
		# and every part that casts is drawn once more for each shadow split.
		for within: MeshInstance3D in [kilt, _torso, _hair]:
			if within != null:
				within.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: Array = (info.get("head", {}) as Dictionary).get("mouth", [0.0, 0.05, -0.14])
	_mouth_rest = Vector3(m[0], m[1], m[2])
	_mh_sent.resize(MHBody.shapes().size())
	_mh_sent.fill(0.0)
	_seed = variant * 2.17 + 0.5
	_blink_in = 1.0 + fposmod(_seed, 4.0)
	var sleeve: ArrayMesh = null
	if draped == "":
		sleeve = _cached(look, "arm_u", FigureMesh.arm.bind(look, true, mats))
	_arm_l = _joint(_spine, j.call("arm_l") - j.call("spine"))
	if sleeve != null:
		_part(_arm_l, sleeve, Vector3.ZERO, false)
	_fore_l = _joint(_arm_l, j.call("fore_l") - j.call("arm_l"))
	_part(_fore_l, _cached(look, "arm_f_l", FigureMesh.arm.bind(look, false, mats, false, false, true)), Vector3.ZERO, false)
	_wrist_l = _joint(_fore_l, j.call("hand_l") - j.call("fore_l"))
	_arm_r = _joint(_spine, j.call("arm_r") - j.call("spine"))
	if sleeve != null:
		_part(_arm_r, sleeve, Vector3.ZERO, false)
	_fore_r = _joint(_arm_r, j.call("fore_r") - j.call("arm_r"))
	_part(_fore_r, _cached(look, "arm_f_r", FigureMesh.arm.bind(look, false, mats)), Vector3.ZERO, false)
	_wrist_r = _joint(_fore_r, j.call("hand_r") - j.call("fore_r"))
	# Where a closed hand holds a shaft: inside the curled fingers, below the
	# knuckles and toward the palm; the shaft runs front to back (Z).
	var knuckles: Vector3 = ((j.call("finger2-1_r") as Vector3) + (j.call("finger5-1_r") as Vector3)) * 0.5 - j.call("hand_r")
	_hand_r = _joint(_wrist_r, knuckles + IN_HAND)
	_upper_arm = ((j.call("fore_r") as Vector3) - j.call("arm_r")).length()
	# To where the hand holds (see _apply_reach).
	_hand_at = _wrist_r.position + _hand_r.position
	_forearm = _hand_at.length()
	var greave := _cached(look, "leg_l", FigureMesh.leg.bind(look, false, mats))
	_thigh_l = _joint(_body, j.call("thigh_l") - hips)
	_shin_l = _joint(_thigh_l, j.call("shin_l") - j.call("thigh_l"))
	_part(_shin_l, greave, Vector3.ZERO, false)
	_thigh_r = _joint(_body, j.call("thigh_r") - hips)
	_shin_r = _joint(_thigh_r, j.call("shin_r") - j.call("thigh_r"))
	_part(_shin_r, greave, Vector3.ZERO, false)
	_shield = _joint(_spine, _cur.shield_pos)
	var shield_kind: String = look["shield"]
	if shield_kind != "none":
		_part(_shield, Gear.shield_mesh(shield_kind, look["shield_hide"], mats), Vector3.ZERO)
	_weapon = MeshInstance3D.new()
	_weapon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_r.add_child(_weapon)
	# The skin, on a skeleton whose every bone follows one of the joints.
	_skel = MHBody.skeleton(body)
	add_child(_skel)
	var skin_mi := MeshInstance3D.new()
	skin_mi.name = "Skin"
	skin_mi.mesh = MHBody.skin_mesh(body, draped)
	_skin = skin_mi
	skin_mi.skin = MHBody.skin(body)
	skin_mi.material_override = mat
	_skel.add_child(skin_mi)
	skin_mi.skeleton = skin_mi.get_path_to(_skel)
	_wear_hair()
	_bone_nodes = [_body, _spine, _head, _arm_l, _fore_l, _wrist_l, _arm_r, _fore_r, _wrist_r, _thigh_l, _shin_l,
		_thigh_r, _shin_r]
	_hang_skirts()
	if draped != "":
		_dress(draped)
	else:
		# The kilt under his plate, and the bronze hung over it.
		kilt.reparent(_skel, false)
		kilt.skin = Garment.skin(body)
		kilt.skeleton = kilt.get_path_to(_skel)
	set_weapon(weapon)
	_phase = variant * 1.37
	_vel.zero()
	_set_hands()
	_apply(_cur)
	_sync_bones()
	_casters.clear()
	_find_casters(self)
	_shadows_on = true


## Puts on his hair and beard, lock by lock where one is near enough.
func _wear_hair() -> void:
	for old: MeshInstance3D in [_locks, _whiskers]:
		if old != null:
			old.queue_free()
	_locks = null
	_whiskers = null
	_hair.visibility_range_begin = 0.0
	if HairGroom.manifest().is_empty():
		return
	var far := HairGroom.reach()
	var mat := HairGroom.material(look["hair"])
	var style := HairGroom.style_of(look)
	var made := HairGroom.mesh(style, _mh) if style != "" else null
	if made != null:
		var falls := style in HairGroom.FALLING
		_locks = _part(_skel if falls else _head, made, Vector3.ZERO)
		if falls:
			_locks.skin = MHBody.skin(_mh)
			_locks.skeleton = _locks.get_path_to(_skel)
	made = HairGroom.mesh(HairGroom.beard_of(look), _mh, look.get("traits", {})) if look.get("beard", false) else null
	if made != null:
		_whiskers = _part(_head, made, Vector3.ZERO)
	for mi: MeshInstance3D in [_locks, _whiskers]:
		if mi != null:
			mi.material_override = mat
			mi.visibility_range_end = far
			if Game.mobile or Game.web:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hair.visibility_range_begin = far
	_send_beard()


## Gives the beard the face's movements (see [constant MHBody.BEARD_MOVES]).
func _send_beard() -> void:
	if _whiskers == null:
		return
	for k in MHBody.BEARD_MOVES.size():
		_whiskers.set_blend_shape_value(k, _mh_sent[MHBody.shapes().find(MHBody.BEARD_MOVES[k])])


## The skin he is drawn with, in his own colours.
func _skin_material() -> ShaderMaterial:
	var shadow := 0.0 if look.get("female", false) else float(Data.tune("bodies.shaven", 0.12))
	return MHBody.material(_mh, look["skin"], look["hair"], look["eyes"], 0.9 if look.get("beard", false) else shadow, look.get("cyclops", false), HairGroom.style_of(look) == "bald")


## His tunic or robe, when it is draped cloth (see Garment), its skirts, and
## the first of their bones.
var _cloth: MeshInstance3D
var _veil: MeshInstance3D
## The flaps of his corslet, when it has any (see Corslet).
var _flaps: MeshInstance3D
var _skirts: Skirts
var _skirt_bone: int = 0
## How far off the skirts still swing (m).
const SKIRTS_SEEN := 30.0


## Gives his skeleton the bones his skirts hang on.
func _hang_skirts() -> void:
	_skirt_bone = _skel.get_bone_count()
	Garment.add_bones(_skel, _mh)
	var infant := str(look.get("body", "")) == MHBody.INFANT
	_skirts = Skirts.new(infant or bool(look.get("robe", false)), MHBody.size_of(str(look.get("body", ""))))
	_swing(1.0)


## Puts garment [param key] on him.
func _dress(key: String) -> void:
	_cloth = MeshInstance3D.new()
	_cloth.name = "Cloth"
	_cloth.mesh = Garment.mesh(key)
	_cloth.skin = Garment.skin(_mh)
	_cloth.material_override = Garment.material(look)
	_skel.add_child(_cloth)
	_cloth.skeleton = _cloth.get_path_to(_skel)
	if key.ends_with(Corslet.WORN):
		_flaps = MeshInstance3D.new()
		_flaps.name = "Flaps"
		_flaps.mesh = Corslet.flaps(_mh, key, look)
		_flaps.skin = _cloth.skin
		if Game.mobile or Game.web:
			_flaps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_skel.add_child(_flaps)
		_flaps.skeleton = _flaps.get_path_to(_skel)
	if look["veil"] != "":
		_veil = MeshInstance3D.new()
		_veil.name = "Veil"
		_veil.mesh = Garment.mesh(look["veil"])
		_veil.skin = _cloth.skin
		_veil.material_override = Garment.veil_material(look)
		if Game.mobile or Game.web:
			_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_skel.add_child(_veil)
		_veil.skeleton = _veil.get_path_to(_skel)


## Moves his skirts with his legs, his going and the wind (see [Skirts]).
func _swing(delta: float) -> void:
	var at_once := true
	var down := Vector3.DOWN
	var air := Vector3.ZERO
	var knees := INF
	if is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		var d2 := cam.global_position.distance_squared_to(global_position) if cam != null else 0.0
		if d2 > SKIRTS_SEEN * SKIRTS_SEEN and (_frame + _lod_slot) % 4 != 0:
			return
		at_once = d2 > SKIRTS_SEEN * SKIRTS_SEEN
		var here := _body.global_basis.orthonormalized()
		down = Vector3.DOWN * here
		var blows: Array = Data.tune("wind.on_cloaks", [1.2, 0.5])
		air = (Vector3(float(blows[0]), 0.0, float(blows[1])) * (0.4 + 0.5 * sin(Game.clock * 0.9 + _seed)) - _gv) * here
		knees = minf(_shin_l.global_position.y, _shin_r.global_position.y) - global_position.y if stance != &"in_arms" else INF
	if look.get("cloak") is Array:
		# The cloak streams behind a running man, where it can be told that he
		# runs; elsewhere it hangs as in a steady wind (see [method _feel_air]).
		var streams := maxf((_air * _torso.global_basis.orthonormalized()).z, 0.0) if _air != Vector3.INF else 0.0
		_skirts.behind = float(Data.tune("bodies.skirts_under_cloak", 0.1)) + streams * float(Data.tune("bodies.skirts_let_out", 0.09))
	_skirts.step(delta, _thigh_l.basis.get_euler(), _thigh_r.basis.get_euler(), _shin_l.basis.get_euler().x, _shin_r.basis.get_euler().x,
		down, air, knees, at_once)
	_skirts.pose(_skel, _skirt_bone)


## His hair's own movement, and what was last sent of it.
var _hair_sway := HairSway.new()
var _hair_sent := Vector3.ZERO
## How far off hair is still seen to move (m).
const HAIR_SEEN := 14.0


## His hair and beard swing after his head, and stir in the wind.
func _sway_hair(delta: float) -> void:
	if (_locks == null and _whiskers == null) or not is_inside_tree():
		return
	var out := Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	var turn := _head.global_basis.orthonormalized()
	if cam != null and cam.global_position.distance_squared_to(_head.global_position) < HAIR_SEEN * HAIR_SEEN:
		var blows: Array = Data.tune("wind.on_cloaks", [1.2, 0.5])
		var air := Vector3(float(blows[0]), 0.0, float(blows[1])) * (0.5 + 0.5 * sin(Game.clock * 1.7 + _seed) * sin(Game.clock * 0.6 + _seed))
		out = _hair_sway.step(delta, _head.global_position + turn * Vector3(0.0, -0.1, 0.1), air) * turn
		# There is a neck and a back where it hangs: it goes out from them.
		out.z = maxf(out.z, out.z * 0.2)
	if out.distance_squared_to(_hair_sent) < 1e-7:
		return
	_hair_sent = out
	if _locks != null:
		# (Hair that falls hangs on the body's bones, and is drawn in its space.)
		Mats.set_own(_locks, &"swing", (turn * out) * _locks.global_basis.orthonormalized())
	if _whiskers != null:
		Mats.set_own(_whiskers, &"swing", out * 0.4)


## The joints in the order of the skeleton's first bones (see MHBody.BONES).
var _bone_nodes: Array[Node3D] = []


## Gives each bone of the skin's skeleton its joint's pose. The skeleton's
## bones are in the same tree as the joints and where they are, so a
## joint's own transform is its bone's pose: one pass a frame, after the
## joints have moved. A head or arm cut off is left out (see [method sever]).
func _sync_bones() -> void:
	for i in _bone_nodes.size():
		if (i == 2 and _cut_head) or (i == 3 and _cut_arm_l) or (i == 6 and _cut_arm_r):
			continue
		_skel.set_bone_pose(i, _bone_nodes[i].transform)
	if _cloth != null:
		Garment.pose_sleeves(_skel, _skirt_bone + 2 * Skirts.AROUND)
		Garment.pose_reach(_cloth, _skel)


## His tunic or armour, and the cloak on it.
var _torso: MeshInstance3D
var _wound := Vector4.ZERO
## The air his cloak and crest feel: the wind less his own movement.
var _air := Vector3.INF
var _air_sent := Vector3.INF
## How far off a cloak is still seen to move with its wearer (m).
const CLOAK_SEEN := 45.0


## Blood where a blow went in at [param at] (a world point) or thereabouts:
## [param reach] metres of it, spreading with every further wound.
func bloody(at: Vector3, reach: float) -> void:
	if _torso == null or not is_inside_tree():
		return
	var here := _torso.to_local(at)
	# On the body's surface, not in the air before it.
	here = Vector3(clampf(here.x, -0.17, 0.17), clampf(here.y, -0.1, 0.5), clampf(here.z, -0.13, 0.13))
	var was := Vector3(_wound.x, _wound.y, _wound.z)
	var mid := here if _wound.w <= 0.0 else was.lerp(here, 0.5)
	_wound = Vector4(mid.x, mid.y, mid.z, minf(maxf(_wound.w, reach) + (0.05 if _wound.w > 0.0 else 0.0), 0.4))
	Blood.stain(_torso, mid, _wound.w)
	if _cloth != null:
		Blood.stain(_cloth, mid, _wound.w)


## Blood on the blade that struck, [param reach] metres back from its point.
func bloody_weapon(reach: float) -> void:
	if _weapon == null or _weapon.mesh == null:
		return
	var box := _weapon.mesh.get_aabb()
	Blood.stain(_weapon, Vector3(box.get_center().x, box.get_center().y, box.position.z), reach)


## The cloak and the crest stream with the wind and his own running.
func _feel_air(delta: float) -> void:
	if _torso == null or not (look.get("cloak") is Array or str(look.get("helmet", "none")) != "none") or not Mats.per_instance():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) > CLOAK_SEEN * CLOAK_SEEN:
		return
	var blows: Array = Data.tune("wind.on_cloaks", [1.2, 0.5])
	var want := Vector3(float(blows[0]), 0.0, float(blows[1])) * (0.75 + 0.45 * sin(Game.clock * 0.7 + _seed)) - _gv
	_air = want if _air == Vector3.INF else _air.lerp(want, 1.0 - exp(-5.0 * delta))
	if _air.distance_squared_to(_air_sent) < 0.01:
		return
	_air_sent = _air
	var sent := Vector4(_air.x, _air.y, _air.z, 0.0)
	_torso.set_instance_shader_parameter(&"blown", sent)
	var crested := _gear if _gear != null else _head_mesh
	if crested != null:
		crested.set_instance_shader_parameter(&"blown", sent)


## What a voice without a body last told him, and for how long he hears it.
var _told: StringName = &"neutral"
var _told_from: float = 0.0
var _told_until: float = 0.0


## Lets him hear, for [param seconds], a voice nobody present speaks with (a
## god's, the poet's) said in the mood [param feeling]: it shows in his face.
func hear(feeling: StringName, seconds: float) -> void:
	_told = feeling
	_told_from = Game.clock
	_told_until = _told_from + seconds


## What is held like a spear: levelled to strike, stood on its butt at ease.
const POLES := ["spear", "long_spear", "pike", "pike_cut"]
## Where along a long pike his forward hand holds it, from the other (m).
const PIKE_LEAD := 0.62


## The two ends of the spear in his hand, in the world; [] when he holds none.
func shaft() -> Array[Vector3]:
	if _weapon == null or _weapon.mesh == null or not weapon_kind in POLES or not is_inside_tree():
		return []
	var box := _weapon.mesh.get_aabb()
	var mid := box.get_center()
	return [_weapon.global_transform * Vector3(mid.x, mid.y, box.position.z), _weapon.global_transform * Vector3(mid.x, mid.y, box.end.z)]


## How far from upright (rad) a spear still counts as stood on its butt.
const SPEAR_STANDS := 0.5

## Where that spear stands once he holds it at ease to speak: its point and
## its butt from his head, in his own space (metres, front is -Z).
const EASED_SHAFT := [Vector3(0.21, 1.24, -0.45), Vector3(0.37, -1.53, -0.34)]


## The two ends his spear will have when he has lowered it to speak, with his
## head at [param head] and facing [param ahead]; [] when he holds none.
func eased_shaft(head: Vector3, ahead: Vector3) -> Array[Vector3]:
	if shaft().is_empty() or not stance in [&"idle", &"guard"]:
		return []
	var way := Basis(ahead.cross(Vector3.UP), Vector3.UP, -ahead).scaled(global_basis.get_scale())
	return [head + way * EASED_SHAFT[0], head + way * EASED_SHAFT[1]]


## Where a shield slung on his back hangs, from the root of the spine.
const SLUNG_AT := Vector3(0.0, 0.22, 0.27)

## Where the middle of his shield hangs once he stands at ease to speak, from
## his head, in his own space (metres, front is -Z).
const EASED_SHIELD := Vector3(-0.45, -0.91, 0.05)


## The disc of his shield (see [method shield_disc]) as it will be when he has
## lowered it to speak, with his head at [param head] and facing [param ahead].
func eased_shield(head: Vector3, ahead: Vector3) -> Array:
	var now := shield_disc()
	if stance in [&"idle", &"guard"] and not slung and not blocking and speed <= EASE_SPEED:
		var way := Basis(ahead.cross(Vector3.UP), Vector3.UP, -ahead).scaled(global_basis.get_scale())
		now[0] = head + way * EASED_SHIELD
	return now


## Leaves what is in his hand out of the picture ([param on] false) or puts it
## back: a close-up frames the face, and a spear held upright crosses it. He
## goes on holding it: only the cameras do not see it.
func show_in_hand(on: bool) -> void:
	if _weapon != null:
		_weapon.layers = 1 if on else 0


## How the joints of a right hand turn, from the hand out, when it is closed
## round a shaft at [constant IN_HAND]: the four fingers about the length of
## the shaft (radians), each lying close on it; the thumb over the tip of the first
## finger (axis times angle).
const FINGERS_SHUT: Array[Vector3] = [Vector3(0.82, 0.46, 1.05), Vector3(0.75, 1.05, 0.55), Vector3(0.65, 0.98, 0.48), Vector3(0.3, 0.75, 0.55)]
const THUMB_SHUT: Array[Vector3] = [Vector3(-0.288, 0.28, 0.165), Vector3(-0.112, 0.528, -0.41), Vector3(-0.718, -0.488, 0.367)]
## From the middle of the knuckles to the shaft a closed right hand holds:
## against the palm, in the crook of the fingers.
const IN_HAND := Vector3(-0.0265, 0.015, 0.0)


## How joint [param k] (1 to 3, from the hand out) of finger [param f] (1 the
## thumb) turns when a hand is closed by [param amount]: 0 straight, 1 a fist
## round a shaft.
static func finger_turn(f: int, k: int, amount: float, left: bool) -> Quaternion:
	# The palm faces the thigh: fingers close toward the body's middle.
	var by := THUMB_SHUT[k - 1] if f == 1 else Vector3(0.0, 0.0, -FINGERS_SHUT[f - 2][k - 1])
	if left:
		by = Vector3(by.x, -by.y, -by.z)
	return Quaternion(by.normalized(), by.length() * amount)


## Closes the fingers of one hand ([param left] or the right) by
## [param amount]: 0 straight, 1 a fist round a shaft. A MakeHuman body's.
func _curl_hand(left: bool, amount: float) -> void:
	for f in range(1, 6):
		for k in range(1, 4):
			var bone := _skel.find_bone("finger%d-%d_%s" % [f, k, "l" if left else "r"])
			if bone >= 0:
				_skel.set_bone_pose_rotation(bone, finger_turn(f, k, amount, left))


## Draws him in other stuff than his own: every material on him is handed to
## [param change] (Material -> Material), and what it returns is worn
## instead. He casts no shadow after it. For the dead (see [Shade]).
## Call it once he holds what he will hold.
func redress(change: Callable) -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.material_override != null:
			mi.material_override = change.call(mi.material_override)
		elif mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, change.call(mi.get_active_material(i)))
	_casters.clear()
	if _mh != "":
		_head_dress = _head_mesh.material_override


## The material his face is drawn with now: his own copy while it moves.
func face_material() -> ShaderMaterial:
	return _head_mesh.material_override as ShaderMaterial if _head_mesh != null else null


func _find_casters(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			_casters.append(c)
		_find_casters(c)


func _enter_tree() -> void:
	everyone.append(self)


func _exit_tree() -> void:
	everyone.erase(self)


## Moves the mouth of whoever is speaking a line, for [param seconds]: the
## figure whose outfit has the speaker's name (Polyphemus, Andromache), or
## for a nameless speaker (a companion) the nearest of his kind. With
## [param voiced] his lips follow the recording. Returns him, or null.
## [param feeling] is the line's mood (see [FaceExpression]); his face
## takes it on while he speaks.
## [param by] is the figure who speaks it when the caller knows (the hero).
static func speak_as(who_speaks: String, seconds: float, voiced: bool = false, feeling: StringName = &"neutral",
		by: Humanoid = null, line: String = "") -> Humanoid:
	var best := by if by != null else find_speaker(who_speaks)
	speaker = best
	_speaker_voiced = voiced
	if best != null:
		best._line_from = Game.clock
		best._talk_until = best._line_from + seconds
		best.mood = feeling
		best._shown = feeling
		best._phrase = -1
		best.addressing = null
		best._line = FaceActing.phrases(line, feeling, seconds, Sfx.voice_track() if voiced else "", Sfx.voice_rate())
	return best


## True of one the story knows by name, not a man of the crowd.
func has_name() -> bool:
	return called != "" or bool(look.get("named", false))


## The figure who speaks for [param who_speaks], or null (the hero, the narrator).
static func find_speaker(who_speaks: String) -> Humanoid:
	if who_speaks == "":
		# The teller of the story: none of those in it.
		return null
	var who := who_speaks.to_lower()
	var kinds := {"companion": ["achaean", "oarsman"], "trojan": ["trojan", "trojan_watch"], "cyclops": ["cyclops", "polyphemus"],
		"suitor": ["suitor", "suitor_armed"]}
	var best: Humanoid = null
	var best_d := INF
	for h in everyone:
		# A figure not drawn (Odysseus's own, seen through his eyes) has no face to film.
		if not is_instance_valid(h) or h._dying or h.is_queued_for_deletion() or not (h.is_visible_in_tree() or h.passed_over):
			continue
		var id := str(h.look.get("id", ""))
		# A named man armed for a fight is still himself (Paris, armed for the duel).
		if id == who or h.called.to_lower() == who or (bool(h.look.get("named", false)) and id == who + "_armed"):
			best = h
			break
		if kinds.has(who) and id in kinds[who] and watched != null:
			var dist := h.global_position.distance_to(watched.global_position)
			if dist < best_d and dist < 25.0:
				best_d = dist
				best = h
	return best


## Puts out the Cyclops's eye.
func blind() -> void:
	look["blind"] = true
	if _mh != "":
		return
	_lids.visible = false
	_head_mesh.mesh = _cached(look, "head", FigureMesh.head.bind(look, Mats.all()))


## True for one with a helmet on his head (a veil or a band is none).
func wears_helmet() -> bool:
	return not str(look.get("helmet", "none")) in ["none", "veil", "diadem"]


## Bares the head (a helmet struck off or laid aside).
func remove_helmet() -> void:
	look["helmet"] = "none"
	if _veil != null:
		_veil.queue_free()
		_veil = null
		look["veil"] = ""
	if _mh != "":
		_gear.mesh = _cached(look, "head", FigureMesh.head.bind(look, Mats.all()))
		_hair.mesh = MHBody.hair_mesh(_mh, look)
		_wear_hair()
		return
	_head_mesh.mesh = _cached(look, "head", FigureMesh.head.bind(look, Mats.all()))


## Takes the helmet off his head as a thing of its own, left where it was on
## him and added to [param parent]: the head is bared (see
## [method remove_helmet]) and the helmet returned for the caller to carry or
## throw (Menelaus is left with it in his hand, Iliad 3.375-377). Null when he
## wears none.
func take_helmet(parent: Node) -> MeshInstance3D:
	if str(look.get("helmet", "none")) == "none":
		return null
	# The sculpted head, as for a MakeHuman body, with no hair or beard of
	# its own: only the helmet is left.
	var worn := look.duplicate()
	worn["mh"] = true
	worn["long_hair"] = false
	worn["beard"] = false
	var mi := MeshInstance3D.new()
	mi.mesh = FigureMesh.head(worn, Mats.all())
	parent.add_child(mi)
	var fit := MHBody.sculpt_fit(_mh) if _mh != "" else Transform3D.IDENTITY
	mi.global_transform = _head.global_transform * fit
	remove_helmet()
	return mi


## Puts helmet [param kind] on his head again, [param was] being the one he
## held (see [method take_helmet]), which is freed.
func wear_helmet(kind: String, was: Node3D = null) -> void:
	if is_instance_valid(was):
		was.queue_free()
	look["helmet"] = kind
	if _mh != "":
		_gear.mesh = _cached(look, "head", FigureMesh.head.bind(look, Mats.all()))
		_hair.mesh = MHBody.hair_mesh(_mh, look)
		_wear_hair()
		return
	_head_mesh.mesh = _cached(look, "head", FigureMesh.head.bind(look, Mats.all()))


## True when he is on his feet and free to turn to someone: not sitting,
## lying, at an oar or held.
func is_standing() -> bool:
	return not _dying and _down_t < 0.0 and _taken_t < 0.0 \
		and stance in [&"idle", &"guard", &"sentry", &"cheer", &"hold_child", &"pray"]


## True for one who can be spoken to: on his feet, seated or on his knees.
func can_listen() -> bool:
	return is_standing() or (not _dying and _down_t < 0.0 and _taken_t < 0.0 \
		and stance in [&"seated", &"sit", &"wash", &"kneel", &"beseech", &"grieve", &"drift", &"drink", &"grope"])


## True when this figure carries a shield.
func has_shield() -> bool:
	return look.get("shield", "none") != "none"


## The shield on his arm as the camera meets it: its middle in the world, and
## its radius (metres).
func shield_disc() -> Array:
	var part := _shield.get_child(0) as MeshInstance3D if _shield.get_child_count() > 0 else null
	if part == null or part.mesh == null:
		return [_shield.global_position, 0.0]
	var box := part.mesh.get_aabb()
	return [part.global_transform * box.get_center(), maxf(box.size.x, box.size.y) * 0.5 * part.global_basis.get_scale().x]


## Shows the shield on his arm, or puts it out of the picture.
func carry_shield(on: bool) -> void:
	if not _laid_by.is_empty():
		_laid_by[1] = on
	elif _hand_free != Vector2i.ZERO:
		_hand_free.y = 3 if on else 2
	elif _shield != null:
		_shield.visible = on


## Sets his spear upright in the earth at [param at] (feet of the frame, its
## -Z the way he faces) with his shield leaning on it, and leaves his hands
## free. [method take_up_arms] gives them back. The node belongs to
## [param into].
## With [param flat] they lie on the ground, as beside a man asleep.
func lay_by_arms(into: Node3D, at: Transform3D, flat: bool = false) -> Node3D:
	var stand := Node3D.new()
	into.add_child(stand)
	stand.global_transform = at
	if _weapon.mesh != null:
		var spear := MeshInstance3D.new()
		spear.mesh = _weapon.mesh
		stand.add_child(spear)
		# Its butt-spike a hand's breadth down in the ground.
		spear.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 0.4), Vector3.ZERO)
		var box := spear.transform * spear.mesh.get_aabb()
		spear.position.y = -box.position.y - 0.12
		spear.rotation.x += 0.045
		if flat:
			spear.transform = Transform3D(Basis(Vector3.BACK, 0.3), Vector3(0.0, 0.03, 0.0))
	if _shield != null and _shield.visible and _shield_mesh() != null:
		var shield := MeshInstance3D.new()
		shield.mesh = _shield_mesh()
		stand.add_child(shield)
		var lean := Basis(Vector3.RIGHT, 0.26)
		var box := Transform3D(lean, Vector3.ZERO) * shield.mesh.get_aabb()
		shield.transform = Transform3D(lean, Vector3(0.0, -box.position.y - 0.01, -0.2))
		if flat:
			# Face up, on its rim.
			var over := Basis(Vector3.RIGHT, PI * 0.5 - 0.06)
			var laid := Transform3D(over, Vector3.ZERO) * shield.mesh.get_aabb()
			shield.transform = Transform3D(over, Vector3(-0.62, -laid.position.y + 0.005, 0.25))
	var bore: bool = _shield != null and _shield.visible
	_weapon.visible = false
	carry_shield(false)
	_laid_by = [true, bore]
	return stand


## Takes up again what he laid by.
func take_up_arms(stand: Node3D) -> void:
	if not _laid_by.is_empty():
		var bore: bool = _laid_by[1]
		_laid_by = []
		_weapon.visible = true
		carry_shield(bore)
	if is_instance_valid(stand):
		stand.queue_free()


func _shield_mesh() -> Mesh:
	for c in _shield.get_children():
		if c is MeshInstance3D:
			return (c as MeshInstance3D).mesh
	return (_shield as Node3D as MeshInstance3D).mesh if _shield is MeshInstance3D else null


## Changes the weapon in the right hand ("" for empty-handed).
func set_weapon(kind: String) -> void:
	weapon_kind = kind
	_set_hands.call_deferred()
	_take_bow(kind == "bow")
	if is_instance_valid(_brand):
		_brand.queue_free()
		_brand = null
	if kind == "torch":
		_brand = Fire.new(0.1, not Game.lite)
		_brand.carry()
		_weapon.add_child(_brand)
		_brand.position = Vector3(0.0, 0.0, -Gear.TORCH_FLAME)
		# (On a phone a dozen running lamps are too many.)
		_brand.light.visible = not Game.lite
	if kind == "" or kind == "bow":
		_weapon.mesh = null
	else:
		var id := kind
		if kind == "spear" and look.get("id", "") == "hector":
			id = "spear_long"
		_weapon.mesh = Gear.weapon_mesh(id, Mats.all())


## Where a rower has the handle of his oar at [param phase] of the stroke
## ([member row_phase]), in his own space.
static func handle_at(phase: float) -> Vector3:
	var clear := smoothstep(0.35, -0.35, cos(phase))
	return Vector3(0.0, lerpf(HANDLE_UP.x, HANDLE_UP.y, clear), -lerpf(HANDLE_OUT.x, HANDLE_OUT.y, 0.5 + 0.5 * sin(phase)))


## The flame of the torch he holds, or null.
func torch() -> Fire:
	return _brand if is_instance_valid(_brand) else null


func _take_bow(his: bool) -> void:
	if his == is_instance_valid(bow):
		return
	if not his:
		bow.queue_free()
		bow = null
		reach_l = null
		reach_r = null
		return
	bow = Archery.new()
	bow.figure = self
	add_child(bow)
	bow.hang_quiver(_spine)


## Where an arm hangs from, in the world, and how long it is to what the hand
## holds (metres at his own scale).
func shoulder(left: bool) -> Vector3:
	return (_arm_l if left else _arm_r).global_position


func arm_length() -> float:
	return _upper_arm + _forearm


## Closes a hand that holds something (a weapon, a shield's grip, an oar)
## and leaves an empty one open and at rest.
func _set_hands() -> void:
	var grip := stance in GRIPPING
	var armed := weapon_kind != ""
	var right_open := not armed and not grip and not grasping
	var left_open := str(look.get("shield", "none")) == "none" and not grip and not weapon_kind in ["bow", "pike", "pike_cut"]
	if _mh != "":
		# A hand at rest curls a little; one holding something closes on it.
		var want := Vector2(0.22 if left_open else 1.0, 0.22 if right_open else 1.0)
		if want != _curl and _skel != null:
			_curl = want
			_curl_hand(true, want.x)
			_curl_hand(false, want.y)
		return
	if _fist_r == null:
		return
	# Armed, the hand is its own piece set on the weapon's grip.
	_bare_r.visible = armed
	_grip_fist.visible = armed
	_fist_r.visible = not armed and not right_open
	_open_r.visible = right_open
	_fist_l.visible = not left_open
	_open_l.visible = left_open


## World transform of the weapon hand, for spawning thrown spears.
func hand_transform() -> Transform3D:
	return _hand_r.global_transform


## World positions of the two hands (left, right): where a rower grips his oar.
func grip_points() -> PackedVector3Array:
	if _mh != "":
		var off := _hand_r.position
		return PackedVector3Array([_wrist_l.global_transform * Vector3(-off.x, off.y, off.z), _hand_r.global_position])
	# Empty-handed (an oar), the right fist is the one on the forearm.
	var right := _hand_r.global_position if weapon_kind != "" else _fore_r.global_transform * Vector3(0, -0.3, -0.01)
	return PackedVector3Array([_fore_l.global_transform * Vector3(0, -0.3, -0.01), right])


## The way the back of a hand looks, in the world.
func hand_back(left: bool) -> Vector3:
	var wrist := _wrist_l if left else _wrist_r
	return (wrist if wrist != null else (_fore_l if left else _fore_r)).global_basis.x.normalized() * (-1.0 if left else 1.0)


## World position of the head centre.
func head_position() -> Vector3:
	if not is_instance_valid(_head):
		# Struck off, and cleared away since: where it sat.
		return _spine.global_transform * Vector3(0.0, 0.62, 0.0)
	return _head.global_position + Vector3(0, 0.1 if _mh != "" else 0.12, 0)


## The head's own mesh bounds in the head joint's space (the face toward
## -Z): where hair worn long or a wreath goes (see [Siren]).
func head_bounds() -> AABB:
	return _head_mesh.get_aabb()


# --- animation ---------------------------------------------------------------------

func _stance_pose() -> Pose:
	var p := _scratch
	p.reset()
	match stance:
		&"guard":
			p.arm_r = Vector3(-0.3, 0.0, 0.14)
			p.fore_r = 0.8
			p.arm_l = Vector3(0.2, 0.0, -0.3)
			p.fore_l = 1.25
			if weapon_kind == "sword" or weapon_kind == "dagger":
				p.arm_r = Vector3(0.25, 0.0, 0.2)
				p.fore_r = 1.1
				p.weapon_pitch = 0.9
		&"sentry":
			p.arm_r = Vector3(0.3, 0.0, 0.42)
			p.fore_r = 0.75
			p.weapon_pitch = PI * 0.5 - 0.04
			p.shield_pos = Vector3(-0.3, 0.1, -0.04)
			p.shield_rot = Vector3(0.0, 1.1, 0.0)
			p.arm_l = Vector3(0.1, 0.0, -0.2)
			p.fore_l = 0.5
		&"seated":
			# On a chair or a bench: upright, his feet on the floor, one a
			# little forward, his hands on his thighs. He breathes, and now
			# and then he shifts his weight.
			var t := _stance_t + _seed
			_on_seat(p, 0.2, -0.12)
			p.thigh_r = p.thigh_r.lerp(Vector3(1.68, 0.0, 0.06), foot_out)
			p.shin_r = lerpf(p.shin_r, -0.92, foot_out)
			p.spine = Vector3(-0.06 + 0.012 * sin(t * 1.5), 0.03 * sin(t * 0.31), 0.03 * sin(t * 0.23))
			p.head = Vector3(0.02, 0.0, 0.03 * sin(t * 0.4))
			p.arm_l = Vector3(0.36, 0.0, -0.1)
			p.fore_l = 0.92
			p.arm_r = Vector3(0.28, 0.0, 0.12)
			p.fore_r = 1.02
			p.weapon_pitch = 1.2
			p.shield_pos = Vector3(-0.36, -0.05, 0.0)
			p.shield_rot = Vector3(0.3, 1.3, 0.0)
		&"sit":
			p.body_y = -0.78
			p.thigh_l = Vector3(1.42, 0.0, -0.12)
			p.thigh_r = Vector3(1.3, 0.0, 0.14)
			p.shin_l = -0.3
			p.shin_r = -0.55
			p.spine = Vector3(0.1, 0.0, 0.06)
			p.head = Vector3(-0.5, 0.0, 0.1)
			p.arm_l = Vector3(0.4, 0.0, -0.1)
			p.fore_l = 0.5
			p.arm_r = Vector3(0.35, 0.0, 0.3)
			p.fore_r = 0.6
			p.weapon_pitch = 1.2
			p.shield_pos = Vector3(-0.36, -0.05, 0.0)
			p.shield_rot = Vector3(0.3, 1.3, 0.0)
		&"wash", &"kneel":
			# On his knees, sunk back on his heels.
			p.body_y = -0.49
			p.thigh_l = Vector3(0.85, 0.0, -0.1)
			p.thigh_r = Vector3(0.8, 0.0, 0.1)
			p.shin_l = -2.4
			p.shin_r = -2.35
			p.spine = Vector3(-0.06, 0.0, 0.0)
			p.head = Vector3(0.12, 0.0, 0.05)
			p.arm_l = Vector3(0.45, 0.0, -0.08)
			p.fore_l = 0.7
			p.arm_r = Vector3(0.4, 0.0, 0.08)
			p.fore_r = 0.7
			if stance == &"wash":
				# Bent over the foot held in one hand, the other going up and
				# down the shin.
				var rub := sin(_stance_t * 2.6)
				p.spine.x = -0.5 + 0.03 * rub
				p.head.x = -0.04
				p.arm_l = Vector3(0.62, 0.0, 0.05)
				p.fore_l = 0.45
				p.arm_r = Vector3(0.72 + 0.16 * rub, 0.0, -0.08)
				p.fore_r = 0.5 - 0.2 * rub
		&"lie":
			p.body_y = -0.8
			p.body_rot = Vector3(PI * 0.5 - 0.06, 0.0, 0.0)
			# One arm along his side, the other hand on his breast, which rises.
			var breath := sin(_stance_t * 1.05)
			p.spine.x = 0.012 * breath
			p.arm_l = Vector3(-0.02, 0.0, -0.42)
			p.fore_l = 0.32
			p.arm_r = Vector3(0.012 * breath, 1.0, 0.2)
			p.fore_r = 1.62
			p.head = Vector3(0.04, 0.34, 0.0)
			p.thigh_l = Vector3(0.15, 0.0, -0.1)
			p.shin_l = -0.3
			p.weapon_pitch = 0.2
			# Flat on the ground beside him, its face up.
			p.shield_pos = Vector3(-0.78, 0.05, 0.06)
			p.shield_rot = Vector3(0.05, 0.08, 0.0)
		&"sprawled":
			# Drunk asleep on his back, "his thick neck bent aside" (Odyssey
			# 9.372), his arms flung out; or, his eyes open, arched and beating
			# the ground with them.
			var t := _stance_t
			var breath := sin(t * 1.05)
			var racked := 0.0 if sleeping else 1.0
			p.body_y = -0.8 + 0.03 * racked * absf(sin(t * 7.0))
			p.body_rot = Vector3(PI * 0.5 - 0.06, 0.0, 0.05 * racked * sin(t * 5.3))
			p.spine = Vector3(0.016 * breath + racked * (0.22 + 0.08 * sin(t * 9.0)), 0.0, 0.0)
			p.head = Vector3(0.06 + 0.14 * racked, -0.92 + 0.10 * racked * sin(t * 13.0), -0.1)
			p.arm_l = Vector3(0.1, 0.0, -1.15 + racked * 0.35 * sin(t * 6.1))
			p.fore_l = 0.55 + racked * (0.5 + 0.4 * sin(t * 7.7))
			p.arm_r = Vector3(-0.02, 0.0, 0.42)
			p.fore_r = 0.32 + racked * (0.6 + 0.5 * sin(t * 8.3 + 1.0))
			p.thigh_l = Vector3(0.2 + racked * (0.5 + 0.3 * sin(t * 6.7)), 0.0, -0.18)
			p.shin_l = -0.42 - racked * (0.8 + 0.4 * sin(t * 6.7))
			p.thigh_r = Vector3(0.05 + racked * (0.2 + 0.2 * sin(t * 7.3 + 2.0)), 0.0, 0.16)
			p.shin_r = -0.12 - racked * (0.4 + 0.3 * sin(t * 7.3 + 2.0))
		&"curled":
			# Asleep on his side with his knees drawn up, his head on one arm
			# and the other folded to his chest; his back rises as he breathes.
			var breath := sin(_stance_t * 1.15)
			p.body_y = -0.79
			p.body_rot = Vector3(-0.2, PI * 0.5, PI * 0.5)
			p.spine = Vector3(-0.42 + 0.02 * breath, 0.0, 0.06)
			p.head = Vector3(-0.22, 0.0, 0.16)
			p.arm_l = Vector3(1.5, 0.0, 0.35)
			p.fore_l = 2.1
			p.arm_r = Vector3(0.75 + 0.015 * breath, 0.0, -0.2)
			p.fore_r = 1.75
			p.thigh_l = Vector3(1.15, 0.0, 0.04)
			p.shin_l = -1.7
			p.thigh_r = Vector3(1.35, 0.0, -0.24)
			p.shin_r = -1.9
		&"cling":
			# Under the belly of a ram, on his back with his head to its
			# breast, the hands in its wool (reach_l and reach_r) and the
			# legs drawn up round it (Odyssey 9.433). He holds on: a man's
			# weight, and he must not breathe aloud.
			var hold := sin(_stance_t * 1.3)
			p.body_y = -0.55 + 0.006 * hold
			p.body_rot = Vector3(PI * 0.5 + 0.06, 0.0, 0.0)
			p.spine = Vector3(-0.1, 0.0, 0.0)
			# His face is turned away from the hands that feel for him.
			p.head = Vector3(-0.12 + 0.02 * hold, -0.85, 0.0)
			p.arm_l = Vector3(1.5, 0.0, -0.75)
			p.arm_r = Vector3(1.5, 0.0, 0.75)
			p.fore_l = 0.8
			p.fore_r = 0.8
			p.thigh_l = Vector3(1.05, 0.0, -0.62)
			p.thigh_r = Vector3(1.05, 0.0, 0.62)
			p.shin_l = -1.25
			p.shin_r = -1.25
			reach_weight = 1.0
		&"grope":
			# On his knees and blind, bent over what goes by before him, the
			# hands feeling for it (reach_l and reach_r), the ear turned to it.
			var feel := sin(_stance_t * 1.1)
			p.body_y = -0.49
			p.thigh_l = Vector3(0.85, 0.0, -0.22)
			p.thigh_r = Vector3(0.8, 0.0, 0.22)
			p.shin_l = -2.4
			p.shin_r = -2.35
			p.spine = Vector3(-0.72 + 0.04 * feel, 0.06 * sin(_stance_t * 0.7), 0.04 * feel)
			p.head = Vector3(0.18, 0.4 + 0.1 * sin(_stance_t * 0.6), -0.22)
			p.arm_l = Vector3(0.9, 0.0, -0.3)
			p.arm_r = Vector3(0.9, 0.0, 0.3)
			p.fore_l = 0.5
			p.fore_r = 0.5
			reach_weight = 1.0
		&"dying":
			# Beaten down for good, raised on one elbow, the other hand to the
			# wound, the head held up to speak and sinking between the words.
			var t := _stance_t
			var breath := sin(t * 2.1)
			var sink := smoothstep(0.55, 1.0, sin(t * 0.55))
			p.body_y = -0.8
			p.body_rot = Vector3(PI * 0.5 - 0.06, 0.0, 0.0)
			p.spine = Vector3(-0.62 + 0.03 * breath + 0.12 * sink, 0.12, -0.06)
			p.head = Vector3(-0.42 + 0.3 * sink + 0.03 * breath, 0.08 * sin(t * 0.8), 0.06)
			p.arm_l = Vector3(-0.75, 0.0, -0.5)
			p.fore_l = 1.35
			reach_r = body_point(Vector3(0.05, 0.16, -0.17))
			reach_weight = 1.0
			p.thigh_l = Vector3(0.55 + 0.04 * breath, 0.0, -0.12)
			p.shin_l = -1.15
			p.thigh_r = Vector3(0.08, 0.0, 0.16)
			p.shin_r = -0.15
		&"wounded":
			# On his feet still, bowed over the wound with an arm pressed to it,
			# lurching on one leg.
			var t := _stance_t
			p.body_y = -0.05 + 0.03 * sin(t * 4.2)
			p.body_rot = Vector3(-0.06, 0.0, 0.07 * sin(t * 2.1))
			p.spine = Vector3(-0.38 + 0.05 * sin(t * 2.6), 0.12, 0.1 * sin(t * 2.1 + 0.6))
			p.head = Vector3(0.22 + 0.08 * sin(t * 1.7), -0.1 * sin(t * 1.3), 0.08)
			p.thigh_l = Vector3(0.1, 0.0, -0.06)
			p.shin_l = -0.22
			p.thigh_r = Vector3(0.02, 0.0, 0.1)
			p.shin_r = -0.3
			p.arm_r = Vector3(0.12, 0.0, 0.3)
			p.fore_r = 0.35
			p.weapon_pitch = -0.35
			reach_l = body_point(Vector3(-0.03, 0.14, -0.18))
			reach_weight = 1.0
		&"stifled":
			# Pressed down into his crouch by the hands over his mouth: the head
			# forced back, both hands dragging at the arms that hold him, his
			# heels scraping; it wears out over a few seconds into trembling.
			var fight := 1.0 - smoothstep(0.6, 4.5, _stance_t)
			var t := _stance_t
			var shake := 0.25 + 0.75 * fight
			# Both hands on the arms that hold him (see reach_l, reach_r).
			reach_weight = 1.0
			p.body_y = -0.42 + 0.06 * fight * absf(sin(t * 5.0))
			p.thigh_l = Vector3(1.5, 0.0, -0.1)
			p.thigh_r = Vector3(1.5, 0.0, 0.1)
			p.shin_l = -2.3 + 0.25 * fight * maxf(sin(t * 7.0), 0.0)
			p.shin_r = -2.3 + 0.25 * fight * maxf(sin(t * 7.0 + PI), 0.0)
			p.spine = Vector3(-0.05 + 0.08 * sin(t * 6.0) * fight, 0.06 * sin(t * 4.3) * shake, 0.0)
			p.head = Vector3(0.45 + 0.08 * sin(t * 9.0) * shake, 0.12 * sin(t * 5.7) * fight, 0.0)
			p.arm_l = Vector3(1.55 + 0.25 * sin(t * 11.0) * shake, 0.0, 0.35)
			p.fore_l = 1.55 + 0.25 * sin(t * 13.0 + 1.0) * shake
			p.arm_r = Vector3(1.5 + 0.25 * sin(t * 10.0 + 2.0) * shake, 0.0, -0.35)
			p.fore_r = 1.6 + 0.25 * sin(t * 12.0) * shake
		&"hide":
			p.body_y = -0.42
			p.thigh_l = Vector3(1.5, 0.0, -0.1)
			p.thigh_r = Vector3(1.5, 0.0, 0.1)
			p.shin_l = -2.3
			p.shin_r = -2.3
			p.spine = Vector3(-0.3, 0.0, 0.0)
			p.head = Vector3(0.2, 0.0, 0.0)
			p.arm_l = Vector3(0.7, 0.0, 0.1)
			p.fore_l = 1.3
			p.arm_r = Vector3(0.7, 0.0, -0.1)
			p.fore_r = 1.3
			p.weapon_pitch = 0.3
		&"perch":
			# A Siren on her rock, crouched on her talons as a bird sits a
			# crag: knees drawn up and apart, upright over them, her head
			# lifted to sing and one hand held out to the sea; she sways
			# slowly with the song.
			var t := _stance_t
			p.body_y = -0.44
			p.thigh_l = Vector3(1.55, 0.0, -0.25)
			p.thigh_r = Vector3(1.55, 0.0, 0.25)
			p.shin_l = -2.3
			p.shin_r = -2.3
			p.spine = Vector3(0.1 + 0.04 * sin(t * 0.8), 0.0, 0.05 * sin(t * 0.55))
			p.head = Vector3(0.18 + 0.05 * sin(t * 0.8 + 0.6), 0.0, 0.0)
			p.arm_l = Vector3(0.5, 0.0, -0.3)
			p.fore_l = 0.9
			p.arm_r = Vector3(1.05 + 0.12 * sin(t * 0.8), 0.0, 0.3)
			p.fore_r = 0.3
		&"row":
			# Seated at an oar (row_phase). At the catch he leans toward the
			# stern with his arms long; through the drive he lies back and draws
			# the handle to his belly; on the recovery his hands drop a little,
			# lifting the blade clear. The ship lays the oar where the stroke has
			# it (see [method handle_at]) and his hands on it.
			var k := sin(row_phase)
			var c := cos(row_phase)
			p.body_y = -0.5
			p.thigh_l = Vector3(1.25, 0.0, -0.1)
			p.thigh_r = Vector3(1.25, 0.0, 0.1)
			p.shin_l = -0.9
			p.shin_r = -0.9
			p.spine = Vector3(0.32 * k, 0.0, 0.0)
			p.head = Vector3(-0.2 * k, 0.0, 0.0)
			var reach := 1.12 - 0.32 * k - 0.1 * maxf(0.0, -c)
			p.arm_l = Vector3(reach, 0.0, 0.18)
			p.arm_r = Vector3(reach, 0.0, -0.18)
			p.fore_l = 0.55 + 0.6 * k
			p.fore_r = 0.55 + 0.6 * k
			reach_weight = 1.0
			_palms = [OVER_BAR, OVER_BAR]
		&"tie":
			# Passing a rope round and round a man and a mast, hauling each turn tight.
			var k := sin(row_phase)
			var c := cos(row_phase)
			p.spine = Vector3(-0.25 + 0.08 * c, 0.15 * k, 0.0)
			p.head = Vector3(0.25, 0.0, 0.0)
			p.arm_l = Vector3(1.15 + 0.35 * k, 0.0, 0.35 + 0.25 * c)
			p.arm_r = Vector3(1.15 - 0.35 * k, 0.0, -0.35 + 0.25 * c)
			p.fore_l = 0.7 - 0.4 * c
			p.fore_r = 0.7 + 0.4 * c
			p.thigh_l = Vector3(0.25, 0.0, -0.1)
			p.thigh_r = Vector3(0.1, 0.0, 0.1)
			p.shin_l = -0.35
			p.shin_r = -0.2
			p.body_y = -0.08
		&"helm":
			# At the tiller: feet set apart against the roll, leaning into
			# the bar, turned a little toward it on his right; the hands are
			# on it (reach_l, reach_r) and the body goes with each push and
			# pull of the steering (drive).
			var t := _stance_t
			p.body_y = -0.05
			p.thigh_l = Vector3(0.16 + 0.08 * drive, 0.0, -0.13)
			p.thigh_r = Vector3(-0.12 - 0.08 * drive, 0.0, 0.13)
			p.shin_l = -0.22
			p.shin_r = -0.1
			p.spine = Vector3(-0.2 - 0.06 * absf(drive), -0.22 - 0.12 * drive, 0.03 * sin(t * 0.9))
			p.head = Vector3(0.12, 0.18 + 0.08 * drive, 0.0)
			reach_weight = 1.0
			# (Over the bar, the backs of his hands up.)
			_palms = [OVER_BAR, OVER_BAR]
		&"rein":
			# Driving: feet apart on the plaited straps, which give under him,
			# the knees taking what the wheels send up, his weight back against
			# the pull of the reins (reach_l, reach_r: see [Chariot]).
			var t := _stance_t
			var jolt := 0.6 * sin(t * 9.0) + 0.4 * sin(t * 14.3 + 1.0)
			p.body_y = -0.07 + 0.016 * jolt * drive
			p.thigh_l = Vector3(0.40 - 0.03 * jolt * drive, 0.0, -0.12)
			p.thigh_r = Vector3(0.12 - 0.03 * jolt * drive, 0.0, 0.14)
			p.shin_l = -0.46 + 0.05 * jolt * drive
			p.shin_r = -0.40 + 0.05 * jolt * drive
			p.spine = Vector3(-0.10 + 0.03 * jolt * drive, 0.03 * sin(t * 1.7), 0.02 * sin(t * 2.3))
			p.head = Vector3(0.06 - 0.02 * jolt * drive, 0.0, 0.0)
			reach_weight = 1.0
		&"bound":
			# Lashed upright to the mast with his back to it, arms pinned to
			# his sides. Against the song he strains at the ropes (drive):
			# shoulders wrenching, fists clenched, the head thrown about.
			var t := _stance_t
			var s := clampf(drive, 0.0, 1.0)
			p.thigh_l = Vector3(0.02 + 0.1 * s * maxf(sin(t * 3.1), 0.0), 0.0, -0.05)
			p.thigh_r = Vector3(0.02 + 0.1 * s * maxf(sin(t * 3.1 + PI), 0.0), 0.0, 0.05)
			p.shin_l = -0.05 - 0.15 * s * maxf(sin(t * 3.1), 0.0)
			p.shin_r = -0.05 - 0.15 * s * maxf(sin(t * 3.1 + PI), 0.0)
			p.spine = Vector3(-0.14 * s * (0.6 + 0.4 * sin(t * 2.7)), 0.2 * s * sin(t * 1.9), 0.07 * s * sin(t * 4.3))
			p.arm_l = Vector3(-0.1 - 0.12 * s * (0.5 + 0.5 * sin(t * 5.3)), 0.0, -0.08)
			p.arm_r = Vector3(-0.1 - 0.12 * s * (0.5 + 0.5 * sin(t * 4.7 + 1.0)), 0.0, 0.08)
			p.fore_l = 0.12 + 0.55 * s * (0.5 + 0.5 * sin(t * 6.1))
			p.fore_r = 0.12 + 0.55 * s * (0.5 + 0.5 * sin(t * 5.9 + 2.0))
			p.head = Vector3(0.1 * s * sin(t * 3.7), 0.0, 0.12 * s * sin(t * 2.9))
		&"seized":
			# Snatched up by the middle and lifted away: legs kicking, arms
			# flung out to his shipmates (Odyssey 12.248), the back arched
			# and the head thrown back as he cries out.
			var t := _stance_t
			p.thigh_l = Vector3(0.35 + 0.45 * sin(t * 5.3), 0.0, -0.1)
			p.thigh_r = Vector3(0.35 + 0.45 * sin(t * 5.3 + PI), 0.0, 0.1)
			p.shin_l = -0.3 - 0.6 * maxf(sin(t * 5.3 + 0.8), 0.0)
			p.shin_r = -0.3 - 0.6 * maxf(sin(t * 5.3 + PI + 0.8), 0.0)
			p.spine = Vector3(0.2 + 0.15 * sin(t * 2.1), 0.18 * sin(t * 1.7), 0.12 * sin(t * 2.9))
			p.arm_l = Vector3(1.5 + 0.5 * sin(t * 4.1), 0.0, -0.35 - 0.2 * sin(t * 3.3))
			p.arm_r = Vector3(1.6 + 0.5 * sin(t * 3.7 + 1.3), 0.0, 0.35 + 0.2 * sin(t * 2.9))
			p.fore_l = 0.2 + 0.3 * maxf(sin(t * 4.1 + 1.0), 0.0)
			p.fore_r = 0.2 + 0.3 * maxf(sin(t * 3.7 + 2.0), 0.0)
			p.head = Vector3(0.3 + 0.15 * sin(t * 3.1), 0.25 * sin(t * 1.9), 0.0)
		&"hold_child":
			p.arm_l = Vector3(0.75, 0.0, 0.2)
			p.fore_l = 1.5
			p.arm_r = Vector3(0.6, 0.0, -0.3)
			p.fore_r = 1.35
			p.head = Vector3(-0.2, 0.25, 0.0)
		&"in_arms":
			# A small child on someone's arm: seated on it, the knees apart. Shy
			# ([member drive] 0) he has his arms up and his face hidden against
			# whoever holds him; at his ease (1) he sits up and beats the air.
			var t := _stance_t
			var k := clampf(drive, 0.0, 1.0)
			var beat := k * (0.5 + 0.5 * sin(t * 6.1)) * (0.5 + 0.5 * sin(t * 1.3))
			p.body_rot = Vector3(lerpf(-0.2, 0.06, k), 0.0, 0.05 * sin(t * 1.1))
			p.spine = Vector3(lerpf(-0.22, 0.05, k), lerpf(-0.35, 0.0, k), 0.0)
			p.head = Vector3(lerpf(-0.4, 0.08, k) + 0.03 * sin(t * 1.7), lerpf(-0.95, 0.0, k) + 0.12 * k * sin(t * 0.8), lerpf(-0.25, 0.0, k))
			p.arm_l = Vector3(lerpf(1.5, 0.75, k) + 0.7 * beat, 0.0, lerpf(0.1, -0.45, k))
			p.fore_l = lerpf(1.1, 0.7, k)
			p.arm_r = Vector3(lerpf(1.35, 0.85, k) + 0.7 * beat, 0.0, lerpf(-0.1, 0.45, k))
			p.fore_r = lerpf(1.3, 0.6, k)
			p.thigh_l = Vector3(1.15 + 0.1 * sin(t * 2.3) * k, 0.0, -0.5)
			p.thigh_r = Vector3(1.15 + 0.1 * sin(t * 2.3 + 2.0) * k, 0.0, 0.5)
			p.shin_l = -1.0 - 0.15 * sin(t * 2.3) * k
			p.shin_r = -1.0 - 0.15 * sin(t * 2.3 + 2.0) * k
		&"cheer":
			p.arm_r = Vector3(2.7, 0.0, 0.3)
			p.fore_r = 0.3
			p.weapon_pitch = 1.3
			p.arm_l = Vector3(0.5, 0.0, -0.22)
			p.fore_l = 1.2
		&"spent":
			# Beaten down on one knee, the other foot planted: bowed over it,
			# heaving for breath, the weapon's point on the ground and the
			# shield arm hung on the raised knee (Paris before Menelaus).
			var t := _stance_t
			var heave := sin(t * 2.4)
			p.body_y = -0.4 + 0.012 * heave
			p.thigh_l = Vector3(1.4, 0.0, -0.14)
			p.shin_l = -1.45
			p.thigh_r = Vector3(-0.1, 0.0, 0.12)
			p.shin_r = -1.75
			p.spine = Vector3(-0.32 + 0.05 * heave, 0.04 * sin(t * 0.7), 0.0)
			p.head = Vector3(-0.38 + 0.06 * heave, 0.12, 0.05)
			p.arm_r = Vector3(0.18, 0.0, 0.3)
			p.fore_r = 0.35
			p.weapon_pitch = -0.5
			p.arm_l = Vector3(0.55, 0.0, -0.12)
			p.fore_l = 0.85
			p.shield_pos = Vector3(-0.28, -0.12, -0.3)
			p.shield_rot = Vector3(0.35, 0.9, 0.0)
		&"dragged":
			# Hauled along on his knees by the helmet's crest, toward the man
			# who holds it: pulled forward and up by the head, both hands at
			# the strap under his chin, his knees dragging and his feet
			# kicking for a hold; the strap chokes him and the fight goes out
			# of him over some seconds (Iliad 3.369-372).
			var t := _stance_t
			var fight := 1.0 - 0.6 * smoothstep(1.0, 7.0, t)
			reach_weight = 1.0
			p.body_y = -0.5 + 0.05 * fight * absf(sin(t * 6.0))
			p.body_rot = Vector3(-0.42 + 0.08 * fight * sin(t * 4.0), 0.1 * fight * sin(t * 2.7), 0.08 * fight * sin(t * 3.3))
			p.spine = Vector3(0.3 + 0.08 * fight * sin(t * 5.0), 0.12 * fight * sin(t * 3.9), 0.06 * sin(t * 4.6) * fight)
			p.head = Vector3(0.55 + 0.1 * fight * sin(t * 8.0), 0.15 * fight * sin(t * 5.2), 0.0)
			p.thigh_l = Vector3(0.25 + 0.3 * fight * maxf(sin(t * 6.5), 0.0), 0.0, -0.14)
			p.thigh_r = Vector3(0.2 + 0.3 * fight * maxf(sin(t * 6.5 + PI), 0.0), 0.0, 0.14)
			p.shin_l = -1.85 + 0.5 * fight * maxf(sin(t * 6.5 + 0.6), 0.0)
			p.shin_r = -1.85 + 0.5 * fight * maxf(sin(t * 6.5 + PI + 0.6), 0.0)
			p.arm_l = Vector3(1.9 + 0.25 * sin(t * 11.0) * fight, 0.0, -0.3)
			p.fore_l = 2.0 + 0.25 * sin(t * 13.0) * fight
			p.arm_r = Vector3(1.85 + 0.25 * sin(t * 10.0 + 1.0) * fight, 0.0, 0.3)
			p.fore_r = 2.0 + 0.25 * sin(t * 12.0 + 2.0) * fight
			p.shield_pos = Vector3(-0.4, -0.2, 0.05)
			p.shield_rot = Vector3(-0.6, 1.2, 0.0)
		&"haul":
			# Walking backward, hauling a man along by the head: leaning back
			# against his weight, the shield arm swung out low for balance,
			# the eyes down on the man he drags; the right hand is wherever
			# reach_r holds it (Menelaus, Iliad 3.369).
			var t := _stance_t
			p.body_y = -0.06
			p.body_rot = Vector3(0.16 + 0.03 * sin(t * 5.5), 0.0, 0.0)
			p.spine = Vector3(0.08, -0.18, 0.0)
			p.head = Vector3(-0.5, 0.12, 0.0)
			p.arm_r = Vector3(1.1, 0.0, 0.1)
			p.fore_r = 0.3
			p.arm_l = Vector3(0.25, 0.0, -0.7)
			p.fore_l = 0.55
			p.shield_pos = Vector3(-0.42, -0.12, 0.12)
			p.shield_rot = Vector3(0.2, 1.35, 0.0)
		&"beseech":
			# On his knees before a man who can kill him, bent toward him with
			# both hands held out: to his knees, or to his hands (reach_l and
			# reach_r, where the story has set them). He breathes hard, and
			# his arms tire and come up again (Iliad 21.64-72, 24.477-479).
			var t := _stance_t
			var sob := sin(t * 2.9) * (0.6 + 0.4 * sin(t * 0.7))
			p.body_y = -0.46 + 0.008 * sob
			p.thigh_l = Vector3(0.62, 0.0, -0.12)
			p.thigh_r = Vector3(0.55, 0.0, 0.12)
			p.shin_l = -2.2
			p.shin_r = -2.12
			p.spine = Vector3(-0.3 + 0.03 * sob, 0.05 * sin(t * 0.6), 0.0)
			p.head = Vector3(0.42 + 0.04 * sob, 0.0, 0.05 * sin(t * 0.8))
			p.arm_l = Vector3(1.32 + 0.08 * sin(t * 0.9), 0.0, 0.02)
			p.fore_l = 0.42 + 0.06 * sob
			p.arm_r = Vector3(1.22 + 0.08 * sin(t * 0.9 + 0.7), 0.0, -0.02)
			p.fore_r = 0.5 + 0.06 * sob
			reach_weight = 1.0
		&"grieve":
			# Seated, bowed over his own knees, the brow in one hand and the
			# other arm fallen across his lap; the shoulders shake with it, in
			# fits, and between them he draws breath (Iliad 24.507-512).
			var t := _stance_t
			var fit := smoothstep(-0.2, 0.7, sin(t * 0.62))
			var shake := sin(t * 11.0) * 0.022 * fit
			var draw := sin(t * 1.3)
			_on_seat(p, 0.05, -0.16)
			p.spine = Vector3(-0.52 + 0.04 * draw + shake, 0.06, 0.0)
			p.head = Vector3(-0.3 + 0.05 * draw + shake, -0.08, 0.04)
			p.arm_l = Vector3(0.72, 0.0, 0.18)
			p.fore_l = 0.85
			p.arm_r = Vector3(1.15, 0.0, -0.1)
			p.fore_r = 2.15
			reach_r = _head.to_global(Vector3(0.055, 0.09, -0.135))
			reach_weight = 1.0
		&"carry":
			# Bearing a man in his arms: the back straight against the weight,
			# both forearms out under him, the head bowed to him.
			var t := _stance_t
			p.body_rot = Vector3(0.05, 0.0, 0.0)
			p.spine = Vector3(0.1 + 0.01 * sin(t * 1.4), 0.0, 0.0)
			p.head = Vector3(-0.34, 0.14, 0.0)
			p.arm_l = Vector3(0.5, 0.0, 0.02)
			p.fore_l = 1.18
			p.arm_r = Vector3(0.42, 0.0, -0.02)
			p.fore_r = 1.22
		&"borne":
			# Dead weight across another man's arms: bent at the hips and the
			# knees where they hold him, the head fallen back, an arm hanging.
			var t := _stance_t
			p.body_y = 0.0
			p.body_rot = Vector3(PI * 0.5 - 0.28, 0.0, 0.0)
			p.spine = Vector3(-0.06, 0.0, 0.0)
			p.head = Vector3(0.5, 0.12, 0.05)
			p.arm_l = Vector3(0.12, -1.0, -0.04)
			p.fore_l = 1.36
			p.arm_r = Vector3(-1.25 + 0.04 * sin(t * 3.0), 0.0, 0.42)
			p.fore_r = 0.12
			p.thigh_l = Vector3(0.78, 0.0, -0.04)
			p.thigh_r = Vector3(0.7, 0.0, 0.05)
			p.shin_l = -1.35 + 0.05 * sin(t * 3.0)
			p.shin_r = -1.3 + 0.05 * sin(t * 3.0 + 0.6)
		&"laid":
			# Laid out for burial: on his back, straight, his hands together:
			# the one flat on his belly, the other over it.
			if is_inside_tree():
				reach_l = _spine.global_transform * LAID_HANDS[0]
				reach_r = _spine.global_transform * LAID_HANDS[1]
				_palms = [-_spine.global_basis.z, -_spine.global_basis.z]
			reach_weight = 1.0
			p.body_y = -0.82
			p.body_rot = Vector3(PI * 0.5, 0.0, 0.0)
			p.head = Vector3(-0.12, 0.0, 0.0)
			p.arm_l = Vector3(0.05, -1.0, -0.06)
			p.fore_l = 1.3
			p.arm_r = Vector3(0.1, 0.92, 0.06)
			p.fore_r = 1.42
			p.thigh_l = Vector3(0.0, 0.0, 0.02)
			p.thigh_r = Vector3(0.0, 0.0, -0.02)
		&"trailed":
			# On his back, drawn along by the feet: the arms trail after him.
			p.body_y = -0.82
			p.body_rot = Vector3(PI * 0.5, 0.0, 0.0)
			p.head = Vector3(0.2, 0.5, 0.0)
			p.arm_l = Vector3(2.75, 0.0, -0.42)
			p.fore_l = 0.25
			p.arm_r = Vector3(2.45, 0.0, 0.6)
			p.fore_r = 0.5
			p.thigh_l = Vector3(0.1, 0.0, 0.03)
			p.thigh_r = Vector3(0.1, 0.0, -0.03)
		&"drift":
			# One of the dead (see [Shade]): the feet hang together and trail
			# behind, the head is bowed until he speaks, the arms are loose.
			# The more he wants what is before him ([member drive], 0 to 1) the further both
			# hands go out to it.
			var t := Game.clock * 0.7 + _seed * 5.0
			var want := clampf(drive, 0.0, 1.0)
			p.thigh_l = Vector3(-0.16 + 0.05 * sin(t), 0.0, 0.03)
			p.thigh_r = Vector3(-0.24 + 0.05 * sin(t + 0.9), 0.0, -0.03)
			p.shin_l = -0.42
			p.shin_r = -0.52
			p.spine = Vector3(-0.06 - 0.2 * want + 0.02 * sin(t * 1.3), 0.05 * sin(t * 0.6), 0.03 * sin(t * 0.8))
			p.head = Vector3((0.08 if Game.clock < _talk_until else -0.16) + 0.3 * want, 0.08 * sin(t * 0.5), 0.05 * sin(t * 0.7))
			p.arm_l = Vector3(0.12 + 1.15 * want + 0.06 * sin(t * 1.1), 0.0, -0.14 - 0.06 * want)
			p.fore_l = 0.32 + 0.12 * sin(t * 0.9) + 0.1 * want
			p.arm_r = Vector3(0.1 + 1.3 * want + 0.06 * sin(t * 1.2 + 1.0), 0.0, 0.14 + 0.05 * want)
			p.fore_r = 0.36 + 0.12 * sin(t * 0.8 + 2.0) + 0.05 * want
		&"drink":
			# Down on his knees and his hands over the pit, the shoulders
			# lower than the hips, the face to the blood.
			var t := _stance_t
			var gulp := sin(t * 2.2)
			p.body_y = -0.47
			p.body_rot = Vector3(-1.0, 0.0, 0.0)
			p.thigh_l = Vector3(1.05, 0.0, -0.12)
			p.thigh_r = Vector3(0.95, 0.0, 0.12)
			p.shin_l = -1.6
			p.shin_r = -1.6
			p.spine = Vector3(-0.72 + 0.03 * gulp, 0.0, 0.0)
			p.head = Vector3(0.12 + 0.08 * sin(t * 2.2 + 0.6), 0.0, 0.0)
			p.arm_l = Vector3(1.35, 0.0, -0.3)
			p.fore_l = 0.95
			p.arm_r = Vector3(1.25, 0.0, 0.3)
			p.fore_r = 1.05
		&"embrace":
			# Both arms opened to someone and brought round her as
			# [member drive] goes from 0 to 1; the head bends to her shoulder.
			var k := clampf(drive, 0.0, 1.0)
			var wide := sin(minf(k * 1.6, 1.0) * PI) * 0.45
			p.arm_l = Vector3(lerpf(0.35, 1.32, k), 0.0, lerpf(-0.3, 0.34, k) - wide)
			p.arm_r = Vector3(lerpf(0.35, 1.5, k), 0.0, lerpf(0.3, -0.34, k) + wide)
			p.fore_l = lerpf(0.3, 1.05, k)
			p.fore_r = lerpf(0.3, 0.95, k)
			p.spine = Vector3(-0.05 - 0.14 * k, 0.0, 0.0)
			p.head = Vector3(-0.04 - 0.2 * k, 0.12 * k, 0.1 * k)
		&"swim":
			_swim_pose(p)
		&"straddle":
			# Astride a timber in the sea, "as one rides a horse" (Odyssey
			# 5.371): bent low over it with both hands down on the wood, his
			# legs trailing in the water, thrown about by the swell.
			var t := _stance_t
			p.body_y = 0.12 - _hip_height
			p.body_rot = Vector3(-0.34 + 0.05 * sin(t * 1.7), 0.0, 0.07 * sin(t * 1.3))
			p.spine = Vector3(-0.12 - 0.06 * sin(t * 1.7 + 0.6), 0.05 * sin(t * 0.9), -0.05 * sin(t * 1.3))
			p.head = Vector3(0.42 + 0.08 * sin(t * 1.7), 0.12 * sin(t * 0.7), 0.0)
			p.thigh_l = Vector3(0.62, 0.0, -0.62)
			p.thigh_r = Vector3(0.55, 0.0, 0.62)
			p.shin_l = -1.45 + 0.12 * sin(t * 1.5)
			p.shin_r = -1.35 + 0.12 * sin(t * 1.5 + 1.2)
			p.arm_l = Vector3(0.92, 0.0, -0.12)
			p.arm_r = Vector3(0.86, 0.0, 0.12)
			p.fore_l = 0.25
			p.fore_r = 0.3
			reach_weight = 1.0
		&"hang":
			# Flung on the rock and holding on: both hands over his head in the
			# cracks of it (reach_l and reach_r), his face against the stone,
			# and the sea dragging at him from below. The harder it pulls
			# ([member drive]) the longer he is drawn out.
			var t := _stance_t
			var pull := clampf(drive, 0.0, 1.0)
			p.body_y = -0.5 - 0.12 * pull + 0.02 * sin(t * 2.1)
			p.body_rot = Vector3(0.02 - 0.3 * pull, 0.0, 0.08 * sin(t * 1.4) * (0.4 + pull))
			p.spine = Vector3(-0.06 + 0.12 * pull, 0.04 * sin(t * 1.1), 0.0)
			p.head = Vector3(0.18 - 0.3 * pull, 0.35, 0.0)
			p.arm_l = Vector3(2.5 + 0.2 * pull, 0.0, -0.18)
			p.arm_r = Vector3(2.4 + 0.25 * pull, 0.0, 0.2)
			p.fore_l = 0.9 * (1.0 - 0.7 * pull)
			p.fore_r = 1.0 * (1.0 - 0.7 * pull)
			p.thigh_l = Vector3(0.75 * (1.0 - pull) + 0.1 * sin(t * 2.7), 0.0, -0.2)
			p.thigh_r = Vector3(0.35 * (1.0 - pull) + 0.1 * sin(t * 2.7 + 2.0), 0.0, 0.2)
			p.shin_l = -1.3 * (1.0 - 0.7 * pull)
			p.shin_r = -0.8 * (1.0 - 0.6 * pull)
			reach_weight = 1.0
		&"pray":
			# (Wide apart: his face is open to the sky between them.)
			var lifted := _in_sleeves(2.2, 0.35)
			p.arm_l = Vector3(lifted.x, 0.0, -0.95)
			p.arm_r = Vector3(lifted.x, 0.0, 0.95)
			p.fore_l = lifted.y
			p.fore_r = lifted.y
			p.spine = Vector3(0.12, 0.0, 0.0)
			p.head = Vector3(0.35, 0.0, 0.0)
		_:
			pass
	if blocking:
		p.shield_pos = Vector3(-0.1, 0.3, -0.5)
		p.shield_rot = Vector3(-0.08, 0.1, 0.0)
		p.arm_l = Vector3(0.7, 0.0, -0.05)
		p.fore_l = 1.2
		p.body_y -= 0.06
		p.spine.x -= 0.1
	return p


## Where the hands of one laid out lie, on his belly (the left, the right; in
## the space of his trunk).
const LAID_HANDS: Array[Vector3] = [Vector3(0.0, 0.10, -0.165), Vector3(0.0, 0.06, -0.19)]
## Where the stroke of a swimmer is, 0 to 1 (see [method _swim_pose]).
var stroke: float = 0.0
## How far under the surface the hips of one treading water hang (metres): his
## chin at the water, his eyes over it.
const TREADS_AT := 0.44


## In the sea, his feet where the figure stands level with the surface. He
## swims "with his hands spread wide" (Odyssey 5.374): both arms reach out,
## sweep the water apart and come in to his chest, and the legs drawn up kick
## it away behind him, his head held clear. The slower ([member drive], 0 to
## 1) the more upright he hangs, treading water.
func _swim_pose(p: Pose) -> void:
	var go := clampf(drive, 0.0, 1.0)
	var t := _stance_t
	var s := fposmod(stroke, 1.0)
	# The arms: out before him, swept aside, in under the chest, out again.
	var sweep := smoothstep(0.24, 0.56, s) * (1.0 - smoothstep(0.56, 0.7, s))
	var tuck := smoothstep(0.52, 0.72, s) * (1.0 - smoothstep(0.74, 0.96, s))
	# The legs: drawn up while the hands come in, then kicked straight.
	var drawn := smoothstep(0.5, 0.76, s) * (1.0 - smoothstep(0.78, 0.94, s))
	var kick := smoothstep(0.76, 0.88, s) * (1.0 - smoothstep(0.9, 1.0, s))
	var rise := smoothstep(0.35, 0.68, s) * (1.0 - smoothstep(0.7, 0.95, s))
	var tread := sin(t * 2.6)
	var tread_b := sin(t * 2.6 + PI)
	p.body_y = -_hip_height + lerpf(-TREADS_AT + 0.05 * tread, -0.24 + 0.05 * rise, go)
	p.body_rot = Vector3(lerpf(-0.22, -1.24 + 0.24 * rise, go), 0.0, 0.05 * sin(t * 1.1))
	p.spine = Vector3(lerpf(0.0, 0.12 + 0.14 * rise, go), 0.0, -0.04 * sin(t * 1.1))
	p.head = Vector3(lerpf(0.2, 0.86 - 0.18 * rise, go), 0.0, 0.0)
	var reach := 2.92 - 0.95 * sweep - 1.75 * tuck
	var wide := 0.08 + 1.1 * sweep - 0.05 * tuck
	var bent := 0.12 + 0.35 * sweep + 1.95 * tuck
	p.arm_l = Vector3(lerpf(1.05 + 0.2 * tread, reach, go), 0.0, -lerpf(0.75 + 0.25 * tread, wide, go))
	p.arm_r = Vector3(lerpf(1.05 + 0.2 * tread, reach, go), 0.0, lerpf(0.75 + 0.25 * tread, wide, go))
	p.fore_l = lerpf(0.7, bent, go)
	p.fore_r = lerpf(0.7, bent, go)
	var up := 1.0 * drawn - 0.12 * kick
	p.thigh_l = Vector3(lerpf(0.65 + 0.4 * tread, up, go), 0.0, -lerpf(0.3, 0.06 + 0.62 * drawn + 0.4 * kick, go))
	p.thigh_r = Vector3(lerpf(0.65 + 0.4 * tread_b, up, go), 0.0, lerpf(0.3, 0.06 + 0.62 * drawn + 0.4 * kick, go))
	p.shin_l = lerpf(-1.0 - 0.5 * tread_b, -0.1 - 1.9 * drawn, go)
	p.shin_r = lerpf(-1.0 - 0.5 * tread, -0.1 - 1.9 * drawn, go)


## From the seat to the hip joints of one who sits on it (metres).
const SEAT_FLESH := 0.1


## Puts his hips on a seat [member seat_top] high and both feet on the floor
## before it, the lower legs as far forward of upright as [param forth_l] and
## [param forth_r] (radians).
func _on_seat(p: Pose, forth_l: float, forth_r: float) -> void:
	var size := global_basis.get_scale().y if is_inside_tree() else scale.y
	var hips := seat_top / maxf(size, 0.01) + SEAT_FLESH
	p.body_y = hips - _hip_height
	# The knees as high as his own lower legs hold them.
	var knees := _hip_height + _thigh_l.position.y + _shin_l.position.y
	var lift := acos(clampf((hips + _thigh_l.position.y - knees) / _shin_l.position.length(), -0.5, 0.9))
	p.thigh_l = Vector3(lift, 0.0, -0.16)
	p.thigh_r = Vector3(lift, 0.0, 0.16)
	p.shin_l = forth_l - lift
	p.shin_r = forth_r - lift


func _apply_locomotion(p: Pose, delta: float) -> void:
	var static_pose := stance in [&"sit", &"seated", &"wash", &"kneel", &"lie", &"sprawled", &"curled", &"dying", &"hide", &"stifled", &"perch",
		&"beseech", &"grieve", &"borne", &"laid", &"trailed", &"drift", &"drink", &"cling", &"grope",
		&"swim", &"straddle", &"hang"]
	if static_pose:
		return
	var amp := clampf(speed / 4.6, 0.0, 1.0)
	if speed > 0.15:
		_phase += delta * (3.0 + speed * 1.45)
	var crouch := 1.0 if crouching else 0.0
	if crouch > 0.0:
		p.body_y -= 0.26
		p.thigh_l.x += 0.9
		p.thigh_r.x += 0.9
		p.shin_l -= 1.5
		p.shin_r -= 1.5
		p.spine.x -= 0.38
		p.head.x += 0.32
		amp = clampf(speed / 2.4, 0.0, 1.0) * 0.5
	var s := sin(_phase)
	var c := cos(_phase)
	var swing := 0.2 + 0.62 * amp
	if speed <= 0.15:
		swing = 0.0
	# Ahead or back, the legs swing fore and aft; to the side, they swing out
	# and in, one after the other, as a man steps sideways facing his enemy.
	var ahead := stride.y
	var aside := stride.x
	p.thigh_l.x += s * swing * ahead
	p.thigh_r.x -= s * swing * ahead
	p.thigh_l.z += s * swing * aside * 0.55
	p.thigh_r.z += s * swing * aside * 0.55
	p.shin_l -= (0.12 + 1.0 * maxf(0.0, c)) * swing * (0.55 + 0.45 * absf(ahead))
	p.shin_r -= (0.12 + 1.0 * maxf(0.0, -c)) * swing * (0.55 + 0.45 * absf(ahead))
	p.body_y -= 0.035 * swing * absf(s)
	# The hips swing with the leading leg and the shoulders against them;
	# the weight rolls over onto each foot in turn; the head stays level.
	p.body_rot.y += 0.08 * swing * s * absf(ahead)
	p.spine.y -= 0.15 * swing * s * absf(ahead)
	# Giving ground, he leans back a little over his heels.
	p.spine.x += 0.06 * amp * maxf(-ahead, 0.0)
	p.body_rot.z += 0.03 * swing * s
	p.head.y += 0.07 * swing * s
	p.head.z -= 0.025 * swing * s
	p.spine.x -= 0.12 * amp
	if stance == &"idle" or stance == &"cheer":
		p.arm_l.x -= s * swing * 0.7
		p.arm_r.x += s * swing * 0.7
		p.fore_l += 0.3 * amp
		p.fore_r += 0.3 * amp
	elif not blocking and _attack_t < 0.0:
		# Arms that carry spear and shield still swing a little as he walks.
		p.arm_l.x -= s * swing * 0.22
		p.arm_r.x += s * swing * 0.18
	var now := Game.clock
	# Breathing: the chest rises and the shoulders with it.
	var breath := sin(now * 1.6 + _seed)
	p.spine.x += 0.014 * breath
	p.arm_l.z -= 0.012 * breath
	p.arm_r.z += 0.012 * breath
	p.head.x -= 0.008 * breath
	if speed <= 0.15 and stance in [&"idle", &"sentry", &"guard", &"cheer"]:
		# Standing at ease, the weight on one leg: the hip dropped on the free
		# side, its knee loose, the shoulders tilted against the hips; every
		# so often he shifts onto the other leg.
		var w := smoothstep(-0.35, 0.35, sin(now * 0.12 + _seed * 3.0)) * 2.0 - 1.0
		p.body_rot.z += 0.05 * w
		p.spine.z -= 0.065 * w
		p.head.z += 0.025 * w
		var free_l := maxf(w, 0.0)
		var free_r := maxf(-w, 0.0)
		p.thigh_l.x += 0.14 * free_l
		p.shin_l -= 0.32 * free_l
		p.thigh_r.x += 0.14 * free_r
		p.shin_r -= 0.32 * free_r
		p.thigh_l.z -= 0.05 * w
		p.thigh_r.z -= 0.05 * w
		if stance == &"idle":
			# Empty arms hang a little bent, not straight as poles.
			p.fore_l += 0.2
			p.fore_r += 0.2
			p.arm_l.z -= 0.04
			p.arm_r.z += 0.04
	if speed <= 0.15:
		# Standing: the weight drifts from foot to foot, the gaze wanders.
		p.body_rot.z += 0.014 * sin(now * 0.55 + _seed)
		p.spine.z -= 0.01 * sin(now * 0.55 + _seed)
		p.head.y += 0.06 * sin(now * 0.21 + _seed * 3.0)
		p.head.x += 0.025 * sin(now * 0.33 + _seed)


func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _apply_attack(p: Pose, delta: float) -> void:
	_attack_t += delta
	var tw := _attack_times.x
	var ts := _attack_times.y
	var tr := _attack_times.z
	if _attack_t >= tw + ts + tr:
		_attack_t = -1.0
		return
	# Wind-up and strike poses for the weapon arm and trunk (see [constant BLOWS]).
	var b: Array = BLOWS.get(_attack_kind, BLOWS[&"thrust"])
	var wind_arm: Vector3 = b[0]
	var wind_fore: float = b[1]
	var wind_pitch: float = b[2]
	var hit_arm: Vector3 = b[3]
	var hit_fore: float = b[4]
	var hit_pitch: float = b[5]
	var twist_from: float = b[6]
	var twist_to: float = b[7]
	var lean_to: float = b[8]
	var arm := p.arm_r
	var fore := p.fore_r
	var pitch := p.weapon_pitch
	var twist := 0.0
	var lean := 0.0
	if _attack_t < tw:
		var k := _ease(_attack_t / tw)
		arm = p.arm_r.lerp(wind_arm, k)
		fore = lerpf(p.fore_r, wind_fore, k)
		pitch = lerpf(p.weapon_pitch, wind_pitch, k)
		twist = twist_from * k
		lean = 0.06 * k
	elif _attack_t < tw + ts:
		var k := (_attack_t - tw) / ts
		arm = wind_arm.lerp(hit_arm, k)
		fore = lerpf(wind_fore, hit_fore, k)
		pitch = lerpf(wind_pitch, hit_pitch, k)
		twist = lerpf(twist_from, twist_to, k)
		lean = lerpf(0.06, lean_to, k)
	else:
		var k := _ease((_attack_t - tw - ts) / tr)
		arm = hit_arm.lerp(p.arm_r, k)
		fore = lerpf(hit_fore, p.fore_r, k)
		pitch = lerpf(hit_pitch, p.weapon_pitch, k)
		twist = twist_to * (1.0 - k)
		lean = lean_to * (1.0 - k)
	p.arm_r = arm
	p.fore_r = fore
	p.weapon_pitch = pitch
	p.spine.y += twist
	p.spine.x += lean
	# The weapon arm is driven exactly; only the rest of the body is smoothed.
	_cur.arm_r = arm
	_cur.fore_r = fore
	_cur.weapon_pitch = pitch


## One step of a fall (see [member _tilt]). The knees go first and drop
## the hips; the body, a rod about its lower end, gains speed as it tips
## (angular acceleration 3g sin(tilt) / 2L); it strikes the ground, bounces
## once or twice with the shock thrown through the limbs and head, and lies
## along the slope of the ground it fell on.
func _fall_step(p: Pose, delta: float) -> void:
	_fall_sim(delta)
	_fall_pose(p)


## Knocked down: he falls as the dying do, lies, draws his knees under him
## and gets to his feet, into [param p] (his own stance to begin with).
## False once he stands.
func _down_step(p: Pose, delta: float) -> bool:
	_down_t += delta
	if _down_t < _down_for:
		_fall_step(p, delta)
		if _fallen:
			# He is alive: he shifts, and gets an elbow under him.
			var s := sin(_down_t * 5.0 + _death_seed)
			p.head.x += 0.25 + 0.08 * s
			p.thigh_l.x += 0.25 + 0.15 * s
			p.shin_l -= 0.4 + 0.15 * s
		return true
	var k := (_down_t - _down_for) / maxf(_rise_for, 0.05)
	if k >= 1.0:
		stand_up()
		return false
	# Up: the body tips back over his feet as the knees fold under it, then
	# the legs straighten and his own stance takes over.
	_tilt = _rest_tilt * (1.0 - _ease(minf(k / 0.7, 1.0)))
	_crumple = sin(minf(k / 0.95, 1.0) * PI) * 0.95
	if _rise_pose == null:
		_rise_pose = Pose.new()
	_rise_pose.reset()
	_fall_pose(_rise_pose)
	# A hand on the ground to push up from.
	_rise_pose.arm_l = _rise_pose.arm_l.lerp(Vector3(0.9, 0.0, -0.3), sin(k * PI))
	var stood := smoothstep(0.5, 1.0, k)
	_fall_shift *= 1.0 - stood
	_rise_pose.blend(p, stood)
	p.blend(_rise_pose, 1.0)
	return true


## Knocks him off his feet, falling the way of [param push] (world, m/s): he
## lies [param lie] seconds and takes [param rise] to stand again.
func knock_down(push: Vector3, lie: float, rise: float) -> void:
	if _dying or _taken_t >= 0.0:
		return
	_death_seed = randf() * TAU
	_attack_t = -1.0
	_flinch = 0.0
	blocking = false
	_start_fall(false, push)
	_down_t = 0.0
	_down_for = lie
	_rise_for = rise


## Puts him back on his feet at once.
func stand_up() -> void:
	_down_t = -1.0
	_fall_shift = Vector3.ZERO
	_body.position.x = 0.0
	_body.position.z = 0.0


func _fall_sim(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_death_t = minf(_death_t + dt, 10.0)
	_crumple = minf(_crumple + dt / 0.32, 1.0)
	var c := _crumple * _crumple * (3.0 - 2.0 * _crumple)
	if not _fallen:
		var length := 0.95 - 0.3 * c
		_tilt_v += 3.0 * 9.8 / (2.0 * length) * sin(maxf(_tilt, 0.04)) * dt
		_tilt += _tilt_v * dt
		if _tilt >= _rest_tilt:
			_tilt = _rest_tilt
			if _tilt_v > 1.3 and _bounces < 2:
				_tilt_v = -_tilt_v * 0.22
				_bounces += 1
				var hard := 1.0 / float(_bounces)
				_vel.head += Vector3(randf_range(-4.0, 4.0), randf_range(-5.0, 5.0), 0.0) * hard
				_vel.spine += Vector3(randf_range(-2.5, 2.5), randf_range(-1.5, 1.5), 0.0) * hard
				_vel.arm_l += Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-4.0, 4.0)) * hard
				_vel.arm_r += Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-4.0, 4.0)) * hard
				_vel.thigh_l += Vector3(randf_range(-3.0, 3.0), 0.0, 0.0) * hard
				_vel.thigh_r += Vector3(randf_range(-3.0, 3.0), 0.0, 0.0) * hard
			else:
				_tilt_v = 0.0
				_fallen = true
	else:
		_still_t += dt


## The body as far fallen as [member _tilt] and [member _crumple] say.
func _fall_pose(p: Pose) -> void:
	var c := _crumple * _crumple * (3.0 - 2.0 * _crumple)
	var s := sin(_tilt)
	var lying := smoothstep(0.8, 1.4, _tilt)
	var tip := Basis(_fall_axis, _tilt)
	var twist := Basis(Vector3.UP, sin(_death_seed) * 0.35 * lying)
	# The hips: up from the pivot (the feet, the knees as they give) along the
	# tilted body; on the ground the body's own thickness keeps them up.
	var pivot := _fall_dir * (0.2 * c)
	var hips := pivot + tip * Vector3(0.0, _hip_height - 0.36 * c, 0.0) + Vector3(0.0, 0.12 * s, 0.0)
	p.body_rot = (twist * tip).get_euler()
	p.body_y = hips.y - _hip_height
	_fall_shift = Vector3(hips.x, 0.0, hips.z)
	# Legs: folded as the knees go (more when he falls forward onto them),
	# straightening out once he lies.
	var ahead := maxf(-_fall_dir.z, 0.0)
	var fold_t := c * (0.55 + 0.45 * ahead)
	var fold_s := -c * (0.9 + 0.7 * ahead)
	p.thigh_l = Vector3(lerpf(fold_t * 1.1, 0.35 + 0.2 * sin(_death_seed), lying), 0.0, -0.1 * lying)
	p.thigh_r = Vector3(lerpf(fold_t * 0.85, 0.15 + 0.3 * absf(cos(_death_seed)), lying), 0.0, 0.16 * lying)
	p.shin_l = lerpf(fold_s, -0.5 - 0.4 * absf(sin(_death_seed * 1.3)), lying)
	p.shin_r = lerpf(fold_s * 0.9, -0.25, lying)
	# Trunk and head: a man falling curls a little; lying, the head rolls aside.
	p.spine = Vector3(-0.12 * ahead * s, sin(_death_seed * 2.3) * 0.3 * lying, 0.0)
	p.head = Vector3((0.15 - 0.3 * ahead) * lying, sin(_death_seed * 3.1) * 0.7 * lying, 0.0)
	# Arms: thrown out to catch the fall forward, flung up going backward;
	# slack on the ground.
	var falling := s * (1.0 - lying)
	p.arm_l = Vector3(lerpf(0.4 + 1.0 * ahead * falling, 0.3 + sin(_death_seed * 1.3) * 0.6, lying), 0.0,
		lerpf(-0.2 - 0.8 * (1.0 - ahead) * falling, -0.9, lying))
	p.arm_r = Vector3(lerpf(0.4 + 1.0 * ahead * falling, 0.3 + cos(_death_seed * 2.1) * 0.6, lying), 0.0,
		lerpf(0.2 + 0.8 * (1.0 - ahead) * falling, 1.0, lying))
	p.fore_l = lerpf(0.5, 0.6, lying)
	p.fore_r = lerpf(0.5, 0.35, lying)
	p.weapon_pitch = 0.3
	p.shield_pos = Vector3(-0.42, 0.05, -0.1)
	p.shield_rot = Vector3(-1.0 * lying, 0.6, 0.0)


## Brings him at once into the stance he is taking up, for a camera that is
## to be set by where his head comes to rest (see [method Mission._frame_speaker]).
func settle() -> void:
	if _dying or _taken_t >= 0.0 or _down_t >= 0.0:
		return
	var waited := deed_waits
	deed_waits = true
	for i in 24:
		var was := _head.global_position
		_process(0.1)
		if i > 4 and _head.global_position.distance_squared_to(was) < 1e-6:
			break
	deed_waits = waited


func _process(delta: float) -> void:
	if not profiling:
		_animate(delta)
		if _mh != "" and _skipped == 0.0:
			_sync_bones()
			if _skirts != null:
				_swing(delta)
			_sway_hair(delta)
		return
	var t0 := Time.get_ticks_usec()
	_animate(delta)
	if _mh != "" and _skipped == 0.0:
		_sync_bones()
		if _skirts != null:
			_swing(delta)
		_sway_hair(delta)
	prof["figures"] += Time.get_ticks_usec() - t0


func _animate(delta: float) -> void:
	# Distant figures animate on alternate frames (on a phone, those in the
	# middle distance too), taking the time they skipped when they do. On a
	# phone only figures near the eye cast shadows.
	_frame += 1
	var cam := get_viewport().get_camera_3d()
	if cam != null and not _dying:
		var d2 := cam.global_position.distance_squared_to(global_position)
		if Game.lite and (d2 < SHADOW_NEAR * SHADOW_NEAR) != _shadows_on:
			_cast_shadows(not _shadows_on)
		var far := 28.0 if Game.lite else 70.0
		var every := 3 if d2 > far * far else (2 if Game.lite and d2 > MIDDLE * MIDDLE else 1)
		if every > 1 and (_frame + _lod_slot) % every != 0:
			_skipped += delta
			return
	delta += _skipped
	_skipped = 0.0
	if stance == &"tie":
		row_phase += delta * 3.4
	_stance_t += delta
	var target := _stance_pose()
	if _taken_t >= 0.0:
		_taken_t += delta
		_taken_pose(target)
		_cur.blend(target, 1.0 - exp(-20.0 * delta))
		_apply(_cur)
		_apply_reach()
		_taken_face(delta)
		if _taken_t >= Takedown.seconds(_taken_kind) + 0.5:
			# He lies as he was laid: dead, and drawn no more.
			_cur.blend(target, 1.0)
			_apply(_cur)
			_dying = true
			_set_lids(not look.get("blind", false))
			_shut_mouth()
			set_process(false)
		return
	if _dying:
		_set_lids(not look.get("blind", false))
		_shut_mouth()
		if _rag_wanted:
			_rag_wanted = false
			_rag = _make_ragdoll()
		if _rag != null and is_instance_valid(_rag):
			# Counted a frame at a time, as the physics steps are: a stall
			# while something loads is not seconds of falling.
			if _rag.settled(minf(delta, RAG_FRAME_MAX)):
				if _rag.afloat() and River.here != null:
					# Still in his last pose, he goes on down the river.
					River.here.bear(self)
				_rag = null
				set_process(false)
			else:
				_rag.pose()
			return
		_fall_step(target, delta)
		if _fall_instant:
			_cur.blend(target, 1.0)
		else:
			# Limbs flop after the body on loose springs; the body itself is
			# exactly where the fall has put it.
			_cur.spring(target, _vel, 15.0, 0.42, minf(delta, 0.05))
			_cur.body_rot = target.body_rot
			_cur.body_y = target.body_y
		_apply(_cur)
		_body.position.x = _fall_shift.x
		_body.position.z = _fall_shift.z
		if _fall_instant or _still_t > 1.4:
			set_process(false)
		return
	if _down_t >= 0.0:
		if _down_step(target, delta):
			_cur.spring(target, _vel, 17.0, 0.5, minf(delta, 0.05))
			_cur.body_rot = target.body_rot
			_cur.body_y = target.body_y
			_apply(_cur)
			_body.position.x = _fall_shift.x
			_body.position.z = _fall_shift.z
			_last_gp = Vector3.INF
			_face_life(delta)
			return
	_run_deed(target, delta)
	if reach_l == null and reach_r == null:
		# Nothing to hold any more: his own pose takes the arms back.
		reach_weight = move_toward(reach_weight, 0.0, delta * 3.0)
	_apply_locomotion(target, delta)
	_apply_inertia(target, delta)
	_feel_air(delta)
	_apply_talk(target, delta)
	if _flinch > 0.0:
		_flinch = maxf(_flinch - delta * 3.2, 0.0)
		match _flinch_zone:
			&"head":
				# The head snaps back and the chest after it.
				target.head.x += 0.75 * _flinch
				target.spine.x += 0.3 * _flinch
			&"legs":
				# The struck leg gives; he goes down over it.
				target.body_y -= 0.14 * _flinch
				target.thigh_l.x += 0.75 * _flinch
				target.shin_l -= 1.1 * _flinch
				target.thigh_r.x += 0.35 * _flinch
				target.shin_r -= 0.75 * _flinch
				target.spine.x -= 0.25 * _flinch
			&"body":
				# Struck in the belly he folds over it, arms drawn in.
				target.spine.x -= 0.4 * _flinch
				target.head.x += 0.1 * _flinch
				target.body_y -= 0.06 * _flinch
				target.arm_l.x += 0.4 * _flinch
				target.fore_l += 0.6 * _flinch
				target.thigh_r.x -= 0.3 * _flinch
			_:
				target.spine.x += 0.35 * _flinch
				target.head.x += 0.25 * _flinch
				target.body_y -= 0.04 * _flinch
		# Knocked round by a blow from the side.
		target.spine.y += 0.45 * _flinch_twist * _flinch
		target.head.y += 0.3 * _flinch_twist * _flinch
		target.spine.z -= 0.12 * _flinch_twist * _flinch
	if bow != null:
		bow.pose(target)
	var rate := 22.0 if blocking else 13.0
	# Joints with weight: a little past and back, never a glide.
	_cur.spring(target, _vel, rate * 1.15, 0.72, minf(delta, 0.05))
	if _attack_t >= 0.0:
		_apply_attack(target, delta)
	_apply(_cur)
	if deed != &"":
		_place_hands()
	elif _small != null:
		_carry_small(delta)
	if bow != null and deed == &"":
		bow.reach()
	_apply_reach()
	if profiling:
		var t1 := Time.get_ticks_usec()
		_face_life(delta)
		prof["faces"] += Time.get_ticks_usec() - t1
	else:
		_face_life(delta)


## The body answers its own motion: it leans forward to get going and back
## to stop, into a turn as a runner does (the lean whose tangent is speed
## times turning rate over g), and the arms hang back a little from a start.
func _apply_inertia(p: Pose, delta: float) -> void:
	var gp := global_position
	var yaw := global_rotation.y
	if _last_gp == Vector3.INF or delta <= 0.0:
		_last_gp = gp
		_last_yaw = yaw
		return
	var v := (gp - _last_gp) / delta
	_last_gp = gp
	var turn := wrapf(yaw - _last_yaw, -PI, PI) / delta
	_last_yaw = yaw
	if v.length() > 15.0 or absf(turn) > 12.0:
		# Put somewhere by a script, not moved there.
		_gv = Vector3.ZERO
		return
	_gacc = _gacc.lerp((v - _gv) / delta, 1.0 - exp(-6.0 * delta))
	_gv = v
	_yaw_rate = lerpf(_yaw_rate, turn, 1.0 - exp(-6.0 * delta))
	var local := global_basis.orthonormalized().inverse() * _gacc
	var ahead := -local.z
	p.spine.x -= clampf(ahead * 0.02, -0.14, 0.14)
	p.arm_l.x -= clampf(ahead * 0.015, -0.12, 0.12)
	p.arm_r.x -= clampf(ahead * 0.015, -0.12, 0.12)
	var flat := Vector2(v.x, v.z).length()
	p.body_rot.z += clampf(atan(flat * _yaw_rate / 9.8), -0.16, 0.16)


## Faster than this (m/s) a man carries his shield, and does not let it hang.
const EASE_SPEED := 0.6


## Arms at rest while people speak: the shield let down at his side and the
## spear stood upright, clear of his face and of whoever he faces.
func _apply_ease(p: Pose, k: float) -> void:
	if slung and has_shield():
		p.shield_pos = SLUNG_AT
		p.shield_rot = Vector3(0.12, PI, 0.0)
		p.arm_l = Vector3(0.04, 0.0, -0.16)
		p.fore_l = 0.22
	if k <= 0.0 or not stance in [&"idle", &"guard"] or blocking or _attack_t >= 0.0 or speed > EASE_SPEED:
		return
	if has_shield() and not slung:
		p.shield_pos = p.shield_pos.lerp(Vector3(-0.38, -0.3, 0.04), k)
		p.shield_rot = p.shield_rot.lerp(Vector3(0.0, 1.45, 0.0), k)
		p.arm_l = p.arm_l.lerp(Vector3(0.02, 0.0, -0.26), k)
		p.fore_l = lerpf(p.fore_l, 0.3, k)
	if weapon_kind in POLES:
		p.arm_r = p.arm_r.lerp(Vector3(0.3, 0.0, 0.42), k)
		p.fore_r = lerpf(p.fore_r, 0.78, k)
		p.weapon_pitch = lerpf(p.weapon_pitch, PI * 0.5 - 0.04, k)


## The highest an upper arm goes in draped cloth (radians from hanging) before
## the sleeve is dragged off the shoulder.
const SLEEVE_LIFT := 1.3


## An arm raised [param arm] and bent [param fore] at the elbow, as one in a
## sleeve raises it: the elbow no higher than the cloth lets it, and the hand
## brought up by the elbow's bend instead.
func _in_sleeves(arm: float, fore: float) -> Vector2:
	if _cloth == null or arm <= SLEEVE_LIFT:
		return Vector2(arm, fore)
	return Vector2(SLEEVE_LIFT, minf(fore + (arm - SLEEVE_LIFT) * 0.85, 1.9))


## Acting a line: his hands and his body say it with him, by its mood (see
## [Gesture]), and he nods on the stresses. A man with a weapon in his right
## hand speaks with it held lower, or with the left; one holding a child or
## an oar keeps his hands where they are. Whoever listens near by nods now
## and then and shifts his weight.
func _apply_talk(p: Pose, delta: float) -> void:
	var now := Game.clock
	var talking := now < _talk_until and not _dying
	if talking and _talk_k <= 0.0:
		_talk_from = now
	_talk_k = move_toward(_talk_k, 1.0 if talking else 0.0, delta * 2.2)
	var hearing := not talking and speaker != null and speaker != self and is_instance_valid(speaker) \
		and now < speaker._talk_until and _attack_t < 0.0 and speed < 0.3 \
		and speaker.global_position.distance_to(global_position) < 7.0 * maxf(speaker.scale.x, 1.0)
	_hear_k = move_toward(_hear_k, 1.0 if hearing else 0.0, delta * 1.5)
	_apply_ease(p, 1.0 if at_ease else maxf(_talk_k, _hear_k))
	if _hear_k > 0.0 and is_standing():
		p.head.x -= Gesture.nod(_seed, now) * _hear_k
		p.spine.z += 0.035 * sin(now * 0.5 + _seed) * _hear_k
		p.body_rot.y += 0.05 * sin(now * 0.31 + _seed * 2.0) * _hear_k
	if _talk_k <= 0.0:
		return
	var level := Sfx.voice_level() if speaker == self and _speaker_voiced else 0.5 + 0.5 * sin(now * 4.0 + _seed)
	var k := _talk_k
	# The head goes with the stresses of the voice, as the brows do.
	p.head.x -= (0.02 + 0.05 * level + 0.07 * _flash) * k
	if not stance in [&"idle", &"sit", &"seated", &"wash", &"kneel", &"pray", &"cheer", &"sentry", &"guard"] or blocking or _attack_t >= 0.0:
		p.spine.x -= 0.05 * k
		p.head.y += 0.06 * sin(now * 0.7 + _seed) * k
		return
	var g := Gesture.at(_shown, _seed, now - _talk_from)
	var a: Array = Gesture.MADE[g["was"]]
	var b: Array = Gesture.MADE[g["now"]]
	var t: float = g["k"]
	# The hands beat time with the voice.
	var beat := 0.16 * level
	if stance == &"pray":
		# They are held up to the gods, and shake with the words.
		k *= 0.18
	var armed := _weapon != null and _weapon.visible and _weapon.mesh != null
	# (A spear stood on its butt is leaned on, not waved about.)
	var right := k * ((0.12 if weapon_kind in POLES else 0.4) if armed else 1.0) * (0.0 if reach_r != null else 1.0)
	var left := k * (0.25 if has_shield() else 1.0) * (0.0 if reach_l != null else 1.0)
	var arm_r := (a[0] as Vector3).lerp(b[0], t)
	var fore_r := lerpf(a[1], b[1], t)
	var arm_l := (a[2] as Vector3).lerp(b[2], t)
	var fore_l := lerpf(a[3], b[3], t)
	if armed and not has_shield():
		# The free hand speaks instead of the one that holds the weapon.
		var held := arm_l
		arm_l = Vector3(arm_r.x, arm_r.y, -arm_r.z)
		arm_r = Vector3(held.x, held.y, -held.z)
		var bent := fore_l
		fore_l = fore_r
		fore_r = bent
	var sleeve := _in_sleeves(arm_r.x, fore_r)
	arm_r.x = sleeve.x
	fore_r = sleeve.y
	p.arm_r = p.arm_r.lerp(arm_r + Vector3(beat * 0.5, 0.0, 0.0), right)
	p.fore_r = lerpf(p.fore_r, fore_r + beat, right)
	p.arm_l = p.arm_l.lerp(arm_l + Vector3(beat * 0.4, 0.0, 0.0), left)
	p.fore_l = lerpf(p.fore_l, fore_l + beat * 0.7, left)
	p.spine += (a[4] as Vector3).lerp(b[4], t) * k
	p.head += (a[5] as Vector3).lerp(b[5], t) * k
	if stance == &"sit" or stance == &"seated":
		# He looks up to speak.
		p.head.x = lerpf(p.head.x, maxf(p.head.x, -0.18), k)
	if stance != &"pray":
		var past := lerpf(1.0 if g["was"] == &"raise" else 0.0, 1.0 if g["now"] == &"raise" else 0.0, t)
		if reach_r == null:
			p.arm_r.x = lerpf(p.arm_r.x, Gesture.under_chin(p.arm_r.x, p.fore_r, -p.head.x, past), k)
		if reach_l == null:
			p.arm_l.x = lerpf(p.arm_l.x, Gesture.under_chin(p.arm_l.x, p.fore_l, -p.head.x), k)
	if not stance in [&"sit", &"seated", &"wash", &"kneel"]:
		var turn := lerpf(a[6], b[6], t) * k
		p.body_rot.y += turn
		# His feet stay where they are: the turn is taken up at the hips.
		p.thigh_l.y -= turn
		p.thigh_r.y -= turn


## Sets the jaw and lips of a speaking face and its expression (see
## figure.gdshader), and the inside of the mouth behind the lips, opened as
## far as they part.
func _shape_mouth() -> void:
	if _mh != "":
		_shape_mh_face()
		return
	if _jaw_mesh != _head_mesh.mesh:
		_shut_mouth()
	if _jaw_mats.is_empty():
		_jaw_mesh = _head_mesh.mesh
		var base := FigureMesh.mouth_base(look)
		var marks := FigureMesh.face_marks(look)
		for i in _head_mesh.mesh.get_surface_count():
			var m := _head_mesh.mesh.surface_get_material(i) as ShaderMaterial
			if m == null or m.shader == null or m.shader.code.find("jaw_open") < 0:
				_jaw_mats.append(null)
				continue
			var own := m.duplicate() as ShaderMaterial
			own.set_shader_parameter("mouth_at", base)
			for mark: String in marks:
				own.set_shader_parameter(mark, marks[mark])
			_head_mesh.set_surface_override_material(i, own)
			_jaw_mats.append(own)
	# Only what has changed enough to see is sent: each send re-uploads the
	# material, which a browser on a phone feels.
	var moved := _changed(0, _jaw) or _changed(1, _jaw_wide) or _changed(7, _gaze.x) or _changed(8, _gaze.y)
	for i in FaceExpression.SCULPTED:
		moved = moved or _changed(2 + i, _face[i])
	if moved:
		_sent[0] = _jaw
		_sent[1] = _jaw_wide
		for i in FaceExpression.SCULPTED:
			_sent[2 + i] = _face[i]
		_sent[7] = _gaze.x
		_sent[8] = _gaze.y
		for m in _jaw_mats:
			if m != null:
				m.set_shader_parameter("jaw_open", _jaw)
				m.set_shader_parameter("jaw_wide", _jaw_wide)
				m.set_shader_parameter("brow_raise", _face[FaceExpression.BROW_RAISE])
				m.set_shader_parameter("brow_inner", _face[FaceExpression.BROW_INNER])
				m.set_shader_parameter("brow_knit", _face[FaceExpression.BROW_KNIT])
				m.set_shader_parameter("smile", _face[FaceExpression.SMILE])
				m.set_shader_parameter("lid_open", _face[FaceExpression.LID])
				m.set_shader_parameter("gaze", _gaze)
	# The lips part by about 10 mm at a full opening (JAW_SWING in the shader);
	# the dark of the mouth and the teeth fill the gap.
	var gap := 0.0097 * _jaw
	_mouth.visible = _jaw > 0.02
	# Turned down, the corners close in: the dark of the mouth narrows with them.
	var narrow := 1.0 + 0.35 * minf(_face[FaceExpression.SMILE], 0.0)
	_mouth.scale = Vector3((1.0 + 0.4 * (_jaw_wide - 0.5)) * narrow, (gap + 0.0015) / 0.015, 1.0)
	_mouth.position = _mouth_rest + Vector3(0.0, -gap * 0.5, 0.0)


## Where he is seen from: the camera the picture is taken with, or the
## player's eye when there is none.
func _seen_from() -> Camera3D:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam if cam != null else watched as Camera3D


## True when his face is near enough the eye to be read (nearer on a phone).
## A long lens in a cutscene brings a face nearer.
func _face_seen() -> bool:
	if watched == null or not is_instance_valid(watched) or not is_inside_tree():
		return true
	var cam := _seen_from()
	var near := (FACE_NEAR_LITE if Game.lite else FACE_NEAR) * maxf(global_basis.get_scale().x, 1.0)
	var eye: Node3D = cam if cam != null else watched
	if cam != null and cam.fov < 60.0:
		near *= minf(tan(deg_to_rad(30.0)) / tan(deg_to_rad(cam.fov * 0.5)), 2.5)
	return _head.global_position.distance_squared_to(eye.global_position) < near * near


## What his face does (see [FaceExpression] and [FaceActing]). Speaking, he
## wears each phrase's own feeling within the line's, with a brow flash on
## the stresses, his lips closing between words and a blink at the pauses;
## he looks at whom he speaks to and away as he thinks, as his mood has it.
## Listening, he takes in what he hears a moment after it is said and
## answers it with his own face. When the line is out the feeling stays on
## him a while. Struck, he shows pain; fighting, his face sets hard.
## [param level] is how far the voice opens the mouth now (0-1).
func _feel(delta: float, talking: bool, level: float) -> void:
	var now := Game.clock
	var want := _want
	var listening := speaker != null and speaker != self and is_instance_valid(speaker) and now < speaker._talk_until \
		and speaker.global_position.distance_to(global_position) < 9.0 * maxf(speaker.scale.x, 1.0)
	var shaking := &"neutral"
	if talking:
		FaceExpression.copy_into(want, FaceExpression.face_of(mood))
		var weight := 1.0
		var at := FaceActing.phrase_at(_line, now - _line_from)
		if at >= 0:
			if at != _phrase:
				# A new phrase: his eyes come back to the other's.
				_phrase = at
				_gaze_in = 0.0 if at > 0 else _gaze_in
			_shown = _line[at]["mood"]
			weight = FaceActing.swell(_line[at], now - _line_from)
			FaceExpression.mix_into(want, FaceExpression.face_of(_shown), 0.65)
		else:
			_shown = mood
		_scale_face(want, weight * float(Data.tune("faces.strength", 1.15)))
		shaking = _shown
		# A stress: the voice jumping up after a dip.
		if level > 0.6 and _voice_dipped:
			_flash = 1.0
			_voice_dipped = false
		elif level < 0.3:
			_voice_dipped = true
		# A pause between phrases: blink, once, if not just blinked; a breath
		# drawn in through the nose, or the lips pressed on what comes next.
		var was_quiet := _quiet_t
		_quiet_t = _quiet_t + delta if level < 0.06 else 0.0
		if was_quiet < 0.2 and _quiet_t >= 0.2 and _blink_in > 0.5:
			_blink_in = 0.0
		var rest := smoothstep(0.1, 0.3, _quiet_t)
		want[FaceExpression.FLARE] += 0.4 * rest
		want[FaceExpression.PRESS] += 0.3 * rest + 0.15 * (1.0 - smoothstep(0.0, 0.1, level))
	else:
		_quiet_t = 0.0
		FaceExpression.copy_into(want, FaceExpression.face_of(&"neutral"))
		if now < _talk_until + AFTERGLOW and mood != &"neutral":
			# Said, but not over: the feeling goes slowly out of the face.
			FaceExpression.mix_into(want, FaceExpression.face_of(_shown), 0.6 * (1.0 - smoothstep(0.4, AFTERGLOW, now - _talk_until)))
			want[FaceExpression.PRESS] += 0.25 * (1.0 - smoothstep(0.2, AFTERGLOW, now - _talk_until))
			shaking = _shown
		elif mood != &"neutral" and now > _talk_until + AFTERGLOW:
			mood = &"neutral"
			_shown = &"neutral"
		if listening:
			if speaker._shown != _heard_now:
				_heard_now = speaker._shown
				_heard_in = 0.3 + 0.35 * fposmod(_seed * 7.0, 1.0)
			_heard_in -= delta
			if _heard_in <= 0.0:
				if _heard != _heard_now and _blink_in > 0.5:
					# It goes home: a blink, and then the face changes.
					_blink_in = 0.0
				_heard = _heard_now
			var answer: Array = FaceActing.ANSWERS.get(_heard, FaceActing.ANSWERS[&"neutral"])
			FaceExpression.mix_into(want, FaceExpression.face_of(answer[0]), answer[1])
			want[FaceExpression.BROW_RAISE] += 0.08
			shaking = answer[0]
		elif now < _told_until:
			# A voice nobody there speaks with: a god's in his ear, the poet's.
			var answer: Array = FaceActing.ANSWERS.get(_told, FaceActing.ANSWERS[&"neutral"])
			FaceExpression.mix_into(want, FaceExpression.face_of(answer[0]), float(answer[1]) * smoothstep(0.0, 1.0, now - _told_from))
			shaking = answer[0]
		else:
			_heard = &"neutral"
			_heard_now = &"neutral"
	if _attack_t >= 0.0 or blocking:
		FaceExpression.mix_into(want, FaceExpression.face_of(&"fierce"), 0.8)
	if _flinch > 0.0:
		FaceExpression.mix_into(want, FaceExpression.face_of(&"pain"), clampf(_flinch, 0.0, 1.0))
	_flash = maxf(_flash - delta * 4.0, 0.0)
	want[FaceExpression.BROW_RAISE] += 0.5 * _flash
	want[FaceExpression.LID] += 0.15 * _flash
	_face_t += delta
	var shake: float = FaceActing.SHAKES.get(shaking, 0.0)
	if shake > 0.0:
		var tremble := shake * FaceActing.tremor(_face_t, _seed)
		want[FaceExpression.CHIN] += 0.3 * tremble
		want[FaceExpression.BROW_INNER] += 0.12 * tremble
		want[FaceExpression.PRESS] += 0.12 * tremble
	# No face is even: one side of his does a little more, always the same one.
	want[FaceExpression.SKEW] += (fposmod(_seed * 3.7, 1.0) - 0.5) * 0.5 * clampf(FaceExpression.strength(want), 0.0, 1.0)
	FaceExpression.clamp_face(want)
	# The brows and eyes are quick, the mouth and chin slower to follow, and
	# all of it slower to go than to come.
	for i in FaceExpression.SIZE:
		var rate := 13.0 if i in FaceActing.QUICK else 8.0
		if absf(want[i]) < absf(_face[i]):
			rate *= 0.6
		_face[i] = lerpf(_face[i], want[i], 1.0 - exp(-rate * delta))
	# Tears come with grief that lasts, and dry slowly.
	var grief := shaking in [&"sad", &"pain", &"moved"] and (talking or listening) and _flinch <= 0.0
	tears = clampf(tears + delta * (0.06 * (1.0 if talking else 0.5) if grief else -0.03), 0.0, 1.0)
	_look_about(delta, talking, listening)


## Where the eyes go: to the face he speaks or listens to (see [member
## _eyes_to]) ahead of the head, in small darts over it, and away from it as
## his mood has it (see [constant FaceActing.EYES]). A face in no talk and
## not close to the eye keeps its eyes at rest.
func _look_about(delta: float, talking: bool, listening: bool) -> void:
	_gaze_in -= delta
	var cam := _seen_from()
	var lively := talking or listening or _flinch > 0.0 or watched == null or not is_instance_valid(watched) \
		or _head.global_position.distance_squared_to((cam if cam != null else watched).global_position) < LIVELY_NEAR * LIVELY_NEAR
	if not lively:
		_gaze_to = Vector2.ZERO
	elif _gaze_in <= 0.0:
		var r1 := Sculpt.noise(_face_t * 7.3, _seed) * 2.0 - 1.0
		var r2 := Sculpt.noise(_face_t * 5.1, _seed + 9.0) * 2.0 - 1.0
		var r3 := Sculpt.noise(_face_t * 3.7, _seed + 4.0)
		var ways: Array = FaceActing.EYES.get(_shown if talking else (FaceActing.ANSWERS.get(_heard, [&"neutral"])[0]), FaceActing.EYES[&"neutral"])
		# He is not caught looking away twice running.
		var share := float(ways[0]) * (1.0 if talking else 0.4)
		if (talking or listening) and r3 > 1.0 - share and _gaze_to.length() < 0.1:
			var away: Vector2 = ways[1]
			_gaze_to = Vector2(away.x * signf(r1) * (0.6 + 0.4 * absf(r1)), away.y + 0.05 * r2)
			_gaze_in = 0.5 + 0.7 * absf(r2)
			if _blink_in > 0.6 and absf(r1) > 0.5:
				# The lids fall as the eyes make a long way.
				_blink_in = 0.0
		else:
			_gaze_to = Vector2(0.05 * r1, 0.03 * r2)
			_gaze_in = (0.35 + 1.2 * r3) if talking or listening else (0.8 + 2.4 * r3)
	var to := _gaze_to
	if _eyes_to is Vector3:
		to += _eyes_on(_eyes_to)
	to = Vector2(clampf(to.x, -0.5, 0.5), clampf(to.y, -0.4, 0.35))
	_gaze = _gaze.lerp(to, 1.0 - exp(-28.0 * delta))


## How far the eyes must turn in the head as it stands now to rest on
## [param point] of the world; none for a point out of their reach.
func _eyes_on(point: Vector3) -> Vector2:
	var h := _head.global_transform.affine_inverse() * point - Vector3(0.0, EYE_UP, 0.0)
	var yaw := atan2(-h.x, -h.z)
	if absf(yaw) > 1.2 or h.length_squared() < 0.04:
		return Vector2.ZERO
	return Vector2(clampf(yaw, -0.45, 0.45), clampf(atan2(h.y, Vector2(h.x, h.z).length()), -0.35, 0.3))


static func _scale_face(f: PackedFloat32Array, k: float) -> void:
	for i in f.size():
		f[i] *= k


func _changed(i: int, v: float) -> bool:
	return absf(v - _sent[i]) > 0.004


## A MakeHuman face (see MHBody): the jaw, lips, brows and lids as blend
## shapes from the same jaw, mouth shape and expression the sculpted face
## takes (see FaceExpression); the eyes turned by the shader, on a copy of
## the material of his own while they move.
func _shape_mh_face() -> void:
	var f := _face
	var said := _said
	# How far the mouth is busy with speech: what it does with feeling waits.
	var talk := clampf(maxf(_jaw * 3.0, maxf(said[Viseme.PART], said[Viseme.ROUND])), 0.0, 1.0)
	var w := _scratch_shapes
	w.resize(_mh_sent.size())
	w.fill(0.0)
	w[MHBody.S_JAW] = _jaw * 0.55 * float(FaceActing.VOICE.get(_shown, 1.0))
	w[MHBody.S_WIDE] = said[Viseme.WIDE]
	w[MHBody.S_ROUND] = said[Viseme.ROUND] * 0.75
	w[MHBody.S_POUT] = said[Viseme.POUT]
	w[MHBody.S_PART] = said[Viseme.PART]
	w[MHBody.S_BITE] = said[Viseme.BITE]
	w[MHBody.S_TONGUE] = said[Viseme.TONGUE]
	w[MHBody.S_PRESS] = maxf(f[FaceExpression.PRESS] * (1.0 - talk), said[Viseme.PRESS])
	# Puckered lips pull the corners in, whatever he feels.
	w[MHBody.S_SMILE] = maxf(f[FaceExpression.SMILE], 0.0) * (1.0 - 0.5 * said[Viseme.ROUND])
	# (Corners drawn down over open lips bare the lower teeth: a snarl.)
	w[MHBody.S_FROWN] = maxf(-f[FaceExpression.SMILE], 0.0) * (1.0 - 0.6 * talk)
	w[MHBody.S_CHIN] = f[FaceExpression.CHIN] * (1.0 - 0.6 * talk)
	w[MHBody.S_SNEER] = f[FaceExpression.SNEER]
	w[MHBody.S_FLARE] = f[FaceExpression.FLARE]
	w[MHBody.S_GRIMACE] = f[FaceExpression.GRIMACE]
	w[MHBody.S_BROWS_UP] = maxf(f[FaceExpression.BROW_RAISE], 0.0)
	w[MHBody.S_BROWS_INNER] = maxf(f[FaceExpression.BROW_INNER], 0.0) * 1.3
	w[MHBody.S_BROWS_DOWN] = clampf(maxf(-f[FaceExpression.BROW_RAISE], 0.0) + 0.7 * maxf(-f[FaceExpression.BROW_INNER], 0.0)
		+ 0.5 * f[FaceExpression.BROW_KNIT] * (1.0 - clampf(f[FaceExpression.BROW_INNER], 0.0, 1.0)), 0.0, 1.0)
	var skew := f[FaceExpression.SKEW]
	w[MHBody.S_BROW_L if skew > 0.0 else MHBody.S_BROW_R] = 0.6 * absf(skew)
	w[MHBody.S_SMIRK_L if skew > 0.0 else MHBody.S_SMIRK_R] = 0.5 * absf(skew) * (1.0 if f[FaceExpression.SMILE] > -0.1 else 0.0)
	w[MHBody.S_EYES_WIDE] = maxf(f[FaceExpression.LID], 0.0)
	w[MHBody.S_SQUINT] = maxf(-f[FaceExpression.LID], 0.0)
	# The upper lid goes with the eye: down when he looks down.
	w[MHBody.S_BLINK] = clampf(_mh_blink + 0.9 * maxf(-_gaze.y - 0.03, 0.0), 0.0, 1.0)
	# A shape too faint to see is not worked out, least of all on a phone.
	var faint := 0.08 if Game.lite else 0.02
	for i in w.size():
		if i != MHBody.S_BLINK and w[i] < faint:
			w[i] = 0.0
	_send_shapes(w)
	if _gaze.length() > 0.01 or tears > 0.0 or FaceExpression.strength(f) > 0.05 or not _jaw_mats.is_empty():
		if _jaw_mats.is_empty():
			var own := (_head_mesh.material_override as ShaderMaterial).duplicate() as ShaderMaterial
			_head_mesh.material_override = own
			_jaw_mats.append(own)
		if _changed(7, _gaze.x) or _changed(8, _gaze.y):
			_sent[7] = _gaze.x
			_sent[8] = _gaze.y
			_jaw_mats[0].set_shader_parameter("gaze", _gaze)
		if absf(tears - _tears_sent) > 0.01:
			_tears_sent = tears
			_jaw_mats[0].set_shader_parameter("tears", tears)
		var folds := FaceActing.creases(f)
		if (folds - _folds_sent).length_squared() > 0.0004:
			_folds_sent = folds
			_jaw_mats[0].set_shader_parameter("creases", folds)
			_jaw_mats[0].set_shader_parameter("creases_low", FaceActing.creases_low(f))
			_jaw_mats[0].set_shader_parameter("brow_lift", MHBody.brow_lift(look["body"], f[FaceExpression.BROW_INNER]))


var _scratch_shapes := PackedFloat32Array()


## Sends the blend shapes of a MakeHuman face that have changed enough to see.
func _send_shapes(w: PackedFloat32Array) -> void:
	var live := false
	for i in w.size():
		if absf(w[i] - _mh_sent[i]) > 0.008 or (w[i] == 0.0 and _mh_sent[i] != 0.0):
			_head_mesh.set_blend_shape_value(i, w[i])
			if _whiskers != null:
				var k := MHBody.BEARD_MOVES.find(MHBody.shapes()[i])
				if k >= 0:
					_whiskers.set_blend_shape_value(k, w[i])
			if i == MHBody.S_JAW:
				# The throat goes with the chin.
				_skin.set_blend_shape_value(0, w[i])
			_mh_sent[i] = w[i]
		live = live or w[i] > 0.0
	_mh_live = live


## Shuts or opens the eyes (sleep, death).
func _set_lids(shut: bool) -> void:
	_lower_lids(1.0 if shut else 0.0)


## Brings the lids down by [param v] (0 open, 1 shut): a blink on its way.
func _lower_lids(v: float) -> void:
	if _mh == "":
		_lids.visible = v > 0.5
		return
	if v != _mh_blink:
		_mh_blink = v
		_head_mesh.set_blend_shape_value(MHBody.S_BLINK, v)
		_mh_sent[MHBody.S_BLINK] = v


## Closes the mouth and gives the head back its shared materials.
func _shut_mouth() -> void:
	_jaw = 0.0
	_jaw_wide = 0.5
	_said.fill(0.0)
	_flash = 0.0
	if _mh != "":
		if _mh_live or not _jaw_mats.is_empty():
			var w := _scratch_shapes
			w.resize(_mh_sent.size())
			w.fill(0.0)
			w[MHBody.S_BLINK] = _mh_blink
			_send_shapes(w)
			if not _jaw_mats.is_empty():
				_head_mesh.material_override = _head_dress if _head_dress != null \
					else _skin_material()
				_jaw_mats.clear()
			_sent[7] = -9.0
			_sent[8] = 0.0
			_tears_sent = 0.0
			_folds_sent = Vector4.ZERO
		return
	_mouth.visible = false
	for i in _jaw_mats.size():
		if i < _head_mesh.get_surface_override_material_count():
			_head_mesh.set_surface_override_material(i, null)
	_jaw_mats.clear()
	# Fresh copies get everything sent again.
	_sent[0] = -9.0
	_jaw_mesh = null


## What keeps a face alive: the eyes blink, the mouth moves while its owner
## speaks, and the head turns to look at someone close.
func _face_life(delta: float) -> void:
	var now := Game.clock
	if sleeping:
		_set_lids(not look.get("blind", false))
		_shut_mouth()
		return
	_blink_in -= delta
	if _blink_in < 0.0 and not look.get("blind", false):
		_lower_lids(FaceActing.blink(-_blink_in))
		if _blink_in < -FaceActing.BLINK:
			_set_lids(false)
			# Every two to six seconds; now and then twice in quick succession.
			_blink_in = 2.0 + 4.0 * Sculpt.noise(now, _seed) if Sculpt.noise(now * 3.0, _seed) > 0.15 else 0.25
	var talking := now < _talk_until
	var open := 0.0
	var mouth := PackedFloat32Array()
	if talking:
		if speaker == self and _speaker_voiced:
			# The jaw and lips make the sounds of the voice actually playing.
			open = Sfx.voice_level()
			mouth = Sfx.voice_mouth()
			if mouth.is_empty():
				mouth = Viseme.plain(open, Sfx.voice_shape())
		else:
			# No recording: syllables of his own.
			mouth = Viseme.babble(now, _seed)
			open = mouth[Viseme.JAW]
	_move_mouth(mouth, delta)
	_turn_head(delta, talking)
	# A face too far to read is not worked out at all.
	var seen := _face_seen()
	if seen or talking:
		_feel(delta, talking, open)
	if (talking or _jaw > 0.01 or FaceExpression.strength(_face) > 0.02 or _gaze.length() > 0.01 or tears > 0.0) and seen:
		_shape_mouth()
	elif not _jaw_mats.is_empty() or _mh_live:
		_shut_mouth()


## Brings the mouth to the shape [param to] (see [Viseme]; empty is at rest).
## The track already runs one shape into the next, so this only takes the
## edge off a picture that comes late.
func _move_mouth(to: PackedFloat32Array, delta: float) -> void:
	var k := 1.0 - exp(-(45.0 if not to.is_empty() else 12.0) * delta)
	for i in Viseme.SIZE:
		_said[i] = lerpf(_said[i], to[i] if not to.is_empty() else 0.0, k)
	_jaw = _said[Viseme.JAW]
	_jaw_wide = 0.5 + 0.5 * (_said[Viseme.WIDE] - _said[Viseme.ROUND])


## How far a head bows (radians) over a corslet of bronze.
const CHIN_ON_BRONZE := -0.2


## Turns the head to whoever speaks near him, to whom he speaks to, or to
## the hero, and tells the eyes where to rest (see [member _eyes_to]).
func _turn_head(delta: float, talking: bool) -> void:
	var now := Game.clock
	var want := Vector2.ZERO
	# Someone else speaking close by draws the eyes before the hero does.
	var target: Node3D = watched
	if talking and is_instance_valid(addressing):
		target = addressing._head
	elif speaker != null and speaker != self and is_instance_valid(speaker) and now < speaker._talk_until \
			and speaker.global_position.distance_to(global_position) < 9.0 * maxf(speaker.scale.x, 1.0):
		target = speaker._head
	_eyes_to = null
	if deed != &"" and Handwork.says(deed, "ahead"):
		# At his own mouth or head: that has to be where the hands take it.
		pass
	elif look_point is Vector3:
		_eyes_to = look_point
		var to := global_transform.basis.inverse() * ((look_point as Vector3) - _head.global_position)
		var flat := maxf(Vector2(to.x, to.z).length(), 0.01)
		want = Vector2(clampf(atan2(-to.x, -to.z), -1.1, 1.1), clampf(atan2(to.y, flat), -0.5, 0.45))
	elif (watching or target != watched) and target != null and is_instance_valid(target) and stance in LOOKING and _attack_t < 0.0:
		var to := global_transform.basis.inverse() * (target.global_position - _head.global_position)
		var flat := Vector2(to.x, to.z).length()
		var yaw := atan2(-to.x, -to.z)
		if flat < 9.0 * maxf(scale.x, 1.0) and absf(yaw) < 1.9:
			want = Vector2(clampf(yaw, -1.0, 1.0), clampf(atan2(to.y, flat), -0.45, 0.45))
			_eyes_to = target.global_position + (Vector3(0.0, EYE_UP * target.global_basis.get_scale().y, 0.0) if target != watched else Vector3.ZERO)
	_look = _look.lerp(want, 1.0 - exp(-3.5 * delta))
	_head.rotation.y += _look.x
	_head.rotation.x += _look.y
	# (The bronze stands up round his throat: his chin goes no lower.)
	if str(look.get("armor", "")).begins_with("bronze"):
		_head.rotation.x = maxf(_head.rotation.x, CHIN_ON_BRONZE)


func _apply(p: Pose) -> void:
	_body.position.y = _hip_height + p.body_y
	_body.rotation = p.body_rot
	_spine.rotation = p.spine
	if not _cut_head:
		_head.rotation = p.head
	if not _cut_arm_l:
		_arm_l.rotation = p.arm_l
		_fore_l.rotation = Vector3(p.fore_l, 0.0, 0.0)
		if _wrist_l != null:
			_wrist_l.rotation = Vector3.ZERO
	if not _cut_arm_r:
		_arm_r.rotation = p.arm_r
		_fore_r.rotation = Vector3(p.fore_r, 0.0, 0.0)
		if _weapon != null and _weapon.visible and _weapon.mesh != null:
			_wrist_r.rotation = Vector3(p.weapon_pitch - p.arm_r.x - p.fore_r - p.spine.x, p.weapon_yaw, 0.0)
			var stood := 1.0 - absf(p.weapon_pitch - PI * 0.5) / SPEAR_STANDS
			if stood > 0.0 and weapon_kind in POLES:
				# Stood on its butt it stands upright, however the arm is held out:
				# else it leans in before his own face.
				var arm := Basis.from_euler(p.spine) * Basis.from_euler(p.arm_r) * Basis(Vector3.RIGHT, p.fore_r)
				var upright := (arm.inverse() * Basis(Vector3.RIGHT, p.weapon_pitch)).get_rotation_quaternion()
				_wrist_r.quaternion = _wrist_r.quaternion.slerp(upright, minf(stood * 2.0, 1.0))
		else:
			# Nothing in the hand: the wrist lies straight.
			_wrist_r.rotation = Vector3.ZERO
	_thigh_l.rotation = p.thigh_l
	_shin_l.rotation.x = p.shin_l
	_thigh_r.rotation = p.thigh_r
	_shin_r.rotation.x = p.shin_r
	_shield.position = p.shield_pos
	_shield.rotation = p.shield_rot


## Each blow a figure strikes (an "anim" of assets/data/combat_moves.json):
## the weapon arm's wind-up (upper arm Euler, forearm bend, weapon pitch),
## the same at the moment it lands, then the trunk's twist at the wind-up and
## at the strike (radians, + to his left) and how far he leans in.
const BLOWS := {
	&"thrust": [Vector3(-0.95, 0.0, 0.2), 1.35, 0.05, Vector3(1.2, 0.0, 0.05), 0.1, 0.0, -0.42, 0.38, -0.26],
	&"slash": [Vector3(2.5, 0.0, 0.4), 0.8, 1.9, Vector3(0.75, 0.0, -0.25), 0.25, -0.4, -0.42, 0.38, -0.26],
	&"backhand": [Vector3(1.3, 0.0, -0.9), 1.2, 0.7, Vector3(1.1, 0.0, 0.7), 0.15, -0.2, 0.5, -0.45, -0.22],
	&"chop": [Vector3(2.9, 0.0, 0.1), 1.0, 2.5, Vector3(0.9, 0.0, 0.0), 0.15, -0.3, -0.15, 0.12, -0.38],
	&"undercut": [Vector3(0.2, 0.0, 0.9), 0.4, -0.6, Vector3(1.7, 0.0, -0.2), 0.2, 0.5, -0.5, 0.42, -0.16],
	&"cleave": [Vector3(2.8, 0.0, 0.5), 0.9, 2.3, Vector3(0.6, 0.0, -0.4), 0.2, -0.5, -0.55, 0.5, -0.4],
	&"high_thrust": [Vector3(2.3, 0.0, 0.3), 1.7, 0.6, Vector3(1.9, 0.0, 0.1), 0.2, 0.15, -0.3, 0.3, -0.28],
	&"low_thrust": [Vector3(-0.7, 0.0, 0.25), 1.5, -0.25, Vector3(1.0, 0.0, 0.05), 0.15, -0.4, -0.4, 0.36, -0.34],
	&"sweep": [Vector3(1.2, 0.0, 0.9), 0.5, 0.15, Vector3(1.2, 0.0, -0.8), 0.5, 0.15, -0.7, 0.7, -0.18],
	&"drive": [Vector3(-1.2, 0.0, 0.2), 1.45, 0.05, Vector3(1.4, 0.0, 0.0), 0.05, 0.0, -0.5, 0.45, -0.4],
	&"stab": [Vector3(-0.5, 0.0, 0.25), 1.5, 0.05, Vector3(1.0, 0.0, 0.0), 0.2, 0.0, -0.42, 0.38, -0.26],
	&"upstab": [Vector3(-0.4, 0.0, 0.2), 1.0, 0.3, Vector3(1.0, 0.0, -0.05), 0.7, 0.9, -0.35, 0.3, -0.12],
	&"overstab": [Vector3(2.7, 0.0, 0.2), 1.2, 1.2, Vector3(1.4, 0.0, 0.0), 0.3, -0.5, -0.25, 0.2, -0.34],
	&"throw": [Vector3(2.9, 0.0, 0.35), 1.3, 0.2, Vector3(1.5, 0.0, 0.1), 0.15, 0.05, -0.42, 0.38, -0.26],
	# The long pike, held low in both hands (see [constant PIKE_LEAD]).
	&"pike_thrust": [Vector3(-0.85, 0.0, 0.2), 1.3, 0.04, Vector3(0.75, 0.0, 0.05), 0.55, 0.0, -0.5, 0.34, -0.3],
	&"pike_low": [Vector3(-0.6, 0.0, 0.25), 1.45, -0.2, Vector3(0.7, 0.0, 0.05), 0.45, -0.34, -0.45, 0.32, -0.36],
	&"pike_high": [Vector3(0.6, 0.0, 0.5), 2.0, 0.1, Vector3(1.35, 0.0, 0.1), 0.6, 0.06, -0.4, 0.3, -0.3],
	&"pike_sweep": [Vector3(0.3, 0.0, 0.6), 1.2, 0.05, Vector3(0.5, 0.0, -0.3), 0.9, 0.05, -0.75, 0.7, -0.2],
	&"pike_drive": [Vector3(-1.0, 0.0, 0.2), 1.45, 0.04, Vector3(0.95, 0.0, 0.0), 0.35, 0.0, -0.6, 0.42, -0.42],
	&"pike_impale": [Vector3(-0.8, 0.0, 0.2), 1.35, 0.1, Vector3(0.9, 0.0, 0.0), 0.5, 0.12, -0.5, 0.36, -0.34],
	&"pike_plunge": [Vector3(0.9, 0.0, 0.5), 1.9, -0.5, Vector3(0.9, 0.0, 0.05), 0.5, -0.8, -0.3, 0.25, -0.45],
}


## Plays an attack, by the name of its blow (see [constant BLOWS]): "thrust",
## "slash", "backhand", "undercut", "chop", "cleave", "high_thrust", "sweep",
## "drive", "stab", "throw" and the rest. Times are the wind-up, strike and recovery in seconds.
func attack(kind: StringName, windup: float, strike: float, recover: float) -> void:
	_attack_kind = kind
	_attack_times = Vector3(windup, strike, recover)
	_attack_t = 0.0


## True while an attack animation is running.
func is_attacking() -> bool:
	return _attack_t >= 0.0


## Jerks the figure back as a blow lands.
## [param twist] turns him with the blow: + when it came from his right
## (he is knocked round to his left), - from his left.
## [param zone] is where it landed (&"head", &"body", &"legs"): the head
## snaps back, the body folds, the knee gives.
func flinch(strength: float = 1.0, twist: float = 0.0, zone: StringName = &"") -> void:
	_flinch_zone = zone
	_flinch = clampf(strength, 0.0, 1.5)
	_flinch_twist = clampf(twist, -1.0, 1.0)


## Collapses the figure. [param forward] falls face down.
## [param push] (world, m/s) is the blow that killed him: he falls away
## from it, harder the harder it was. Without one he falls forward or back.
func die(forward: bool, push: Vector3 = Vector3.ZERO) -> void:
	if _dying:
		return
	_dying = true
	_death_forward = forward
	_death_seed = randf() * TAU
	_attack_t = -1.0
	blocking = false
	stance = &"idle"
	if _down_t < 0.0:
		_start_fall(forward, push)
	# Killed where he lies, he goes no further than the ground.
	_down_t = -1.0
	_rag_push = push
	_rag_wanted = ragdolls and bool(Data.tune("ragdoll.enabled", true))
	set_process(true)


## The body for a death (see [Ragdoll]), or null where the fall is played
## instead: too many already falling, too far from the eye to matter.
func _make_ragdoll() -> Ragdoll:
	var cap := int(Data.tune("ragdoll.max_active_lite", 5) if Game.lite else Data.tune("ragdoll.max_active", 8))
	if not is_inside_tree() or Ragdoll.active >= cap:
		return null
	var cam := get_viewport().get_camera_3d()
	var far := float(Data.tune("ragdoll.max_distance", 60.0))
	if cam != null and cam.global_position.distance_squared_to(global_position) > far * far:
		return null
	var skip := []
	if _cut_head:
		skip.append("head")
	if _cut_arm_l:
		skip.append("arm_l")
	if _cut_arm_r:
		skip.append("arm_r")
	var nodes := {"body": _body, "spine": _spine, "head": _head, "arm_l": _arm_l, "fore_l": _fore_l,
		"arm_r": _arm_r, "fore_r": _fore_r, "thigh_l": _thigh_l, "shin_l": _shin_l, "thigh_r": _thigh_r,
		"shin_r": _shin_r, "wrist_l": _wrist_l, "wrist_r": _wrist_r}
	var parts := Ragdoll.parts_of(self, nodes, skip)
	var push := _rag_push
	if push.length() < 0.05:
		push = global_basis.orthonormalized() * _fall_dir * 1.5
	var carried := _gv.limit_length(6.0)
	carried.y = 0.0
	return Ragdoll.build(self, parts, global_basis.get_scale().x,
		push * float(Data.tune("ragdoll.push_scale", 0.5)), carried)


## True while the physics engine is playing his death (see [Ragdoll]).
func is_ragdoll() -> bool:
	return _rag != null and is_instance_valid(_rag)


func _start_fall(forward: bool, push: Vector3) -> void:
	var local := global_basis.orthonormalized().inverse() * push
	var dir := Vector3(local.x, 0.0, local.z)
	if dir.length() < 0.05:
		dir = Vector3(0.0, 0.0, -1.0 if forward else 1.0)
	dir = Basis(Vector3.UP, randf_range(-0.35, 0.35)) * dir.normalized()
	_fall_dir = dir
	_fall_axis = Vector3.UP.cross(dir).normalized()
	_tilt = 0.0
	_tilt_v = 0.5 + 0.9 * clampf(push.length() / 5.0, 0.0, 1.0)
	_crumple = 0.0
	_bounces = 0
	_fallen = false
	_still_t = 0.0
	# Lie along the ground he falls on: past level downhill, short of it up.
	_rest_tilt = 1.53
	if is_inside_tree():
		var scale_w := global_basis.get_scale().x
		var dir_w := global_basis.orthonormalized() * dir
		dir_w.y = 0.0
		var probe := global_position + dir_w.normalized() * 1.3 * scale_w
		var q := PhysicsRayQueryParameters3D.create(probe + Vector3(0, 1.5 * scale_w, 0), probe - Vector3(0, 2.5 * scale_w, 0), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var drop := (global_position.y - (hit["position"] as Vector3).y) / scale_w
			_rest_tilt = clampf(1.53 + atan2(drop, 1.3), 1.1, 1.95)


## Knocks what he held from his hands as he falls, pushed by [param push]
## (world, m/s): the shield and, unless [param keep_weapon], the weapon fall
## as solid things, tumble and lie where they come to rest.
func drop_gear(push: Vector3, weapon_too: bool = true) -> void:
	var host := get_parent().get_parent() if get_parent() != null else null
	if host == null or not is_inside_tree():
		return
	if bow != null:
		bow.fling(push)
		bow = null
	if _cut_arm_r:
		# It went with the arm, still in the hand.
		pass
	elif weapon_too and _weapon != null and _weapon.mesh != null and _weapon.visible:
		var flung := fling(_weapon, _weapon.mesh, push + Vector3(randf_range(-0.6, 0.6), 1.6, randf_range(-0.6, 0.6)), 2.0)
		if is_instance_valid(_brand) and flung != null:
			# A brand burns on where it falls.
			_brand.reparent(flung, false)
			_brand = null
	elif not weapon_too and _weapon != null:
		# It lies on the ground to be picked up (see Battlefield.drop_spear).
		_weapon.visible = false
	drop_shield(push)


## The shield alone slips from his arm, its strap broken or his arm gone weak.
func drop_shield(push: Vector3) -> void:
	var host := get_parent().get_parent() if get_parent() != null else null
	if host == null or not is_inside_tree():
		return
	look["shield"] = "none"
	if _shield.get_child_count() > 0:
		var shield_mesh := _shield.get_child(0) as MeshInstance3D
		if shield_mesh != null and shield_mesh.visible:
			fling(shield_mesh, shield_mesh.mesh, push * 0.6 + Vector3(0.0, 1.0, 0.0), 5.0)


## Cuts off [param part] (&"head", &"arm_r" or &"arm_l") at a killing blow
## travelling along [param push] (world, m/s): the part, with all it wears
## and holds, flies free as a rigid body, a stump shows where it was, and
## blood pumps from it for a moment (with blood shown; see [Blood]).
##   figure.sever(&"head", blow_dir * 4.0)
func sever(part: StringName, push: Vector3) -> void:
	var host := get_parent().get_parent() if get_parent() != null else null
	var node: Node3D = {&"head": _head, &"arm_r": _arm_r, &"arm_l": _arm_l}.get(part)
	if host == null or node == null or not is_inside_tree() or not node.is_inside_tree() or node.get_parent() != _spine:
		return
	var s := node.global_basis.get_scale().x
	var at := node.position
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.mass = 4.5 if part == &"head" else 3.5
	rb.continuous_cd = true
	var cs := CollisionShape3D.new()
	if part == &"head":
		var ball := SphereShape3D.new()
		ball.radius = 0.11 * s
		cs.shape = ball
		cs.position = Vector3(0.0, 0.12 * s, 0.0)
	else:
		var limb := CapsuleShape3D.new()
		limb.radius = 0.05 * s
		limb.height = 0.6 * s
		cs.shape = limb
		cs.position = Vector3(0.0, -0.3 * s, 0.0)
	rb.add_child(cs)
	host.add_child(rb)
	rb.global_transform = Transform3D(node.global_basis.orthonormalized(), node.global_position)
	node.reparent(rb, true)
	if part == &"head" and _locks != null and _locks.skin != null:
		# Hair that falls on the shoulders is drawn from the skeleton, which
		# stays with the trunk: it goes with the head, as it lay at rest.
		_locks.skin = null
		_locks.skeleton = NodePath()
		_locks.reparent(node, false)
		_locks.transform = Transform3D(Basis.IDENTITY, -MHBody.joint(_mh, "head"))
	if _mh != "" and part != &"head":
		# An arm's bones go with it, and its skin with them. (The neck's
		# bone stays on the trunk; the head, drawn on its joint, goes.)
		MHBody.drive(_skel, str(part), node)
		if _cloth != null:
			# The sleeve goes with it; the cloth that is left hangs from him.
			var gone: Array[StringName] = [part]
			if _cut_arm_l or _cut_arm_r:
				gone = [&"arm_l", &"arm_r"]
			_cloth.mesh = Garment.mesh(str(look["draped"]), gone)
			var plain := look.duplicate()
			plain["draped"] = ""
			_part(node, _cached(plain, "arm_u", FigureMesh.arm.bind(plain, true, Mats.all())), Vector3.ZERO, false)
	var up := 2.6 if part == &"head" else 1.6
	rb.linear_velocity = push * 0.55 + Vector3(0.0, up, 0.0)
	rb.angular_velocity = Vector3(randf_range(-8.0, 8.0), randf_range(-5.0, 5.0), randf_range(-8.0, 8.0))
	match part:
		&"head":
			_cut_head = true
		&"arm_r":
			_cut_arm_r = true
		_:
			_cut_arm_l = true
	# Where it was cut: a stump, and the blood from it.
	var stump := MeshInstance3D.new()
	stump.mesh = Blood.stump_mesh()
	stump.position = at
	if part != &"head":
		stump.scale = Vector3(0.9, 0.9, 0.9)
	_spine.add_child(stump)
	Blood.fountain(stump, 1.4 if part == &"head" else 1.0)
	Blood.spray(host, node.global_position, push.normalized() + Vector3(0.0, 0.6, 0.0), 1.6)
	_add_debris(rb)


## True once [param part] (&"head", &"arm_r", &"arm_l") has been cut off.
func is_severed(part: StringName) -> bool:
	return {&"head": _cut_head, &"arm_r": _cut_arm_r, &"arm_l": _cut_arm_l}.get(part, false)


func _add_debris(rb: RigidBody3D) -> void:
	_debris.append(rb)
	while _debris.size() > DEBRIS_MAX:
		var old: RigidBody3D = _debris.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	# Once it has come to rest it need not be simulated any more. (Bound to
	# the body itself: one cleared away sooner takes the call with it.)
	rb.get_tree().create_timer(12.0).timeout.connect(rb.set.bind(&"freeze", true))


## A shield of [param size] as it meets the ground: thin at the rim and thick
## in the middle, so that it rolls and topples and never stands on its edge.
static func _disc(size: Vector3) -> ConvexPolygonShape3D:
	const RIM := 14
	var pts := PackedVector3Array([Vector3(0, 0, -size.z * 0.5), Vector3(0, 0, size.z * 0.5)])
	for k in RIM:
		pts.append(Vector3(cos(TAU * k / RIM) * size.x * 0.5, sin(TAU * k / RIM) * size.y * 0.5, 0.0))
	var out := ConvexPolygonShape3D.new()
	out.points = pts
	return out


## Lets [param mesh], worn or held at [param from], fly free as a rigid body.
func fling(from: Node3D, mesh: Mesh, velocity: Vector3, mass: float) -> RigidBody3D:
	var host := get_parent().get_parent() if get_parent() != null else null
	if host == null:
		return null
	var size := mesh.get_aabb().size * from.global_basis.get_scale()
	var centre := mesh.get_aabb().get_center() * from.global_basis.get_scale()
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.mass = mass
	rb.continuous_cd = true
	var cs := CollisionShape3D.new()
	if size.z < minf(size.x, size.y) * 0.5:
		cs.shape = _disc(size)
		# (Or it would bowl away over the plain like a wheel.)
		rb.angular_damp = 1.5
	else:
		var box := BoxShape3D.new()
		box.size = size.max(Vector3.ONE * 0.03)
		cs.shape = box
	cs.position = centre
	rb.add_child(cs)
	var vis := MeshInstance3D.new()
	vis.mesh = mesh
	vis.scale = from.global_basis.get_scale()
	rb.add_child(vis)
	host.add_child(rb)
	rb.global_transform = Transform3D(from.global_basis.orthonormalized(), from.global_position)
	rb.linear_velocity = velocity
	rb.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))
	from.visible = false
	_add_debris(rb)
	return rb


## Plays this figure's part in a silent takedown of [param kind] (see
## [Takedown]): seized from behind, a hand over his mouth, he arches back
## against the man holding him and claws at the hand; the blade goes in, he
## fights it, weakens, his knees go, and he is laid on his back. A sleeper
## starts awake, struggles where he lies and goes still. The figure ends it
## dead, in the pose it was laid in.
func taken(kind: StringName) -> void:
	_taken_kind = kind
	_taken_t = 0.0
	_attack_t = -1.0
	blocking = false
	watching = false
	speed = 0.0
	set_process(true)


## Raises his (or her) voice for [param seconds], a cry or a song: the
## mouth works and the face shows [param feeling] (see [FaceExpression]).
## The sound is the caller's to play.
func give_voice(seconds: float, feeling: StringName = &"afraid") -> void:
	_talk_until = Game.clock + seconds
	mood = feeling


## Hangs [param node] on one of the figure's joints, to move as it does:
## [param joint] is &"hips", &"spine" (the chest), &"head", or a leg's
## &"thigh_l", &"thigh_r", &"shin_l", &"shin_r" (each runs down its own -Y
## from the hip or the knee). A Siren's wings and talons go on this way (see
## [Siren]).
func attach(joint: StringName, node: Node3D) -> void:
	var at: Node3D = _spine
	match joint:
		&"hips":
			at = _body
		&"head":
			at = _head
		&"thigh_l":
			at = _thigh_l
		&"thigh_r":
			at = _thigh_r
		&"shin_l":
			at = _shin_l
		&"shin_r":
			at = _shin_r
	at.add_child(node)


## Binds Ino's veil about his chest, or takes it from him (Odyssey 5.346).
func bind_veil(on: bool) -> void:
	if on == (_band != null):
		return
	if not on:
		_band.queue_free()
		_band = null
		return
	_band = MeshInstance3D.new()
	_band.name = "Veil"
	_band.mesh = Tools.mesh(&"veil_bound")
	attach(&"spine", _band)


## A point just in front of his lips that moves with his head: where a hand
## goes to stop his mouth.
func mouth_anchor() -> Node3D:
	if _mouth_anchor == null:
		_mouth_anchor = Node3D.new()
		_mouth_anchor.name = "Mouth"
		_head_mesh.add_child(_mouth_anchor)
		var lips := _mouth_rest if _mh != "" else FigureMesh.mouth_base(look)
		_mouth_anchor.position = lips + Vector3(0.0, 0.0, -0.012)
	return _mouth_anchor


## The line of him as he lies, in the world: breast, waist, hips, knees,
## ankles and toes.
func lying_line() -> PackedVector3Array:
	var chest := _spine.to_global(Vector3(0.0, 0.36, 0.0))
	var hips := _body.global_position
	var knees := (_shin_l.global_position + _shin_r.global_position) * 0.5
	var low := Vector3(0.0, -0.40, 0.0)
	var ankles := (_shin_l.to_global(low) + _shin_r.to_global(low)) * 0.5
	var on := (ankles - knees).normalized()
	return PackedVector3Array([chest, chest.lerp(hips, 0.55), hips, knees, ankles, ankles + on * 0.13])


## Where the surface of him is as he lies or stands now, clothes and all, in
## the world: every [param step]-th point of what is drawn of him.
func posed_points(step: int = 1) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.is_visible_in_tree():
			for s in mi.mesh.get_surface_count():
				out.append_array(posed(mi, s, step))
	return out


## Every [param step]-th point of surface [param surface] of [param mi] in the
## world, where the bones it hangs on hold it now.
static func posed(mi: MeshInstance3D, surface: int = 0, step: int = 1) -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := mi.mesh.surface_get_arrays(surface)
	var pos: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	for s in mi.get_blend_shape_count():
		var share := mi.get_blend_shape_value(s)
		if share > 0.0:
			var off: PackedVector3Array = mi.mesh.surface_get_blend_shape_arrays(surface)[s][Mesh.ARRAY_VERTEX]
			for i in range(0, pos.size(), step):
				pos[i] += off[i] * share
	var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
	if sk == null:
		for i in range(0, pos.size(), step):
			out.append(mi.global_transform * pos[i])
		return out
	var to: Array[Transform3D] = []
	for b in mi.skin.get_bind_count():
		var bone := mi.skin.get_bind_bone(b)
		if bone < 0:
			bone = sk.find_bone(mi.skin.get_bind_name(b))
		to.append(sk.global_transform * sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(b))
	var on: PackedInt32Array = from[Mesh.ARRAY_BONES]
	var by: PackedFloat32Array = from[Mesh.ARRAY_WEIGHTS]
	var each := on.size() / maxi(pos.size(), 1)
	for i in range(0, pos.size(), step):
		var p := Vector3.ZERO
		for k in each:
			var w := by[i * each + k]
			if w > 0.0:
				p += (to[on[i * each + k]] * pos[i]) * w
		out.append(p)
	return out


## Something of his that another's hand takes hold of, as a node that moves
## with it: &"mouth", &"crest" (over his brow), &"shoulder" (his right),
## &"breast", &"foot" (his right ankle), &"eye" (his right, or the one a Cyclops
## has), &"ear_l" and &"ear_r", or &"hands" (between them, where he holds them
## out).
func handhold(part: StringName) -> Node3D:
	if part == &"foot" and not _handholds.has(part):
		# Where another man holds his right foot, at the ankle.
		var ankle := Marker3D.new()
		_shin_r.add_child(ankle)
		ankle.position = Vector3(0.0, -0.36, -0.03)
		_handholds[part] = ankle
	if part == &"mouth":
		return mouth_anchor()
	if (part == &"ear_l" or part == &"ear_r") and not _handholds.has(part):
		var ear := Marker3D.new()
		mouth_anchor().get_parent().add_child(ear)
		ear.position = mouth_anchor().position + Vector3(0.078 if part == &"ear_r" else -0.078, 0.055, 0.095)
		_handholds[part] = ear
	if part == &"eye" and not _handholds.has(part):
		var pupil := Marker3D.new()
		_head_mesh.add_child(pupil)
		var one: bool = look.get("cyclops", false)
		if _mh != "":
			var right := MHBody.eye_middle(_mh)
			pupil.position = OneEye.place(right) if one else right
		else:
			pupil.position = mouth_anchor().position + Vector3(0.0 if one else 0.032, 0.09, 0.0)
		_handholds[part] = pupil
	if not _handholds.has(part):
		var at := Marker3D.new()
		match part:
			&"forearm_l", &"forearm_r":
				# Where a man drags at the arm that holds him.
				(_fore_l if part == &"forearm_l" else _fore_r).add_child(at)
				at.position = Vector3(0.0, -0.17, 0.0)
			&"crest":
				_head.add_child(at)
				at.position = Vector3(0.0, 0.33, -0.04)
			&"shoulder":
				_spine.add_child(at)
				at.position = _arm_r.position + Vector3(-0.01, 0.06, 0.0)
			&"hands":
				_spine.add_child(at)
				at.position = Vector3(0.0, 0.1, -0.42)
			_:
				_spine.add_child(at)
				at.position = Vector3(0.0, 0.25, -0.13)
		_handholds[part] = at
	return _handholds[part]


## Hands that take hold of something (the arm across his mouth): each arm
## is bent so the hand lands on its target, by the law of cosines for the
## elbow and the elbow swung out and down like a man's, blended over the
## pose by [member reach_weight]. Nothing reached for, nothing changes.
func _apply_reach() -> void:
	# A long pike is held in both hands, the forward one along its shaft.
	var both := weapon_kind.begins_with("pike") and not _dying and _weapon.visible and _weapon.mesh != null and reach_l == null
	_lead_k = move_toward(_lead_k, 1.0 if both and stance in [&"idle", &"guard"] and _down_t < 0.0 else 0.0, 0.08)
	if reach_weight <= 0.001 and _lead_k <= 0.001:
		return
	for left: bool in [true, false]:
		var target: Variant = reach_l if left else reach_r
		var held_k := reach_weight
		if left and target == null and both:
			target = _weapon.global_transform * Vector3(0.0, 0.0, -PIKE_LEAD)
			held_k = _lead_k
		if typeof(target) == TYPE_OBJECT:
			# (A thing: the hand goes with it, till it is gone.)
			target = (target as Node3D).global_position if is_instance_valid(target) and (target as Node3D).is_inside_tree() else null
		if not (target is Vector3) or (_cut_arm_l if left else _cut_arm_r):
			continue
		if left and reach_l == null:
			# Stood on its butt at his right side the shaft is out of the other
			# hand's reach: that arm hangs, and does not grasp at air.
			held_k *= smoothstep(1.12, 0.98, (_spine.to_local(target) - _arm_l.position).length() / (_upper_arm + _forearm))
			if held_k <= 0.001:
				continue
		var w := clampf(held_k, 0.0, 1.0)
		_reach_for(left, target, w)
		if _palms.size() == 2:
			var hand := 0 if left else 1
			var was := grip_points()[hand]
			_turn_palm(left, _palms[hand], w)
			if stance in OVER_A_BAR:
				# What a hand holds lies beside the forearm's line and goes round
				# with the palm: the arm makes up for it, and the bar stays in it.
				_reach_for(left, target - (grip_points()[hand] - was), w)
				_turn_palm(left, _palms[hand], w)


func _reach_for(left: bool, target: Vector3, w: float) -> void:
	var arm := _arm_l if left else _arm_r
	var fore := _fore_l if left else _fore_r
	var t := _spine.to_local(target) - arm.position
	var ua := _upper_arm
	var fa := _forearm
	var d := clampf(t.length(), 0.08, ua + fa - 0.005)
	var c := clampf((ua * ua + fa * fa - d * d) / (2.0 * ua * fa), -1.0, 1.0)
	var bend := PI - acos(c)
	# The chain in the arm's own frame, bent at the elbow about X, to
	# where the hand holds (a little off the forearm's line on a
	# MakeHuman body: see _hand_at).
	var held := _hand_at * Vector3(-1.0 if left else 1.0, 1.0, 1.0)
	var h := Vector3(0.0, -ua, 0.0) + Basis(Vector3.RIGHT, bend) * held
	var e := Vector3(0.0, -ua, 0.0)
	var a1 := h.normalized()
	var b1 := (e - a1 * e.dot(a1)).normalized()
	var a2 := t.normalized()
	var pole := Vector3(-0.5 if left else 0.5, -1.0, 0.35)
	var b2 := pole - a2 * pole.dot(a2)
	if b2.length() < 0.001 or b1.length() < 0.001:
		return
	b2 = b2.normalized()
	var swing := Basis(a2, b2, a2.cross(b2)) * Basis(a1, b1, a1.cross(b1)).inverse()
	var q := Quaternion(arm.basis.orthonormalized()).slerp(Quaternion(swing.orthonormalized()), w)
	arm.basis = Basis(q)
	fore.rotation = Vector3(lerpf(fore.rotation.x, bend, w), 0.0, 0.0)
	if left:
		_cur.arm_l = arm.rotation
		_cur.fore_l = fore.rotation.x
	else:
		_cur.arm_r = arm.rotation
		_cur.fore_r = fore.rotation.x
		# Reaching, the wrist straightens: the hand goes where the arm
		# puts it, and whatever it holds goes with it.
		_wrist_r.rotation = _wrist_r.rotation.lerp(Vector3.ZERO, w)


## Turns a hand so that its back faces [param back] (in the world): most of the
## turn in the forearm, as a man's bones have it, and the rest at the wrist.
func _turn_palm(left: bool, back: Vector3, w: float) -> void:
	var fore := _fore_l if left else _fore_r
	var wrist := _wrist_l if left else _wrist_r
	if wrist == null:
		return
	var local := (fore.global_basis.orthonormalized().inverse() * back) * (-1.0 if left else 1.0)
	var turn := atan2(-local.z, local.x) if Vector2(local.x, local.z).length() > 0.05 else 0.0
	turn = clampf(turn, -2.4, 2.4) * w
	fore.basis = fore.basis * Basis(Vector3.UP, turn * 0.6)
	wrist.basis = Basis(Vector3.UP, turn * 0.4)


## Does the deed [param kind] (see [Handwork]) before others' eyes, just as the
## hero's own hands do it before his: to [param at], or to nothing, with
## [param thing] in his hands where the deed has one (the caller owns it, and
## has it back when the deed is over). Returns how long it takes.
## [codeblock]
## hector.perform(&"doff", null, hector.take_helmet(self))
## [/codeblock]
func perform(kind: StringName, at: Node3D = null, thing: Node3D = null) -> float:
	deed = kind
	deed_t = 0.0
	deed_waits = false
	_deed_at = at
	_deed_hold = Transform3D.IDENTITY
	_deed_thing = thing
	_deed_size = thing.global_basis.get_scale() if thing != null and thing.is_inside_tree() else Vector3.ONE
	_deed_was = thing.global_transform if thing != null and thing.is_inside_tree() else null
	# The hands that work hold nothing else.
	if _hand_free == Vector2i.ZERO:
		_hand_free = Vector2i(1 if _weapon.visible else 0, 1 if _shield != null and _shield.visible else 0) + Vector2i(2, 2)
	_weapon.visible = false
	# (A shield slung on his back is in no hand.)
	if _shield != null and not slung and not Handwork.says(kind, "one"):
		_shield.visible = false
	_run_deed(_scratch, 0.0)
	return Handwork.seconds(kind)


## Lets go of what he was doing; his own pose takes his arms back.
func end_deed() -> void:
	deed = &""
	if _hand_free != Vector2i.ZERO:
		_weapon.visible = _hand_free.x == 3
		if _shield != null:
			_shield.visible = _hand_free.y == 3
		_hand_free = Vector2i.ZERO
	_deed_at = null
	_deed_thing = null
	_palms.clear()
	for joint: Node3D in [_fore_l, _fore_r]:
		joint.rotation = Vector3(joint.rotation.x, 0.0, 0.0)
	if _wrist_l != null:
		_wrist_l.rotation = Vector3.ZERO
	reach_l = null
	reach_r = null
	_curl = Vector2(-1.0, -1.0)
	_set_hands()


## Where his eyes are and which way he is turned, level: what the keys of a
## deed are given from, and to his own size (a giant's arms go farther).
func eye_frame() -> Transform3D:
	var yaw := global_basis.get_euler().y
	var size := global_basis.get_scale().y
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), _head.global_position + Vector3(0.0, EYE_UP * size, 0.0))


## Carries the deed on, and bends his body to it.
func _run_deed(p: Pose, delta: float) -> void:
	var low := 0.0
	if deed != &"":
		if not deed_waits:
			deed_t += delta
		if deed_t >= Handwork.seconds(deed) and not deed_waits:
			end_deed()
		else:
			var eye := Handwork.number(deed, "eye", 0.0)
			if eye > 0.0 and (deed_t < Handwork.contact(deed) + 0.3 or Handwork.says(deed, "stays")):
				low = clampf((STANDING_EYE - eye) / STOOP_EYE, 0.0, 1.3)
			var felt: Vector3 = Handwork.at(deed, deed_t, Transform3D.IDENTITY)["body"]
			p.head.x += felt.x
			p.spine.x -= felt.z * 2.0
			reach_weight = move_toward(reach_weight, 1.0, delta * 5.0) if deed_t < Handwork.seconds(deed) - 0.3 or Handwork.says(deed, "keeps") \
				else move_toward(reach_weight, 0.0, delta * 3.3)
	_stoop = lerpf(_stoop, low, 1.0 - exp(-5.0 * delta))
	if _stoop > 0.005:
		if stance == &"seated" or stance == &"sit":
			# (He bends to it where he sits.)
			p.spine.x -= 0.5 * _stoop
			p.head.x += 0.1 * _stoop
			return
		# Down on one knee, the back bent the rest of the way.
		var k := minf(_stoop, 1.0)
		p.body_y -= 0.42 * k
		p.thigh_l = p.thigh_l.lerp(Vector3(1.45, 0.0, -0.12), k)
		p.shin_l = lerpf(p.shin_l, -1.5, k)
		p.thigh_r = p.thigh_r.lerp(Vector3(0.12, 0.0, 0.08), k)
		p.shin_r = lerpf(p.shin_r, -1.62, k)
		p.spine.x -= 0.5 * _stoop
		p.head.x += 0.1 * _stoop


## Puts what he holds, and his hands, where the deed has them now.
func _place_hands() -> void:
	var eye := eye_frame()
	if is_instance_valid(_deed_at) and _deed_at.is_inside_tree():
		_deed_hold = _deed_at.global_transform
	var hold := _deed_hold if _deed_hold != Transform3D.IDENTITY else eye
	var now := Handwork.at(deed, deed_t, eye.affine_inverse() * Handwork.anchor_frame(deed, eye.origin, hold),
		eye.affine_inverse() * (_deed_was as Transform3D) if _deed_was is Transform3D else null)
	if is_instance_valid(_deed_thing) and _deed_thing.is_inside_tree() and now["shown"]:
		var there := eye * (now["thing"] as Transform3D)
		_deed_thing.global_transform = Transform3D(there.basis.orthonormalized().scaled_local(_deed_size), there.origin)
		if _deed_thing.has_method(&"worked") and now.has("r"):
			_deed_thing.call(&"worked", deed_t, (now["thing"] as Transform3D).affine_inverse() * (now["r"]["at"] as Vector3))
	_palms = [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		var side: String = ["l", "r"][i]
		var hand: Dictionary = now.get(side, {})
		var at: Variant = eye * (hand["at"] as Vector3) if not hand.is_empty() else null
		if i == 0:
			reach_l = at
		else:
			reach_r = at
		if not hand.is_empty():
			_palms[i] = eye.basis * (hand["back"] as Vector3)
			if _mh != "" and _skel != null:
				_curl_hand(i == 0, hand["close"])


## Where a small child sits on his left arm, from his eyes (m): the child's
## feet, so that his head comes to the shoulder.
const ON_ARM := Vector3(-0.085, -0.8, -0.185)
## How long a child handed to him takes to settle there (s).
const SETTLES := 0.45


## Takes [param child] (a figure with the small child's body) on to his arm, from
## wherever he is, or with null lets go of the one he has. The child goes with
## his breast from then on: shy ([member drive] 0) with his face hidden against
## him, at ease (1) turned to look out.
func hold_small(child: Humanoid) -> void:
	if child == null:
		_small = null
		_palms.clear()
		reach_l = null
		reach_r = null
		return
	_small = child
	_small_t = 0.0
	_small_was = eye_frame().affine_inverse() * child.global_transform.orthonormalized()
	child.stance = &"in_arms"
	reach_weight = maxf(reach_weight, 0.6)


## The child on his arm, or null.
func small_child() -> Humanoid:
	return _small if is_instance_valid(_small) else null


func _carry_small(delta: float) -> void:
	if not is_instance_valid(_small) or not _small.is_inside_tree():
		hold_small(null)
		return
	_small_t += delta
	var eye := eye_frame()
	var sits := Transform3D(Basis(Vector3.UP, lerpf(2.6, 0.55, clampf(_small.drive, 0.0, 1.0))), ON_ARM)
	var now := _small_was.interpolate_with(sits, smoothstep(0.0, SETTLES, _small_t))
	var there := eye * now
	_small.global_transform = Transform3D(there.basis.orthonormalized().scaled_local(_small.global_basis.get_scale()), there.origin)
	# The left forearm under him, the right hand at his side.
	reach_l = eye * (now.origin + Vector3(0.085, 0.235, -0.03))
	reach_r = eye * (now.origin + Vector3(0.125, 0.42, 0.0))
	reach_weight = move_toward(reach_weight, 1.0, delta * 4.0)
	_palms = [eye.basis * Vector3(-0.2, -1.0, 0.0).normalized(), eye.basis * Vector3(1.0, 0.0, -0.35).normalized()]
	if _mh != "" and _skel != null:
		_curl_hand(true, 0.3)
		_curl_hand(false, 0.35)


## A point on the trunk, given in the spine's own space (front is -Z), in the world.
func body_point(local: Vector3) -> Vector3:
	return _spine.to_global(local)


## The trunk's axes in the world (front is -Z).
func body_basis() -> Basis:
	return _spine.global_basis.orthonormalized()


## True while a takedown is being played on this figure.
func is_taken() -> bool:
	return _taken_t >= 0.0


func _taken_pose(p: Pose) -> void:
	var t := _taken_t
	var k := _taken_kind
	var seize_at := Takedown.at(k, &"seize")
	var stab_at := Takedown.at(k, &"stab")
	var still_at := Takedown.at(k, &"still")
	var down_at := Takedown.at(k, &"down")
	var fight := Takedown.struggle(k, t)
	var seize := Takedown.ease_in(t, seize_at, seize_at + 0.14)
	# The blade going in: one hard spasm through the whole body.
	var jolt := exp(-pow((t - stab_at - 0.04) / 0.07, 2.0))
	var claw := func(rate: float, off: float) -> float: return sin(t * rate + off) * fight
	if k == &"sleep":
		# Started awake with a hand over his mouth: the head jerks, the hands
		# fly up at the arm across him, the legs kick, then all goes slack.
		var start := exp(-pow((t - seize_at - 0.06) / 0.08, 2.0))
		p.head.x += 0.4 * start + 0.25 * jolt + 0.12 * claw.call(8.0, 0.0)
		p.head.y += 0.15 * claw.call(5.0, 1.0)
		p.spine.x += 0.2 * start + 0.18 * jolt + 0.08 * claw.call(6.0, 0.5)
		p.body_y += 0.05 * start + 0.03 * jolt
		p.arm_r.x += (1.2 + 0.35 * claw.call(12.0, 0.0)) * minf(fight * 1.4, 1.0)
		p.fore_r += 0.9 * minf(fight * 1.4, 1.0)
		p.arm_l.x += (1.0 + 0.35 * claw.call(11.0, 1.3)) * minf(fight * 1.4, 1.0)
		p.fore_l += 0.8 * minf(fight * 1.4, 1.0)
		p.thigh_l.x += 0.35 * claw.call(10.0, 0.0)
		p.thigh_r.x += 0.35 * claw.call(10.0, 2.0)
		p.shin_l += -0.3 * absf(claw.call(10.0, 0.0))
		p.shin_r += -0.3 * absf(claw.call(10.0, 2.0))
		# Slack: a sitter topples over on his side, a man lying rolls his head away.
		var slump := Takedown.ease_in(t, still_at - 0.1, down_at)
		if stance == &"sit":
			p.body_rot.z = lerpf(p.body_rot.z, 1.25, slump)
			p.body_y -= 0.12 * slump
			p.spine.x = lerpf(p.spine.x, 0.05, slump)
		p.head.y = lerpf(p.head.y, 0.7, slump)
		p.head.x = lerpf(p.head.x, 0.1, slump)
		p.arm_l = p.arm_l.lerp(Vector3(0.3, 0.0, -0.5), slump)
		p.arm_r = p.arm_r.lerp(Vector3(0.2, 0.0, 0.45), slump)
		p.fore_l = lerpf(p.fore_l, 0.4, slump)
		p.fore_r = lerpf(p.fore_r, 0.3, slump)
		# His hands go to the arm across him while he fights it.
		reach_weight = minf(fight * 1.6, 1.0)
		return
	# Standing. Seized: arched back against the man behind him, the head
	# dragged back by the hand over his mouth, both hands up clawing at it,
	# the legs kicking for a footing.
	var a := _tk_seized
	a.reset()
	a.body_y = 0.03
	a.body_rot = Vector3(0.0, 0.08 * claw.call(5.0, 0.0), 0.06 * claw.call(6.3, 1.0))
	a.spine = Vector3(0.18 + 0.12 * jolt, 0.07 * claw.call(9.0, 0.0), 0.05 * claw.call(7.0, 2.0))
	a.head = Vector3(0.36 + 0.1 * jolt, 0.16 * claw.call(6.0, 0.4), 0.1 * claw.call(8.0, 1.1))
	a.arm_l = Vector3(1.95 + 0.3 * claw.call(13.0, 0.0), 0.0, -0.3 - 0.2 * claw.call(11.0, 0.7))
	a.fore_l = 1.95 + 0.35 * claw.call(17.0, 1.0)
	a.arm_r = Vector3(1.85 + 0.3 * claw.call(12.0, 1.0), 0.0, 0.3 + 0.2 * claw.call(10.0, 0.2))
	a.fore_r = 1.9 + 0.35 * claw.call(15.0, 0.0)
	var kick_l := maxf(sin(t * 8.0), 0.0) * fight
	var kick_r := maxf(sin(t * 8.0 + PI), 0.0) * fight
	a.thigh_l = Vector3(0.32 * kick_l, 0.0, -0.06)
	a.thigh_r = Vector3(0.32 * kick_r, 0.0, 0.06)
	a.shin_l = -0.55 * kick_l
	a.shin_r = -0.55 * kick_r
	a.shield_pos = p.shield_pos
	a.shield_rot = p.shield_rot
	# His knees go: sunk to them, slack, the head lolling back.
	var b := _tk_knelt
	b.reset()
	b.body_y = -0.48
	b.body_rot = Vector3(0.15, 0.0, 0.0)
	b.spine = Vector3(0.25, 0.0, 0.0)
	b.head = Vector3(0.45, 0.25, 0.1)
	b.arm_l = Vector3(0.5, 0.0, -0.25)
	b.fore_l = 0.7
	b.arm_r = Vector3(0.45, 0.0, 0.25)
	b.fore_r = 0.6
	b.thigh_l = Vector3(0.35, 0.0, -0.12)
	b.shin_l = -1.9
	b.thigh_r = Vector3(0.3, 0.0, 0.12)
	b.shin_r = -1.85
	b.shield_pos = p.shield_pos
	b.shield_rot = p.shield_rot
	# Laid on his back, the head turned aside, one knee up.
	var c := _tk_laid
	c.reset()
	c.body_y = -0.8
	c.body_rot = Vector3(1.48, 0.15, 0.05)
	c.spine = Vector3(-0.05, 0.15, 0.0)
	c.head = Vector3(0.1, 0.75, 0.0)
	c.arm_l = Vector3(0.35, 0.0, -0.85)
	c.fore_l = 0.35
	c.arm_r = Vector3(0.15, 0.0, 0.55)
	c.fore_r = 0.5
	c.thigh_l = Vector3(0.55, 0.0, -0.1)
	c.shin_l = -1.0
	c.thigh_r = Vector3(0.15, 0.0, 0.18)
	c.shin_r = -0.25 - 0.18 * exp(-pow((t - down_at - 0.18) / 0.06, 2.0))
	c.shield_pos = Vector3(-0.42, 0.05, -0.1)
	c.shield_rot = Vector3(-1.0, 0.6, 0.0)
	p.blend(a, seize)
	p.blend(b, Takedown.ease_in(t, still_at - 0.3, still_at + 0.3))
	p.blend(c, Takedown.ease_in(t, still_at + 0.2, down_at))
	# What he held falls from his hands as they go to his mouth; they
	# take hold of the arm across his face until his strength goes.
	if _weapon != null:
		_weapon.visible = t < seize_at + 0.08
	reach_weight = seize * (1.0 - Takedown.ease_in(t, still_at - 0.3, still_at + 0.1))


## The face in a takedown: eyes wide from the moment he is seized (a sleeper
## wakes), the mouth working under the hand, then shut.
func _taken_face(delta: float) -> void:
	var t := _taken_t
	var seize_at := Takedown.at(_taken_kind, &"seize")
	var still_at := Takedown.at(_taken_kind, &"still")
	if t < seize_at:
		_set_lids(sleeping and not look.get("blind", false))
	else:
		sleeping = false
		# Wide open in the struggle; half-lidded once still.
		_set_lids(t > still_at + 0.25 and not look.get("blind", false))
	var fight := Takedown.struggle(_taken_kind, t)
	var gasp := lerpf(_jaw, 0.45 * fight * (0.6 + 0.4 * absf(sin(t * 9.0))), 1.0 - exp(-18.0 * delta))
	_said = Viseme.plain(gasp, _jaw_wide)
	_jaw = gasp
	if t > seize_at:
		# Terror, then pain as the knife goes in, fading as he goes still.
		var felt := FaceExpression.preset(&"afraid" if t < Takedown.at(_taken_kind, &"stab") else &"pain")
		felt = FaceExpression.blend(FaceExpression.preset(&"neutral"), felt, clampf(fight * 1.5, 0.0, 1.0))
		_face = FaceExpression.blend(_face, felt, 1.0 - exp(-8.0 * delta))
	if _jaw > 0.01 or FaceExpression.strength(_face) > 0.02:
		_shape_mouth()
	elif not _jaw_mats.is_empty() or _mh_live:
		_shut_mouth()


## Puts the figure straight into its final death pose (for bodies placed by a mission).
func lie_dead(forward: bool) -> void:
	_dying = true
	_death_forward = forward
	_death_seed = randf() * TAU
	_start_fall(forward, Vector3.ZERO)
	_tilt = _rest_tilt
	_crumple = 1.0
	_fallen = true
	_fall_instant = true
	set_process(true)


## Drops cached figure meshes.
static func reset() -> void:
	_mesh_cache.clear()
	_debris.clear()
