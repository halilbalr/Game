class_name Interactable
extends Node3D
## Something the player can use by looking at it and pressing Interact.
## Missions connect to [signal used].

signal used(player: Node3D)
## His hands have gone out to it: a deed has begun (see [member action]) that
## will end in [signal used]. Who it is done to may answer it from now.
signal begun(player: Node3D)

## Text shown after the key name, e.g. "Lift the bar".
var prompt: String = "Use"
## Reach in metres.
var radius: float = 2.4
var enabled: bool = true
## Seconds the key must be held; 0 for an instant use.
var hold_seconds: float = 0.0
## How far off the aim point the player may look, in radians.
var aim_cone: float = 0.35
## Height above this node's origin that the player must look at.
var focus_height: float = 1.0
## What the hero's hands do when he uses this: a deed (see [Handwork]), done
## from its beginning to its end at one press, or for as long as Use is held; or
## work that goes on while it is held (see [method Viewmodel.act]).
var action: StringName = &""
## The node the hands work at, where it is not this one: the crest on a man's
## head, a bar on a door. It may turn and move under them.
var hands_at: Node3D
## Whether [param player] has any use for it now, as `func(player) -> bool`;
## unset, always. What he has no use for is not offered to him.
var wanted_by: Callable = Callable()


func _enter_tree() -> void:
	add_to_group(&"interactables")


## Point in the world the player aims at to use this.
func focus_point() -> Vector3:
	return global_position + Vector3(0.0, focus_height, 0.0)


## What the hands go to (see [member hands_at]).
func handhold() -> Node3D:
	return hands_at if is_instance_valid(hands_at) else self


## Called by the player when the use completes.
func interact(player: Node3D) -> void:
	if enabled:
		used.emit(player)
