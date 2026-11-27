class_name Cinema
extends Node
## Film framing for the story. Letterbox bars close in for a scene and open
## again after it; a light grade of vignette and grain lies over everything;
## and a camera of its own flies the shots a scene calls for (a crane down
## from the sky into the hero's eyes, the giant seen from the floor of his
## cave), cutting back to the player's view when the shot is done or skipped.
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
## A soft lamp carried beside the lens for close-ups, as a film crew lights
## a face: it lifts the shadow side without casting shadows of its own.
var _face_light: OmniLight3D
## Frames left of lighting the hero's view with the face lamp at the start,
## under the black of the opening fade: the browser renderer builds its
## shaders for a lamp the first time one lights a thing, and that stall
## belongs behind the loading, not on the first close-up.
var _warm_frames: int = 4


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
	camera = Camera3D.new()
	camera.far = 9000.0
	add_child(camera)
	_face_light = OmniLight3D.new()
	_face_light.position = Vector3(0.45, 0.3, 0.1)
	_face_light.omni_range = 2.4
	_face_light.omni_attenuation = 1.4
	_face_light.light_energy = 0.55
	_face_light.light_color = Color(1.0, 0.9, 0.78)
	_face_light.light_specular = 0.2
	_face_light.shadow_enabled = false
	_face_light.visible = false
	camera.add_child(_face_light)


## Closes the bars in for a scene (true) or opens them out (false).
func bars(on: bool) -> void:
	_bars_to = 1.0 if on else 0.0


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
	if _shot.is_empty():
		_prev = get_viewport().get_camera_3d()
	auto = is_auto
	_face_light.visible = is_auto
	_shot = {"from": from, "to": to, "look_from": look_from, "look_to": look_to, "t": 0.0, "dur": maxf(seconds, 0.1),
		"fov": fov, "fov_to": fov if fov_to <= 0.0 else fov_to, "frame": frame}
	_place(0.0)
	camera.make_current()
	await shot_done


## Ends the shot in progress and gives the screen back to the player's eye.
func cut() -> void:
	if _shot.is_empty():
		return
	_shot = {}
	auto = false
	_face_light.visible = false
	if _prev != null and is_instance_valid(_prev) and _prev.is_inside_tree():
		_prev.make_current()
	shot_done.emit()


func _place(k: float) -> void:
	var e := k * k * (3.0 - 2.0 * k)
	if auto:
		# A close-up drifts in without ever stopping: however many lines the
		# speaker says, the camera keeps one unbroken, slowing movement.
		e = 1.0 - exp(-float(_shot["t"]) / CLOSE_UP_DRIFT)
	var frame: Node3D = _shot["frame"]
	var xf := frame.global_transform if frame != null and is_instance_valid(frame) else Transform3D.IDENTITY
	var pos := xf * (_shot["from"] as Vector3).lerp(_shot["to"], e)
	var look := xf * (_shot["look_from"] as Vector3).lerp(_shot["look_to"], e)
	# A hand on the camera: never quite still.
	var hand := 0.35 if auto else 1.0
	pos += Vector3(sin(_t * 0.9) * 0.05, sin(_t * 1.3 + 1.0) * 0.04, cos(_t * 0.7) * 0.05) * hand
	camera.global_position = pos
	if not pos.is_equal_approx(look):
		var up := Vector3.UP if absf((look - pos).normalized().dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
		camera.look_at(look, up)
	camera.fov = lerpf(_shot["fov"], _shot["fov_to"], e)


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
	if _warm_frames > 0 and _shot.is_empty():
		_warm_frames -= 1
		var eye := get_viewport().get_camera_3d()
		if eye != null and eye != camera:
			camera.global_transform = eye.global_transform
		_face_light.visible = _warm_frames > 0
	if not _shot.is_empty():
		_shot["t"] = float(_shot["t"]) + delta
		var k := clampf(float(_shot["t"]) / float(_shot["dur"]), 0.0, 1.0)
		_place(k)
		# A close-up holds on its last frame until the next speaker or the
		# scene's end; a scripted shot hands back the view when it is done.
		if k >= 1.0 and not auto:
			cut()
