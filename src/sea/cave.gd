class_name Cave
extends Node3D
## The Cyclops's cave (Odyssey 9.181-192, 9.218-223): a high hollow in the
## rock near the sea, with folds for lambs and kids, racks of cheeses, pails
## of whey, a hearth, his great club of green olive wood, and a doorway that
## a stone no twenty-two wagons could shift is set across at night.
## Its floor is at local y 0; the doorway faces +Z.

const R := 13.0
const H := 10.5
const DOOR_W := 7.5
const DOOR_H := 8.0
## The tone of the fallen rock, as the walls'.
const ROCK := {"tone": Color(0.50, 0.46, 0.40), "dust": Color(0.30, 0.24, 0.17), "dust_amount": 0.4}

## The stone across the doorway.
var stone: Node3D
## Where the hearth burns, the club lies, the giant sits and the rams wait.
var hearth: Vector3
var fireplace: Hearth
var club: Node3D
var seat: Vector3
var bed: Vector3
var rams_spot: Vector3
var _stone_shut := Vector3.ZERO


static var _swell: FastNoiseLite


## How far the rock stands out from the round at angle [param a], height
## [param y] (-1 to 1): great swellings, broken by the beds it was laid down in.
static func relief(a: float, y: float) -> float:
	if _swell == null:
		_swell = FastNoiseLite.new()
		_swell.seed = 9
		_swell.frequency = 0.16
		_swell.fractal_octaves = 4
	var at := Vector3(sin(a) * R, y, cos(a) * R)
	var swell := _swell.get_noise_3dv(at)
	# Ledges: each bed of the limestone weathered back under the one above.
	var bed_ := y * 0.85 + 1.6 * _swell.get_noise_3dv(at * 0.35 + Vector3(40, 0, 0))
	var ledge := smoothstep(0.0, 0.8, fposmod(bed_, 1.0)) - smoothstep(0.86, 1.0, fposmod(bed_, 1.0))
	return clampf(swell * 1.5 + (ledge - 0.5) * 0.5, -1.0, 1.0)


## The shell's surface at angle [param a] (0 = the doorway), height [param y].
static func shell(a: float, y: float, grow: float) -> Vector3:
	var k := clampf(y / H, 0.0, 0.999)
	# Even beside the doorway, where a giant's shoulders have worn it.
	var rough := smoothstep(0.25, 0.8, absf(wrapf(a, -PI, PI))) if y < DOOR_H + 1.0 else 1.0
	var r := R * sqrt(1.0 - k * k) * (1.0 + 0.085 * relief(a, y) * (0.12 + 0.88 * rough)) + grow
	r = maxf(r, 0.6)
	return Vector3(sin(a) * r, y, cos(a) * r)


func build(rock_material: Material) -> void:
	name = "Cave"
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var gap := asin(DOOR_W * 0.5 / R)
	var rock := func(_u: float, v: float) -> Color:
		return Color(0.74, 0.68, 0.6).darkened(0.22 * (1.0 - v))
	# Only its inside: outside is the mountain (see [method face]).
	Sculpt.collide = true
	Sculpt.inward = true
	var walls := func(u: float, v: float) -> Vector3:
		return shell(lerpf(gap, TAU - gap, u), v * H, 0.0) if v < 1.0 else Vector3(0.0, H, 0.0)
	var over := func(u: float, v: float) -> Vector3:
		return shell(lerpf(-gap, gap, u), lerpf(DOOR_H, H, v), 0.0) if v < 1.0 else Vector3(0.0, H, 0.0)
	var fine := not Game.lite
	Sculpt.grid(gb, &"rock", 110 if fine else 48, 40 if fine else 18, walls, rock, false, Vector3(0, 3, 0))
	Sculpt.grid(gb, &"rock", 12, 8, over, rock, false, Vector3(0, 3, 0))
	Sculpt.inward = false
	Sculpt.collide = false
	# Folds of wattle for the lambs and kids, along the back wall.
	for i in 3:
		var a := PI + (i - 1) * 0.75
		var c := Vector3(sin(a), 0, cos(a)) * (R * 0.62)
		var tangent := Vector3(cos(a), 0, -sin(a))
		_wattle(gb, c - tangent * 2.4, c + tangent * 2.4, i * 7.0)
	# Racks of cheeses and pails of whey by the west wall.
	for i in 4:
		var a := -1.3 - i * 0.22
		var p := Vector3(sin(a), 0, cos(a)) * (R * 0.78)
		# A rack: a shelf of split poles on trestles.
		var turn := Basis(Vector3.UP, a)
		for k in 5:
			_pole(gb, p + turn * Vector3(-0.84, 0.92, (k - 2) * 0.125), p + turn * Vector3(0.84, 0.92 + 0.01 * (k % 2), (k - 2) * 0.125), 0.05, i * 5.0 + k)
		for sx: float in [-0.7, 0.7]:
			_pole(gb, p + turn * Vector3(sx, 0.0, -0.34), p + turn * Vector3(sx, 0.9, 0.22), 0.05, i + sx)
			_pole(gb, p + turn * Vector3(sx, 0.0, 0.34), p + turn * Vector3(sx, 0.9, -0.22), 0.05, i + sx + 2.0)
		for k in 3:
			var cheese := func(u: float, v: float) -> Vector3:
				# Pressed in a basket: round in the shoulder, ribbed by its weave.
				var rr: float = [0.0, 0.2, 0.225, 0.235, 0.225, 0.2, 0.0][mini(int(v * 6.0 + 0.5), 6)] * (1.0 + 0.012 * sin(u * TAU * 22.0))
				var yy: float = [0.0, 0.0, 0.03, 0.075, 0.12, 0.15, 0.155][mini(int(v * 6.0 + 0.5), 6)]
				return p + Vector3(cos(u * TAU) * rr, 0.97 + yy, sin(u * TAU) * rr) + Vector3(sin(a + PI * 0.5), 0, cos(a + PI * 0.5)) * (k - 1) * 0.52
			var rind := func(u: float, v: float) -> Color:
				return Color(0.8, 0.7, 0.47).darkened(0.05 * k + 0.22 * Sculpt.noise(floorf(u * 22.0), floorf(v * 6.0) + i * 3.0 + k))
			Sculpt.grid(gb, &"tint", 44, 6, cheese, rind, true, null)
	# The hearth: a giant's, of whole trunks.
	hearth = Vector3(1.5, 0, 1.0)
	fireplace = Hearth.new(1.0, 7)
	fireplace.position = hearth
	add_child(fireplace)
	_floor(gb)
	seat = Vector3(0.0, 0.0, R * 0.62)
	bed = Vector3(-4.0, 0.0, -2.0)
	_dress(gb)
	var within := ShaderMaterial.new()
	within.shader = Mats.shader("cave_rock.gdshader")
	within.set_shader_parameter("floor_y", global_position.y)
	within.set_shader_parameter("middle", Vector2(global_position.x, global_position.z))
	within.set_shader_parameter("height", H)
	within.set_shader_parameter("detail_scale", Game.detail())
	if Mats.photo_wanted():
		Mats.apply_photo(within, {"cliff": Mats.ISLAND_PHOTO["cliff"]})
	# Whey lies in the dark of its pail: the sky does not light it in here.
	var whey := StandardMaterial3D.new()
	whey.albedo_color = Color(0.86, 0.83, 0.7)
	whey.roughness = 0.35
	whey.disable_ambient_light = true
	var stuffs := Mats.all().duplicate()
	stuffs.merge({&"whey": whey, &"island": rock_material, &"rock": within, &"hide": Mats.get_mat(&"figure"), &"tint": Mats.get_mat(&"figure")}, true)
	gb.commit(self, stuffs)
	_fallen()
	rams_spot = Vector3(-2.2, 0.0, R * 0.55)
	# The club: a whole trunk of green olive, "as long and as thick as the
	# mast of a twenty-oared ship".
	club = MeshInstance3D.new()
	var cgb := GeoBuilder.new()
	cgb.chunk_size = 0.0
	var bark := func(u: float, v: float) -> Color:
		return Color(0.38, 0.33, 0.22).darkened(0.25 * Sculpt.noise(floorf(u * 8.0), floorf(v * 20.0)))
	Sculpt.lathe(cgb, &"hide", Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3.ZERO), PackedVector2Array([Vector2(0.0, -4.5),
		Vector2(0.3, -4.4), Vector2(0.24, 0.0), Vector2(0.2, 4.4), Vector2(0.0, 4.5)]), 10, bark, 1.0, 3)
	(club as MeshInstance3D).mesh = cgb.build_mesh(Mats.all())
	club.position = Vector3(5.5, 0.3, -5.0)
	club.rotation.y = 0.6
	add_child(club)
	# The door stone.
	stone = MeshInstance3D.new()
	var sgb := GeoBuilder.new()
	sgb.chunk_size = 0.0
	# As broad and as high as the mouth it shuts, and flat enough to roll:
	# "two and twenty good four-wheeled wagons could not shift it".
	var boulder := func(u: float, v: float) -> Vector3:
		var th := PI * v
		var round_ := func(k: float) -> float:
			return signf(k) * pow(absf(k), 0.62)
		var p := Vector3(round_.call(cos(u * TAU)) * pow(sin(th), 0.62) * 4.7, -(round_.call(cos(th)) as float) * 4.75, sin(u * TAU) * pow(sin(th), 0.8) * 1.45)
		return p * (1.0 + 0.055 * _craggy(p.x * 1.7 + (20.0 if p.z > 0.0 else 0.0), p.y * 1.7)) + Vector3(0.0, 4.35, 0.0)
	Sculpt.collide = true
	Sculpt.grid(sgb, &"island", 56, 34, boulder, Color.WHITE, true, null)
	Sculpt.collide = false
	stone.free()
	# Committed with its collision, so no one walks through it while it is shut.
	stone = AnimatableBody3D.new()
	# Else it goes back to where the physics had it between its being moved and
	# its being turned, and never rolls anywhere.
	(stone as AnimatableBody3D).sync_to_physics = false
	var holder := stone
	var tmp := Node3D.new()
	# (Its rock is its own and goes with it: laid through the world, as the
	# mountain's is, it would swim over the stone as it rolls.)
	sgb.commit(tmp, {&"island": Mats.get_mat(&"loose_rock")})
	for c in tmp.get_children():
		if c is StaticBody3D:
			for shape in c.get_children():
				shape.reparent(holder, false)
			c.queue_free()
		else:
			c.reparent(holder, false)
	tmp.queue_free()
	_stone_shut = Vector3(0.0, -0.2, FACE_Z + 1.35)
	holder.position = _stone_shut
	add_child(holder)


## How far before the cave's middle the mountain's face stands (m), and how
## far to either side of the mouth it is laid bare.
const FACE_Z := R + 1.2
const FACE_WIDE := 27.8
## The mouth in it: half its width at the foot, the height its sides stand to,
## and the rise of its arch above that.
const MOUTH_HALF := 4.2
const MOUTH_SIDE := 4.4
const MOUTH_RISE := 4.1
## The yard dug out before it: how far from the foot of the face its wall
## stands, and half the width (radians) of the way in through that.
const YARD_R := 17.0
const YARD_GAP := 0.36

static var _crag: FastNoiseLite


## How the rock of a face stands out (-1 to 1) at (across, up) metres:
## buttresses and clefts, broken by ledges.
static func _craggy(x: float, y: float) -> float:
	if _crag == null:
		_crag = FastNoiseLite.new()
		_crag.seed = 31
		_crag.frequency = 0.11
		_crag.fractal_octaves = 5
		_crag.fractal_gain = 0.55
	var swell := _crag.get_noise_2d(x, y * 0.45)
	var bed_ := y * 0.36 + 1.3 * _crag.get_noise_2d(x * 0.5 + 90.0, y * 0.3)
	var ledge := smoothstep(0.0, 0.75, fposmod(bed_, 1.0)) - smoothstep(0.86, 1.0, fposmod(bed_, 1.0))
	return clampf(swell * 1.7 + (ledge - 0.5) * 0.45, -1.3, 1.3)


## The line of the mouth in the face, from its left foot over to its right
## one (0 to 1): (across, up) from the middle of its sill.
static func mouth_line(s: float) -> Vector2:
	# No mason cut it: it leans to one side, a slab has dropped from its roof,
	# and its cheeks are broken. (Never narrower than its half width, 0.9 of it.)
	var ragged := maxf(1.04 + 0.2 * _craggy(s * 34.0 + 7.0, 3.0), 0.9)
	if s < 0.3:
		return Vector2(-MOUTH_HALF * ragged * (1.0 + 0.16 * s / 0.3), lerpf(-1.0, MOUTH_SIDE, s / 0.3))
	if s > 0.7:
		return Vector2(MOUTH_HALF * ragged * (1.0 + 0.1 * (s - 0.7) / 0.3), lerpf(MOUTH_SIDE, -1.0, (s - 0.7) / 0.3))
	var a := PI * (0.7 - s) / 0.4
	var slab := 0.75 * smoothstep(0.36, 0.40, s) * smoothstep(0.52, 0.485, s)
	return Vector2(cos(a) * MOUTH_HALF * ragged * (1.16 if a > PI * 0.5 else 1.0) - 0.5 * sin(a),
		MOUTH_SIDE + pow(sin(a), 0.8) * MOUTH_RISE * lerpf(1.0, ragged, 0.6) + slab)


## The mountain about the cave of [param floor_y] at [param at] on [param
## isle], where a yard has been dug out of the slope (a flat with a side: see
## [member Island.flats]): the torn face its mouth opens in, from the ground of
## the yard to the turf on top, and the way through it to the cave itself.
## Built under [param parent], with its collision.
static func face(parent: Node3D, isle: Island, at: Vector2, floor_y: float) -> void:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var o := Vector3(at.x, floor_y, at.y)
	# The hill's own height over the face's foot, a little way back.
	var top := func(x: float, z: float) -> float:
		return isle.height(at.x + x, at.y + z) - floor_y
	const EDGE := FACE_Z - 2.4
	var rock := func(s: float, t: float) -> Vector3:
		var inner := mouth_line(s)
		var outer: Vector2
		var high: float = top.call(0.0, EDGE)
		if s < 0.3:
			outer = Vector2(-FACE_WIDE, lerpf(-1.0, high, s / 0.3))
		elif s > 0.7:
			outer = Vector2(FACE_WIDE, lerpf(high, -1.0, (s - 0.7) / 0.3))
		else:
			outer = Vector2(lerpf(-FACE_WIDE, FACE_WIDE, (s - 0.3) / 0.4), high)
		var q := inner.lerp(outer, pow(t, 1.3))
		# Its height as a share of the hill's there; the last of it goes in over the top.
		var share := q.y / high
		var crest: float = top.call(q.x, EDGE)
		var y := q.y if share < 0.0 else minf(share / 0.9, 1.0) * (crest + 0.25)
		# (About the mouth, as drawn: it is stretched to the hill's height only farther up.)
		y = lerpf(q.y, y, smoothstep(0.05, 0.5, t))
		var rough := _craggy(q.x, y)
		var brow := exp(-pow((y - MOUTH_SIDE - MOUTH_RISE - 1.2) / 1.5, 2.0)) * smoothstep(9.0, 3.0, absf(q.x))
		var z := FACE_Z - 0.1 * maxf(y, 0.0) + rough * 1.15 * (0.35 + 0.65 * smoothstep(0.0, 0.2, t)) + 0.9 * brow
		var over := clampf((share - 0.9) / 0.1, 0.0, 1.0)
		if over > 0.0:
			z = lerpf(minf(z, EDGE + 1.6), EDGE - 6.0, over)
			y = (top.call(q.x, minf(z, EDGE)) as float) + lerpf(0.25, -0.9, over)
		return o + Vector3(q.x + 0.5 * _craggy(y + 50.0, q.x) * smoothstep(0.0, 0.2, t), y, z)
	var fine := not Game.lite
	var way := Color.WHITE
	Sculpt.collide = true
	Sculpt.grid(gb, &"island", 170 if fine else 84, 46 if fine else 22, rock, way, false, o + Vector3(0.0, 6.0, 0.0))
	# The way in: from the line of the mouth back to the doorway of the shell.
	var gap := asin(DOOR_W * 0.5 / R)
	var through := func(s: float, t: float) -> Vector3:
		var door: Vector3
		if s < 0.3:
			door = shell(-gap, lerpf(-1.0, DOOR_H, s / 0.3), -0.04)
		elif s > 0.7:
			door = shell(gap, lerpf(DOOR_H, -1.0, (s - 0.7) / 0.3), -0.04)
		else:
			door = shell(lerpf(-gap, gap, (s - 0.3) / 0.4), DOOR_H, -0.04)
		door.y = lerpf(-1.0, DOOR_H, s / 0.3) if s < 0.3 else door.y
		door.y = lerpf(DOOR_H, -1.0, (s - 0.7) / 0.3) if s > 0.7 else door.y
		var lip: Vector3 = rock.call(s, 0.0) - o
		var p := door.lerp(lip, t)
		# Hollowed between, and rough.
		var out := Vector3(p.x, (p.y - 3.5) * 0.8, 0.0).normalized()
		var swell := sin(t * PI)
		return o + p + out * swell * (0.35 + 0.35 * _craggy(s * 30.0, p.z * 3.0))
	Sculpt.inward = true
	Sculpt.grid(gb, &"island", 90 if fine else 48, 10 if fine else 5, through, way, false, o + Vector3(0.0, 3.5, 12.0))
	Sculpt.inward = false
	Sculpt.collide = false
	gb.commit(parent, {&"island": isle.material})


## The yard before the cave of [param floor_y] at [param at] on [param isle]:
## "round it a high yard had been built of stones set deep in the earth, with
## tall pines and high-crested oaks" (Odyssey 9.184-186). A wall of boulders
## from one side of the mountain's face round to the other, open toward the
## shore, trees outside it, and what has fallen from the face at its foot.
## Built under [param parent], with its collision: call before the ground is
## searched for walkable places.
static func yard(parent: Node3D, isle: Island, at: Vector2, floor_y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 919
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var wall: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	var oaks: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var middle := at + Vector2(0.0, FACE_Z)
	var on_ring := func(a: float, r: float) -> Vector3:
		var p := middle + Vector2(sin(a), cos(a)) * r
		return Vector3(p.x, isle.drawn_height(p.x, p.y), p.y)
	for side: float in [-1.0, 1.0]:
		var a := YARD_GAP
		while a < 1.42:
			var r := YARD_R
			var foot: Vector3 = on_ring.call(side * a, r + rng.randf_range(-0.25, 0.25))
			# Set on end and deep; the gateposts are the greatest of them.
			var size := Vector3(rng.randf_range(1.5, 2.5), rng.randf_range(2.6, 3.7), rng.randf_range(1.2, 1.8))
			if a < YARD_GAP + 0.01:
				size = Vector3(2.2, 5.0, 2.0)
			var turn := Basis(Vector3.UP, side * a + rng.randf_range(-0.25, 0.25)) * Basis(Vector3.BACK, rng.randf_range(-0.1, 0.1))
			wall.append(Transform3D(turn * Basis.from_scale(size), foot + Vector3.UP * (size.y * 0.5 - 0.7)))
			gb.solid(Transform3D(Basis(Vector3.UP, side * a), foot + Vector3.UP), Vector3(size.x, 3.0, size.z))
			# Smaller ones wedged between and lying at the foot.
			for k in 3:
				var s := rng.randf_range(0.5, 1.15)
				var b := side * (a + size.x * 0.5 / r) + rng.randf_range(-0.03, 0.03)
				var lie: Vector3 = on_ring.call(b, r + rng.randf_range(-0.9, 0.9))
				wall.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.3, s, s)), lie + Vector3.UP * s * (0.25 + 0.75 * k)))
			if rng.randf() < 0.45:
				var by: Vector3 = on_ring.call(side * a, r + rng.randf_range(1.3, 2.4))
				bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 2.2)), by - Vector3.UP * 0.05))
			a += size.x * 0.92 / r
		# The trees outside it, where the ground will hold them.
		var b := YARD_GAP + 0.12
		while b < 1.3:
			var r := YARD_R + rng.randf_range(3.5, 7.5)
			var stand: Vector3 = on_ring.call(side * b, r)
			if absf((on_ring.call(side * b, r + 1.5) as Vector3).y - (on_ring.call(side * b, r - 1.5) as Vector3).y) < 3.6:
				var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.95, 1.4)), stand - Vector3.UP * 0.25)
				(pines if rng.randf() < 0.55 else oaks).append(xf)
			b += rng.randf_range(0.17, 0.3)
	# Fallen from the face, at its foot; and what grows there.
	for one: Array in [[-6.9, Vector3(3.6, 2.8, 2.8)], [-9.8, Vector3(2.2, 1.6, 1.9)], [-12.6, Vector3(3.0, 2.2, 2.4)], [14.6, Vector3(3.4, 2.6, 2.6)],
			[12.2, Vector3(1.6, 1.1, 1.4)], [-15.0, Vector3(1.7, 1.2, 1.5)]]:
		var size: Vector3 = one[1]
		var p := o3(at, floor_y) + Vector3(one[0], size.y * 0.32, FACE_Z + size.z * 0.42 + 0.3)
		wall.append(Transform3D(Basis(Vector3.UP, float(one[0])) * Basis(Vector3.BACK, 0.2 * sin(float(one[0]))) * Basis.from_scale(size), p))
		gb.solid(Transform3D(Basis(Vector3.UP, float(one[0])), p), size * 0.8)
		bushes.append(Transform3D(Basis(Vector3.UP, float(one[0]) * 3.0).scaled(Vector3.ONE * 1.5), p + Vector3(size.x * 0.6, -size.y * 0.32, 0.5)))
	var shadow := not Game.lite
	Boulder.pile(parent, wall, "YardWall", isle.material, 700.0, shadow)
	Clutter._scatter(parent, Arbor.tree("pine", 71), pines, "YardPines", 1400.0, shadow, 0.0)
	Clutter._scatter(parent, Arbor.tree("oak", 73), oaks, "YardOaks", 1400.0, shadow, 0.0)
	Arbor.plant(parent, bushes, "YardBushes", 500.0, shadow, 0.0)
	gb.commit(parent, {})


static func o3(at: Vector2, y: float) -> Vector3:
	return Vector3(at.x, y, at.y)


## What a herdsman's cave holds besides its racks and folds (Odyssey
## 9.218-223): straw trodden into the floor of the folds, the giant's bed of
## fleeces, pails and bowls swimming with whey, the bones of his suppers by
## the hearth, and stone hanging from the roof. All in the cave's own
## surfaces, so it costs no more to draw.
func _dress(gb: GeoBuilder) -> void:
	var straw := Color(0.66, 0.56, 0.32)
	for i in 3:
		var a := PI + (i - 1) * 0.75
		var c := Vector3(sin(a), 0.0, cos(a)) * (R * 0.5)
		# A loose litter: stalks thrown down every way, thinning at its edge.
		for k in 260 if Game.lite else 620:
			var t := Sculpt.noise(k, i * 5.0 + 31.0) * TAU
			var far := 2.3 * pow(Sculpt.noise(k, i * 5.0 + 32.0), 0.7)
			var at := c + Vector3(cos(t) * far, 0.03 + 0.09 * Sculpt.noise(k, 33.0 + i) * (1.0 - far / 2.6), sin(t) * far * 0.75)
			var lie := Basis(Vector3.UP, Sculpt.noise(k, 34.0 + i) * TAU) * Basis(Vector3.RIGHT, 0.35 * (Sculpt.noise(k, 35.0) - 0.4))
			var half := lie * Vector3(0.0, 0.0, 0.11 + 0.13 * Sculpt.noise(k, 36.0))
			var wide := lie * Vector3(0.007, 0.0, 0.0)
			var stalk := straw.darkened(0.45 * Sculpt.noise(k, 37.0 + i)).lerp(Color(0.32, 0.26, 0.16), 0.5 * Sculpt.noise(k, 38.0))
			gb.quad_h(&"tint", at - half - wide, at - half + wide, at + half + wide, at + half - wide, Vector3.UP, stalk, false)
	# The bed of fleeces, one thrown over another.
	var fleeces := GeoBuilder.new()
	fleeces.chunk_size = 0.0
	for i in 5:
		var at := bed + Vector3((i % 2) * 1.15 - 0.5, 0.03 + 0.05 * i, (i / 2) * 1.05 - 0.9)
		_fleece(fleeces, Transform3D(Basis(Vector3.UP, 0.5 * i + 0.3), at), Vector2(1.5, 1.9))
	fleeces.commit(self, {&"fleece": Fur.material(Color(0.7, 0.64, 0.52), 0.07, 0.035, true)}, false)
	# Pails and bowls swimming with whey, by the racks.
	for i in 5:
		var a := -1.15 - i * 0.2
		var p := Vector3(sin(a), 0, cos(a)) * (R * 0.66)
		gb.cylinder(&"wood", p, 0.26, 0.3, 0.42, 14, Color(0.62, 0.55, 0.45), false, false)
		for y: float in [0.07, 0.31]:
			gb.cylinder(&"hide", p + Vector3(0, y, 0), 0.272 + y * 0.095, 0.275 + y * 0.095, 0.035, 14, Color(0.3, 0.22, 0.14), false, false)
		gb.cylinder(&"whey", p + Vector3(0, 0.36, 0), 0.285, 0.285, 0.01, 20, Color.WHITE, false, true)
	# Bones of his suppers, thrown down by the hearth on the side away from
	# the door (the scene's camera sits low on the other side).
	for i in 9:
		var at := hearth + Vector3(-1.7 - 1.4 * Sculpt.noise(i, 41.0), 0.04, -2.6 + 1.6 * Sculpt.noise(i, 42.0))
		var turn := Basis(Vector3.UP, Sculpt.noise(i, 43.0) * TAU)
		var bone := Color(0.62, 0.58, 0.5).darkened(0.2 * Sculpt.noise(i, 44.0))
		gb.box(&"tint", Transform3D(turn, at), Vector3(0.05, 0.05, 0.3 + 0.2 * Sculpt.noise(i, 45.0)), bone, false, 0)
		for e in [-1.0, 1.0]:
			gb.box(&"tint", Transform3D(turn, at + turn * Vector3(0, 0, e * (0.17 + 0.1 * Sculpt.noise(i, 45.0)))),
				Vector3(0.09, 0.07, 0.06), bone, false, 0)
	# Stone hanging from the roof over the back of the cave (the half away
	# from the door, out of the way of the scenes filmed by the fire).
	for i in 16:
		var a := PI * 0.6 + Sculpt.noise(i, 47.0) * PI * 0.8
		var y := H * (0.62 + 0.3 * Sculpt.noise(i, 48.0))
		var top := shell(a, y, -0.4)
		var long := 0.6 + 1.6 * Sculpt.noise(i, 49.0)
		gb.lathe(&"rock", Transform3D(Basis(Vector3.RIGHT, PI), top + Vector3(0, 0.15, 0)), PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(0.28, 0.0), Vector2(0.14, long * 0.5), Vector2(0.03, long)]), 7,
			Color(0.58, 0.55, 0.5), false)


## The floor: earth and dung trodden hard by the flocks, out under the walls.
func _floor(gb: GeoBuilder) -> void:
	var gap := asin(DOOR_W * 0.5 / R)
	var ground := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var edge := R * 1.02 if absf(wrapf(a, -PI, PI)) > gap * 1.15 else FACE_Z + 0.5
		var p := Vector3(sin(a), 0.0, cos(a)) * edge * v
		p.y = 0.012 + 0.014 * Sculpt.noise(floorf(u * 60.0), floorf(v * 20.0) + 3.0) * smoothstep(0.0, 0.1, v)
		return p
	var worn := func(u: float, v: float) -> Color:
		# Darkest by the folds, dusty where they all go in and out.
		var door := smoothstep(2.2, 0.0, absf(wrapf(u * TAU, -PI, PI)))
		return Color(0.82, 0.8, 0.76).lerp(Color(1.4, 1.5, 1.6), door * v)
	# (What they stand on: the hill's own ground is far overhead.)
	Sculpt.collide = true
	Sculpt.grid(gb, &"trodden", 60, 16, ground, worn, true, Vector3(0.0, -4.0, 0.0))
	Sculpt.collide = false


## What has come down from walls and roof: faces of rock along the back, and
## stones at their feet, clear of the folds, the racks and the way in.
func _fallen() -> void:
	if not Scans.wanted():
		return
	var faces: Array[Transform3D] = []
	for a: float in [0.62, 1.0, 1.42, 1.86, 4.05, 4.5, 5.6]:
		var at := shell(a, 0.4, -0.35)
		at.y = -0.4
		var big := 5.6 + 2.2 * Sculpt.noise(a * 10.0, 3.0)
		faces.append(Transform3D(Basis(Vector3.UP, a + PI).scaled(Vector3(big, big * 1.15, big * 0.8)), at))
	Scans.scatter(self, "crag", faces, "Faces", 90.0, not Game.lite, 0.0, ROCK)
	var stones: Array[Transform3D] = []
	for i in 14:
		var a := 0.75 + 1.5 * Sculpt.noise(i, 52.0) if i % 2 == 0 else 4.3 + 1.2 * Sculpt.noise(i, 53.0)
		var at := shell(a, 0.0, -0.8 - 1.5 * Sculpt.noise(i, 54.0))
		var big := 0.7 + 1.9 * Sculpt.noise(i, 55.0) ** 2.0
		stones.append(Transform3D(Basis(Vector3.UP, TAU * Sculpt.noise(i, 56.0)).scaled(Vector3.ONE * big), at))
	Scans.scatter(self, "boulder", stones, "Stones", 90.0, not Game.lite, 0.0, ROCK)


## A sheep's fleece spread on the floor at [param xf]: the legs drawn out at
## its corners, the neck before.
static func _fleece(gb: GeoBuilder, xf: Transform3D, size: Vector2) -> void:
	var spread := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var legs := pow(maxf(cos((a - PI * 0.25) * 4.0), 0.0), 2.0)
		var r := v * (0.72 + 0.26 * legs + 0.12 * pow(maxf(cos(a - PI * 0.5), 0.0), 6.0))
		return xf * Vector3(cos(a) * r * size.x * 0.5, 0.05 * (1.0 - v * v) + 0.02 * Sculpt.noise(floorf(u * 9.0), floorf(v * 4.0)), sin(a) * r * size.y * 0.5)
	Sculpt.grid(gb, &"fleece", 44, 9, spread, Color.WHITE, true, xf.origin - Vector3(0.0, 4.0, 0.0))


## A cut pole from [param a] to [param b], [param r] metres thick at its butt.
static func _pole(gb: GeoBuilder, a: Vector3, b: Vector3, r: float, salt: float, collide: bool = false) -> void:
	var way := b - a
	var turn := Basis(Quaternion(Vector3.UP, way.normalized()))
	var bark := Color(0.40, 0.31, 0.21).darkened(0.35 * Sculpt.noise(salt, 61.0))
	var bends := func(u: float, v: float) -> Vector3:
		var t := u * TAU
		var thick := r * (1.0 - 0.25 * v) * (1.0 if v > 0.001 and v < 0.999 else 0.2)
		var bow := sin(v * PI) * 0.03 * (Sculpt.noise(salt, 62.0) - 0.5) * way.length()
		return a + turn * Vector3(cos(t) * thick + bow, way.length() * v, sin(t) * thick)
	Sculpt.collide = collide
	Sculpt.grid(gb, &"hide", 7, 6, bends, bark, true, (a + b) * 0.5)
	Sculpt.collide = false


## A fence of wattle from [param a] to [param b]: stakes, and withies woven
## in and out between them.
static func _wattle(gb: GeoBuilder, a: Vector3, b: Vector3, salt: float) -> void:
	var stakes := 9
	var along := (b - a)
	var out := along.normalized().cross(Vector3.UP)
	for k in stakes:
		var p := a + along * (float(k) / (stakes - 1))
		_pole(gb, p, p + Vector3(0, 1.12 + 0.16 * Sculpt.noise(k, salt), 0), 0.05, salt + k, true)
	for row in 13:
		var y := 0.12 + row * 0.072
		var withy := func(u: float, v: float) -> Vector3:
			var t := u * TAU
			var weave := cos(v * (stakes - 1) * PI) * (1.0 if row % 2 == 0 else -1.0) * 0.058
			var r := 0.024 * (0.8 + 0.4 * Sculpt.noise(row, salt + 3.0))
			return a + along * v + out * (weave + sin(t) * r) + Vector3(0, y + cos(t) * r + 0.02 * sin(v * 9.0 + row * 2.0), 0)
		Sculpt.grid(gb, &"hide", 5, (stakes - 1) * 4, withy, Color(0.44, 0.33, 0.21).darkened(0.4 * Sculpt.noise(row, salt + 4.0)), true,
			func(_u: float, v: float) -> Vector3: return a + along * v + Vector3(0, y, 0))


## Where the stone's own middle is when it shuts the doorway.
func shut_at() -> Vector3:
	return _stone_shut


## Rolls the stone across the doorway (true) or aside (false) over [param seconds].
func set_door(shut: bool, seconds: float = 2.5) -> void:
	var to := _stone_shut if shut else _stone_shut + Vector3(DOOR_W * 0.5 + 5.4, 0.0, 0.9)
	if seconds <= 0.0:
		stone.position = to
		stone.rotation = Vector3(0.0, 0.0, 0.0 if shut else -1.2)
		return
	var tw := create_tween()
	tw.tween_property(stone, "position", to, seconds).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(stone, "rotation:z", -1.2 if not shut else 0.0, seconds)
