class_name Humanoid
extends Node3D
## An articulated figure built and animated in code: warrior, watchman or
## townsperson. Faces local -Z. The owner sets [member speed],
## [member crouching], [member blocking] and [member stance]; attacks and
## death are played with [method attack] and [method die].

const HIP_HEIGHT := 0.92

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
var crouching: bool = false
var blocking: bool = false
## One of: guard, idle, sentry, sit, lie, hide, hold_child, cheer, pray.
var stance: StringName = &"idle":
	set(v):
		if v != stance:
			_stance_t = 0.0
		stance = v
## Seconds since [member stance] last changed (a struggle wears out).
var _stance_t: float = 0.0
var _mouth_anchor: Node3D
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
var _thigh_l: Node3D
var _shin_l: Node3D
var _thigh_r: Node3D
var _shin_r: Node3D
var _shield: Node3D
var _weapon: MeshInstance3D
var _head_mesh: MeshInstance3D
var _cur := Pose.new()
var _scratch := Pose.new()
var _phase: float = 0.0
## Rowing: the angle of the stroke, set by the ship (stance &"row").
var row_phase: float = 0.0
var _attack_kind: StringName = &""
var _attack_t: float = -1.0
var _attack_times := Vector3(0.3, 0.12, 0.5)
var _flinch: float = 0.0
var _dying: bool = false
var _death_t: float = 0.0
var _death_forward: bool = false
var _death_seed: float = 0.0
var _lod_slot: int = 0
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
## While speaking, the head wears copies of its materials that carry the jaw
## (figure.gdshader); they are taken off again when the mouth is shut.
var _jaw_mats: Array[ShaderMaterial] = []
var _jaw_mesh: Mesh
var _mouth_rest := Vector3.ZERO
## A silent takedown under way on this figure (see [method taken]): seconds
## since it began, or -1; and its kind (see [Takedown]).
var _taken_t: float = -1.0
var _taken_kind: StringName = &""
var _tk_seized := Pose.new()
var _tk_knelt := Pose.new()
var _tk_laid := Pose.new()

## Every figure in the scene, for the voices to find their speaker.
static var everyone: Array[Humanoid] = []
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
const LOOKING := [&"idle", &"sentry", &"sit", &"hold_child", &"pray", &"row", &"tie", &"cheer"]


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
		"robe": bool(outfit.get("robe", false)),
		"female": bool(outfit.get("female", false)),
		"long_hair": bool(outfit.get("long_hair", true)),
		# Four faces to an outfit (see FigureMesh.face).
		"face": variant % 4,
		"cyclops": bool(outfit.get("cyclops", false)),
		"blind": false,
	}


# --- assembly ---------------------------------------------------------------------

## What each part's shape and paint depend on: two figures whose looks agree
## on these share that part's mesh, so a rank of men costs a few builds.
const PART_INPUTS := {
	"head": ["id", "face", "skin", "hair", "crest", "helmet", "beard", "female", "long_hair", "blind"],
	"lids": ["id", "face", "skin", "hair", "female"],
	"mouth": [],
	"torso": ["tunic", "skin", "kilt", "armor", "cloak", "female"],
	"pelvis": ["kilt", "robe", "armor"],
	"arm_u": ["skin", "robe", "kilt", "tunic"],
	"arm_f": ["skin", "armor"],
	"leg_u": ["skin"],
	"leg_l": ["skin", "greaves"],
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
	if not _mesh_cache.has(key):
		var t0 := Time.get_ticks_msec()
		_mesh_cache[key] = builder.call()
		build_ms += Time.get_ticks_msec() - t0
	return _mesh_cache[key]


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
	_body = _joint(self, Vector3(0, HIP_HEIGHT, 0))
	_part(_body, _cached(look, "pelvis", FigureMesh.pelvis.bind(look, Mats.all())), Vector3.ZERO)
	_spine = _joint(_body, Vector3(0, 0.02, 0))
	_part(_spine, _cached(look, "torso", FigureMesh.torso.bind(look, Mats.all())), Vector3.ZERO)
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
	_arm_l = _joint(_spine, Vector3(-0.205, 0.43, 0))
	_part(_arm_l, arm_u, Vector3.ZERO, false)
	_fore_l = _joint(_arm_l, Vector3(0, -0.28, 0))
	_part(_fore_l, arm_f, Vector3.ZERO, false)
	_arm_r = _joint(_spine, Vector3(0.205, 0.43, 0))
	_part(_arm_r, arm_u, Vector3.ZERO, false)
	_fore_r = _joint(_arm_r, Vector3(0, -0.28, 0))
	_part(_fore_r, arm_f, Vector3.ZERO, false)
	_hand_r = _joint(_fore_r, Vector3(0, -0.3, -0.01))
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
	_apply(_cur)


func _enter_tree() -> void:
	everyone.append(self)


func _exit_tree() -> void:
	everyone.erase(self)


## Moves the mouth of whoever is speaking a line, for [param seconds]: the
## figure whose outfit has the speaker's name (Polyphemus, Andromache), or
## for a nameless speaker (a companion) the nearest of his kind. With
## [param voiced] his lips follow the recording. Returns him, or null.
static func speak_as(who_speaks: String, seconds: float, voiced: bool = false) -> Humanoid:
	var best := find_speaker(who_speaks)
	speaker = best
	_speaker_voiced = voiced
	if best != null:
		best._talk_until = Time.get_ticks_msec() * 0.001 + seconds
	return best


## The figure who speaks for [param who_speaks], or null (the hero, the narrator).
static func find_speaker(who_speaks: String) -> Humanoid:
	var who := who_speaks.to_lower()
	var kinds := {"companion": ["achaean", "oarsman"], "trojan": ["trojan", "trojan_watch"], "cyclops": ["polyphemus"]}
	var best: Humanoid = null
	var best_d := INF
	for h in everyone:
		if not is_instance_valid(h) or h._dying:
			continue
		var id := str(h.look.get("id", ""))
		if id == who:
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
	_lids.visible = false
	_head_mesh.mesh = _cached(look, "head", FigureMesh.head.bind(look, Mats.all()))


## Bares the head (a helmet struck off or laid aside).
func remove_helmet() -> void:
	look["helmet"] = "none"
	_head_mesh.mesh = _cached(look, "head", FigureMesh.head.bind(look, Mats.all()))


## True when this figure carries a shield.
func has_shield() -> bool:
	return look.get("shield", "none") != "none"


## Changes the weapon in the right hand ("" for empty-handed).
func set_weapon(kind: String) -> void:
	weapon_kind = kind
	if kind == "":
		_weapon.mesh = null
	else:
		var id := kind
		if kind == "spear" and look.get("id", "") == "hector":
			id = "spear_long"
		_weapon.mesh = Gear.weapon_mesh(id, Mats.all())


## World transform of the weapon hand, for spawning thrown spears.
func hand_transform() -> Transform3D:
	return _hand_r.global_transform


## World positions of the two hands (left, right): where a rower grips his oar.
func grip_points() -> PackedVector3Array:
	return PackedVector3Array([_fore_l.global_transform * Vector3(0, -0.3, -0.01), _hand_r.global_position])


## World position of the head centre.
func head_position() -> Vector3:
	return _head.global_position + Vector3(0, 0.12, 0)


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
			p.arm_r = Vector3(0.3, 0.0, 0.22)
			p.fore_r = 0.75
			p.weapon_pitch = PI * 0.5 - 0.04
			p.shield_pos = Vector3(-0.3, 0.1, -0.04)
			p.shield_rot = Vector3(0.0, 1.1, 0.0)
			p.arm_l = Vector3(0.1, 0.0, -0.2)
			p.fore_l = 0.5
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
		&"lie":
			p.body_y = -0.8
			p.body_rot = Vector3(PI * 0.5 - 0.06, 0.0, 0.0)
			p.arm_l = Vector3(0.2, 0.0, -0.7)
			p.arm_r = Vector3(0.4, 0.0, 0.5)
			p.fore_r = 0.9
			p.thigh_l = Vector3(0.15, 0.0, -0.1)
			p.shin_l = -0.3
			p.weapon_pitch = 0.2
			p.shield_pos = Vector3(-0.5, -0.1, -0.1)
			p.shield_rot = Vector3(-1.3, 0.3, 0.0)
		&"stifled":
			# Pressed down into his crouch by the hands over his mouth: the head
			# forced back, both hands dragging at the arms that hold him, his
			# heels scraping; it wears out over a few seconds into trembling.
			var fight := 1.0 - smoothstep(0.6, 4.5, _stance_t)
			var t := _stance_t
			var shake := 0.25 + 0.75 * fight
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
		&"row":
			# Seated at an oar (row_phase). At the catch he leans toward the
			# stern with his arms long; through the drive he lies back and draws
			# the handle to his chest; on the recovery his hands drop a little,
			# lifting the blade clear. The ship lays the oar through his hands.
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
		&"hold_child":
			p.arm_l = Vector3(0.75, 0.0, 0.2)
			p.fore_l = 1.5
			p.arm_r = Vector3(0.6, 0.0, -0.3)
			p.fore_r = 1.35
			p.head = Vector3(-0.2, 0.25, 0.0)
		&"cheer":
			p.arm_r = Vector3(2.7, 0.0, 0.3)
			p.fore_r = 0.3
			p.weapon_pitch = 1.3
			p.arm_l = Vector3(0.5, 0.0, -0.22)
			p.fore_l = 1.2
		&"pray":
			p.arm_l = Vector3(2.3, 0.0, -0.4)
			p.arm_r = Vector3(2.3, 0.0, 0.4)
			p.fore_l = 0.4
			p.fore_r = 0.4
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


func _apply_locomotion(p: Pose, delta: float) -> void:
	var static_pose := stance == &"sit" or stance == &"lie" or stance == &"hide" or stance == &"stifled"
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
	p.thigh_l.x += s * swing
	p.thigh_r.x -= s * swing
	p.shin_l -= (0.12 + 1.0 * maxf(0.0, c)) * swing
	p.shin_r -= (0.12 + 1.0 * maxf(0.0, -c)) * swing
	p.body_y -= 0.035 * swing * absf(s)
	# The hips swing with the leading leg and the shoulders against them;
	# the weight rolls over onto each foot in turn; the head stays level.
	p.body_rot.y += 0.08 * swing * s
	p.spine.y -= 0.15 * swing * s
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
	var now := Time.get_ticks_msec() * 0.001
	# Breathing: the chest rises and the shoulders with it.
	var breath := sin(now * 1.6 + _seed)
	p.spine.x += 0.014 * breath
	p.arm_l.z -= 0.012 * breath
	p.arm_r.z += 0.012 * breath
	p.head.x -= 0.008 * breath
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
	# Wind-up and strike poses for the weapon arm and trunk.
	var wind_arm := Vector3(-0.95, 0.0, 0.2)
	var wind_fore := 1.35
	var wind_pitch := 0.05
	var hit_arm := Vector3(1.2, 0.0, 0.05)
	var hit_fore := 0.1
	var hit_pitch := 0.0
	match _attack_kind:
		&"slash":
			wind_arm = Vector3(2.5, 0.0, 0.4)
			wind_fore = 0.8
			wind_pitch = 1.9
			hit_arm = Vector3(0.75, 0.0, -0.25)
			hit_fore = 0.25
			hit_pitch = -0.4
		&"stab":
			wind_arm = Vector3(-0.5, 0.0, 0.25)
			wind_fore = 1.5
			hit_arm = Vector3(1.0, 0.0, 0.0)
			hit_fore = 0.2
		&"throw":
			wind_arm = Vector3(2.9, 0.0, 0.35)
			wind_fore = 1.3
			wind_pitch = 0.2
			hit_arm = Vector3(1.5, 0.0, 0.1)
			hit_fore = 0.15
			hit_pitch = 0.05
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
		twist = -0.42 * k
		lean = 0.06 * k
	elif _attack_t < tw + ts:
		var k := (_attack_t - tw) / ts
		arm = wind_arm.lerp(hit_arm, k)
		fore = lerpf(wind_fore, hit_fore, k)
		pitch = lerpf(wind_pitch, hit_pitch, k)
		twist = lerpf(-0.42, 0.38, k)
		lean = lerpf(0.06, -0.26, k)
	else:
		var k := _ease((_attack_t - tw - ts) / tr)
		arm = hit_arm.lerp(p.arm_r, k)
		fore = lerpf(hit_fore, p.fore_r, k)
		pitch = lerpf(hit_pitch, p.weapon_pitch, k)
		twist = 0.38 * (1.0 - k)
		lean = -0.26 * (1.0 - k)
	p.arm_r = arm
	p.fore_r = fore
	p.weapon_pitch = pitch
	p.spine.y += twist
	p.spine.x += lean
	# The weapon arm is driven exactly; only the rest of the body is smoothed.
	_cur.arm_r = arm
	_cur.fore_r = fore
	_cur.weapon_pitch = pitch


func _death_pose(p: Pose, delta: float) -> void:
	_death_t = minf(_death_t + delta / 0.95, 1.0)
	var k := _death_t * _death_t
	var bounce := sin(clampf((_death_t - 0.82) / 0.18, 0.0, 1.0) * PI) * 0.03
	var sgn := -1.0 if _death_forward else 1.0
	p.body_rot = Vector3(sgn * (PI * 0.5 - 0.05) * k, sin(_death_seed) * 0.5 * k, cos(_death_seed * 1.7) * 0.25 * k)
	p.body_y = -0.8 * k + bounce
	p.spine = Vector3(-0.15 * sgn * (1.0 - k), sin(_death_seed * 2.3) * 0.3 * k, 0.0)
	p.head = Vector3(0.2 * sgn * k, sin(_death_seed * 3.1) * 0.6 * k, 0.0)
	p.arm_l = Vector3(0.3 + sin(_death_seed * 1.3) * 0.8 * k, 0.0, -0.9 * k)
	p.arm_r = Vector3(0.3 + cos(_death_seed * 2.1) * 0.8 * k, 0.0, 1.0 * k)
	p.fore_l = 0.4 + 0.5 * k
	p.fore_r = 0.4
	var buckle := sin(minf(_death_t * 1.6, 1.0) * PI)
	p.thigh_l = Vector3(0.5 * buckle + 0.2 * k * sin(_death_seed), 0.0, -0.1 * k)
	p.thigh_r = Vector3(0.7 * buckle + 0.35 * k * cos(_death_seed), 0.0, 0.16 * k)
	p.shin_l = -0.9 * buckle - 0.25 * k
	p.shin_r = -1.1 * buckle - 0.5 * k * absf(sin(_death_seed))
	p.weapon_pitch = 0.3
	p.shield_pos = Vector3(-0.42, 0.05, -0.1)
	p.shield_rot = Vector3(-1.0 * sgn * k, 0.6, 0.0)


func _process(delta: float) -> void:
	# Distant figures animate on alternate frames.
	_frame += 1
	var cam := get_viewport().get_camera_3d()
	if cam != null and not _dying:
		var d2 := cam.global_position.distance_squared_to(global_position)
		var far := 28.0 if Game.lite else 70.0
		if d2 > far * far and (_frame + _lod_slot) % 3 != 0:
			return
	if stance == &"tie":
		row_phase += delta * 3.4
	_stance_t += delta
	var target := _stance_pose()
	if _taken_t >= 0.0:
		_taken_t += delta
		_taken_pose(target)
		_cur.blend(target, 1.0 - exp(-20.0 * delta))
		_apply(_cur)
		_taken_face(delta)
		if _taken_t >= Takedown.seconds(_taken_kind) + 0.5:
			# He lies as he was laid: dead, and drawn no more.
			_cur.blend(target, 1.0)
			_apply(_cur)
			_dying = true
			_lids.visible = not look.get("blind", false)
			_shut_mouth()
			set_process(false)
		return
	if _dying:
		_lids.visible = not look.get("blind", false)
		_shut_mouth()
		_death_pose(target, delta)
		_cur.blend(target, 1.0 - exp(-22.0 * delta))
		_apply(_cur)
		if _death_t >= 1.0:
			_cur.blend(target, 1.0)
			_apply(_cur)
			set_process(false)
		return
	_apply_locomotion(target, delta)
	_apply_talk(target, delta)
	if _flinch > 0.0:
		_flinch = maxf(_flinch - delta * 3.2, 0.0)
		target.spine.x += 0.35 * _flinch
		target.head.x += 0.25 * _flinch
		target.body_y -= 0.04 * _flinch
	var rate := 22.0 if blocking else 13.0
	_cur.blend(target, 1.0 - exp(-rate * delta))
	if _attack_t >= 0.0:
		_apply_attack(target, delta)
	_apply(_cur)
	_face_life(delta)


## Acting a line: the speaker leans in, nods on the stresses and his hands
## move with what he says; a man holding a child or an oar keeps his hands
## where they are.
func _apply_talk(p: Pose, delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	var talking := now < _talk_until and not _dying
	_talk_k = move_toward(_talk_k, 1.0 if talking else 0.0, delta * 2.5)
	if _talk_k <= 0.0:
		return
	var level := Sfx.voice_level() if speaker == self and _speaker_voiced else 0.5 + 0.5 * sin(now * 4.0 + _seed)
	var k := _talk_k
	p.spine.x -= 0.05 * k
	p.head.x -= (0.03 + 0.05 * level) * k
	p.head.y += 0.06 * sin(now * 0.7 + _seed) * k
	if stance in [&"idle", &"sit", &"pray", &"cheer", &"sentry"]:
		# The right hand opens out on the stresses; the left joins it now and then.
		var beat := 0.5 + 0.5 * sin(now * 1.1 + _seed)
		p.arm_r.x += (0.35 + 0.35 * beat + 0.25 * level) * k
		p.arm_r.z += 0.18 * k
		p.fore_r += (0.75 + 0.35 * level) * k
		var join := maxf(0.0, sin(now * 0.6 + _seed * 1.7))
		p.arm_l.x += (0.2 + 0.3 * join) * k
		p.arm_l.z -= 0.12 * join * k
		p.fore_l += 0.6 * join * k
		p.body_rot.y += 0.05 * sin(now * 0.45 + _seed) * k


## Sets the jaw and lips of a speaking face (see figure.gdshader) and the
## inside of the mouth behind them, opened as far as the lips part.
func _shape_mouth() -> void:
	if _jaw_mesh != _head_mesh.mesh:
		_shut_mouth()
	if _jaw_mats.is_empty():
		_jaw_mesh = _head_mesh.mesh
		var base := FigureMesh.mouth_base(look)
		for i in _head_mesh.mesh.get_surface_count():
			var m := _head_mesh.mesh.surface_get_material(i) as ShaderMaterial
			if m == null or m.shader == null or not str(m.shader.resource_path).ends_with("figure.gdshader"):
				_jaw_mats.append(null)
				continue
			var own := m.duplicate() as ShaderMaterial
			own.set_shader_parameter("mouth_at", base)
			_head_mesh.set_surface_override_material(i, own)
			_jaw_mats.append(own)
	for m in _jaw_mats:
		if m != null:
			m.set_shader_parameter("jaw_open", _jaw)
			m.set_shader_parameter("jaw_wide", _jaw_wide)
	# The lips part by about 10 mm at a full opening (JAW_SWING in the shader);
	# the dark of the mouth and the teeth fill the gap.
	var gap := 0.0097 * _jaw
	_mouth.visible = _jaw > 0.02
	_mouth.scale = Vector3(1.0 + 0.4 * (_jaw_wide - 0.5), (gap + 0.0015) / 0.015, 1.0)
	_mouth.position = _mouth_rest + Vector3(0.0, -gap * 0.5, 0.0)


## Closes the mouth and gives the head back its shared materials.
func _shut_mouth() -> void:
	_jaw = 0.0
	_jaw_wide = 0.5
	_mouth.visible = false
	for i in _jaw_mats.size():
		if i < _head_mesh.get_surface_override_material_count():
			_head_mesh.set_surface_override_material(i, null)
	_jaw_mats.clear()
	_jaw_mesh = null


## What keeps a face alive: the eyes blink, the mouth moves while its owner
## speaks, and the head turns to look at someone close.
func _face_life(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if sleeping:
		_lids.visible = not look.get("blind", false)
		_shut_mouth()
		return
	_blink_in -= delta
	if _blink_in < 0.0 and not look.get("blind", false):
		_lids.visible = true
		if _blink_in < -0.12:
			_lids.visible = false
			# Every two to six seconds; now and then twice in quick succession.
			_blink_in = 2.0 + 4.0 * Sculpt.noise(now, _seed) if Sculpt.noise(now * 3.0, _seed) > 0.15 else 0.25
	var talking := now < _talk_until
	var open := 0.0
	var wide := 0.5
	if talking:
		if speaker == self and _speaker_voiced:
			# The jaw and lips follow the voice actually playing.
			open = Sfx.voice_level()
			wide = Sfx.voice_shape()
		else:
			# No recording: syllables three or four a second, never evenly.
			open = absf(sin(now * 10.5 + _seed)) * (0.55 + 0.45 * sin(now * 3.1 + _seed * 2.0))
			wide = 0.5 + 0.3 * sin(now * 5.3 + _seed)
	# A mouth opens faster than it closes, and never jumps.
	_jaw = lerpf(_jaw, open, 1.0 - exp(-(32.0 if open > _jaw else 17.0) * delta))
	_jaw_wide = lerpf(_jaw_wide, wide, 1.0 - exp(-20.0 * delta))
	if talking or _jaw > 0.01:
		_shape_mouth()
	elif not _jaw_mats.is_empty():
		_shut_mouth()
	var want := Vector2.ZERO
	# Someone else speaking close by draws the eyes before the hero does.
	var target: Node3D = watched
	if speaker != null and speaker != self and is_instance_valid(speaker) and now < speaker._talk_until \
			and speaker.global_position.distance_to(global_position) < 9.0 * maxf(speaker.scale.x, 1.0):
		target = speaker._head
	if watching and target != null and is_instance_valid(target) and stance in LOOKING and _attack_t < 0.0:
		var to := global_transform.basis.inverse() * (target.global_position - _head.global_position)
		var flat := Vector2(to.x, to.z).length()
		var yaw := atan2(-to.x, -to.z)
		if flat < 9.0 * maxf(scale.x, 1.0) and absf(yaw) < 1.9:
			want = Vector2(clampf(yaw, -1.0, 1.0), clampf(atan2(to.y, flat), -0.45, 0.45))
	_look = _look.lerp(want, 1.0 - exp(-3.5 * delta))
	_head.rotation.y += _look.x
	_head.rotation.x += _look.y


func _apply(p: Pose) -> void:
	_body.position.y = HIP_HEIGHT + p.body_y
	_body.rotation = p.body_rot
	_spine.rotation = p.spine
	_head.rotation = p.head
	_arm_l.rotation = p.arm_l
	_fore_l.rotation.x = p.fore_l
	_arm_r.rotation = p.arm_r
	_fore_r.rotation.x = p.fore_r
	_hand_r.rotation = Vector3(p.weapon_pitch - p.arm_r.x - p.fore_r - p.spine.x, p.weapon_yaw, 0.0)
	_thigh_l.rotation = p.thigh_l
	_shin_l.rotation.x = p.shin_l
	_thigh_r.rotation = p.thigh_r
	_shin_r.rotation.x = p.shin_r
	_shield.position = p.shield_pos
	_shield.rotation = p.shield_rot


## Plays an attack: "thrust", "slash", "stab" or "throw". Times are the
## wind-up, strike and recovery in seconds.
func attack(kind: StringName, windup: float, strike: float, recover: float) -> void:
	_attack_kind = kind
	_attack_times = Vector3(windup, strike, recover)
	_attack_t = 0.0


## True while an attack animation is running.
func is_attacking() -> bool:
	return _attack_t >= 0.0


## Jerks the figure back as a blow lands.
func flinch(strength: float = 1.0) -> void:
	_flinch = clampf(strength, 0.0, 1.5)


## Collapses the figure. [param forward] falls face down.
func die(forward: bool) -> void:
	if _dying:
		return
	_dying = true
	_death_forward = forward
	_death_seed = randf() * TAU
	_attack_t = -1.0
	blocking = false
	stance = &"idle"
	set_process(true)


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


## A point just in front of his lips that moves with his head: where a hand
## goes to stop his mouth.
func mouth_anchor() -> Node3D:
	if _mouth_anchor == null:
		_mouth_anchor = Node3D.new()
		_mouth_anchor.name = "Mouth"
		_head_mesh.add_child(_mouth_anchor)
		_mouth_anchor.position = FigureMesh.mouth_base(look) + Vector3(0.0, 0.0, -0.012)
	return _mouth_anchor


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
	# What he held falls from his hands as they go to his mouth.
	if _weapon != null:
		_weapon.visible = t < seize_at + 0.08


## The face in a takedown: eyes wide from the moment he is seized (a sleeper
## wakes), the mouth working under the hand, then shut.
func _taken_face(delta: float) -> void:
	var t := _taken_t
	var seize_at := Takedown.at(_taken_kind, &"seize")
	var still_at := Takedown.at(_taken_kind, &"still")
	if t < seize_at:
		_lids.visible = sleeping and not look.get("blind", false)
	else:
		sleeping = false
		# Wide open in the struggle; half-lidded once still.
		_lids.visible = t > still_at + 0.25 and not look.get("blind", false)
	var fight := Takedown.struggle(_taken_kind, t)
	_jaw = lerpf(_jaw, 0.45 * fight * (0.6 + 0.4 * absf(sin(t * 9.0))), 1.0 - exp(-18.0 * delta))
	if _jaw > 0.01:
		_shape_mouth()
	elif not _jaw_mats.is_empty():
		_shut_mouth()


## Puts the figure straight into its final death pose (for bodies placed by a mission).
func lie_dead(forward: bool) -> void:
	_dying = true
	_death_forward = forward
	_death_seed = randf() * TAU
	_death_t = 0.999
	set_process(true)


## Drops cached figure meshes.
static func reset() -> void:
	_mesh_cache.clear()
