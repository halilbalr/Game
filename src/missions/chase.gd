class_name Chase
extends RefCounted
## The run of Achilles after Hector round the walls of Troy (Iliad 22.136-207),
## as rules apart from the figures that run it: how fast the hunted man goes
## for the ground there is between them, and who has the better of it when he
## makes for the gate. "As often as he set himself to rush toward the gates,
## under the well-built towers, so often Achilles headed him off first and
## turned him back to the plain, and himself sped on by the city's walls."

## The way it goes: each leg is {"to": Vector3, "dash": bool, "line": String}.
var legs: Array[Dictionary] = []
## Which leg he is on; legs.size() when he has stopped.
var leg: int = 0
var gate: Vector3
## The numbers ("chase" in a mission's tuning; see [method pace] and [method verdict]).
var cfg: Dictionary = {}


func _init(at_gate: Vector3, numbers: Dictionary) -> void:
	gate = at_gate
	cfg = numbers


func add_leg(to: Vector3, line: String = "", dash: bool = false) -> void:
	legs.append({"to": to, "dash": dash, "line": line})


func is_over() -> bool:
	return leg >= legs.size()


func dashing() -> bool:
	return not is_over() and bool(legs[leg]["dash"])


## How fast he runs (m/s) with [param gap] metres between them, on the plain:
## with the hunter on his heels he finds more, and with nobody near he spares
## his breath; so neither the one can catch him nor the other get away.
## [param cfg] has "speed" (his own pace), "near" and "far" (m), and what he
## finds or spares there ("press" and "ease", shares of the pace).
static func pace(gap: float, numbers: Dictionary) -> float:
	var speed := float(numbers.get("speed", 6.6))
	var near := float(numbers.get("near", 9.0))
	var far := float(numbers.get("far", 16.0))
	var k := clampf(inverse_lerp(near, far, gap), 0.0, 1.0)
	var out := speed * lerpf(float(numbers.get("press", 1.18)), float(numbers.get("ease", 0.8)), k)
	# Out of sight behind him he stops and looks back.
	return out * clampf(1.0 - (gap - far * 2.0) / far, 0.35, 1.0)


## How it stands as he makes for the gate: &"in" when he has reached it,
## &"turned" when the hunter is nearer to it than he is by "head" metres (or
## has come within "catch" metres of him) and near enough for him to see it,
## &"" while it is still to be run.
static func verdict(him: Vector3, hunter: Vector3, at_gate: Vector3, numbers: Dictionary) -> StringName:
	var his := Vector2(him.x - at_gate.x, him.z - at_gate.z).length()
	var mine := Vector2(hunter.x - at_gate.x, hunter.z - at_gate.z).length()
	var apart := Vector2(him.x - hunter.x, him.z - hunter.z).length()
	if his < float(numbers.get("in", 5.0)):
		return &"in"
	if apart < float(numbers.get("catch", 4.0)):
		return &"turned"
	if mine < his - float(numbers.get("head", 1.5)) and apart < float(numbers.get("seen", 26.0)):
		return &"turned"
	return &""


## Moves the run on for a step: [param him] and [param hunter] are where they
## are. Returns what has happened: &"leg" (he has come to the end of one and
## taken the next), &"turned", &"in", &"over", or &"".
func step(him: Vector3, hunter: Vector3) -> StringName:
	if is_over():
		return &"over"
	if dashing():
		var v := verdict(him, hunter, gate, cfg)
		if v == &"turned":
			# He gives up the gate altogether, not one leg of the way to it.
			while dashing():
				leg += 1
			return &"over" if is_over() else &"turned"
		if v == &"in":
			return &"in"
	var to: Vector3 = legs[leg]["to"]
	if dashing() and to.distance_to(gate) < 0.1:
		# (He is not at the gate till he is in it: see [method verdict].)
		return &""
	if Vector2(him.x - to.x, him.z - to.z).length() < float(cfg.get("round", 5.0)):
		leg += 1
		return &"over" if is_over() else &"leg"
	return &""


## Where he is running to now, and how fast.
func heading() -> Vector3:
	return legs[mini(leg, legs.size() - 1)]["to"]


func speed(him: Vector3, hunter: Vector3) -> float:
	if dashing():
		return float(cfg.get("dash_speed", 6.5))
	return pace(Vector2(him.x - hunter.x, him.z - hunter.z).length(), cfg)
