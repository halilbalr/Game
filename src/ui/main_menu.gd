extends Node3D
## Title screen: Troy at evening behind the two poems (see [MenuPages]). Each
## page has its own view: the city from the air, the Scaean Gate from the
## plain for the Iliad, the ships drawn up by the sea for the Odyssey.

## Page -> [where the view circles, how far off, how high, the bearing it
## starts from (radians), how fast it drifts (radians/s), field of view].
const VIEWS := {
	"": [Vector3(-30.0, 10.0, 70.0), 230.0, 34.0, 2.35, 0.012, 52.0],
}

var _cam: Camera3D
var _t: float = 0.0
var _pages: MenuPages
var _veil: ColorRect
var _view: Array = VIEWS[""]


func _ready() -> void:
	var world := Game.acquire_world("evening")
	add_child(world)
	_cam = Camera3D.new()
	_cam.far = 9000.0
	add_child(_cam)
	_cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.preload_loops([&"theme", &"sea"], [])
	Sfx.ambience(&"")

	var layer := CanvasLayer.new()
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0.03, 0.025, 0.02, 0.0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	_pages = MenuPages.new()
	# Harness: --menu=iliad|odyssey opens on that poem's page, --menu=options
	# with the options shown, for screenshots.
	var ask := str(Game.args.get("menu", Game.menu_page))
	_pages.page = ask
	_view = _view_for(ask)
	_pages.turned.connect(_on_turned)
	layer.add_child(_pages)
	if ask == "options":
		_pages.toggle_options()
	_place_camera()


func _view_for(page: String) -> Array:
	match page:
		"iliad":
			# From the plain, low, the gate the war is fought before.
			var gp := TroyLayout.lower_point(TroyLayout.SCAEAN_GATE_DEG)
			var out := TroyLayout.lower_normal(TroyLayout.SCAEAN_GATE_DEG)
			var at := TroyLayout.ground(gp.x, gp.y, 7.0)
			return [at, 62.0, 1.5, atan2(out.y, out.x) + 0.42, 0.006, 46.0]
		"odyssey":
			# The strand, and the ships that carry him home.
			var ship := Props.strand()
			return [ship + Vector3(0.0, 2.0, 0.0), 40.0, 3.2, -1.9, 0.006, 48.0]
	return VIEWS[""]


func _on_turned(page: String) -> void:
	Sfx.music(StringName(str(Campaign.poem(Data.campaigns, page).get("music", "theme"))))
	var next := _view_for(page)
	if next == _view:
		return
	# A dip through the dark, as between two reels.
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0, 0.28)
	tw.tween_callback(func() -> void:
		_view = next
		_t = 0.0
		_place_camera())
	tw.tween_property(_veil, "color:a", 0.0, 0.6)


func _place_camera() -> void:
	var centre: Vector3 = _view[0]
	var a := float(_view[3]) + _t * float(_view[4])
	var away := float(_view[1])
	_cam.fov = float(_view[5])
	var at := centre + Vector3(cos(a) * away, float(_view[2]) + sin(_t * 0.05) * float(_view[2]) * 0.14, sin(a) * away)
	# Never in the ground, whatever hill the circle crosses.
	at.y = maxf(at.y, TroyLayout.height(at.x, at.z) + 1.6)
	_cam.position = at
	var look := centre
	if away > 100.0:
		look += Vector3(30.0, -2.0, -40.0)
	else:
		# The place stands to the right of the words.
		look -= (at - centre).normalized().cross(Vector3.UP) * -away * 0.28
	_cam.look_at(look, Vector3.UP)


func _process(delta: float) -> void:
	_t += delta
	_place_camera()
