class_name Archery
extends Node3D
## A bow in a figure's hands: held at his side in the left, raised at a man,
## the string drawn to his cheek with the right and let go; or its string
## broken, as Teucer's was (Iliad 15.463-465). A child of the [Humanoid] that
## holds it, made by [method Humanoid.set_weapon]; whoever moves him says when.
##
## [codeblock]
## figure.set_weapon("bow")
## figure.bow.aim_at(target.global_position + Vector3(0, 1.2, 0))
## figure.bow.drawn = 1.0
## var from := figure.bow.loose()
## [/codeblock]

## How far (m) the string stands from the grip at rest, and drawn full.
const BRACE := 0.13
const FULL := 0.60
## Where the arrow's nock is behind its middle (m).
const NOCK := 0.36
## How he leans the bow as he shoots (radians from upright).
const CANT := 0.22
## How far (radians) his body is turned side on to the mark, at full raise.
const TURN := 0.85
## The stances in which he sits, and has it across his knees.
const SITTING: Array[StringName] = [&"sit", &"seated"]

var figure: Humanoid
## How far the string is drawn (0 to 1), while the bow is up.
var drawn: float = 0.0
## True when an arrow lies on the string.
var nocked: bool = true
## True once the string has parted.
var broken: bool = false
## How far the bow is up (0 at his side, 1 at the mark).
var raised: float = 0.0

var _up: bool = false
var _mark := Vector3.ZERO
var _sing: float = 0.0
var _bow: MeshInstance3D
var _arrow: MeshInstance3D
var _cords: Array[MeshInstance3D] = []
var _quiver: MeshInstance3D


func _ready() -> void:
	top_level = true
	_bow = MeshInstance3D.new()
	_bow.mesh = Gear.weapon_mesh("bow", Mats.all())
	add_child(_bow)
	_arrow = MeshInstance3D.new()
	_arrow.mesh = Gear.weapon_mesh("arrow", Mats.all())
	add_child(_arrow)
	var one := cord_mesh()
	for i in 2:
		var c := MeshInstance3D.new()
		c.mesh = one
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		_cords.append(c)


func _exit_tree() -> void:
	if is_instance_valid(_quiver):
		_quiver.queue_free()


## Raises the bow at [param mark] (in the world), and keeps it there as it is
## called again.
func aim_at(mark: Vector3) -> void:
	_up = true
	_mark = mark


## Lets the bow down to his side.
func lower() -> void:
	_up = false
	drawn = 0.0


## Lets the string go. Returns where the arrow leaves from, in the world.
func loose() -> Vector3:
	var from := _bow.global_position
	drawn = 0.0
	nocked = false
	_sing = 1.0
	return from


## The string parts in his hands: the arrow drops, and the ends fly loose.
func snap() -> void:
	broken = true
	nocked = false
	drawn = 0.0
	_sing = 1.0


## Which way the arrow points, in the world.
func line() -> Vector3:
	return -_bow.global_basis.z


## Turns his trunk side on to the mark and his face along the arrow.
func pose(p: Humanoid.Pose) -> void:
	var k := raised * raised * (3.0 - 2.0 * raised)
	p.spine.y -= TURN * 0.62 * k
	p.body_rot.y -= TURN * 0.38 * k
	p.head.y += TURN * k
	p.head.z += 0.08 * k * drawn


## Where his hands go (for [member Humanoid.reach_l] and reach_r): called as
## he is posed, before his arms are laid.
func reach() -> void:
	if raised <= 0.01:
		return
	var s := figure.global_basis.get_scale().x
	var shoulder := figure.shoulder(true)
	var d := _way(shoulder)
	var grip := shoulder + d * figure.arm_length() * s * 0.965
	figure.reach_l = grip
	figure.reach_r = grip - d * lerpf(BRACE, FULL, drawn) * s if nocked or drawn > 0.0 else null
	figure.reach_weight = raised


func _way(from: Vector3) -> Vector3:
	var d := _mark - from
	return d.normalized() if d.length() > 0.2 else -figure.global_basis.z


func _process(delta: float) -> void:
	if figure == null or not figure.is_inside_tree():
		return
	raised = move_toward(raised, 1.0 if _up else 0.0, delta * 3.2)
	if raised <= 0.0 and not _up and figure.deed == &"" and _held():
		figure.reach_l = null
		figure.reach_r = null
	_sing = maxf(_sing - delta * 2.6, 0.0)
	var hands := figure.grip_points()
	var own := figure.global_basis.orthonormalized()
	var s := figure.global_basis.get_scale().x
	# At his side the bow lies along his forearm, its back to the ground.
	var side := Basis.looking_at(own * Vector3(-0.25, -0.9, -0.35).normalized(), own * Vector3(0.1, 0.25, -1.0).normalized())
	if figure.stance in SITTING:
		# Across his knees, its back from him.
		side = Basis.looking_at(own * Vector3(-0.1, 0.45, -1.0).normalized(), own * Vector3(-1.0, 0.12, 0.1).normalized())
	var d := _way(hands[0])
	var up := Vector3.UP.rotated(d, -CANT)
	var level := Basis.looking_at(d, up if absf(d.y) < 0.95 else own * Vector3.UP)
	var k := raised * raised * (3.0 - 2.0 * raised)
	global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var bow := Transform3D(Basis(Quaternion(side).slerp(Quaternion(level), k)).scaled(Vector3.ONE * s), hands[0])
	_bow.global_transform = bow
	var tip_z := Gear.BOW_TIP_Z * 1.3 - 0.05
	var bend := 0.09 * drawn
	var top := bow * Vector3(0.0, Gear.BOW_HALF * (1.0 - 0.06 * drawn), tip_z + bend)
	var foot := bow * Vector3(0.0, -Gear.BOW_HALF * (1.0 - 0.06 * drawn), tip_z + bend)
	var rest := (top + foot) * 0.5
	if broken:
		# Each half hangs from its horn, still quivering.
		var sway := own * Vector3(0.05 * sin(_sing * 30.0), 0.0, 0.05 * cos(_sing * 27.0))
		lay_cord(_cords[0], top, top + Vector3(0.0, -0.5, 0.0) * s + sway)
		lay_cord(_cords[1], foot, foot + Vector3(0.0, -0.34, 0.0) * s - sway)
		_arrow.visible = false
		return
	var pulled := drawn > 0.02 or (nocked and raised > 0.6)
	var nock := rest
	if pulled:
		nock = bow.origin - d * lerpf(BRACE, FULL, drawn) * s
	nock += bow.basis.x.normalized() * sin(_sing * 60.0) * 0.012 * _sing
	lay_cord(_cords[0], top, nock)
	lay_cord(_cords[1], foot, nock)
	_arrow.visible = nocked and raised > 0.35
	if _arrow.visible:
		var way := (bow.origin + bow.basis.x.normalized() * 0.012 - nock).normalized()
		var b := Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
		_arrow.global_transform = Transform3D(b.scaled(Vector3.ONE * s), nock + way * NOCK * s)


func _held() -> bool:
	return figure.reach_l is Vector3 or figure.reach_r is Vector3


## Throws the bow from his hands as he falls.
func fling(push: Vector3) -> void:
	figure.fling(_bow, _bow.mesh, push, 3.0)
	queue_free()


## Hangs a quiver at his back, on [param spine].
func hang_quiver(spine: Node3D) -> void:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var hide := Color(0.33, 0.19, 0.10)
	var tilt := Transform3D(Basis.from_euler(Vector3(-0.12, 0.0, -0.5)), Vector3(0.03, 0.10, 0.185))
	Sculpt.lathe(gb, &"hide", tilt, PackedVector2Array([Vector2(0.0, -0.27), Vector2(0.036, -0.265), Vector2(0.044, -0.05),
		Vector2(0.05, 0.2), Vector2(0.055, 0.215), Vector2(0.048, 0.225), Vector2(0.03, 0.17), Vector2(0.0, 0.16)]), 11,
		func(_u: float, v: float) -> Color: return hide.lightened(0.22) if (v > 0.28 and v < 0.33) or v > 0.62 else hide)
	for i in 7:
		var a := TAU * i / 7.0
		var foot := tilt * Transform3D(Basis.from_euler(Vector3(0.05 * sin(a), a, 0.05 * cos(a))), Vector3(cos(a) * 0.024, 0.0, sin(a) * 0.024))
		Sculpt.lathe(gb, &"hide", foot, PackedVector2Array([Vector2(0.0035, 0.1), Vector2(0.0035, 0.37), Vector2(0.0, 0.372)]), 5, Color(0.66, 0.52, 0.34))
		for turn: float in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
			# Three grey feathers to an arrow.
			var vane := func(u: float, v: float) -> Vector3:
				return foot * (Basis(Vector3.UP, turn) * Vector3(0.0035 + 0.013 * u * sin(PI * clampf(v * 1.1, 0.0, 1.0)), 0.27 + 0.085 * v, 0.0))
			Sculpt.grid(gb, &"hide", 1, 5, vane, Color(0.62, 0.6, 0.56), false, null)
	_quiver = MeshInstance3D.new()
	_quiver.mesh = gb.build_mesh(Mats.all())
	spine.add_child(_quiver)


## A metre of bowstring along +Y.
static func cord_mesh() -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Sculpt.lathe(gb, &"hide", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0018, 0.0), Vector2(0.0018, 1.0)]), 4,
		Color(0.84, 0.78, 0.66), 1.0, 1)
	return gb.build_mesh(Mats.all())


## Stretches such a cord between two points in the world.
static func lay_cord(cord: Node3D, a: Vector3, b: Vector3) -> void:
	var y := b - a
	var along := y.normalized() if y.length() > 0.0001 else Vector3.UP
	var x := along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
	cord.global_transform = Transform3D(Basis(x, y, x.cross(along)), a)
