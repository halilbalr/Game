class_name Viewmodel
extends Node3D
## What the player sees of himself: the weapon arm and the shield arm,
## animated in camera space, or, while he is doing something (see [method
## act]), both hands at it: on the tiller, bound at his sides, holding the
## stake in the fire, raising the wine bowl.

const REST := {
	"spear": [Vector3(0.27, -0.25, -0.34), Vector3(0.05, 0.07, -1.0)],
	"sword": [Vector3(0.29, -0.29, -0.46), Vector3(0.95, 0.12, -0.12)],
	"dagger": [Vector3(0.26, -0.27, -0.42), Vector3(0.55, 0.1, -0.1)],
}

## How long the streak behind a blow lasts (s).
const STREAK_LIFE := 0.11

static var _mats: Dictionary = {}
static var _streak_mat: StandardMaterial3D

var weapon_id: String = ""
var blocking: bool = false
## When true the weapon hangs low, out of the way (talk, not war).
var lowered: bool = false
var _right: Node3D
var _left: Node3D
var _weapon: MeshInstance3D
## The weapon arm: a fist set on the hilt, turned with the weapon so the
## grip always lies in the fingers, the forearm from its wrist to the elbow
## and the upper arm on to the shoulder (see [method _lay_weapon_arm]).
var _arm_r: MeshInstance3D
var _fist_r: MeshInstance3D
var _upper_wr: MeshInstance3D
var _shield: MeshInstance3D
var _attack_kind: StringName = &""
var _attack_t: float = -1.0
var _attack_times := Vector3(0.3, 0.12, 0.5)
## Where the hand and the weapon were when the blow began ({"pos", "rot"},
## see [BlowPath]): it starts from there, so one flows out of another.
var _from: Dictionary = {}
## Where they are now, before the sway and the bob of walking.
var _now: Dictionary = {}
## How much the body goes into the blow (a heavy one more).
var _weight: float = 1.0
## Seconds the blade still drags in what it has cut into (see [method landed]).
var _drag: float = 0.0
## A blow given up: where the hand was, and how much of the way home is left.
var _home_from: Dictionary = {}
var _home_k: float = 0.0
## 1 as a shield or a wall throws the blow back, dying away.
var _rebound: float = 0.0
## The streak the weapon's edge leaves in the air: where its foot and its
## point were, frame by frame, newest first, and how old each is (s).
var _streak: MeshInstance3D
var _streak_mesh: ImmediateMesh
var _streak_at: Array[PackedVector3Array] = []
var _streak_age: PackedFloat32Array = []
## The weapon's foot and point along its own axis (-Z), from its mesh.
var _blade := Vector2(-0.12, -0.6)
## The leg he kicks with and slides on: thigh and shin, and how far out it is.
var _thigh: MeshInstance3D
var _shin: MeshInstance3D
var _kick_t: float = -1.0
var _kick_times := Vector2(0.17, 0.44)
## True while he slides on the ground, the leg out before him.
var sliding: bool = false
var _slide_k: float = 0.0
var _bob: float = 0.0
var _sway := Vector2.ZERO
var _block_k: float = 0.0
var _has_shield: bool = false
var _hide_weapon_until_recover: bool = false
var _flinch: float = 0.0
var _shield_radius: float = 0.44
var _lower_k: float = 0.0
## 0 to 1: how far the weapon arm is drawn back for a heavy blow.
var charge: float = 0.0
var _charge_k: float = 0.0
var _bash: float = 0.0

## A moment in the work that is heard and felt: a blow of the blade, a
## squeeze of the wax, the hot point hissing, the rope creaking. Kinds are
## sound names (see Sfx).
signal beat(kind: StringName)

## What the hands are asked to do (see [method act]); empty for the weapon
## and shield. They finish lowering what they hold before they take it up.
var action: StringName = &""
## The body in the work, for the camera: a nod (radians, down is negative),
## a lean to the side (radians), and a push forward (metres).
var body_pitch: float = 0.0
var body_roll: float = 0.0
var body_push: float = 0.0
## The body turned with a blow (radians, + to the left).
var body_yaw: float = 0.0
var _shown: StringName = &""
var _raise: float = 1.0
var _kick: float = 0.0
var _beat_n: int = 0
## 0 to 1: how far along a held action is (the hold to use).
var progress: float = 0.0
## How far the bow is drawn, 0 to 1 (see Player._bow).
var draw: float = 0.0
## True while an arrow lies on the string.
var nocked: bool = true
var _draw_k: float = 0.0
var _loose_k: float = 0.0
## The strength of the action: -1 to 1 on the tiller (the turn), 0 to 1
## against the ropes (the strain).
var drive: float = 0.0
var _anchor: Node3D
var _act_root: Node3D
var _hand_l: MeshInstance3D
var _hand_r: MeshInstance3D
var _props: Dictionary = {}
var _act_t: float = 0.0
var _act_k: float = 0.0
## Hands for work that touches another man (a mouth stopped, a knife put
## in): drawn at their true depth, so his head can hide what is behind it,
## and laid on his surfaces rather than in them. Two open hands, a fist,
## and the knife it holds.
var _touch_l: MeshInstance3D
var _touch_r: MeshInstance3D
var _grip_r: MeshInstance3D
var _knife: MeshInstance3D
var _upper_l: MeshInstance3D
var _upper_r: MeshInstance3D
static var _mats_true: Dictionary = {}
## The hero's shoulders in camera space, and the lengths of his arm's two
## bones: the arms reaching out to touch are bent at the elbow between them.
const SHOULDER_L := Vector3(-0.19, -0.3, 0.12)
const SHOULDER_R := Vector3(0.19, -0.3, 0.12)
const UPPER := 0.31
const LOWER := 0.3

## Where a hand goes on a face, in the space of a mouth anchor (see
## Humanoid.mouth_anchor): the point on the skin and the way out of it.
const MOUTH_AT := Vector3(0.0, -0.003, 0.0)
const MOUTH_OUT := Vector3(0.0, -0.15, -1.0)
const BROW_AT := Vector3(0.0, 0.095, 0.012)
const BROW_OUT := Vector3(0.0, 0.45, -0.9)
## From the skin to the middle of an open hand laid on it.
const PALM_DEPTH := 0.034
const CONTACT_ACTS := [&"takedown", &"takedown_low", &"stifle"]


## The view-model material set, keyed like [Mats]: the figure materials,
## each with its depth pulled toward the camera so a long spear never pokes
## through a wall or a man standing close.
static func materials() -> Dictionary:
	if _mats.is_empty():
		for key: StringName in Mats.FIGURE:
			var spec: Array = Mats.FIGURE[key]
			var src := Mats.shader(str(spec[0]))
			var sh := Shader.new()
			var pull := "\tPOSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);\n\tPOSITION.z = mix(POSITION.z, POSITION.w, 0.86);\n"
			sh.code = src.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;") \
				.replace("\tlp = VERTEX;\n", "\tlp = VERTEX;\n" + pull)
			var m := ShaderMaterial.new()
			m.shader = sh
			for k: String in spec[1]:
				m.set_shader_parameter(k, (spec[1] as Dictionary)[k])
			_mats[key] = m
		_mats[&"tint_2s"] = _mats[&"tint"]
		_mats[&"figure_2s"] = _mats[&"figure"]
		_mats[&"wool_2s"] = _mats[&"wool"]
	return _mats


## The view-model materials at their true depth (see [member _touch_l]).
static func materials_true() -> Dictionary:
	if _mats_true.is_empty():
		for key: StringName in Mats.FIGURE:
			var spec: Array = Mats.FIGURE[key]
			var src := Mats.shader(str(spec[0]))
			var sh := Shader.new()
			sh.code = src.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
			var m := ShaderMaterial.new()
			m.shader = sh
			for k: String in spec[1]:
				m.set_shader_parameter(k, (spec[1] as Dictionary)[k])
			_mats_true[key] = m
	return _mats_true


## Builds the arms for a hero's outfit.
func setup(look: Dictionary) -> void:
	# Always in sight and close: rounded as finely as the named characters.
	var was_body := Sculpt.body
	Sculpt.body = Sculpt.hero
	var mats := materials()
	_right = Node3D.new()
	add_child(_right)
	_weapon = MeshInstance3D.new()
	_weapon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_right.add_child(_weapon)
	_arm_r = _forearm(look, mats, false, true, false)
	_right.add_child(_arm_r)
	_upper_wr = _upper_arm(look, mats)
	_right.add_child(_upper_wr)
	var fist := GeoBuilder.new()
	fist.chunk_size = 0.0
	FigureMesh.hand(fist, look.get("skin", Color(0.7, 0.5, 0.36)), Vector3.ZERO)
	_fist_r = MeshInstance3D.new()
	_fist_r.mesh = fist.build_mesh(mats)
	_fist_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_right.add_child(_fist_r)
	_left = Node3D.new()
	add_child(_left)
	var shield_kind: String = look.get("shield", "none")
	_has_shield = shield_kind != "none"
	_shield_radius = float(Gear.SHIELD_RADIUS.get(shield_kind, 0.44))
	if _has_shield:
		_shield = MeshInstance3D.new()
		_shield.mesh = Gear.shield_mesh(shield_kind, look.get("shield_hide", Color(0.4, 0.28, 0.18)), mats, "view")
		_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_left.add_child(_shield)
		var arm_l := _forearm(look, mats)
		_left.add_child(arm_l)
		arm_l.rotation = Vector3(PI * 0.5 - 0.5, 0.0, 0.5)
		arm_l.position = Vector3(0.02, 0.0, 0.07) + arm_l.basis * Vector3(0, 0.3, 0.0)
	_thigh = MeshInstance3D.new()
	_shin = MeshInstance3D.new()
	var bare := look.duplicate()
	bare.erase("fit")
	_thigh.mesh = FigureMesh.leg(bare, true, mats)
	_shin.mesh = FigureMesh.leg(bare, false, mats)
	for leg: MeshInstance3D in [_thigh, _shin]:
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leg.visible = false
		add_child(leg)
	_streak_mesh = ImmediateMesh.new()
	_streak = MeshInstance3D.new()
	_streak.mesh = _streak_mesh
	_streak.material_override = _streak_material()
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_streak)
	_act_root = Node3D.new()
	_act_root.visible = false
	add_child(_act_root)
	_hand_l = _forearm(look, mats)
	_hand_r = _forearm(look, mats)
	_act_root.add_child(_hand_l)
	_act_root.add_child(_hand_r)
	var deep := materials_true()
	_touch_l = _forearm(look, deep, true, true)
	_touch_r = _forearm(look, deep, true, true)
	_grip_r = _forearm(look, deep, false, true)
	_upper_l = _upper_arm(look, deep)
	_upper_r = _upper_arm(look, deep)
	_knife = MeshInstance3D.new()
	_knife.mesh = Gear.weapon_mesh("dagger", deep, "view_true")
	_knife.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node: Node3D in [_touch_l, _touch_r, _grip_r, _knife, _upper_l, _upper_r]:
		node.visible = false
		_act_root.add_child(node)
	Sculpt.body = was_body


## Puts the hands to [param kind] ("" to take up weapon and shield again):
## &"helm" (on the tiller at [param anchor], a node with children "GripL"
## and "GripR"), &"bound", &"wax", &"chop", &"fire", &"bowl", &"stake", &"cling",
## &"bear" (a man in both arms), &"stifle" (both hands over the mouth at
## [param anchor]), &"dig" (the sword driven into the ground), &"cut" (one slow
## stroke of it), &"pour" (a jug of [member pouring]), &"sow" (barley from a
## bowl), &"reach" (both arms held out to someone, closing as the work goes on).
func act(kind: StringName, anchor: Node3D = null) -> void:
	action = kind
	_anchor = anchor


## Takes up what the hands now hold: the props for [param kind] shown, the
## rest put away.
func _take_up(kind: StringName) -> void:
	_shown = kind
	_act_t = 0.0
	_beat_n = 0
	for k: StringName in _props:
		(_props[k] as Node3D).visible = false
	var touching := kind in CONTACT_ACTS
	_touch_l.visible = touching
	_touch_r.visible = kind == &"stifle"
	_upper_l.visible = touching
	_upper_r.visible = touching
	_grip_r.visible = touching and kind != &"stifle"
	_knife.visible = _grip_r.visible
	_hand_l.visible = not touching
	_hand_r.visible = not touching
	if kind in [&"fire", &"stake"]:
		_prop(&"stake").visible = true
	elif kind in [&"bowl", &"wax", &"bound", &"cling", &"pour", &"sow"]:
		_prop(kind).visible = true
	elif kind == &"bow":
		for k: StringName in [&"bow", &"arrow", &"cord"]:
			_prop(k).visible = true


## Work done with the weapon in the hand.
const WITH_WEAPON: Array[StringName] = [&"chop", &"dig", &"cut"]

## What the jug of &"pour" holds, and how high what it runs onto lies (world y).
var pouring := Color(0.12, 0.012, 0.035)
var pouring_onto: float = 0.0


## Emits [signal beat] once each time [param period] seconds of the work pass.
func _every(period: float, kind: StringName) -> bool:
	var n := int(_act_t / period)
	if n > _beat_n:
		_beat_n = n
		beat.emit(kind)
		return true
	return false


func _prop(kind: StringName) -> Node3D:
	if _props.has(kind):
		return _props[kind]
	var mats := materials()
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var node := Node3D.new()
	var mesh: Mesh = null
	match kind:
		&"bow":
			mesh = Gear.weapon_mesh("bow", mats, "view")
		&"arrow":
			mesh = Gear.weapon_mesh("arrow", mats, "view")
		&"cord":
			# The bowstring, in two lengths from the tips to the nock, laid
			# each frame: a unit length along +Y, stretched to fit.
			Sculpt.lathe(gb, &"hide", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0013, 0.0), Vector2(0.0013, 1.0)]), 4,
				Color(0.84, 0.78, 0.66), 1.0, 1)
			var one := gb.build_mesh(mats)
			for i in 2:
				var length := MeshInstance3D.new()
				length.mesh = one
				length.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(length)
			node.visible = false
			_act_root.add_child(node)
			_props[kind] = node
			return node
		&"stake":
			# A fathom of green olive wood, sharpened and charred.
			var along := Basis(Vector3.RIGHT, -PI * 0.5)
			var char_ := func(_u: float, v: float) -> Color:
				return Color(0.42, 0.34, 0.2).lerp(Color(0.08, 0.06, 0.05), smoothstep(0.7, 0.9, v))
			Sculpt.lathe(gb, &"hide", Transform3D(along, Vector3.ZERO), PackedVector2Array([Vector2(0.0, -0.36),
				Vector2(0.045, -0.34), Vector2(0.05, 0.6), Vector2(0.04, 1.1), Vector2(0.0, 1.32)]), 9, char_, 1.0, 3)
			var tip := MeshInstance3D.new()
			var tgb := GeoBuilder.new()
			tgb.chunk_size = 0.0
			Sculpt.lathe(tgb, &"ember", Transform3D(along, Vector3.ZERO), PackedVector2Array([Vector2(0.03, 1.2),
				Vector2(0.012, 1.3), Vector2(0.0, 1.33)]), 8, Color.WHITE, 1.0, 2)
			tip.mesh = tgb.build_mesh({&"ember": Mats.get_mat(&"ember")})
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(tip)
		&"bowl":
			# The ivy-wood bowl, brimming with dark wine.
			Sculpt.lathe_hard(gb, &"hide", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0),
				Vector2(0.11, 0.035), Vector2(0.135, 0.08), Vector2(0.128, 0.082), Vector2(0.1, 0.04), Vector2(0.0, 0.03)]), 18,
				Color(0.46, 0.33, 0.18))
			Sculpt.lathe_hard(gb, &"tint", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.07), Vector2(0.124, 0.07)]), 18,
				Color(0.18, 0.02, 0.04))
		&"pour":
			# A two-handled jug, its mouth toward -Z when it is tipped.
			var clay := Color(0.55, 0.32, 0.19)
			Sculpt.lathe(gb, &"tint", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, -0.13), Vector2(0.045, -0.13),
				Vector2(0.085, -0.05), Vector2(0.095, 0.02), Vector2(0.06, 0.09), Vector2(0.034, 0.125), Vector2(0.036, 0.16),
				Vector2(0.05, 0.175), Vector2(0.042, 0.172), Vector2(0.026, 0.13), Vector2(0.0, 0.12)]), 16,
				func(_u: float, v: float) -> Color: return Color(0.16, 0.10, 0.08) if (v > 0.36 and v < 0.41) or (v > 0.47 and v < 0.49) else clay)
			for sx: float in [-1.0, 1.0]:
				var ear := func(u: float, v: float) -> Vector3:
					var a := lerpf(-1.25, 1.25, v)
					var c := Vector3(sx * (0.048 + 0.052 * cos(a)), 0.09 + 0.055 * sin(a), 0.0)
					return c + Vector3(sx * cos(a), sin(a), 0.0) * cos(u * TAU) * 0.008 + Vector3(0.0, 0.0, sin(u * TAU) * 0.012)
				Sculpt.grid(gb, &"tint", 6, 9, ear, clay.darkened(0.15), true, null)
			# What runs from it: thrown a little forward as it leaves the lip,
			# drawn as it falls one metre and stretched to fit.
			var run := MeshInstance3D.new()
			var sgb := GeoBuilder.new()
			sgb.chunk_size = 0.0
			var stream := func(u: float, v: float) -> Vector3:
				var fallen := v * v
				var r := lerpf(0.0085, 0.0045, v)
				return Vector3(cos(u * TAU) * r, -fallen + sin(u * TAU) * r * (1.0 - v), -0.42 * v + sin(u * TAU) * r)
			Sculpt.grid(sgb, &"tint", 7, 14, stream, Color.WHITE, true, null)
			var wet := StandardMaterial3D.new()
			wet.roughness = 0.06
			wet.metallic_specular = 0.8
			run.mesh = sgb.build_mesh({&"tint": wet, &"figure": wet})
			run.name = "Run"
			run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(run)
		&"sow":
			# A shallow bowl heaped with white barley.
			Sculpt.lathe_hard(gb, &"hide", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0),
				Vector2(0.095, 0.03), Vector2(0.115, 0.065), Vector2(0.108, 0.067), Vector2(0.085, 0.035), Vector2(0.0, 0.025)]), 18,
				Color(0.42, 0.30, 0.17))
			var heap := func(u: float, v: float) -> Vector3:
				var r := v * 0.106
				return Vector3(cos(u * TAU) * r, 0.062 + 0.026 * (1.0 - v * v) + 0.004 * Sculpt.noise(floorf(u * 16.0), floorf(v * 8.0)), sin(u * TAU) * r)
			Sculpt.grid(gb, &"tint", 16, 8, heap, func(u: float, v: float) -> Color:
				return Color(0.80, 0.72, 0.53).darkened(0.3 * Sculpt.noise(floorf(u * 32.0), floorf(v * 9.0))), true, Vector3(0, -1, 0))
			var grain := CPUParticles3D.new()
			var corn := SphereMesh.new()
			corn.radius = 0.004
			corn.height = 0.013
			corn.radial_segments = 4
			corn.rings = 2
			var pale := StandardMaterial3D.new()
			pale.albedo_color = Color(0.86, 0.80, 0.64)
			corn.material = pale
			grain.name = "Grain"
			grain.mesh = corn
			grain.emitting = false
			grain.one_shot = true
			grain.explosiveness = 0.85
			grain.amount = 26
			grain.lifetime = 0.9
			grain.local_coords = false
			grain.direction = Vector3(-0.35, 0.05, -1.0)
			grain.spread = 24.0
			grain.initial_velocity_min = 0.6
			grain.initial_velocity_max = 1.5
			grain.gravity = Vector3(0.0, -7.0, 0.0)
			node.add_child(grain)
		&"wax":
			# A cake of honey-sweet wax, softened in the hands.
			var cake := func(u: float, v: float) -> Vector3:
				var th := PI * v
				var lump := 1.0 + 0.15 * sin(u * TAU * 3.0) * sin(th * 2.0)
				return Vector3(sin(th) * cos(u * TAU) * 0.05, -cos(th) * 0.035, sin(th) * sin(u * TAU) * 0.045) * lump
			Sculpt.grid(gb, &"tint", 10, 6, cake, Color(0.86, 0.72, 0.38), true)
		&"bound":
			# Turns of rope about each wrist.
			for side: float in [-1.0, 1.0]:
				for t in 3:
					var c := Vector3(side * 0.31, -0.375 + t * 0.028, -0.4)
					var turn := func(u: float, v: float) -> Vector3:
						var ring := Vector3(cos(u * TAU) * 0.055, 0.0, sin(u * TAU) * 0.055)
						var tube := Vector3(cos(u * TAU), 0.0, sin(u * TAU)) * cos(v * TAU) * 0.01 + Vector3(0, sin(v * TAU) * 0.01, 0)
						return c + ring + tube
					Sculpt.grid(gb, &"hide", 10, 5, turn, Color(0.62, 0.52, 0.34), true, c)
		&"cling":
			# The ram's fleece close overhead.
			var belly := func(u: float, v: float) -> Vector3:
				var x := lerpf(-0.9, 0.9, u)
				var z := lerpf(0.2, -1.2, v)
				return Vector3(x, 0.34 + 0.08 * Sculpt.noise(floorf(u * 9.0), floorf(v * 5.0)) - 0.12 * (1.0 - absf(x)), z)
			var fleece := func(u: float, v: float) -> Color:
				return Color(0.78, 0.74, 0.64).darkened(0.2 * Sculpt.noise(floorf(u * 14.0), floorf(v * 7.0)))
			Sculpt.grid(gb, &"wool", 18, 8, belly, fleece, false, Vector3(0, 1, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh if mesh != null else gb.build_mesh(mats)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	node.visible = false
	_act_root.add_child(node)
	_props[kind] = node
	return node


## Stretches a length of bowstring from [param a] to [param b].
func _cord(length: Node3D, a: Vector3, b: Vector3) -> void:
	var along := b - a
	var y := along.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	length.transform = Transform3D(Basis(x, along, x.cross(y)), a)


## Lays a forearm from [param hand] (the grip) back toward [param elbow], in camera space.
func _aim(arm: Node3D, hand: Vector3, elbow: Vector3, roll: float = 0.0) -> void:
	var y := (elbow - hand).normalized()
	var x := Vector3.RIGHT.slide(y).normalized()
	var b := Basis(x, y, x.cross(y)) * Basis(Vector3.UP, roll)
	arm.transform = Transform3D(b, hand + b * Vector3(0, 0.3, 0.01))


## Poses the hands and props for the current action.
func _act_pose(delta: float) -> void:
	_act_t += delta
	var t := _act_t
	var hl := Vector3(-0.12, -0.3, -0.42)
	var hr := Vector3(0.12, -0.3, -0.42)
	var el := Vector3(-0.3, -0.62, 0.05)
	var er := Vector3(0.3, -0.62, 0.05)
	var roll_l := 0.0
	var roll_r := 0.0
	var shown := true
	match _shown:
		&"helm":
			# Both hands on the tiller bar, wherever it is in view.
			shown = _anchor != null and _anchor.is_inside_tree()
			if shown:
				hl = to_local((_anchor.get_node("GripL") as Node3D).global_position)
				hr = to_local((_anchor.get_node("GripR") as Node3D).global_position)
				shown = hl.z < -0.05 and hl.length() < 1.5 and hr.length() < 1.5
			roll_l = 1.2
			roll_r = -1.2
			# Leaning on the tiller as she answers it.
			body_roll = -drive * 0.025
		&"bound":
			# Lashed at his sides; against the song he strains at the ropes.
			var pull := drive * (0.06 + 0.03 * sin(t * 23.0))
			hl = Vector3(-0.31, -0.35 + pull, -0.4 - pull * 0.5)
			hr = Vector3(0.31, -0.35 + pull * 0.9, -0.4 - pull * 0.4)
			el = Vector3(-0.36, -0.62, 0.05)
			er = Vector3(0.36, -0.62, 0.05)
			(_props[&"bound"] as Node3D).position = Vector3(0, pull, -pull * 0.45)
			# Straining at the ropes: the whole body jerks against them.
			body_roll = drive * 0.018 * sin(t * 11.0)
			body_pitch = drive * 0.02 * sin(t * 7.0)
			body_push = drive * 0.05 * (0.5 + 0.5 * sin(t * 3.0))
			if drive > 0.45:
				_every(0.9, &"rope")
		&"wax":
			# Kneading the wax warm in the sun.
			var k := sin(t * 5.0) * 0.025
			hl = Vector3(-0.07 + k, -0.24, -0.38)
			hr = Vector3(0.07 + k, -0.24 - k, -0.38)
			var wax: Node3D = _props[&"wax"]
			wax.position = Vector3(k, -0.25, -0.39)
			wax.rotation = Vector3(0.3, t * 1.4, 0.2 * sin(t * 5.0))
			roll_l = 1.4
			roll_r = -1.4
			_every(0.63, &"knead")
			body_pitch = -0.03
		&"fire":
			# The point held down in the embers, turned and turned.
			var stake: Node3D = _props[&"stake"]
			stake.position = Vector3(0.17, -0.33, -0.6)
			stake.rotation = Vector3(-0.3, -0.04, t * 2.2)
			hl = stake.position + stake.basis * Vector3(0, 0, -0.02)
			hr = stake.position + stake.basis * Vector3(0, 0, 0.26)
			if progress > 0.0:
				# Bent over the embers, turning the point in them.
				body_pitch = -0.05
				body_push = 0.06
				_every(1.1, &"sizzle")
		&"stake":
			# Driven in with the whole weight, and twisted like a shipwright's drill.
			var stake: Node3D = _props[&"stake"]
			var push := sin(minf(progress, 1.0) * PI * 0.5) * 0.28
			stake.position = Vector3(0.17, -0.24, -0.62 - push)
			stake.rotation = Vector3(0.04, -0.04, t * 6.0)
			hl = stake.position + stake.basis * Vector3(0, 0, 0.0)
			hr = stake.position + stake.basis * Vector3(0, 0, 0.27)
			if progress > 0.0:
				# The whole weight behind it, leaning in, twisting.
				body_push = 0.16 * sin(minf(progress, 1.0) * PI * 0.5)
				body_roll = 0.025 * sin(t * 6.0) * minf(progress * 2.0, 1.0)
				body_pitch = -0.02
				_every(0.5, &"sizzle")
		&"bowl":
			# The bowl lifted up to the giant's mouth.
			var lift := minf(t / 0.8, 1.0)
			var bowl: Node3D = _props[&"bowl"]
			bowl.position = Vector3(0.0, -0.3 + 0.32 * lift, -0.5 - 0.1 * lift)
			bowl.rotation = Vector3(0.25 * lift, 0.0, 0.0)
			hl = bowl.position + Vector3(-0.12, 0.0, 0.01)
			hr = bowl.position + Vector3(0.12, 0.0, 0.01)
			el = Vector3(-0.28, -0.5 + 0.2 * lift, -0.1)
			er = Vector3(0.28, -0.5 + 0.2 * lift, -0.1)
			roll_l = 0.8
			roll_r = -0.8
		&"pour":
			# Held out over the pit and tipped: it runs while Use is held.
			var tip := smoothstep(0.0, 0.16, progress) * (1.0 - smoothstep(0.93, 1.0, progress))
			var jug: Node3D = _props[&"pour"]
			jug.position = Vector3(0.05, -0.27, -0.50).lerp(Vector3(0.03, -0.11, -0.66), tip)
			jug.rotation = Vector3(-0.1 - 1.72 * tip - 0.25 * progress, 0.12, 0.05 * sin(t * 2.1))
			hr = jug.position + jug.basis * Vector3(0.105, 0.06, 0.02)
			hl = jug.position + jug.basis * Vector3(-0.055, -0.10, 0.03)
			er = Vector3(0.36, -0.46, -0.06)
			el = Vector3(-0.30, -0.62, -0.02)
			roll_r = -1.2
			roll_l = 0.9
			body_pitch = -0.05 * tip
			var run: Node3D = jug.get_node("Run")
			run.visible = tip > 0.75
			if run.visible:
				var mat := (run as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
				mat.albedo_color = pouring
				# Down to what it fills, whichever way he looks.
				var up := (_act_root.global_basis.inverse() * Vector3.UP).normalized()
				var lip := jug.transform * Vector3(0.0, 0.17, -0.036)
				var x := Vector3.RIGHT.slide(up).normalized()
				var fall := clampf((_act_root.global_transform * lip).y - pouring_onto, 0.05, 3.0)
				run.transform = jug.transform.affine_inverse() * Transform3D(Basis(x * (1.0 + 0.15 * sin(t * 19.0)), up * fall, x.cross(up) * sqrt(fall)), lip)
				_every(2.4, &"pour")
		&"sow":
			# A handful from the bowl, cast out over the pit, and another.
			var bowl: Node3D = _props[&"sow"]
			bowl.position = Vector3(-0.10, -0.29, -0.44)
			bowl.rotation = Vector3(0.12, 0.0, 0.1)
			hl = bowl.position + Vector3(-0.09, 0.0, 0.02)
			roll_l = 0.8
			var ph := fposmod(t / 1.05, 1.0) if progress > 0.0 else 0.0
			var dip := bowl.position + Vector3(0.03, 0.10, 0.03)
			var far_out := Vector3(0.16, -0.12, -0.72)
			var cast := smoothstep(0.38, 0.62, ph) * (1.0 - smoothstep(0.74, 1.0, ph))
			hr = dip.lerp(far_out, cast) + Vector3(0.0, 0.07 * sin(clampf(ph / 0.4, 0.0, 1.0) * PI) * (1.0 - cast), 0.0)
			er = Vector3(0.33, -0.5, 0.0)
			roll_r = 0.9 - 1.5 * cast
			if progress > 0.0 and int((t + 0.45) / 1.05) > _beat_n:
				_beat_n = int((t + 0.45) / 1.05)
				var grain: CPUParticles3D = bowl.get_node("Grain")
				grain.position = bowl.transform.affine_inverse() * far_out
				grain.restart()
				beat.emit(&"sow")
		&"reach":
			# Both arms held out to her, and closing.
			var k := smoothstep(0.0, 1.0, clampf(progress, 0.0, 1.0))
			var rise := smoothstep(0.0, 0.45, progress)
			var shut := smoothstep(0.45, 1.0, progress)
			var tremble := 0.004 * sin(t * 13.0)
			hl = Vector3(-0.20, -0.42, -0.36).lerp(Vector3(-0.25, -0.13, -0.60), rise).lerp(Vector3(-0.05, -0.16, -0.50), shut)
			hr = Vector3(0.20, -0.42, -0.36).lerp(Vector3(0.25, -0.12, -0.60), rise).lerp(Vector3(0.06, -0.12, -0.52), shut)
			hl.y += tremble
			hr.y -= tremble
			el = Vector3(-0.36, -0.52, -0.02)
			er = Vector3(0.36, -0.52, -0.02)
			roll_l = 1.1
			roll_r = -1.1
			body_push = 0.10 * k
		&"takedown", &"takedown_low":
			_takedown_pose()
			return
		&"stifle":
			_stifle_pose()
			return
		&"bow":
			# Held out in the left hand, canted a little; the right draws the
			# string back to the cheek with the arrow on it, and flies back
			# past it as the string is let go.
			# Bending it to string it (held Use, see [member progress]) shows as a draw.
			_draw_k = lerpf(_draw_k, maxf(draw, progress * 0.85), 1.0 - exp(-18.0 * delta))
			_loose_k = maxf(_loose_k - delta * 4.0, 0.0)
			var d := _draw_k
			var bow: Node3D = _props[&"bow"]
			var grip := Vector3(-0.17, -0.25, -0.62).lerp(Vector3(-0.07, -0.13, -0.72), d)
			bow.position = grip
			bow.rotation = Vector3(0.0, 0.0, 0.55 - 0.25 * d)
			# The limbs bend back toward the string as it is drawn.
			bow.scale = Vector3(1.0, 1.0 - 0.05 * d, 1.0 + 1.2 * d)
			var tip_z := Gear.BOW_TIP_Z * 1.3 - 0.05
			var top := bow.transform * Vector3(0.0, Gear.BOW_HALF, tip_z)
			var bottom := bow.transform * Vector3(0.0, -Gear.BOW_HALF, tip_z)
			var nock := ((top + bottom) * 0.5).lerp(Vector3(0.05, -0.1, -0.2), d)
			var cord: Node3D = _props[&"cord"]
			_cord(cord.get_child(0), top, nock)
			_cord(cord.get_child(1), bottom, nock)
			var arrow: Node3D = _props[&"arrow"]
			arrow.visible = nocked
			var rest := grip + Vector3(0.012, 0.012, 0.0)
			arrow.basis = Basis.looking_at(rest - nock, Vector3.UP)
			arrow.position = nock - arrow.basis * Vector3(0.0, 0.0, 0.36)
			hl = grip + Vector3(0.0, -0.005, 0.01)
			el = Vector3(-0.36, -0.46, -0.2).lerp(Vector3(-0.3, -0.36, -0.3), d)
			hr = nock + Vector3(0.022, -0.012, 0.02) + Vector3(0.05, 0.015, 0.1) * _loose_k
			er = Vector3(0.3, -0.56, -0.08).lerp(Vector3(0.4, -0.14, 0.05), maxf(d, _loose_k * 0.6))
			roll_l = -0.3
			roll_r = 1.3
		&"cling":
			# Fists in the fleece of the ram's belly.
			var sway := sin(t * 3.0) * 0.02
			# Carried along under the ram's belly, step by step.
			body_roll = sin(t * 3.0) * 0.035
			body_pitch = sin(t * 6.0) * 0.015
			hl = Vector3(-0.17, 0.3 + sway, -0.45)
			hr = Vector3(0.17, 0.3 - sway, -0.5)
			el = Vector3(-0.3, -0.05, 0.05)
			er = Vector3(0.3, -0.05, 0.05)
		&"bear":
			# Both arms under a man: the weight of him in every step.
			var sink := sin(t * 1.6) * 0.008
			hl = Vector3(-0.34, -0.44 + sink, -0.46)
			hr = Vector3(0.36, -0.42 + sink, -0.46)
			el = Vector3(-0.3, -0.62, 0.02)
			er = Vector3(0.3, -0.62, 0.02)
			roll_l = 2.4
			roll_r = -2.4
			body_pitch = -0.05 + sink
			body_roll = sin(t * 0.8) * 0.008
	_hand_l.visible = shown
	_hand_r.visible = shown
	_aim(_hand_l, hl, el, roll_l)
	_aim(_hand_r, hr, er, roll_r)

## The upper arm, elbow (y = 0) to shoulder (y = UPPER): the muscle of it,
## and the tunic's sleeve over the top.
func _upper_arm(look: Dictionary, mats: Dictionary) -> MeshInstance3D:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var skin: Color = look.get("skin", Color(0.7, 0.5, 0.36))
	Sculpt.loft(gb, &"skin", Transform3D.IDENTITY, [[-0.03, 0.0, 0.0, 0.0, 0, 0, 2], [-0.01, 0.045, 0.045, 0.046, 0, 0, 2],
		[0.08, 0.05, 0.05, 0.052, 0, 0, 2], [0.18, 0.057, 0.06, 0.058, 0, 0, 2], [UPPER, 0.06, 0.06, 0.06, 0, 0, 2]], 10, skin, 1)
	var tunic: Color = look.get("tunic", Color(0.8, 0.75, 0.65))
	Sculpt.loft(gb, &"wool", Transform3D.IDENTITY, [[0.2, 0.066, 0.066, 0.066, 0, 0, 2], [UPPER + 0.02, 0.068, 0.068, 0.068, 0, 0, 2]],
		10, tunic, 1)
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(mats)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Where the elbow goes for a hand at [param hand] from [param shoulder]
## (camera space): the two bones meet where both lengths allow, the elbow
## swung down and out to [param side]. Beyond reach the arm is straight.
func _elbow(shoulder: Vector3, hand: Vector3, side: float) -> Vector3:
	var to := hand - shoulder
	var d := clampf(to.length(), 0.05, UPPER + LOWER - 0.002)
	var along := to.normalized()
	var a := (UPPER * UPPER - LOWER * LOWER + d * d) / (2.0 * d)
	var h := sqrt(maxf(UPPER * UPPER - a * a, 0.0))
	var pole := Vector3(side * 0.6, -1.0, 0.15)
	var perp := (pole - along * pole.dot(along)).normalized()
	return shoulder + along * a + perp * h


## From the middle of a fist to its wrist, in the fist's own space.
const WRIST := Vector3(0.0, 0.055, 0.0)
## From the wrist to the elbow along the forearm (see FigureMesh.forearm).
const WRIST_TO_ELBOW := Vector3(0.0, 0.245, 0.01)
## How far a wrist bends from straight (radians).
const WRIST_BEND := 0.87
## How far the body lunges into a blow that reaches past the arm (m).
const LUNGE := 0.1
## The shoulder the weapon arm hangs from (camera space): lower and further
## out than [constant SHOULDER_R], so the arm comes up into the view from
## below rather than lying across it.
const WEAPON_SHOULDER := Vector3(0.27, -0.44, 0.06)


## Lays the weapon arm: the forearm from the wrist of the fist on the hilt
## toward where the elbow would be for a hand there (see [method _elbow]),
## the wrist bent no further than [constant WRIST_BEND], and the upper arm
## from that elbow to the shoulder. All in the space of the hand.
func _lay_weapon_arm() -> void:
	var to_hand := _right.transform.affine_inverse()
	var shoulder := WEAPON_SHOULDER
	var e := to_hand * _elbow(shoulder, _right.position, 1.0)
	var y := (e - WRIST).normalized()
	var bend := acos(clampf(y.y, -1.0, 1.0))
	if bend > WRIST_BEND:
		var axis := Vector3.UP.cross(y)
		axis = axis.normalized() if axis.length() > 0.001 else Vector3.RIGHT
		y = Vector3.UP.rotated(axis, WRIST_BEND)
	var x := Vector3.RIGHT.slide(y).normalized()
	var b := Basis(x, y, x.cross(y))
	var elbow := WRIST + b * WRIST_TO_ELBOW
	_arm_r.transform = Transform3D(b, elbow)
	_aim_upper(_upper_wr, elbow, to_hand * shoulder)


## How far the weapon forearm bends from the fist at the wrist (radians).
func wrist_bend() -> float:
	return acos(clampf(_arm_r.basis.y.normalized().dot(_fist_r.basis.y.normalized()), -1.0, 1.0))


## Lays the upper arm from [param elbow] up to [param shoulder].
func _aim_upper(upper: Node3D, elbow: Vector3, shoulder: Vector3) -> void:
	var y := shoulder - elbow
	var len := y.length()
	y = y.normalized()
	var x := Vector3.RIGHT.slide(y)
	x = x.normalized() if x.length() > 0.01 else Vector3.FORWARD
	upper.transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3(1.0, maxf(len / UPPER, 0.6), 1.0)), elbow)


## A whole arm from the shoulder to a hand at [param hand]: the forearm laid
## by [param lay] (its elbow given), and the upper arm to the shoulder. A
## hand out of reach pulls the forearm along the line to it.
## With [param elbow_to] (camera space) and [param elbow_k] the elbow is
## drawn toward a given place instead, so an arm can go round something
## (a man's head) rather than through it.
func _reach_arm(fore: Node3D, upper: Node3D, shoulder: Vector3, hand: Vector3, side: float, lay: Callable,
		elbow_to: Variant = null, elbow_k: float = 0.0) -> void:
	var e := _elbow(shoulder, hand, side)
	if elbow_to is Vector3 and elbow_k > 0.0:
		e = e.lerp(elbow_to, elbow_k)
	# The forearm is one bone: the elbow lies its length from the hand.
	e = hand + (e - hand).normalized() * LOWER
	lay.call(fore, hand, e)
	_aim_upper(upper, e, shoulder)
	upper.visible = fore.visible


## Lays a forearm whose open hand rests at [param at] (the middle of the
## hand, in camera space), the arm running back toward [param elbow] and the
## back of the hand facing [param back] (the palm the other way).
func _aim_palm(arm: Node3D, at: Vector3, elbow: Vector3, back: Vector3) -> void:
	var y := (elbow - at).normalized()
	var x := back.slide(y)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT.slide(y).normalized()
	var b := Basis(x, y, x.cross(y))
	arm.transform = Transform3D(b, at + b * Vector3(0, 0.3, 0.01))


## Lays a forearm whose fist grips a handle at [param at] running along
## [param along] (the way the blade points), toward [param elbow].
func _aim_grip(arm: Node3D, at: Vector3, elbow: Vector3, along: Vector3) -> void:
	var y := (elbow - at).normalized()
	var z := (-along).slide(y)
	z = z.normalized() if z.length() > 0.01 else Vector3.BACK.slide(y).normalized()
	var b := Basis(y.cross(z), y, z)
	arm.transform = Transform3D(b, at + b * Vector3(0, 0.3, 0.01))


func _nlerp(a: Vector3, b: Vector3, k: float) -> Vector3:
	var v := a.lerp(b, k)
	return v.normalized() if v.length() > 0.001 else b


## Where a man can take hold of the hero's arms in work that touches him:
## the left wrist, the middle of the left forearm, the right wrist and the
## middle of the right forearm, in the world.
func touch_points() -> PackedVector3Array:
	var out := PackedVector3Array()
	for arm: Node3D in [_touch_l, _touch_r if _touch_r.visible else _grip_r]:
		out.append(arm.to_global(Vector3(0.0, -0.22, 0.0)))
		out.append(arm.to_global(Vector3(0.0, -0.1, 0.0)))
	return out


## The man whose face [member _anchor] is on, or null.
func _figure() -> Humanoid:
	var n: Node = _anchor
	while n != null and not (n is Humanoid):
		n = n.get_parent()
	return n as Humanoid


## Where an open hand lies on the face [member _anchor] is on, in camera
## space: the middle of the hand ([param at] in the anchor's own space, out
## by the palm's depth along [param out]) and the way out of the skin.
func _on_face(at: Vector3, out: Vector3) -> Array:
	var a := _anchor.global_transform
	var n := (a.basis * out).normalized()
	var p := a * at + n * PALM_DEPTH
	return [to_local(p), (global_transform.basis.inverse() * n).normalized()]


## Both hands on a man's face: the left over his mouth, the right on his brow
## pressing his head back, each laid on his skin and moving as his head
## moves; leaning into it while he fights (Odyssey 4.287).
func _stifle_pose() -> void:
	var t := _act_t
	var reach := smoothstep(0.0, 0.35, t)
	var fight := 1.0 - smoothstep(0.6, 4.5, t)
	var rest_l := Vector3(-0.15, -0.32, -0.38)
	var rest_r := Vector3(0.15, -0.32, -0.38)
	var rest_back := Vector3(0.0, 1.0, 0.3).normalized()
	var hl := rest_l
	var hr := rest_r
	var bl := rest_back
	var br := rest_back
	var ok := _anchor != null and _anchor.is_inside_tree()
	if ok:
		var m := _on_face(MOUTH_AT, MOUTH_OUT)
		var b := _on_face(BROW_AT, BROW_OUT)
		hl = rest_l.lerp(m[0], reach)
		bl = _nlerp(rest_back, m[1], reach)
		hr = rest_r.lerp(b[0], reach)
		br = _nlerp(rest_back, b[1], reach)
		ok = (m[0] as Vector3).z < -0.1 and (m[0] as Vector3).length() < 1.6
	_touch_l.visible = ok
	_touch_r.visible = ok
	_reach_arm(_touch_l, _upper_l, SHOULDER_L, hl, -1.0, func(f: Node3D, h: Vector3, e: Vector3) -> void: _aim_palm(f, h, e, bl))
	_reach_arm(_touch_r, _upper_r, SHOULDER_R, hr, 1.0, func(f: Node3D, h: Vector3, e: Vector3) -> void: _aim_palm(f, h, e, br))
	body_push = 0.07 * reach
	body_roll = 0.02 * sin(t * 9.0) * fight
	body_pitch = -0.02 * fight * sin(t * 5.0)
	if fight > 0.3:
		_every(0.85, &"grunt")


## The hands in a silent takedown, from [member progress] (seconds into it;
## see [Takedown]). The left hand comes round his head and lies over his
## mouth, and stays there however his head is thrown; the right draws the
## knife back and drives it into his back (a sleeper's chest), holds it while
## he fights, draws it out, and both come away once he is down.
func _takedown_pose() -> void:
	var low := _shown == &"takedown_low"
	var kind := &"sleep" if low else &"stand"
	var t := progress
	var seize_at := Takedown.at(kind, &"seize")
	var stab_at := Takedown.at(kind, &"stab")
	var still_at := Takedown.at(kind, &"still")
	var down_at := Takedown.at(kind, &"down")
	var end := Takedown.seconds(kind)
	var reach := Takedown.ease_in(t, 0.05, seize_at)
	var away := Takedown.ease_in(t, down_at, end)
	var drive := Takedown.ease_in(t, stab_at - 0.06, stab_at + 0.02)
	var out := Takedown.ease_in(t, still_at - 0.1, still_at + 0.25)
	var fig := _figure()
	var ok := fig != null and _anchor.is_inside_tree()
	# Left: round his head (from behind, past his left cheek) to his mouth.
	var rest_l := Vector3(-0.15, -0.32, -0.38)
	var rest_back := Vector3(0.0, 1.0, 0.3).normalized()
	var hl := rest_l
	var bl := rest_back
	if ok:
		var m := _on_face(MOUTH_AT, MOUTH_OUT)
		hl = rest_l.lerp(m[0], reach).lerp(rest_l, away)
		bl = _nlerp(_nlerp(rest_back, m[1], reach), rest_back, away)
	_touch_l.visible = true
	# From behind, the arm goes round the left of his head: elbow out past his
	# ear, forearm along his cheek, hand over his mouth.
	var round_head: Variant = null
	if ok and not low:
		round_head = to_local(_anchor.global_transform * Vector3(-0.24, -0.1, 0.16))
	_reach_arm(_touch_l, _upper_l, SHOULDER_L, hl, -1.0, func(f: Node3D, h: Vector3, e: Vector3) -> void: _aim_palm(f, h, e, bl),
		round_head, reach * (1.0 - away))
	# Right: the knife, from low and drawn back, into him, and out again.
	var rest_r := Vector3(0.2, -0.32, -0.36)
	var rest_along := Vector3(0.0, 0.25, -1.0).normalized()
	var hr := rest_r
	var along := rest_along
	if ok:
		var body := fig.body_basis()
		var into := (body.z if low else -body.z).normalized()
		var contact := fig.body_point(Vector3(0.04, 0.25, -0.11) if low else Vector3(0.07, 0.15, 0.1))
		var drawn := contact - into * 0.38 - body.y * 0.05
		var home := contact - into * 0.07
		var held := to_local(drawn.lerp(home, drive))
		var into_c := (global_transform.basis.inverse() * into).normalized()
		var ready := Takedown.ease_in(t, 0.05, stab_at - 0.08)
		hr = rest_r.lerp(held, ready).lerp(Vector3(0.14, -0.36, -0.46), out).lerp(rest_r, away)
		along = _nlerp(_nlerp(rest_along, into_c, ready), rest_along, out)
	_grip_r.visible = true
	_reach_arm(_grip_r, _upper_r, SHOULDER_R, hr, 1.0, func(f: Node3D, h: Vector3, e: Vector3) -> void: _aim_grip(f, h, e, along))
	_knife.transform = Transform3D(Basis.looking_at(along, Vector3.UP if absf(along.y) < 0.95 else Vector3.BACK), hr)
	_touch_l.visible = true
	_grip_r.visible = true
	_knife.visible = true
	var fight := Takedown.struggle(kind, t)
	var jolt := exp(-pow((t - stab_at - 0.03) / 0.06, 2.0))
	body_push = 0.06 * reach * (1.0 - away) + 0.04 * jolt
	body_roll = 0.02 * sin(progress * 11.0) * fight
	body_pitch = -0.03 * jolt


func _forearm(look: Dictionary, mats: Dictionary, open: bool = false, jointed: bool = false, with_hand: bool = true) -> MeshInstance3D:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	FigureMesh.forearm(gb, look, open, false, with_hand)
	var skin: Color = look.get("skin", Color(0.7, 0.5, 0.36))
	if jointed:
		# Ends at the elbow, rounded off: the upper arm is its own piece.
		Sculpt.loft(gb, &"skin", Transform3D.IDENTITY, [[-0.01, 0.046, 0.046, 0.047, 0, 0, 2], [0.03, 0.044, 0.044, 0.045, 0, 0, 2],
			[0.055, 0.0, 0.0, 0.0, 0, 0, 2]], 10, skin, 1)
	else:
		# The arm runs on up out of sight.
		Sculpt.loft(gb, &"skin", Transform3D.IDENTITY, [[0.0, 0.046, 0.046, 0.047, 0, 0, 2], [0.2, 0.056, 0.056, 0.056, 0, 0, 2],
			[0.5, 0.058, 0.058, 0.058, 0, 0, 2]], 10, skin, 1)
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(mats)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Shows the given weapon in the right hand ("" for an empty hand).
func set_weapon(id: String, long_spear: bool = false) -> void:
	weapon_id = id
	_hide_weapon_until_recover = false
	if id == "" or id == "bow":
		# The bow is held in both hands, as their work (see [method _act_pose]).
		_weapon.mesh = null
	else:
		var mesh_id := "spear_long" if (id == "spear" and long_spear) else id
		Mats.drop_own(_weapon)
		_weapon.mesh = Gear.weapon_mesh(mesh_id, materials(), "view")
		# Its cutting length: the point, and two thirds of the way back to the hand.
		var point := _weapon.mesh.get_aabb().position.z
		_blade = Vector2(maxf(point * 0.35, point + 0.45), point)
	_weapon.visible = true
	# Each blade keeps its own blood.
	_blooded = float(_blood_on.get(weapon_id, 0.0))
	_show_blood()
	_streak_at.clear()
	_streak_age.clear()


## Strikes a blow, by its name in [constant BlowPath.PATHS] (the "anim" of a
## blow in assets/data/combat_moves.json, or &"throw"), from wherever the
## hand is now. [param weight] is how much of the body goes into it.
func attack(kind: StringName, windup: float, strike: float, recover: float, weight: float = 1.0) -> void:
	_attack_kind = kind
	_attack_times = Vector3(windup, strike, recover)
	_attack_t = 0.0
	_from = _now if not _now.is_empty() else _rest_place()
	_weight = weight
	_drag = 0.0
	_hide_weapon_until_recover = false


## Gives up the blow under way: the hand goes home from where it is.
func break_off() -> void:
	if _attack_t >= 0.0 and _attack_t < _attack_times.x + _attack_times.y:
		_attack_t = -1.0
		_home_from = _now
		_home_k = 1.0


## The blow met something: &"flesh" drags at the blade a moment; &"shield",
## &"wall" throw it back the way it came.
## His blade has gone in: [param amount] (0 to 1) more blood on it and, less,
## on the hand that holds it. It dries off over a minute or two.
func bloody(amount: float) -> void:
	_blooded = minf(_blooded + amount, 1.0)
	_show_blood()


## How bloody the weapon in hand is (0 to 1), what is drawn of that, and
## that of the weapons put away.
var _blooded: float = 0.0
var _blood_shown: float = -1.0
var _blood_on: Dictionary = {}


func _dry(delta: float) -> void:
	if _blooded <= 0.0:
		return
	_blooded = maxf(_blooded - delta / maxf(float(Data.tune("blood.dries_in", 110.0)), 1.0), 0.0)
	if absf(_blooded - _blood_shown) > 0.02 or _blooded == 0.0:
		_show_blood()


func _show_blood() -> void:
	_blood_on[weapon_id] = _blooded
	_blood_shown = _blooded
	if _weapon.mesh != null:
		var box := _weapon.mesh.get_aabb()
		var length := minf(box.size.z * 0.45, float(Data.tune("blood.on_blade", 0.5)))
		Blood.stain(_weapon, Vector3(box.get_center().x, box.get_center().y, box.position.z), length * sqrt(_blooded) if _blooded > 0.0 else 0.0)
	# Spatters on the fist and the forearm once there has been enough of it.
	var on_hand := clampf(_blooded * 1.4 - 0.35, 0.0, 1.0) * float(Data.tune("blood.on_hand", 0.17))
	Blood.stain(_fist_r, Vector3(0.0, 0.02, -0.04), on_hand)
	Blood.stain(_arm_r, Vector3(0.0, -0.2, -0.03), on_hand * 1.3)


func landed(on: StringName) -> void:
	if _attack_t < 0.0 or _now.is_empty():
		return
	if on == &"flesh":
		_drag = 0.07
		return
	# Thrown back: from here half way to where it was drawn, then home.
	_rebound = 1.0
	_flinch = maxf(_flinch, 0.35)


## Drives the foot out in front, landing after [param hit_at] of
## [param seconds].
func kick(hit_at: float, seconds: float) -> void:
	_kick_t = 0.0
	_kick_times = Vector2(hit_at, seconds)


## Where the hand rests with the weapon in it ({"pos", "rot"}).
func _rest_place() -> Dictionary:
	var rest: Array = REST.get(weapon_id, REST["sword"])
	return {"pos": rest[0], "rot": Quaternion.from_euler(rest[1])}


## The string let go: the drawing hand flies back past the cheek.
func loose() -> void:
	_loose_k = 1.0
	_draw_k = 0.0


## Hides the weapon as it leaves the hand in a throw.
func release_weapon() -> void:
	_weapon.visible = false
	_hide_weapon_until_recover = true


## Punches the shield forward.
func bash() -> void:
	_bash = 1.0


## Kicks the view model back when the player is struck.
func flinch() -> void:
	_flinch = 1.0


func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Advances the animation. [param move_speed] in m/s, [param look_delta] in radians this frame.
func update(delta: float, move_speed: float, look_delta: Vector2, crouched: bool) -> void:
	_dry(delta)
	# A change of work: what is held goes down out of sight, then the new
	# thing comes up into it.
	if action != _shown and action in [&"takedown", &"takedown_low"]:
		# No lowering first: the hands are already moving.
		_take_up(action)
		_raise = 1.0
	if action != _shown:
		_raise = maxf(_raise - delta * 4.5, 0.0)
		if _raise <= 0.0:
			_take_up(action)
	else:
		_raise = minf(_raise + delta * 3.2, 1.0)
	var low := Vector3(0.0, -0.42, 0.08) * (1.0 - _raise * _raise * (3.0 - 2.0 * _raise))
	_kick = maxf(_kick - delta * 7.0, 0.0)
	body_pitch = 0.0
	body_yaw = 0.0
	body_roll = 0.0
	body_push = 0.0
	# To dig, the sword is turned about in his fist, point down.
	_weapon.rotation.x = PI if _shown == &"dig" else 0.0
	# Doing something with both hands: the weapon and shield are put by.
	var acting := _shown != &"" and not _shown in WITH_WEAPON
	_act_root.visible = acting
	_right.visible = not acting
	if _has_shield:
		_left.visible = _shown == &""
	_lay_leg(delta)
	if acting:
		_draw_streak(delta, false)
		_now = {}
		_act_pose(delta)
		_act_root.position = low
		return
	_bob += delta * (2.0 + move_speed * 1.7)
	var bob_amt := clampf(move_speed / 6.0, 0.0, 1.0)
	var bob := Vector3(sin(_bob) * 0.012, absf(cos(_bob)) * 0.014, 0.0) * bob_amt
	_sway = _sway.lerp(Vector2(clampf(-look_delta.x * 1.4, -0.06, 0.06), clampf(look_delta.y * 1.4, -0.05, 0.05)),
		1.0 - exp(-9.0 * delta))
	_flinch = maxf(_flinch - delta * 4.0, 0.0)
	var rest: Array = REST.get(weapon_id, REST["sword"])
	var pos: Vector3 = rest[0]
	var rot: Vector3 = rest[1]
	if crouched:
		pos += Vector3(-0.02, 0.03, 0.02)
	_lower_k = lerpf(_lower_k, 1.0 if lowered else 0.0, 1.0 - exp(-5.0 * delta))
	pos += Vector3(0.08, -0.22, 0.12) * _lower_k
	rot += Vector3(-0.45, -0.1, 0.0) * _lower_k
	_charge_k = lerpf(_charge_k, charge, 1.0 - exp(-14.0 * delta))
	pos += Vector3(0.06, 0.05, 0.2) * _charge_k
	rot += Vector3(0.12, 0.0, -0.12) * _charge_k
	_bash = maxf(_bash - delta * 3.5, 0.0)
	var place := {"pos": pos, "rot": Quaternion.from_euler(rot)}
	var cutting := false
	_rebound = maxf(_rebound - delta * 4.5, 0.0)
	if _attack_t >= 0.0:
		# In what it has cut into, the blade moves at a quarter of its speed.
		_attack_t += delta * (0.25 if _drag > 0.0 else 1.0)
		_drag = maxf(_drag - delta, 0.0)
		var total := _attack_times.x + _attack_times.y + _attack_times.z
		if _hide_weapon_until_recover and _attack_t > total - _attack_times.z * 0.15:
			_weapon.visible = weapon_id != ""
			_hide_weapon_until_recover = false
		if _attack_t < total:
			var home := place
			place = BlowPath.at(_attack_kind, _attack_t, _attack_times, _from, home)
			if _rebound > 0.0:
				# Thrown back toward where it was drawn.
				var back := BlowPath.place(_attack_kind, BlowPath.WIND)
				var k := sin(_rebound * PI) * 0.55
				place = {"pos": (place["pos"] as Vector3).lerp(back["pos"], k), "rot": (place["rot"] as Quaternion).slerp(back["rot"], k)}
			var felt := BlowPath.body(_attack_kind, _attack_t, _attack_times)
			var sway_k := _weight * (1.0 if Game.settings.get("head_bob", true) else 0.35)
			body_pitch = felt[0] * sway_k
			body_yaw = felt[1] * sway_k
			body_roll = felt[2] * sway_k
			body_push = felt[3] * _weight
			var into := _attack_t - _attack_times.x
			cutting = into > 0.0 and into < _attack_times.y + _attack_times.z * BlowPath.SWING_ON * 0.6 and _rebound <= 0.0
		else:
			_attack_t = -1.0
	elif _home_k > 0.0 and not _home_from.is_empty():
		_home_k = maxf(_home_k - delta * 5.0, 0.0)
		var k := BlowPath.ease_both(_home_k)
		place = {"pos": pos.lerp(_home_from["pos"], k), "rot": (place["rot"] as Quaternion).slerp(_home_from["rot"], k)}
	_now = place
	pos = place["pos"]
	var turned: Quaternion = place["rot"]
	if _shown == &"chop":
		# Hacking a fathom's length from the club: the blade drawn up slowly
		# and brought down hard, again and again; each blow jars the arm.
		_act_t += delta
		var ph := fposmod(_act_t * 1.25, 1.0)
		var k := smoothstep(0.0, 0.62, ph) if ph < 0.62 else 1.0 - pow((ph - 0.62) / 0.38, 3.0)
		pos = Vector3(0.12, -0.42, -0.62).lerp(Vector3(0.24, -0.08, -0.46), k)
		turned = Quaternion.from_euler(Vector3(-0.4, 0.3, -0.1).lerp(Vector3(1.7, 0.2, -0.3), k))
		if _every(0.8, &"chop"):
			_kick = 1.0
		body_pitch = -0.045 * _kick + 0.02 * k
		body_push = 0.04 * k
	elif _shown == &"dig":
		# The blade driven down two-handed into the turf, and levered over.
		_act_t += delta
		var ph := fposmod(_act_t / 1.15, 1.0)
		var up := smoothstep(0.55, 0.95, ph) if ph > 0.3 else 1.0 - pow(ph / 0.3, 3.0)
		var pry := sin(clampf((ph - 0.3) / 0.35, 0.0, 1.0) * PI)
		# The blade meets the ground at the same slant however far he looks down.
		var bowed := asin(clampf(-_act_root.global_basis.z.normalized().y, -1.0, 1.0))
		pos = Vector3(0.10, -0.15, -0.60).lerp(Vector3(0.15, 0.02, -0.47), up) + Vector3(0.05, -0.03, 0.05) * pry
		turned = Quaternion.from_euler(Vector3(PI - clampf(1.3 + bowed, 0.35, 1.35) - 0.10 * up + 0.22 * pry, 0.22 + 0.25 * pry, -0.08 - 0.3 * pry))
		if int((_act_t + 0.80) / 1.15) > _beat_n:
			_beat_n = int((_act_t + 0.80) / 1.15)
			_kick = 1.0
			beat.emit(&"dig")
		body_pitch = -0.05 * _kick - 0.02 * pry
		body_push = 0.05 * (1.0 - up)
	elif _shown == &"cut":
		# One long stroke, drawn toward him.
		_act_t += delta
		var k := smoothstep(0.15, 1.0, progress)
		pos = Vector3(-0.10, -0.17, -0.62).lerp(Vector3(0.24, -0.30, -0.40), k)
		turned = Quaternion.from_euler(Vector3(-0.35 - 0.3 * k, 1.15 - 0.75 * k, 0.5))
	# The hand never goes past the arm's length: a blow that would reach
	# further carries the body after it instead (see [member body_push]).
	var reach := pos - WEAPON_SHOULDER
	var most := UPPER + LOWER - 0.03
	if reach.length() > most:
		body_push = maxf(body_push, minf(reach.length() - most, LUNGE))
		pos = WEAPON_SHOULDER + reach.normalized() * most
	pos += low
	_right.position = pos + bob + Vector3(_sway.x, _sway.y - _flinch * 0.05, _flinch * 0.06)
	_right.basis = Basis(Quaternion.from_euler(Vector3(_sway.y * 0.6, _sway.x * 0.8, 0.0)) * turned)
	_lay_weapon_arm()
	_draw_streak(delta, cutting and weapon_id != "" and _weapon.visible)

	_block_k = lerpf(_block_k, 1.0 if blocking else 0.0, 1.0 - exp(-16.0 * delta))
	if _has_shield:
		# At rest only the rim shows at the lower left; raised, the player looks over its top edge.
		var r := _shield_radius
		var lp := Vector3(-0.22 - r * 0.8, -0.2 - r * 0.98, -0.52).lerp(Vector3(-0.2, -0.13 - r, -0.56), _block_k)
		var lr := Vector3(0.1, -0.5, 0.2).lerp(Vector3(0.06, -0.1, 0.04), _block_k)
		var punch := sin(_bash * PI) * 0.34
		_left.position = lp + bob * 0.8 + Vector3(_sway.x + punch * 0.25, _sway.y + _flinch * 0.03 + punch * 0.3,
			_flinch * 0.08 * _block_k - punch)
		_left.rotation = lr


## The leg he kicks with, or slides on: drawn up, driven out before him, and
## back. The knee is where thigh and shin meet between hip and heel.
func _lay_leg(delta: float) -> void:
	_slide_k = move_toward(_slide_k, 1.0 if sliding else 0.0, delta * 6.0)
	var out := 0.0
	if _kick_t >= 0.0:
		_kick_t += delta
		if _kick_t >= _kick_times.y:
			_kick_t = -1.0
		else:
			var up := BlowPath.ease_both(_kick_t / _kick_times.x)
			out = up * up if _kick_t < _kick_times.x else 1.0 - BlowPath.ease_both((_kick_t - _kick_times.x) / (_kick_times.y - _kick_times.x))
			body_pitch += 0.035 * out
			body_push += 0.1 * out
			body_roll += -0.02 * out
	var shown := out > 0.01 or _slide_k > 0.01
	_thigh.visible = shown
	_shin.visible = shown
	if not shown:
		return
	# The heel: from under him, up, and out at a man's belly; or, sliding,
	# along the ground ahead.
	var hip := Vector3(0.12, -0.78, 0.1)
	var heel := Vector3(0.14, -1.15, -0.25).lerp(Vector3(0.03, -0.35, -0.84), out)
	heel = heel.lerp(Vector3(0.10, -0.52, -0.95), BlowPath.ease_both(_slide_k) * (1.0 - out))
	var to := heel - hip
	var thigh := 0.44
	var shin := 0.45
	var d := clampf(to.length(), 0.2, thigh + shin - 0.004)
	var along := to.normalized()
	var a := (thigh * thigh - shin * shin + d * d) / (2.0 * d)
	var bend := sqrt(maxf(thigh * thigh - a * a, 0.0))
	var pole := (Vector3(0.12, 1.0, -0.2) - along * along.dot(Vector3(0.12, 1.0, -0.2))).normalized()
	var knee := hip + along * a + pole * bend
	var end := knee + (hip + along * d - knee).normalized() * shin
	_thigh.transform = Transform3D(_leg_basis(hip, knee), hip)
	# The foot is bent up, the sole to what he strikes: the shin's own -Z is
	# where the toes point.
	_shin.transform = Transform3D(_leg_basis(knee, end), knee)


## A leg bone from [param top] to [param bottom], its front (-Z) turned up.
func _leg_basis(top: Vector3, bottom: Vector3) -> Basis:
	var y := (top - bottom).normalized()
	var front := Vector3(0.0, 1.0, -0.15).slide(y).normalized()
	return Basis(y.cross(-front).normalized(), y, -front)


## The air the weapon's edge has just passed through, as a faint streak that
## dies in a tenth of a second: without it a fast blow is only a blur.
func _draw_streak(delta: float, live: bool) -> void:
	for i in _streak_age.size():
		_streak_age[i] += delta
	while not _streak_age.is_empty() and _streak_age[-1] > STREAK_LIFE:
		_streak_age.remove_at(_streak_age.size() - 1)
		_streak_at.pop_back()
	if live:
		_streak_at.push_front(PackedVector3Array([_right.transform * Vector3(0.0, 0.0, _blade.x), _right.transform * Vector3(0.0, 0.0, _blade.y)]))
		_streak_age.insert(0, 0.0)
	_streak_mesh.clear_surfaces()
	if _streak_at.size() < 2:
		return
	_streak_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _streak_at.size():
		var fade := 1.0 - _streak_age[i] / STREAK_LIFE
		var c := Color(1.0, 0.93, 0.8, fade * fade * 0.34 * minf(_weight, 1.4))
		_streak_mesh.surface_set_color(Color(c, 0.0))
		_streak_mesh.surface_add_vertex(_streak_at[i][0])
		_streak_mesh.surface_set_color(c)
		_streak_mesh.surface_add_vertex(_streak_at[i][1])
	_streak_mesh.surface_end()


static func _streak_material() -> Material:
	if _streak_mat == null:
		_streak_mat = StandardMaterial3D.new()
		_streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_streak_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_streak_mat.vertex_color_use_as_albedo = true
		_streak_mat.disable_receive_shadows = true
		_streak_mat.no_depth_test = true
	return _streak_mat


## True when the hero carries a shield.
func has_shield() -> bool:
	return _has_shield


## True while an attack animation is playing.
func is_busy() -> bool:
	return _attack_t >= 0.0
