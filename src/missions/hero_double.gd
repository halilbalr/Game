class_name HeroDouble
extends Node3D
## The hero as others see him: a figure in his outfit, with his weapon and
## shield, who stands where the player stands while the story's camera is
## out, speaks his lines and hears those of others. Through the player's own
## eyes he is never drawn. Kept by [Mission]; one figure, built behind the
## loading screen.

var figure: Humanoid
var player: Player
## What he does when he stands (a stance of [Humanoid]); a mission sets it
## for a hero who is not on his feet.
var stance: StringName = &"idle"
## False while a mission films someone else in his part (the duel's Menelaus).
var enabled: bool = true
## How fast he goes when he is led through a picture (see
## [method Mission.walk_hero]), in m/s.
var pace: float = 0.0
## True while he has laid his weapon and shield down: his arms are free.
var empty_handed: bool = false
var _weapon: String = "-"


## Builds the figure of [param role_id] (a role of characters.json) for
## [param p].
func setup(p: Player, role_id: String) -> void:
	player = p
	var role: Dictionary = Data.characters["roles"].get(role_id, {})
	dress(str(role.get("outfit", role_id)), float(role.get("scale", 1.0)))


## Puts him in [param outfit] (Achilles out of his armour, at night in his hut).
func dress(outfit: String, size: float = 1.0) -> void:
	if figure != null:
		figure.queue_free()
	_weapon = "-"
	figure = Humanoid.new()
	figure.scale = Vector3.ONE * size
	add_child(figure)
	figure.setup(outfit, Data.characters["outfits"].get(outfit, {}), 0, "")
	figure.watching = false
	figure.at_ease = true
	visible = false
	figure.set_process(false)


## True when he can be filmed: the mission lets him, and he is alive, not
## aboard (there the helm's own view has him), and not at some work of his
## hands that only his own eyes see.
func ready_to_film() -> bool:
	return enabled and is_instance_valid(player) and player.is_alive() and not player.riding and player.action == &""


## Stands him where the player stands, in the pose he will be filmed in, so
## that a camera can be set by where his head is.
func stand() -> void:
	global_position = player.global_position
	rotation.y = player.rotation.y
	figure.stance = stance
	figure.speed = maxf(player.move_speed(), pace)
	var held := player.current_weapon()
	if held == "bow" or empty_handed:
		held = ""
	if held != _weapon:
		_weapon = held
		figure.set_weapon(held)
		# Both hands on a long pike: his shield hangs at his back.
		figure.slung = held.begins_with("pike")
	figure.carry_shield(not empty_handed)


## Shows him while the story's camera is out, and hides him from the
## player's own eyes.
func place() -> void:
	var cam := get_viewport().get_camera_3d()
	var show := ready_to_film() and cam != null and cam != player.camera
	if show:
		stand()
		# The camera coming down into his eyes, or drawing out of them.
		show = cam.global_position.distance_to(global_position + Vector3(0, 1.6, 0) * figure.scale.y) > 0.75
	if show != visible:
		visible = show
		figure.set_process(show)


func _process(_delta: float) -> void:
	place()
