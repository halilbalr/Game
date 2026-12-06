class_name Scylla
extends Node3D
## Scylla in her cave halfway up the cliff over the strait (Odyssey
## 12.80-100, 12.245-259): six necks, exceedingly long, and on each a fearful
## head with three rows of teeth, thick and close set. Each neck is one tube
## bent along a curve by its shader (scylla_neck.gdshader), so it moves
## without being rebuilt; each head is a long snout with glowing eyes, a
## crest of spines and a jaw that drops. [method attack] plays her strike on
## a ship: the necks pour out of the dark and hang over the deck, rear back,
## dart down one after another, and lift the men they take, struggling, up
## to her door, where they are drawn in.
##
## [codeblock]
## var scylla := Scylla.new()
## add_child(scylla)
## scylla.setup(cave_mouth, Vector3.LEFT)  # out of the cliff, over the strait
## scylla.attack(ship, men)                # one man a head
## await scylla.finished
## [/codeblock]

## A head has closed its jaws on [param man] and lifted him off his bench.
signal seized(man: Humanoid)
## The last jaws have closed: every man she takes is taken.
signal struck
## The last head is back in the dark.
signal finished

const NECKS := 6
## Seconds in each part of her strike: the necks pouring out of the cave to
## hang over the ship, rearing back, the strike (each head [constant
## STAGGER] after the one before), the jaws worrying at what they hold, the
## lift to her door and the withdrawal into the dark.
const EMERGE := 4.0
const REAR := 1.1
const STRIKE := 0.55
const STAGGER := 0.12
const HOLD := 0.5
const LIFT := 3.8
const WITHDRAW := 1.8
## A head, from the back of the skull to the tip of the snout, as modelled
## (m), and how much bigger it is drawn: each head is as long as a man is
## tall, twice over.
const HEAD_LENGTH := 3.0
const HEAD_SCALE := 1.4
## Where the jaw is hinged, in the head's space, and how far it drops wide
## open (radians).
const JAW_HINGE := Vector3(0.0, -0.02, 0.1)
const JAW_SWING := 0.85
## Where a man is held, in the head's space (before [constant HEAD_SCALE]):
## between the jaws, a little behind the middle of the snout.
const BITE := Vector3(0.0, -0.12, -1.55)
## How far below the bite his feet hang (m): she has him round the chest.
const HELD_DROP := 1.2
## The neck's radius where it leaves her and where it meets a head (m).
const NECK_ROOT := 1.25
const NECK_TIP := 0.72
## Rings along a neck, and sides round it on a computer and on a phone.
const RINGS := 64
const SIDES := 14
const SIDES_LITE := 9
## Hanging over the ship before the strike: how far toward her cliff from
## the ship's side and how high over the water (m).
const POISE_OUT := 11.0
const POISE_UP := 15.0
## Her hide (dark back, pale belly), the inside of her mouth, her teeth.
const BACK := Color(0.1, 0.13, 0.1)
const BELLY := Color(0.34, 0.29, 0.2)
const MOUTH := Color(0.36, 0.08, 0.07)
const TOOTH := Color(0.88, 0.84, 0.7)

## Each head's node (the back of its skull; its snout along -Z).
var heads: Array[Node3D] = []
## Seconds into the strike, and how many times faster than real it runs
## (a harness playing itself hurries it).
var t: float = 0.0
var speed: float = 1.0
var _necks: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _jaws: Array[Node3D] = []
var _roots: Array[Vector3] = []
var _mouth := Vector3.ZERO
var _out := Vector3.LEFT
var _right := Vector3.FORWARD
var _ship: Ship
## The man each head takes (null where there is none to take).
var _men: Array = []
## Each head once it has bitten: where its skull was and which way it
## pointed, in the world.
var _bit_at: Array[Vector3] = []
var _bit_fwd: Array[Vector3] = []
var _bites: int = 0
var _running: bool = false

static var _head_mesh_cache: ArrayMesh
static var _jaw_mesh_cache: ArrayMesh
static var _tubes: Dictionary = {}


func _init() -> void:
	name = "Scylla"
	visible = false
	set_process(false)


## Builds her six necks and heads in the cave at [param mouth], to come out
## along [param out] (level: away from the cliff, over the strait).
func setup(mouth: Vector3, out: Vector3) -> void:
	_mouth = mouth
	_out = Vector3(out.x, 0.0, out.z).normalized()
	_right = _out.cross(Vector3.UP).normalized()
	var shader := load("res://assets/shaders/scylla_neck.gdshader") as Shader
	var tube := tube_mesh(SIDES_LITE if Game.lite else SIDES)
	for i in NECKS:
		var lat := float(i) - 2.5
		_roots.append(mouth - _out * 3.5 + _right * lat * 1.35 + Vector3.UP * (float(i % 3) - 1.0) * 1.2)
		var neck := MeshInstance3D.new()
		neck.name = "Neck%d" % i
		neck.mesh = tube
		# Its shader puts every vertex in the world itself.
		neck.top_level = true
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("side", _right)
		m.set_shader_parameter("back_color", BACK)
		m.set_shader_parameter("belly_color", BELLY)
		m.set_shader_parameter("r_root", NECK_ROOT)
		m.set_shader_parameter("r_tip", NECK_TIP)
		neck.material_override = m
		add_child(neck)
		_necks.append(neck)
		_mats.append(m)
		var head := Node3D.new()
		head.name = "Head%d" % i
		add_child(head)
		var skull := MeshInstance3D.new()
		skull.mesh = head_mesh()
		# On a phone only the necks throw shadows: a head's seven surfaces
		# would each be drawn again into every layer of the shadow map.
		if Game.lite:
			skull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head.add_child(skull)
		var jaw := Node3D.new()
		jaw.name = "Jaw"
		jaw.position = JAW_HINGE
		head.add_child(jaw)
		var lower := MeshInstance3D.new()
		lower.mesh = jaw_mesh()
		lower.cast_shadow = skull.cast_shadow
		jaw.add_child(lower)
		heads.append(head)
		_jaws.append(jaw)
		_bit_at.append(Vector3.ZERO)
		_bit_fwd.append(_out)
	for i in NECKS:
		pose(i, _roots[i], _out, 0.0)


## Plays her strike on [param ship]: each head takes the man of
## [param men] at its own index (Humanoids on the benches; a head with none
## strikes an empty bench). [param hurry] runs it that many times faster.
## Goes on by itself; [signal struck] and [signal finished] tell how far.
func attack(ship: Ship, men: Array, hurry: float = 1.0) -> void:
	_ship = ship
	_men = []
	for i in NECKS:
		_men.append(men[i] if i < men.size() and is_instance_valid(men[i]) else null)
	speed = hurry
	t = 0.0
	_bites = 0
	_running = true
	visible = true
	set_process(true)


## True from [method attack] until the last head is back in the dark.
func is_running() -> bool:
	return _running


func _exit_tree() -> void:
	# A strike cut short (the mission over) leaves the world at its pace.
	if _running and Engine.time_scale < 1.0:
		Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if not _running:
		return
	t += delta * speed
	var lift_from := EMERGE + REAR + STAGGER * (NECKS - 1) + STRIKE + HOLD
	for i in NECKS:
		_play(i, lift_from)
	if t >= lift_from + LIFT + WITHDRAW:
		_running = false
		set_process(false)
		visible = false
		for man: Variant in _men:
			if man != null and is_instance_valid(man):
				(man as Node).queue_free()
		_men.clear()
		finished.emit()


## Head [param i] at [member t]: where it is, which way it points and how
## wide its jaws are, and the man it holds carried with it.
func _play(i: int, lift_from: float) -> void:
	var lat := float(i) - 2.5
	var man: Humanoid = _men[i] if _men[i] != null and is_instance_valid(_men[i]) else null
	var prey := _prey(i, man)
	var ship_at := _ship.global_position if _ship != null and is_instance_valid(_ship) else prey
	# Hanging over the ship, on her side of it, swaying as a snake does
	# before it strikes.
	var toward := _mouth - ship_at
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 1.0 else -_out
	var ahead := -_ship.global_basis.z if _ship != null and is_instance_valid(_ship) else _right
	var poise := ship_at + toward * (POISE_OUT + 2.0 * absf(lat)) + Vector3.UP * (POISE_UP + 2.5 * float(i % 2)) \
		+ ahead * lat * 3.2
	var sway := _right * sin(t * 1.6 + i * 1.9) * 2.2 + Vector3.UP * sin(t * 2.1 + i * 1.3) * 1.6
	var strike_at := EMERGE + REAR + STAGGER * i
	var tip: Vector3
	var fwd: Vector3
	var open: float
	if t < EMERGE:
		# Pouring out of the dark, the jaws snapping.
		var e := smoothstep(0.0, 1.0, t / EMERGE)
		tip = _roots[i].lerp(poise, e) + sway * e + Vector3.UP * sin(e * PI) * 10.0
		fwd = _out.lerp((prey - tip).normalized(), e * 0.8)
		open = 0.15 + 0.35 * maxf(sin(t * 5.0 + i * 2.0), 0.0)
	elif t < strike_at:
		# Rearing back from the man, the jaws opening wide.
		var r := smoothstep(0.0, 1.0, (t - EMERGE) / (strike_at - EMERGE))
		var back := (poise - prey).normalized()
		tip = poise + sway + (back * 6.0 + Vector3.UP * 3.0) * r
		fwd = (prey - tip).normalized()
		open = lerpf(0.4, 1.0, r)
	elif t < strike_at + STRIKE:
		# The strike: fast, and slowing only as it bites.
		var k := (t - strike_at) / STRIKE
		var back := (poise - prey).normalized()
		var from := poise + sway + back * 6.0 + Vector3.UP * 3.0
		fwd = (prey - from).normalized()
		var bite_tip := prey - _place(fwd) * BITE * HEAD_SCALE
		tip = from.lerp(bite_tip, 1.0 - pow(1.0 - k, 2.5))
		open = 1.0 if k < 0.8 else lerpf(1.0, 0.12, (k - 0.8) / 0.2)
		_bit_at[i] = bite_tip
		_bit_fwd[i] = fwd
	elif t < lift_from:
		# Shut on him, worrying at him, and rising.
		if man != null and man.stance != &"seized":
			_seize(i, man)
		var h := t - strike_at - STRIKE
		tip = _bit_at[i] + _right * sin(t * 13.0 + i) * 0.3 + Vector3.UP * (absf(sin(t * 9.0 + i)) * 0.2 + h * 1.2)
		fwd = _bit_fwd[i]
		open = 0.12
	elif t < lift_from + LIFT:
		# Up to her door, the man held out over the water.
		if man != null and man.stance != &"seized":
			_seize(i, man)
		var l := smoothstep(0.0, 1.0, (t - lift_from) / LIFT)
		var start := _bit_at[i] + Vector3.UP * HOLD * 1.2
		var door := _door(i)
		tip = start.lerp(door, l) - _out * sin(l * PI) * 8.0 + Vector3.UP * sin(l * PI) * 6.0
		fwd = _bit_fwd[i].lerp((door - tip).normalized(), smoothstep(0.0, 0.6, l)).normalized()
		open = 0.12
	else:
		# Into the dark with him.
		var w := smoothstep(0.0, 1.0, (t - lift_from - LIFT) / WITHDRAW)
		tip = _door(i).lerp(_roots[i] + _out * 1.0, w)
		fwd = _out.lerp(-_out, smoothstep(0.0, 0.5, w)) + Vector3.UP * 0.3
		open = 0.12
		if man != null and w > 0.7:
			man.visible = false
	pose(i, tip, fwd, open)
	if man != null and man.stance == &"seized":
		_carry(i, man)


## Where head [param i] aims: the chest of the man it takes, or, with none,
## the middle of an empty bench.
func _prey(i: int, man: Humanoid) -> Vector3:
	if man != null:
		return man.head_position() - Vector3.UP * 0.4
	if _ship != null and is_instance_valid(_ship):
		return _ship.to_global(Vector3(-0.85 if i % 2 == 0 else 0.85, 1.2, -6.0 + int(i / 2) * 2.4))
	return _mouth + _out * 40.0


## Just outside the cave mouth, where head [param i] brings its man.
func _door(i: int) -> Vector3:
	var lat := float(i) - 2.5
	return _mouth + _out * (5.0 + absf(lat)) + _right * lat * 1.6 + Vector3.UP * lat * 0.35


## The head's basis for a snout along [param fwd]: level across, its crown
## up (or, pointed straight down, toward the way it came from her).
func _place(fwd: Vector3) -> Basis:
	fwd = fwd.normalized()
	var up := Vector3.UP - fwd * fwd.dot(Vector3.UP)
	if up.length() < 0.2:
		up = _out - fwd * fwd.dot(_out)
	return Basis.looking_at(fwd, up.normalized())


## Puts head [param i] with the back of its skull at [param tip], its snout
## along [param fwd] and its jaw dropped by [param open] (0 shut, 1 wide),
## and bends its neck from the cave to it.
func pose(i: int, tip: Vector3, fwd: Vector3, open: float) -> void:
	var b := _place(fwd)
	heads[i].global_transform = Transform3D(b * HEAD_SCALE, tip)
	_jaws[i].rotation.x = -clampf(open, 0.0, 1.0) * JAW_SWING
	# The neck ends inside the skull; it leaves her level, out of the cave,
	# and comes into the head from behind and above, an arch.
	var root := _roots[i]
	var end := tip + b * Vector3(0.0, 0.15, -0.6) * HEAD_SCALE
	var d := root.distance_to(end)
	var p1 := root + _out * d * 0.38 + Vector3.UP * d * 0.12
	var p2 := end + b.z * d * 0.3 + Vector3.UP * d * 0.18
	var m := _mats[i]
	m.set_shader_parameter("p0", root)
	m.set_shader_parameter("p1", p1)
	m.set_shader_parameter("p2", p2)
	m.set_shader_parameter("p3", end)
	# The curve lies within its four points: the box round them, grown by
	# the neck's girth, is all it can cover.
	_necks[i].custom_aabb = AABB(root, Vector3.ZERO).expand(p1).expand(p2).expand(end).grow(NECK_ROOT * 1.5)


## Head [param i] has him: off his bench and into the air, kicking and
## crying out to his shipmates.
func _seize(i: int, man: Humanoid) -> void:
	if _ship != null and is_instance_valid(_ship):
		_ship.release_rower(man)
	man.reparent(self)
	man.stance = &"seized"
	man.watching = false
	man.give_voice(HOLD + LIFT + WITHDRAW)
	Sfx.play_at(&"death", man.global_position + Vector3.UP, 4.0)
	_bites += 1
	seized.emit(man)
	if _bites == _men.filter(func(m: Variant) -> bool: return m != null).size():
		struck.emit()


## Hangs [param man] from head [param i]'s jaws, facing the ship he was
## taken from and swinging as he is carried.
func _carry(i: int, man: Humanoid) -> void:
	var bite := heads[i].global_transform * BITE
	var face := _ship.global_position - bite if _ship != null and is_instance_valid(_ship) else -_out
	face.y = 0.0
	var yaw := atan2(-face.x, -face.z) if face.length() > 0.1 else 0.0
	var swing := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, sin(t * 2.4 + i) * 0.28) * Basis(Vector3.BACK, sin(t * 1.9 + i * 2.0) * 0.18)
	man.global_transform = Transform3D(swing, bite) * Transform3D(Basis.IDENTITY, Vector3(0.0, -HELD_DROP, 0.0))


# --- meshes -------------------------------------------------------------------------

## A straight tube for scylla_neck.gdshader to bend: [param sides] round
## and [constant RINGS] along, UV.x along it and UV.y round it.
static func tube_mesh(sides: int) -> ArrayMesh:
	if _tubes.has(sides):
		return _tubes[sides]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in RINGS + 1:
		for i in sides + 1:
			var u := float(i) / sides
			var ring := Vector3(cos(u * TAU), sin(u * TAU), 0.0)
			verts.append(ring + Vector3(0.0, 0.0, float(j) / RINGS))
			normals.append(ring)
			uvs.append(Vector2(float(j) / RINGS, u))
	for j in RINGS:
		for i in sides:
			var a := j * (sides + 1) + i
			var b := a + sides + 1
			# Counter-clockwise from outside here; the shader lays the ring
			# out in a mirrored frame (her right, her back, along her), so as
			# drawn they run clockwise from outside, as Godot's front faces do.
			idx.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_tubes[sides] = mesh
	return mesh


## Half the head's width and the skull's height over the line of its jaw at
## [param v] (0 the back of the skull, 1 the tip of the snout; a little
## below 0 the skull rounds off behind).
static func skull(v: float) -> Vector2:
	var w := 0.62 * (1.0 - 0.62 * smoothstep(0.22, 1.0, v)) * (0.8 + 0.2 * smoothstep(0.0, 0.18, v))
	var h := lerpf(0.62, 0.26, smoothstep(0.12, 0.7, v)) * (1.0 - 0.25 * smoothstep(0.7, 1.0, v))
	var ends := sqrt(clampf((1.0 - v) / 0.14, 0.0, 1.0)) * sqrt(clampf(1.0 + v / 0.1, 0.0, 1.0))
	return Vector2(w, h) * maxf(ends, 0.03)


## A head's skull and upper jaw: the long snout, brows over two glowing
## eyes, a crest of spines and two horns swept back, the palate red, and
## three rows of teeth hanging from the jaw's edge. Shared by every head.
static func head_mesh() -> ArrayMesh:
	if _head_mesh_cache != null:
		return _head_mesh_cache
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var upper := func(u: float, w: float) -> Vector3:
		var v := lerpf(-0.1, 1.0, w)
		var s := skull(v)
		var phi := u * PI
		var brow := 0.1 * exp(-pow((v - 0.3) / 0.07, 2.0)) * pow(absf(sin(phi * 2.0)), 3.0)
		var keel := 0.05 * pow(sin(phi), 40.0) * smoothstep(0.0, 0.2, v)
		var r := Vector2(cos(phi) * s.x, sin(phi) * s.y)
		r += r.normalized() * (brow + keel) * clampf(s.y * 3.0, 0.0, 1.0)
		return Vector3(r.x, r.y, -v * HEAD_LENGTH)
	var hide := func(u: float, w: float) -> Color:
		var v := lerpf(-0.1, 1.0, w)
		var top := smoothstep(0.1, 0.75, sin(u * PI))
		var c := BELLY.lerp(BACK, top).darkened(0.3 * Sculpt.noise(u * 9.0, v * 23.0))
		# The nostrils, near the tip.
		if v > 0.9 and v < 0.94 and absf(u - 0.5) > 0.1 and absf(u - 0.5) < 0.2:
			c = Color(0.02, 0.02, 0.02)
		return c
	Sculpt.grid(gb, &"hide", 18, 30, upper, hide, false)
	# The palate, facing down into the mouth.
	var palate := func(u: float, v: float) -> Vector3:
		var s := skull(v)
		return Vector3(lerpf(s.x, -s.x, u) * 0.97, 0.015, -v * HEAD_LENGTH)
	Sculpt.grid(gb, &"skin", 6, 16, palate, MOUTH, false, Vector3(0.0, 3.0, -1.5))
	# The eyes, under the brows, burning.
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = upper.call(0.5 - side * 0.27, (0.3 + 0.1) / 1.1)
		at += Vector3(side * -0.02, -0.02, 0.0)
		Sculpt.lathe(gb, &"scylla_eye", Transform3D(Basis.IDENTITY, at), PackedVector2Array([Vector2(0.0, -0.085),
			Vector2(0.085, 0.0), Vector2(0.0, 0.085)]), 8, Color.WHITE, 1.0, 2)
	# A crest of spines down the crown and two horns swept back.
	for k in 5:
		var v := 0.02 + k * 0.07
		var s := skull(v)
		var size := 0.55 - k * 0.08
		Sculpt.lathe(gb, &"ivory", Transform3D(_along(Vector3(0.0, 1.0, 0.75)), Vector3(0.0, s.y + 0.02, -v * HEAD_LENGTH)),
			PackedVector2Array([Vector2(0.07 * size / 0.55, 0.0), Vector2(0.0, size)]), 5, BACK.lightened(0.15), 1.0, 1)
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = upper.call(0.5 - side * 0.32, 0.15)
		Sculpt.lathe(gb, &"ivory", Transform3D(_along(Vector3(side * 0.45, 0.55, 1.0)), at),
			PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.08, 0.45), Vector2(0.0, 0.95)]), 6, Color(0.3, 0.27, 0.22), 1.0, 1)
	_teeth(gb, false)
	var mats := Mats.all().duplicate()
	mats[&"scylla_eye"] = _eye_material()
	_head_mesh_cache = gb.build_mesh(mats)
	return _head_mesh_cache


## The lower jaw, hinged at its origin: a trough under the snout, red
## inside, with its own three rows of teeth.
static func jaw_mesh() -> ArrayMesh:
	if _jaw_mesh_cache != null:
		return _jaw_mesh_cache
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var depth := func(v: float) -> float:
		return lerpf(0.42, 0.12, smoothstep(0.0, 0.9, v)) * maxf(sqrt(clampf((1.0 - v) / 0.12, 0.0, 1.0)), 0.03)
	var outer := func(u: float, v: float) -> Vector3:
		var s := skull(v)
		var phi := u * PI
		return Vector3(cos(phi) * s.x * 0.86, 0.02 - sin(phi) * float(depth.call(v)), -v * HEAD_LENGTH * 0.97) - JAW_HINGE
	var paint := func(u: float, v: float) -> Color:
		return BELLY.darkened(0.25 * Sculpt.noise(u * 7.0, v * 19.0))
	Sculpt.grid(gb, &"hide", 12, 22, outer, paint, false)
	var inner := func(u: float, v: float) -> Vector3:
		var s := skull(v)
		var phi := u * PI
		return Vector3(cos(phi) * s.x * 0.74, 0.03 - sin(phi) * float(depth.call(v)) * 0.75, -v * HEAD_LENGTH * 0.95) - JAW_HINGE
	Sculpt.grid(gb, &"skin", 10, 18, inner, MOUTH, false, Vector3(0.0, -6.0, -1.5) - JAW_HINGE)
	_teeth(gb, true)
	_jaw_mesh_cache = gb.build_mesh(Mats.all())
	return _jaw_mesh_cache


## Three rows of teeth along a jaw's edges (Odyssey 12.91): the outer row
## longest, fangs near the front, each tooth raked back toward the throat.
## On the upper jaw they hang down; on the lower ([param lower]) they stand up.
static func _teeth(gb: GeoBuilder, lower: bool) -> void:
	var counts := [11, 9, 7] if not Game.lite else [8, 6, 5]
	for row in 3:
		var inset: float = [0.93, 0.8, 0.67][row] * (0.86 if lower else 1.0)
		var size: float = [1.0, 0.78, 0.6][row]
		for side: float in [-1.0, 1.0]:
			var n: int = counts[row]
			for j in n:
				var v := lerpf(0.3, 0.93, (j + 0.5 * (row % 2)) / float(n))
				var s := skull(v)
				var fang := 1.0 + 0.7 * exp(-pow((v - 0.8) / 0.05, 2.0))
				var length := 0.26 * size * fang * (1.0 - 0.35 * v)
				var r := 0.055 * size * fang
				var at := Vector3(side * s.x * inset, 0.02 if lower else 0.0, -v * HEAD_LENGTH * (0.97 if lower else 1.0))
				var b := Basis(Vector3.RIGHT, 0.25) if lower else Basis(Vector3.RIGHT, PI - 0.25)
				if lower:
					at -= JAW_HINGE
				var stain := TOOTH.darkened(0.25 * Sculpt.noise(float(j), float(row) + side))
				Sculpt.lathe(gb, &"ivory", Transform3D(b, at), PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.6, length * 0.55),
					Vector2(0.0, length)]), 5, stain, 1.0, 1)


## A basis whose +Y runs along [param dir] (for a spine or a horn).
static func _along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


## Her eyes: amber, and burning in the dark of the cave.
static func _eye_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.72, 0.15)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.6, 0.08)
	m.emission_energy_multiplier = 5.0
	m.roughness = 0.15
	return m
