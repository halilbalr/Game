class_name SeaMission
extends Mission
## Base for the voyage home: builds a [SeaWorld] and Odysseus's [Ship] in
## place of Troy, and adds steps for the sea: board the ship, go ashore,
## sail to a point.

var sea_world: SeaWorld
var ship: Ship
## Water on the eye (spray, splashes).
var lens: LensWater
## Odysseus seen at the helm or the mast, over his shoulder (see [HelmView]).
var helm_view: HelmView


func _init() -> void:
	troy = false
	hero = "odysseus"


## Override: raise the islands of this episode (see SeaWorld.add_island).
func build_islands() -> void:
	pass


## Turns the day to [param hour] (see [Atmosphere]): the light of the world,
## and with it the lamp by the faces that are filmed.
func set_hour(hour: String) -> void:
	preset = hour
	sea_world.set_preset(hour)


## Override: what he sails on, where it is not the ship from Troy.
func build_ship() -> Ship:
	return Ship.new()


func build_stage() -> void:
	sea_world = SeaWorld.new()
	add_child(sea_world)
	sea_world.setup(preset)
	build_islands()
	sea_world.bake_shallows()
	ship = build_ship()
	ship.sea = sea_world.sea
	ship.ground = sea_world.ground_height
	add_child(ship)
	lens = LensWater.new()
	add_child(lens)
	# Spray off the bow reaches the man at the helm or the mast, thinned by the wind.
	ship.sprayed.connect(_on_spray)
	if Game.args.has("splash"):
		# Harness only (--splash=0..1, --splash_at=seconds): water on the lens, for screenshots.
		get_tree().create_timer(float(Game.args.get("splash_at", "0.1"))).timeout.connect(lens.splash.bind(float(Game.args["splash"])))


func ground_y(x: float, z: float) -> float:
	return sea_world.ground_height(x, z)


func _on_spray(strength: float) -> void:
	if player != null and player.riding:
		lens.splash(strength * 0.6)


## A scene is not seen with his wet eyes.
func scene_begin() -> void:
	super()
	lens.dry()


## Aboard, the hero is seen as the helm's own view shows him.
func hero_figure() -> Humanoid:
	if player.riding and helm_view != null and helm_view.showing():
		return helm_view.figure
	return super()


## Puts the player aboard at [param spot] (ship.helm or ship.mast_spot).
## With [param steer] the movement controls row and steer.
func board(spot: Node3D, steer: bool) -> void:
	player.velocity = Vector3.ZERO
	player.riding = true
	player.move_enabled = false
	player.reparent(spot, false)
	player.position = Vector3.ZERO
	player.rotation = Vector3.ZERO
	ship.controlled = steer
	ship.moored = false
	# At the stern his hands are on the tiller; anywhere else they are free.
	player.set_action(&"helm" if spot == ship.helm else &"", ship.tiller)
	if helm_view == null:
		helm_view = HelmView.new()
		add_child(helm_view)
		var role: Dictionary = Data.characters["roles"].get(hero, {})
		helm_view.setup(player, ship, str(role.get("outfit", hero)))


## The camera the player sees the voyage through when no shot is rolling:
## over Odysseus's shoulder at his post, else his own eyes.
func view_camera() -> Camera3D:
	if helm_view != null and helm_view.post() != &"" and HelmView.third:
		return helm_view.camera
	return player.camera


## Sets the player down on land at [param pos], facing [param yaw].
func go_ashore(pos: Vector3, yaw: float) -> void:
	ship.controlled = false
	player.reparent(self, false)
	player.riding = false
	player.move_enabled = true
	player.set_action(&"")
	place_player(pos, yaw)


## Waits until the ship is within [param radius] metres of [param pos].
## Self-playing, the ship is put there.
func sail_to(pos: Vector3, radius: float) -> void:
	_trace("sail to %s within %.0f m" % [str(pos.round()), radius])
	if autoplay:
		await wait(0.1)
		ship.place(pos, yaw_to(ship.global_position, pos))
		await wait(0.1)
		return
	await until(func() -> bool:
		var d := ship.global_position - pos
		return Vector2(d.x, d.z).length() <= radius)
