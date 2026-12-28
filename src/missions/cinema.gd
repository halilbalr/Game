class_name Cinema
extends Node
## Film framing for the story. Letterbox bars close in for a scene and open
## again after it; a light grade of vignette and grain lies over everything;
## and a camera of its own flies the shots a scene calls for (a crane down
## from the sky into the hero's eyes, the giant seen from the floor of his
## cave), cutting back to the player's view when the shot is done or skipped.
## Dialogue is cut into pictures ([Coverage]) that follow whoever they show;
## where the renderer can, the lens holds one distance sharp and pulls its
## focus from the shoulder in front to the face beyond.
##
## [codeblock]
## cinema.bars(true)
## await cinema.shot(Vector3(0, 40, 80), Vector3.ZERO, Vector3(0, 2, 10), Vector3.ZERO, 6.0)
## cinema.bars(false)
## [/codeblock]

signal shot_done

## Width to height of the picture between the bars.
const SCOPE := 2.39
## Seconds for a dialogue close-up to cover most (63 %) of its drift in.
const CLOSE_UP_DRIFT := 4.0

var camera: Camera3D
var _layer: CanvasLayer
var _top: ColorRect
var _bottom: ColorRect
var _film: ColorRect
var _film_mat: ShaderMaterial
var _bars: float = 0.0
var _bars_to: float = 0.0
var _shot: Dictionary = {}
## True while the shot rolling is a close-up the dialogue put up by itself
## (see Mission.say), which a scripted shot or the next speaker replaces.
var auto: bool = false
var _prev: Camera3D
var _t: float = 0.0
## The pictures still to come in a cut sequence (see [method sequence]).
var _queue: Array = []
## Where the figures a picture follows stood as it began, and how far they
## have come since, smoothed (a man's sway does not shake the camera).
var _drift_cam := Vector3.ZERO
var _drift_look := Vector3.ZERO
var _looking_at := Vector3.ZERO
## The lens (null where depth of field is not drawn), the distance it holds
## sharp now, and the one it is being turned to.
var _lens: CameraAttributesPractical = null
var _focus: float = 0.0
var _focus_to: float = 0.0
## The viewport's own edge smoothing, put back when the lens comes off.
var _edges: Array = []
## Black over the picture, for the blink of a cut into or out of a scene.
var _black: ColorRect
var _black_k: float = 0.0
var _black_for: float = 0.3
## A soft lamp carried beside the lens for close-ups, as a film crew lights
## a face: it lifts the shadow side without casting shadows of its own.
var _face_light: OmniLight3D
## How strong that lamp is: little by day, more by night (see
## [method Mission._frame_speaker]).
var lamp: float = 0.3:
	set(to):
		lamp = to
		if _face_light != null:
			_face_light.light_energy = to
## How far along the way to whoever stands before the face the lamp may hang.
const LAMP_SHARE := 0.45
## Frames left of lighting the hero's view with the face lamp at the start,
## under the black of the opening fade: the browser renderer builds its
## shaders for a lamp the first time one lights a thing, and that stall
## belongs behind the loading, not on the first close-up.
var _warm_frames: int = 4
## Returns the camera the player sees through now ([method Mission.view_camera]):
## the screen goes to it when a film ends. Not simply back to the one it was
## taken from: while the film ran he may have left the helm for the shore, or
## been flung in the sea, and that one stands out there still.
var view: Callable
## Returns how high the ground is at (x, z) ([method Mission.lens_floor]). A
## picture is planned from where people stand, and a slope beside them can be
## higher than the lens: it is kept over it, or the grass is seen from its roots.
var ground: Callable


func _ready() -> void:
	_layer = CanvasLayer.new()
	# Over the world and the water on the lens, under the subtitles and HUD.
	_layer.layer = 6
	add_child(_layer)
	_film = ColorRect.new()
	_film.set_anchors_preset(Control.PRESET_FULL_RECT)
	_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film_mat = ShaderMaterial.new()
	_film_mat.shader = load("res://assets/shaders/film.gdshader")
	_film_mat.set_shader_parameter("grain", 0.02 if Game.mobile else 0.035)
	_film.material = _film_mat
	_layer.add_child(_film)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(bar)
		if i == 0:
			_top = bar
		else:
			_bottom = bar
	_black = ColorRect.new()
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.color = Color(0, 0, 0, 0)
	_layer.add_child(_black)
	camera = Camera3D.new()
	camera.far = 9000.0
	if not Game.lite and RenderingServer.get_current_rendering_method() != "gl_compatibility":
		_lens = CameraAttributesPractical.new()
		_lens.dof_blur_amount = float(Data.tune("cinema.blur", 0.07))
		camera.attributes = _lens
		RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH if int(Game.settings["quality"]) >= 2
			else RenderingServer.DOF_BLUR_QUALITY_MEDIUM, false)
	add_child(camera)
	_face_light = OmniLight3D.new()
	_face_light.position = Vector3(0.45, 0.3, 0.1)
	_face_light.omni_range = 2.6
	_face_light.omni_attenuation = 1.4
	_face_light.light_energy = lamp
	_face_light.light_color = Color(1.0, 0.9, 0.78)
	_face_light.light_specular = 0.2
	_face_light.shadow_enabled = false
	_face_light.visible = false
	camera.add_child(_face_light)


## Closes the bars in for a scene (true) or opens them out (false).
func bars(on: bool) -> void:
	_bars_to = 1.0 if on else 0.0


## How high the lower bar of the letterbox stands now (in the interface's
## own pixels); 0 when it is away.
func bar_height() -> float:
	return _bottom.size.y if _bars > 0.99 else 0.0


## True as soon as the bars begin to close, and till they are gone.
func barred() -> bool:
	return _bars > 0.0


## True while a shot holds the screen.
func is_rolling() -> bool:
	return not _shot.is_empty()


## Flies the cinema camera from [param from] (looking at [param look_from])
## to [param to] (looking at [param look_to]) over [param seconds], easing in
## and out, with the faint drift of a hand-held camera. Points are in
## [param frame]'s space when one is given (a moving ship), else the world's.
## Resolves when the shot ends or is cut.
func shot(from: Vector3, look_from: Vector3, to: Vector3, look_to: Vector3, seconds: float, fov: float = 45.0,
		frame: Node3D = null, fov_to: float = -1.0, is_auto: bool = false) -> void:
	_queue = []
	_start({"from": from, "to": to, "look_from": look_from, "look_to": look_to, "seconds": seconds,
		"fov": fov, "fov_to": fov if fov_to <= 0.0 else fov_to, "frame": frame}, is_auto)
	await shot_done


## Rolls [param pictures] one after another, cutting between them, and holds
## the last until the next speaker or the scene's end. Each is a shot of
## [method Coverage.frame] with "seconds", and may name the figure its look
## follows ("follow"), the one the camera goes with ("carry"; "tight" when it
## must not lag, for an arrow in flight), one whose ship or raft the camera
## stands on ("aboard", where it goes with nobody), and a "pivot" to swing round.
func sequence(pictures: Array) -> void:
	if pictures.is_empty():
		return
	# They are all planned from where people stand now: whoever is under way
	# (on a ship, or walking) takes the pictures yet to come along with him.
	for picture: Dictionary in pictures:
		_stand_from(picture)
	_queue = pictures.slice(1)
	_start(pictures[0], true)


## Notes in [param picture] where those it goes with stand now.
static func _stand_from(picture: Dictionary) -> void:
	for who: String in ["carry", "follow", "aboard"]:
		var node: Variant = picture.get(who)
		picture[who + "_at"] = (node as Node3D).global_position if is_instance_valid(node) else Vector3.ZERO
		if is_instance_valid(node) and not picture.has("deck"):
			var deck := _deck_under(node)
			if deck != null:
				picture["deck"] = deck
				picture["deck_from"] = deck.global_transform


## The deck (group "deck") [param node] is aboard of, or null.
static func _deck_under(node: Node) -> Node3D:
	var up := node.get_parent()
	while up != null and not up.is_in_group(&"deck"):
		up = up.get_parent()
	return up as Node3D


## How the deck this picture was planned on has moved since: the camera stands
## on it with those it films, and goes up and down on the swell as they do.
func _heave() -> Transform3D:
	var deck: Variant = _shot.get("deck")
	if deck == null or not is_instance_valid(deck):
		return Transform3D.IDENTITY
	return (deck as Node3D).global_transform * (_shot["deck_from"] as Transform3D).affine_inverse()


func _start(picture: Dictionary, is_auto: bool) -> void:
	if _shot.is_empty():
		_prev = get_viewport().get_camera_3d()
	auto = is_auto
	_face_light.visible = is_auto
	_shot = picture.duplicate()
	_shot["t"] = 0.0
	_shot["dur"] = maxf(float(picture["seconds"]), 0.1)
	if not _shot.has("fov_to"):
		_shot["fov_to"] = _shot["fov"]
	if not _shot.has("frame"):
		_shot["frame"] = null
	if not _shot.has("carry_at"):
		_stand_from(_shot)
	_unhand(_shot.get("bare"))
	_drift_cam = _come("carry")
	_drift_look = _come("follow")
	_focus_to = float(_shot.get("focus", 0.0))
	_focus = float(_shot.get("near", 0.0))
	if _focus <= 0.0:
		_focus = _focus_to
	_place(0.0)
	_clear_shafts()
	_clear_passers()
	_turn_lens(0.0)
	camera.make_current()


## How much of a deck's roll and pitch is seen in a picture taken on it.
const ROLL_SHARE := 0.4
## How far (m) the camera keeps over the sea.
const OVER_WATER := 0.34
## And over the ground.
const OVER_GROUND := 0.18
## Deeper under it than this (m) a picture is of a place of its own: the hollow
## of the horse is built far below the plain.
const OWN_PLACE := 3.0

## Whose spear is left out of the picture now (see [method
## Humanoid.show_in_hand]).
var _bare: Humanoid


func _unhand(who: Humanoid) -> void:
	if _bare != null and is_instance_valid(_bare):
		_bare.show_in_hand(true)
	_bare = who
	if who != null:
		who.show_in_hand(false)


## How near the lens (m) a spear stuck in the ground is left out of the picture,
## and how much of its length lies either side of its middle (m).
const TOO_NEAR := 1.4
const SHAFT_HALF := 1.2
var _left_out: Array[Node3D] = []


## Leaves out of the picture any spear or arrow stuck or lying so near the
## lens that it would stand across it like a beam, and puts back those the
## camera has left.
func _clear_shafts() -> void:
	var seen: Array[Node3D] = []
	if is_rolling():
		for n: Node3D in get_tree().get_nodes_in_group(&"shafts"):
			var along := n.global_basis.z.normalized() * SHAFT_HALF
			var at := Geometry3D.get_closest_point_to_segment(camera.global_position, n.global_position - along, n.global_position + along)
			if at.distance_to(camera.global_position) < TOO_NEAR and (n.visible or n in _left_out):
				n.visible = false
				seen.append(n)
	for n in _left_out:
		if is_instance_valid(n) and n not in seen:
			n.visible = true
	_left_out = seen
	_thin_batches()


## Of the spears drawn many at a time (see [method Clutter.spent_arms]), those
## left out now: [their batch, which of them, where it stands].
var _shrunk: Array = []


## Which of [param batch] are left out of the picture now.
func left_out_of(batch: MultiMeshInstance3D) -> Array:
	return _shrunk.filter(func(gone: Array) -> bool: return gone[0] == batch).map(func(gone: Array) -> int: return gone[1])


## Does for the spears drawn many at a time what [method _clear_shafts] does
## for those that are nodes: one too near the lens is drawn at no size at all.
func _thin_batches() -> void:
	for gone: Array in _shrunk:
		if is_instance_valid(gone[0]):
			(gone[0] as MultiMeshInstance3D).multimesh.set_instance_transform(gone[1], gone[2])
	_shrunk.clear()
	if not is_rolling():
		return
	for batch: MultiMeshInstance3D in get_tree().get_nodes_in_group(&"shaft_batches"):
		var eye := batch.to_local(camera.global_position)
		if not batch.get_aabb().grow(TOO_NEAR).has_point(eye):
			continue
		var stands: Array[Transform3D] = batch.get_meta(&"stands")
		for i in stands.size():
			var at := stands[i]
			var on := Geometry3D.get_closest_point_to_segment(eye, at.origin, at * Vector3(0.0, SHAFT_HALF, 0.0))
			if on.distance_to(eye) < TOO_NEAR:
				_shrunk.append([batch, i, at])
				batch.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), at.origin))


## A blink of black, clearing over [param seconds]: the cut from the
## player's eyes to the film and back again.
func blink(seconds: float = 0.35) -> void:
	_black_k = 1.0
	_black_for = maxf(seconds, 0.01)
	_black.color.a = 1.0


## Turns the lens toward the distance it is to hold sharp.
func _turn_lens(delta: float) -> void:
	if _lens == null:
		return
	var sharp := _focus_to > 0.0
	_smooth_edges(sharp)
	_lens.dof_blur_far_enabled = sharp
	_lens.dof_blur_near_enabled = sharp and float(_shot.get("near", 0.0)) > 0.0
	if not sharp:
		return
	# Pulled a moment after the cut, as a focus puller does.
	if float(_shot["t"]) > 0.25:
		_focus = lerpf(_focus, _focus_to, 1.0 - exp(-5.0 * delta))
	_lens.dof_blur_far_distance = _focus * 1.18 + 0.25
	_lens.dof_blur_far_transition = _focus * 1.1 + 0.6
	_lens.dof_blur_near_distance = _focus * 0.72
	_lens.dof_blur_near_transition = _focus * 0.3


## With multisampling on, the renderer blurs by a depth it has not yet
## resolved and the whole picture goes soft, faces and all (seen in 4.6): while
## a lens is on, edges are smoothed after the fact instead.
func _smooth_edges(filming: bool) -> void:
	var vp := get_viewport()
	if filming and vp.msaa_3d != Viewport.MSAA_DISABLED:
		_edges = [vp.msaa_3d, vp.screen_space_aa]
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	elif not filming and not _edges.is_empty():
		vp.msaa_3d = _edges[0]
		vp.screen_space_aa = _edges[1]
		_edges = []


## Nearer the lens than this (m) a man who has no part in the picture is left
## out of it, and so is one within [constant PASSER_WIDE] m of the line to what
## it looks at, on the first [constant PASSER_SHARE] of the way there.
const PASSER_NEAR := 1.7
const PASSER_WIDE := 0.75
const PASSER_SHARE := 0.75
## Beyond this (m) a picture is a view, and the men in it are what it shows.
const VIEW := 9.0
## Everyone who fights in this mission, or null.
var battle: Battlefield
var _passers: Array[Soldier] = []


## True when a man at [param feet] stands before the lens at [param eye] as it
## looks at [param look].
static func passes(eye: Vector3, look: Vector3, feet: Vector3) -> bool:
	if feet.y > eye.y + 0.2 or feet.y + 2.1 < minf(eye.y, look.y):
		return false
	var line := Vector2(look.x - eye.x, look.z - eye.z)
	var off := Vector2(feet.x - eye.x, feet.z - eye.z)
	if off.length() < PASSER_NEAR and off.dot(line) > -0.3 * line.length():
		return true
	var far := line.length()
	if far < 0.5 or far > VIEW:
		return false
	var along := off.dot(line) / far
	return along > 0.0 and along < far * PASSER_SHARE and absf(off.cross(line)) / far < PASSER_WIDE


## Leaves out of the picture the nameless men of the crowd who stand or walk
## before the lens, and puts back those the camera has left.
func _clear_passers() -> void:
	var seen: Array[Soldier] = []
	if is_rolling() and battle != null:
		var cast: Array = [_shot.get("follow"), _shot.get("carry"), _shot.get("lit"), _shot.get("bare")]
		cast.append_array(_shot.get("with", []))
		for man in battle.soldiers:
			if not is_instance_valid(man) or not man.is_alive() or bool(man.role.get("known", false)) or man.figure.has_name() or man in cast or man.figure in cast:
				continue
			if (man.visible or man in _passers) and passes(camera.global_position, _looking_at, man.global_position):
				man.visible = false
				man.figure.passed_over = true
				seen.append(man)
	for man in _passers:
		if is_instance_valid(man) and man not in seen:
			man.visible = true
			man.figure.passed_over = false
	_passers = seen


func _exit_tree() -> void:
	_smooth_edges(false)


## How far [param who] has come since the picture began.
func _come(who: String) -> Vector3:
	var node: Variant = _shot.get(who)
	if node == null or not is_instance_valid(node):
		return Vector3.ZERO
	return (node as Node3D).global_position - _heave() * (_shot[who + "_at"] as Vector3)


## Ends the shot in progress and gives the screen back to the player's eye.
func cut() -> void:
	if _shot.is_empty():
		return
	_shot = {}
	_queue = []
	_unhand(null)
	_clear_shafts()
	_clear_passers()
	auto = false
	_face_light.visible = false
	_smooth_edges(false)
	_go_home()
	shot_done.emit()


## Gives the screen to the camera the player sees through now.
func _go_home() -> void:
	var eye: Variant = view.call() if view.is_valid() else _prev
	if is_instance_valid(eye) and eye.is_inside_tree() and not eye.is_queued_for_deletion():
		eye.make_current()


func _place(k: float) -> void:
	var e := k * k * (3.0 - 2.0 * k)
	if auto:
		# A close-up drifts in without ever stopping: however many lines the
		# speaker says, the camera keeps one unbroken, slowing movement.
		e = 1.0 - exp(-float(_shot["t"]) / CLOSE_UP_DRIFT)
	var frame: Node3D = _shot["frame"]
	var heave := _heave()
	var xf := frame.global_transform if frame != null and is_instance_valid(frame) else heave
	var pos := xf * (_shot["from"] as Vector3).lerp(_shot["to"], e) + _drift_cam
	if _shot.has("pivot"):
		# Swung round him rather than past him.
		var hub: Vector3 = _shot["pivot"]
		pos = xf * (hub + ((_shot["from"] as Vector3) - hub).slerp((_shot["to"] as Vector3) - hub, e)) + _drift_cam
	var look := xf * (_shot["look_from"] as Vector3).lerp(_shot["look_to"], e) + _drift_look
	# A hand on the camera: never quite still.
	var hand := 0.35 if auto else 1.0
	pos += Vector3(sin(_t * 0.9) * 0.05, sin(_t * 1.3 + 1.0) * 0.04, cos(_t * 0.7) * 0.05) * hand
	if is_instance_valid(SeaWorld.here) and SeaWorld.here.sea != null:
		# Never from under the sea, where there is no more to see than a void:
		# a swell that comes up under the lens lifts it.
		pos.y = maxf(pos.y, SeaWorld.here.sea.height(pos.x, pos.z) + OVER_WATER)
	if ground.is_valid():
		var least := float(ground.call(pos.x, pos.z)) + OVER_GROUND
		if pos.y < least and pos.y > least - OWN_PLACE:
			pos.y = least
	camera.global_position = pos
	_looking_at = look
	if not pos.is_equal_approx(look):
		# (On a deck that rolls the picture leans a little with it.)
		var up := Vector3.UP.lerp(heave.basis.y, ROLL_SHARE).normalized()
		if absf((look - pos).normalized().dot(up)) > 0.98:
			up = Vector3.FORWARD
		camera.look_at(look, up)
	camera.fov = lerpf(_shot["fov"], _shot["fov_to"], e)
	if auto or _shot.has("lit"):
		_light_face()


## Carries the lamp of the close-ups into the scripted shot now running, for
## the face of [param who].
func light(who: Humanoid) -> void:
	if _shot.is_empty() or who == null:
		return
	_shot["lit"] = who
	_face_light.visible = true


## Holds the lamp an arm's length before the face in the picture, up and to
## the side of the lens, however far off the camera stands.
func _light_face() -> void:
	var who: Variant = _shot.get("lit", _shot.get("follow"))
	if not (is_instance_valid(who) and who is Humanoid):
		return
	var face := (who as Humanoid).head_position()
	var size := maxf((who as Humanoid).global_basis.get_scale().x, 0.5)
	var to_lens := (camera.global_position - face).normalized()
	# Nearer, and turned down to match, when somebody stands close before him:
	# else it hangs behind that one's head and burns out the back of his neck.
	var near := 1.0
	var by: Variant = _shot.get("carry")
	if is_instance_valid(by) and by is Humanoid and by != who:
		near = clampf((by as Humanoid).head_position().distance_to(face) * LAMP_SHARE / (0.95 * size), 0.3, 1.0)
	_face_light.global_position = face + (to_lens * 0.95 + camera.global_basis.x * 0.5 + Vector3.UP * 0.35) * size * near
	_face_light.omni_range = 2.6 * size
	# (A giant's hangs so much farther off: as bright on his face all the same.)
	_face_light.light_energy = lamp * near * near * pow(size, _face_light.omni_attenuation)


func _process(delta: float) -> void:
	_t += delta
	_bars = move_toward(_bars, _bars_to, delta * 0.9)
	var size := get_viewport().get_visible_rect().size
	var eased := _bars * _bars * (3.0 - 2.0 * _bars)
	# Bars to the scope shape; a screen that is already that wide still gets a sliver.
	var h := maxf((size.y - size.x / SCOPE) * 0.5, size.y * 0.04) * eased
	_top.position = Vector2.ZERO
	_top.size = Vector2(size.x, h)
	_bottom.position = Vector2(0.0, size.y - h)
	_bottom.size = Vector2(size.x, h)
	_film_mat.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	if _black_k > 0.0:
		_black_k = maxf(_black_k - delta / _black_for, 0.0)
		_black.color.a = _black_k * _black_k
	if _warm_frames > 0 and _shot.is_empty():
		_warm_frames -= 1
		var eye := get_viewport().get_camera_3d()
		if eye != null and eye != camera:
			camera.global_transform = eye.global_transform
		_face_light.visible = _warm_frames > 0
	if _shot.is_empty() and get_viewport().get_camera_3d() == camera:
		_go_home()
	if not _shot.is_empty():
		_shot["t"] = float(_shot["t"]) + delta
		var k := clampf(float(_shot["t"]) / float(_shot["dur"]), 0.0, 1.0)
		if k >= 1.0 and not _queue.is_empty():
			_start(_queue.pop_front(), auto)
			return
		var give := 1.0 if _shot.has("tight") else 1.0 - exp(-4.0 * delta)
		_drift_cam = _drift_cam.lerp(_come("carry"), give)
		_drift_look = _drift_look.lerp(_come("follow"), give)
		_place(k)
		_clear_shafts()
		_clear_passers()
		_turn_lens(delta)
		# A close-up holds on its last frame until the next speaker or the
		# scene's end; a scripted shot hands back the view when it is done.
		if k >= 1.0 and not auto:
			cut()
