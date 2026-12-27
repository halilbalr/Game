class_name FightingShip
extends Node3D
## A ship drawn up on land and fought from: her hull with the raised deck
## ([method Shipwright.fighting]), solid to walk on and to stand against, and
## the fire that men throw into her stern. Her bow is toward -Z and her stern
## toward +Z, her keel on the ground at the origin.
##
## [codeblock]
## var ship := FightingShip.new(true)
## add_child(ship)
## ship.kindle(0.2)      # a brand has caught
## ship.douse(0.5)       # a jar of water on it
## [/codeblock]

## She is past saving.
signal burnt_out()

## Where her stern burns first, and where it goes from there: the place, the
## size of the flames (m), the box they keep to, and at what [member heat] the
## place catches.
const SEATS := [
	[Vector3(0.0, 2.85, 8.5), 0.30, Vector2(0.55, 0.15), 0.0],
	[Vector3(-0.95, 3.0, 7.7), 0.34, Vector2(0.35, 0.35), 0.25],
	[Vector3(0.9, 3.05, 7.9), 0.36, Vector2(0.35, 0.4), 0.42],
	[Vector3(0.0, 3.9, 9.9), 0.50, Vector2(0.35, 0.8), 0.62],
]
## Where the char spreads from (ship space).
const HEART := Vector3(0.0, 2.6, 8.9)
## How high (m) the deck is above the ground she stands on.
const DECK_Y := Shipwright.DECK + Shipwright.LIFT

## How high the rail stops a body (m over the deck): less than it stands, so
## that a thrust goes down over it to the men below.
const RAIL := 0.55

## How far the fire has gone: 0 no fire, 1 past saving.
var heat: float = 0.0
## True once she is past saving.
var lost: bool = false

var _red: bool
var _skin: ShaderMaterial
var _fires: Array[Fire] = []
var _charred: float = 0.0
var _blaze: float = 0.0
var _roar: float = 0.0


func _init(red: bool = false) -> void:
	_red = red


func _ready() -> void:
	var hull := MeshInstance3D.new()
	hull.mesh = Shipwright.fighting(_red)
	_skin = Shipwright.material_ashore().duplicate() as ShaderMaterial
	_skin.set_shader_parameter("burnt_at", HEART)
	for i in hull.mesh.get_surface_count():
		hull.set_surface_override_material(i, _skin)
	add_child(hull)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	for shape in solids():
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	add_child(body)


## What she is to a body: the deck to stand on with the hull under it, the
## bows and the stern, the rail about it and the breastwork forward.
static func solids() -> Array[Shape3D]:
	var out: Array[Shape3D] = []
	var prism := func(from: float, to: float, low: float, high: Callable, steps: int, outer: bool) -> void:
		var pts := PackedVector3Array()
		for i in steps + 1:
			var z := lerpf(from, to, float(i) / steps)
			var half := Shipwright.deck_half(z) if not outer else Ship._half_beam(z / Ship.LENGTH + 0.5) + 0.05
			for side: float in [-1.0, 1.0]:
				pts.append(Vector3(half * side, low, z))
				pts.append(Vector3(half * side, high.call(z), z))
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		out.append(shape)
	var deck := func(_z: float) -> float: return DECK_Y
	prism.call(Shipwright.DECK_FORE, Shipwright.DECK_AFT + 0.3, 0.0, deck, 10, false)
	# The bows: higher than she is, so that no one goes down into her.
	prism.call(-Ship.LENGTH * 0.5, Shipwright.DECK_FORE, 0.0, func(_z: float) -> float: return DECK_Y + 2.6, 8, true)
	prism.call(Shipwright.DECK_AFT + 0.3, Ship.LENGTH * 0.5, 0.0, func(z: float) -> float: return Ship._sheer(z / Ship.LENGTH + 0.5) + Shipwright.LIFT + 0.3, 5, true)
	for side: float in [-1.0, 1.0]:
		# The rail about the stern, in short lengths that follow it.
		for i in 3:
			var a := lerpf(Shipwright.RAIL_FROM, Shipwright.DECK_AFT + 0.3, i / 3.0)
			var b := lerpf(Shipwright.RAIL_FROM, Shipwright.DECK_AFT + 0.3, (i + 1) / 3.0)
			var pts := PackedVector3Array()
			for z: float in [a, b]:
				for off: float in [-0.07, 0.06]:
					for y: float in [DECK_Y - 0.05, DECK_Y + RAIL]:
						pts.append(Vector3(side * (Shipwright.deck_half(z) + off), y, z))
			var rail := ConvexPolygonShape3D.new()
			rail.points = pts
			out.append(rail)
	return out


## Where the rope to climb aboard by goes over her side, at the deck's edge
## (in the world): [param side] is 1 or -1, along her own X.
func rope(side: float) -> Vector3:
	return to_global(Vector3(side * (Shipwright.deck_half(Shipwright.ROPE_AT) + 0.1), DECK_Y, Shipwright.ROPE_AT))


## Fire takes hold, or more of it: [param more] of what she can bear.
func kindle(more: float) -> void:
	heat = clampf(heat + more, 0.0, 1.0)


## Water on it: [param less] of what she can bear put out.
func douse(less: float) -> void:
	if not lost:
		heat = maxf(heat - less, 0.0)


## She burns from end to end, past saving; [param takes] seconds till all of
## her deck is in it.
func blaze(takes: float = 6.0) -> void:
	heat = 1.0
	lost = true
	create_tween().tween_property(self, "_blaze", 1.0, takes)
	for z: float in [6.4, 4.0, 1.6, -0.8]:
		var f := Fire.new(0.8, z == 4.0 and not Game.lite, false)
		add_child(f)
		f.position = Vector3(0.0, DECK_Y + 0.4, z)
		f.spread(1.4, 0.4, 2.4)
		f.burn(0.0)
		create_tween().tween_method(f.burn, 0.0, 1.0, takes * 0.7).set_delay(takes * (6.4 - z) / 10.0)


## The place in the world where the fire burns.
func seat() -> Vector3:
	return to_global(SEATS[0][0])


func _process(delta: float) -> void:
	if heat <= 0.0 and _charred <= 0.0:
		return
	while _fires.size() < SEATS.size() and heat > float(SEATS[_fires.size()][3]):
		_fires.append(_seat(_fires.size()))
	for i in _fires.size():
		var from := float(SEATS[i][3])
		_fires[i].burn(smoothstep(from, from + 0.3, heat) * 0.75 + (0.25 if heat > from + 0.02 else 0.0))
	# What is charred stays so.
	_charred = maxf(_charred, heat * 2.3 + _blaze * 11.0)
	_skin.set_shader_parameter("burnt", _charred)
	_skin.set_shader_parameter("glow", smoothstep(0.0, 0.4, heat) * 2.6)
	_roar -= delta
	if heat > 0.05 and _roar <= 0.0:
		_roar = 2.6
		Sfx.play_at(&"fire", seat(), -14.0 + 12.0 * heat)
	if heat >= 1.0 and not lost:
		lost = true
		burnt_out.emit()


func _seat(i: int) -> Fire:
	var seat_of: Array = SEATS[i]
	var smokes := i == 0 or (i == 3 and not Game.lite)
	var f := Fire.new(seat_of[1], smokes, false)
	add_child(f)
	f.position = seat_of[0]
	var box: Vector2 = seat_of[2]
	f.spread(box.x, box.y, 1.4)
	f.burn(0.0)
	return f
