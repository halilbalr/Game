class_name HelmView
extends Node3D
## Odysseus seen at his post on the ship. While he stands at the helm or is
## bound to the mast, a camera of its own follows over his shoulder along
## where the player looks, and his whole body is drawn there: both hands on
## the tiller's grips, walking the bar as it swings, or lashed to the mast
## and straining at the ropes against the Sirens' song. [b]View[/b] (V, or
## the VIEW button on a touch screen) goes back to his own eyes and out
## again; the choice holds for the rest of the voyage.
##
## [codeblock]
## var view := HelmView.new()
## mission.add_child(view)
## view.setup(player, ship)      # then each frame it follows player.action
## [/codeblock]

## Over-the-shoulder offset from the head, in the player's look frame:
## right, up and back (m), at the helm and at the mast. At the helm it rides
## high, over the stern's rise; behind the mast he is bound to, it stands
## well to one side so the mast does not hide him.
const SHOULDER_HELM := Vector3(0.6, 1.15, 2.5)
const SHOULDER_MAST := Vector3(1.05, 0.55, 2.7)
## How quickly the camera catches up with where it should be (1/s).
const FOLLOW := 9.0
## How far along his look the camera aims (m) unless told otherwise (see
## [member focus]): what he looks at that far off is in the middle of the
## screen.
const FOCUS := 30.0
## At the helm he stands this far behind and to the left of the middle of
## the two grips (m, in the hull's frame), and walks the bar this much of
## the way as it swings.
const STAND_BACK := 0.5
const STAND_LEFT := 0.24
## The middle of the bar from the grips, which lie along its under side for
## the hands he sees himself by (m).
const BAR := Vector3(0.0, 0.032, 0.0)
const WALK := 0.7
## How far he turns from the tiller to call to someone astern (radians).
const TURNS := 0.95

## True while the view is behind him rather than his own eyes. Shared by
## every voyage of the session.
static var third: bool = true

## How far along his look the camera aims (m). Seen from over his shoulder,
## a thing on his line of sight much farther off than this shows off the
## middle of the screen, the more so the narrower the view: a mission that
## draws his eyes to something far away sets its distance here, as the
## Sirens' song does (src/missions/mission_sirens.gd).
var focus: float = FOCUS
## Someone ashore or on another ship he calls to (a Vector3), or null: he turns
## to them with one hand on the tiller.
var calls_to: Variant = null
var figure: Humanoid
var camera: Camera3D
var _player: Player
var _ship: Ship
var _kind: StringName = &""
var _was_combat: bool = true
## Where the camera is, in the hull's frame.
var _cam_at := Vector3.INF
var _rest_grips := Vector3.ZERO


func _init() -> void:
	name = "HelmView"
	# After the ship has swung her tiller (process_priority 10).
	process_priority = 20


## Builds Odysseus's body, in [param outfit], and the camera for [param
## player] aboard [param ship].
func setup(player: Player, ship: Ship, outfit: String = "odysseus") -> void:
	_player = player
	_ship = ship
	camera = Camera3D.new()
	camera.name = "HelmCamera"
	camera.far = 9000.0
	camera.fov = float(Game.settings.get("fov", 75.0))
	add_child(camera)
	figure = Humanoid.new()
	figure.name = "Odysseus"
	figure.watching = false
	# (After this view has given his hands their place on the bar: a frame late,
	# they leave it whenever a wave throws her.)
	figure.process_priority = process_priority + 1
	add_child(figure)
	# (His shield hangs with the others: both hands are for the tiller.)
	var dress: Dictionary = (Data.characters.get("outfits", {}).get(outfit, {}) as Dictionary).duplicate()
	dress["shield"] = ["none"]
	figure.setup(outfit, dress, 0, "")
	figure.visible = false
	_rest_grips = _grips_mid(true)
	# In place at once: a shot that ends on this view (the opening crane)
	# reads where its camera is before the first frame.
	_follow(0.0)


## The kind of post the player holds now: &"helm", &"bound" or &"" (none
## this view shows: ashore, or at work with his own hands, as on the wax).
func post() -> StringName:
	if _player == null or not _player.riding or not is_instance_valid(_player):
		return &""
	if _player.action == &"helm" or _player.action == &"bound":
		return _player.action
	return &""


## True while this view, not the player's own eye, holds the screen.
func showing() -> bool:
	return figure != null and figure.visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_view") and post() != &"":
		third = not third
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_follow(delta)


func _follow(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	# (A film shows him at his post whichever way the player looks.)
	var kind := post() if third or _player.staged else &""
	if kind != _kind:
		_switch(kind)
	if _kind == &"":
		return
	var spot := _player.get_parent_node_3d()
	if spot == null:
		return
	# His body where he stands. At the helm it stands back from the bar and
	# follows its swing, so his hands stay on the grips through a hard turn.
	if figure.get_parent() != spot:
		figure.reparent(spot, false)
	figure.rotation = Vector3.ZERO
	if _kind == &"helm":
		# All in the hull's frame, which the helm and the tiller share.
		var grips := _grips_mid(false)
		var shift := (grips - _rest_grips) * WALK
		shift.y = 0.0
		var stand := _rest_grips + Vector3(-STAND_LEFT, 0.0, STAND_BACK) + shift
		figure.position = Vector3(stand.x - spot.position.x, 0.0, stand.z - spot.position.z)
		figure.reach_l = (_ship.tiller.get_node("GripL") as Node3D).to_global(BAR)
		figure.reach_r = (_ship.tiller.get_node("GripR") as Node3D).to_global(BAR)
		figure.drive = _player.action_drive
		if calls_to is Vector3:
			var way := spot.global_basis.inverse() * ((calls_to as Vector3) - figure.global_position)
			figure.rotation.y = clampf(atan2(-way.x, -way.z), -TURNS, TURNS)
			# (The hand on the side he turns to comes free.)
			if figure.rotation.y > 0.3:
				figure.reach_l = null
			elif figure.rotation.y < -0.3:
				figure.reach_r = null
	else:
		figure.position = Vector3.ZERO
		figure.reach_l = null
		figure.reach_r = null
		figure.drive = _player.action_drive
	# The eyes go where the player looks.
	var look := -_player.camera.global_basis.z
	figure.look_point = calls_to if calls_to is Vector3 else figure.head_position() + look * 12.0
	# The camera over his shoulder, along the player's look, kept above
	# the deck and the water.
	var head := figure.head_position()
	var flat := Vector3(look.x, 0.0, look.z)
	flat = flat.normalized() if flat.length() > 0.05 else -_ship.global_basis.z
	var right := flat.cross(Vector3.UP).normalized()
	var off := SHOULDER_HELM if _kind == &"helm" else SHOULDER_MAST
	var want := head + right * off.x + Vector3.UP * off.y - flat * off.z
	# Looking ahead from the helm the camera would stand in the high stern:
	# the boom is shortened to keep it forward of the rise.
	var hull := spot.get_parent_node_3d()
	var at := hull.to_local(want)
	var from := hull.to_local(head)
	var clear := _ship.stern_clear
	if at.z > clear and at.z > from.z + 0.01:
		want = hull.to_global(from + (at - from) * ((clear - from.z) / (at.z - from.z)))
	want.y = maxf(want.y, _ship.global_position.y + 1.6)
	# (In the ship's own frame: she does not sail out from under it.)
	var aboard := hull.to_local(want)
	if _cam_at == Vector3.INF or _cam_at.distance_to(aboard) > 6.0:
		_cam_at = aboard
	else:
		_cam_at = _cam_at.lerp(aboard, 1.0 - exp(-FOLLOW * delta))
	camera.global_position = hull.to_global(_cam_at)
	var aim := head + look * focus + Vector3.UP * 0.4
	if not aim.is_equal_approx(camera.global_position):
		camera.look_at(aim, Vector3.UP)
	if get_viewport().get_camera_3d() == _player.camera:
		camera.make_current()


## Shows his body and this camera at [param kind] of post, or gives the
## screen back to his own eyes (&"").
func _switch(kind: StringName) -> void:
	var was := _kind
	_kind = kind
	figure.stance = &"idle" if kind == &"" else kind
	figure.visible = kind != &""
	_cam_at = Vector3.INF
	if kind != &"" and was == &"":
		# At his post there is nothing to fight: the fighting hand's buttons go.
		_was_combat = _player.combat_enabled
		_player.combat_enabled = false
		if get_viewport().get_camera_3d() == _player.camera:
			camera.make_current()
	elif kind == &"" and was != &"":
		_player.combat_enabled = _was_combat
		if get_viewport().get_camera_3d() == camera:
			_player.camera.make_current()


## The middle of the tiller's two grips in the hull's frame; at rest (the
## tiller amidships) or where they are now.
func _grips_mid(at_rest: bool) -> Vector3:
	var tiller := _ship.tiller
	var mid := ((tiller.get_node("GripL") as Node3D).position + (tiller.get_node("GripR") as Node3D).position) * 0.5
	var xf := tiller.transform
	if at_rest:
		xf.basis = Basis(Vector3.UP, Ship.TILLER_YAW)
	return xf * mid
