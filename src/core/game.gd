extends Node
## Autoload "Game": boot arguments, settings, input map and screen flow.

signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"
const PROGRESS_PATH := "user://progress.cfg"
const MISSIONS := {
	"horse": "res://src/missions/mission_horse.gd",
	"gate": "res://src/missions/mission_gate.gd",
	"roam": "res://src/missions/mission_roam.gd",
	"ismarus": "res://src/missions/mission_ismarus.gd",
	"cyclops": "res://src/missions/mission_cyclops.gd",
	"sirens": "res://src/missions/mission_sirens.gd",
	"ithaca": "res://src/missions/mission_ithaca.gd",
	"duel": "res://src/missions/mission_duel.gd",
	"diomedes": "res://src/missions/mission_diomedes.gd",
	"rhesus": "res://src/missions/mission_rhesus.gd",
	"achilles": "res://src/missions/mission_achilles.gd",
	"hades": "res://src/missions/mission_hades.gd",
	"ships": "res://src/missions/mission_ships.gd",
	"raft": "res://src/missions/mission_raft.gd",
}

## Command-line user arguments (after `--`), as key -> value.
var args: Dictionary = {}
## The last checkpoint reached: {"mission": id, "mark": label}, or empty.
## A named point in a mission's script (see Mission.mark) is a checkpoint.
var checkpoint: Dictionary = {}
## The episodes told to their end, mission id -> {"feats", "of"}: the most
## optional feats held in one telling (see [method tell]).
var told: Dictionary = {}
## The page the menu opens on (see [method start_menu]).
var menu_page: String = ""
## Set by [method start_mission] for the mission it starts: the checkpoint it
## should catch up to (see Mission.resume_at), or "".
var resume_at: String = ""
var settings: Dictionary = {
	"mouse_sensitivity": 1.0, "fov": 75.0, "blood": true, "quality": 1,
	"master_volume": 0.8, "fullscreen": true, "invert_y": false, "head_bob": true,
	"difficulty": 1, "aim_assist": true, "full": false,
}
## Bumped when a default changes meaning, so an old saved value is not kept.
const SETTINGS_VERSION := 2
## The graphics option on phones, tablets and browsers, low to high. `scale`
## is the share of the screen's own pixels the 3D view is drawn at (the
## interface is always drawn at full sharpness); `detail` 1 turns on the bump
## pass and full noise in the procedural shaders; `shadow` is how far the sun
## casts, in metres; `glow` whether bright things bloom on a phone's own
## renderer (in a browser they always do); `contact` whether things darken the
## ground where they stand on it, in a computer's browser; `lamps` how far a
## torch stays lit; `crowd` the share of the desktop head-count.
const LITE_TIERS := [
	{"scale": 0.5, "detail": 0.0, "shadow": 70.0, "glow": false, "contact": false, "lamps": 60.0, "crowd": 0.6},
	{"scale": 0.67, "detail": 1.0, "shadow": 100.0, "glow": false, "contact": true, "lamps": 80.0, "crowd": 0.75},
	{"scale": 0.85, "detail": 1.0, "shadow": 140.0, "glow": true, "contact": true, "lamps": 110.0, "crowd": 0.9},
]
## True on phones and tablets (or with `--mobile` on a desktop, for testing):
## touch controls, lighter graphics, smaller crowds.
var mobile: bool = false
## True when running in a browser (or with `--web` on a desktop, for testing).
var web: bool = false
## True wherever the reduced graphics tier applies: phones, tablets and
## browsers, unless the "full" option asks for everything a computer draws
## (the whole crowd, full detail, every figure moving every frame).
var lite: bool = false
## True on a phone-sized screen (or with `--phone`): the interface is drawn
## larger still and the touch controls closer together.
var phone: bool = false
## Browser only: the page could not capture the pointer, so the view turns
## with the free cursor and at the screen edges instead.
var free_look: bool = false
var main: Node
var screen: Node
var world: TroyWorld
var _loading: CanvasLayer
## Share of the chosen 3D resolution in use: lowered when frames run slow.
var _res_scale: float = 1.0
## The most it may rise to (see [method _sharpest]), less what has proved too much.
var _res_top: float = 1.0
var _fps_time: float = 0.0
var _fps_frames: int = 0
var _settle: float = 0.0
## Seconds of play since the game began: stands while it is paused, and does
## not slow with the action. What people say and show goes by it.
var clock: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for raw in OS.get_cmdline_user_args():
		var a := raw.trim_prefix("--")
		var eq := a.find("=")
		if eq >= 0:
			args[a.substr(0, eq)] = a.substr(eq + 1)
		else:
			args[a] = "1"
	web = OS.has_feature("web") or args.has("web")
	mobile = OS.has_feature("mobile") or args.has("mobile")
	if web and (OS.has_feature("web_android") or OS.has_feature("web_ios") \
			or (OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available())):
		# A phone or tablet browser: an iPad reports itself as a Mac with a touch screen.
		mobile = true
	lite = mobile or web
	phone = args.has("phone") or (OS.has_feature("mobile") and _short_side_inches() < 3.7)
	_register_inputs()
	if web:
		_prepare_for_browser()
	if mobile:
		_prepare_for_touch()
	_load_settings()
	_load_progress()
	# Stock controls (drop-downs, switches) take their face and size from here.
	var theme := Theme.new()
	theme.default_font = Ui.sans()
	theme.default_font_size = Ui.fs(18)
	get_tree().root.theme = theme
	if args.has("quality"):
		settings["quality"] = int(args["quality"])
	if args.has("full"):
		# Harness: --full, the "Full detail" option (with --mobile or --web).
		settings["full"] = true
	apply_settings()


func _prepare_for_browser() -> void:
	# Ctrl+W closes a browser tab, so Ctrl must not be a game key: crouch is C.
	for ev in InputMap.action_get_events(&"crouch"):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_CTRL:
			InputMap.action_erase_event(&"crouch", ev)
	# Tab can carry focus out of the page: R also opens the chronicle.
	InputMap.action_add_event(&"chronicle", _key(KEY_R))


func _prepare_for_touch() -> void:
	# Touches are also reported as left clicks; a look-drag must not strike.
	for action: StringName in [&"attack", &"block", &"throw", &"weapon_next", &"weapon_prev"]:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventMouseButton:
				InputMap.action_erase_event(action, ev)
	get_tree().set_quit_on_go_back(false)
	if not OS.has_feature("mobile"):
		# Desktop trial of the touch layout: let the mouse stand in for a finger.
		Input.emulate_touch_from_mouse = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android's back gesture pauses rather than quits.
		var ev := InputEventAction.new()
		ev.action = &"pause"
		ev.pressed = true
		Input.parse_input_event(ev)


func _short_side_inches() -> float:
	var size := DisplayServer.screen_get_size()
	return minf(size.x, size.y) / maxf(float(DisplayServer.screen_get_dpi()), 1.0)


## The row of [constant LITE_TIERS] the graphics option selects.
func lite_tier() -> Dictionary:
	return LITE_TIERS[clampi(int(settings["quality"]), 0, 2)]


## How many soldiers a mission should field, relative to the desktop count.
func crowd_scale() -> float:
	return float(lite_tier()["crowd"]) if lite else 1.0


## Shader detail for the procedural materials (see [method Mats.set_detail]).
func detail() -> float:
	return float(lite_tier()["detail"]) if lite else 1.0


## How much larger than on a desk the whole interface is drawn.
func ui_scale() -> float:
	if phone:
		return 1.7
	return 1.3 if mobile else 1.0


## Extra enlargement of running text, on top of [method ui_scale].
func text_scale() -> float:
	return 1.25 if phone else 1.0


## True when the game was started by the automated capture or test harness.
func is_harness() -> bool:
	return args.has("shot") or args.has("autoplay") or DisplayServer.get_name() == "headless"


# --- input ---------------------------------------------------------------------

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e


func _action(action: StringName, events: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.3)
	for e: InputEvent in events:
		InputMap.action_add_event(action, e)


func _register_inputs() -> void:
	_action(&"move_forward", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_action(&"move_back", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_action(&"move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_action(&"move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_action(&"look_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_action(&"look_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_action(&"look_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_action(&"look_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_action(&"jump", [_key(KEY_SPACE), _pad(JOY_BUTTON_A)])
	_action(&"sprint", [_key(KEY_SHIFT), _pad(JOY_BUTTON_LEFT_STICK)])
	_action(&"crouch", [_key(KEY_CTRL), _key(KEY_C), _pad(JOY_BUTTON_B)])
	_action(&"attack", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_action(&"block", [_mouse(MOUSE_BUTTON_RIGHT), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_action(&"throw", [_key(KEY_G), _mouse(MOUSE_BUTTON_MIDDLE), _pad(JOY_BUTTON_RIGHT_SHOULDER)])
	_action(&"kick", [_key(KEY_F), _pad(JOY_BUTTON_LEFT_SHOULDER)])
	_action(&"interact", [_key(KEY_E), _pad(JOY_BUTTON_X)])
	_action(&"weapon_1", [_key(KEY_1)])
	_action(&"weapon_2", [_key(KEY_2)])
	_action(&"weapon_3", [_key(KEY_3)])
	_action(&"weapon_next", [_mouse(MOUSE_BUTTON_WHEEL_DOWN), _key(KEY_Q), _pad(JOY_BUTTON_Y)])
	_action(&"weapon_prev", [_mouse(MOUSE_BUTTON_WHEEL_UP)])
	# P as well as Esc: in a browser Esc belongs to the page (it frees the pointer).
	_action(&"pause", [_key(KEY_ESCAPE), _key(KEY_P), _pad(JOY_BUTTON_START)])
	_action(&"chronicle", [_key(KEY_TAB), _pad(JOY_BUTTON_BACK)])
	_action(&"skip", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _pad(JOY_BUTTON_RIGHT_STICK)])
	# At the helm or the mast: over his shoulder, or through his own eyes.
	_action(&"toggle_view", [_key(KEY_V), _pad(JOY_BUTTON_DPAD_UP)])


# --- settings -------------------------------------------------------------------

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) != OK:
		return
	var current := int(cf.get_value("settings", "version", 1)) >= SETTINGS_VERSION
	for key: String in settings:
		if key == "quality" and lite and not current:
			# Saved when "Low" was the only tier a phone or browser was given.
			continue
		settings[key] = cf.get_value("settings", key, settings[key])


## Writes the current settings to user://.
func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("settings", "version", SETTINGS_VERSION)
	for key: String in settings:
		cf.set_value("settings", key, settings[key])
	cf.save(SETTINGS_PATH)


func _load_progress() -> void:
	var cf := ConfigFile.new()
	if is_harness() or args.has("bot") or cf.load(PROGRESS_PATH) != OK:
		return
	for id: String in MISSIONS:
		if cf.has_section_key("told", id):
			told[id] = cf.get_value("told", id)


## Remembers that mission [param id] was told to its end with [param feats]
## of its [param of] optional feats held; the best telling is kept. Runs of
## the test harness are not written down.
func tell(id: String, feats: int, of: int) -> void:
	var before: Dictionary = told.get(id, {})
	told[id] = {"feats": maxi(feats, int(before.get("feats", 0))), "of": of}
	if is_harness() or args.has("bot"):
		return
	var cf := ConfigFile.new()
	for key: String in told:
		cf.set_value("told", key, told[key])
	cf.save(PROGRESS_PATH)


## Applies settings to the window, audio and renderer, and notifies listeners.
func apply_settings() -> void:
	lite = (mobile or web) and not bool(settings.get("full", false))
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(float(settings["master_volume"]), 0.0001, 1.0)))
	if not is_harness() and not mobile and not web:
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	var q := clampi(int(settings["quality"]), 0, 2)
	var vp := get_viewport()
	if vp != null:
		# How many pixels a simpler mesh may be off by before the full one is used.
		vp.mesh_lod_threshold = [5.0, 3.5, 2.5][q] if lite else [3.0, 2.0, 1.5][q]
		if args.has("lod"):
			# Harness: try another threshold.
			vp.mesh_lod_threshold = float(args["lod"])
		# Takes effect for figures sculpted from now on. On a desk, bodies,
		# limbs, clothes and gear are rounded more finely still.
		Sculpt.detail = [0.6, 0.8, 1.0][q] if lite else 1.0
		Sculpt.crowd = 1.0 if lite else [1.0, 1.7, 2.2][q]
		# The named characters and the hero's own arms, seen up close.
		Sculpt.hero = [1.0, 1.5, 1.7][q] if lite else Sculpt.crowd
		# People are MakeHuman bodies (see MHBody) everywhere but a phone or a
		# browser at Low, where the lighter sculpted ones are kept; and the
		# harness can ask for the sculpted ones (--nomh).
		MHBody.enabled = not (lite and q == 0) and not args.has("nomh")
		if mobile:
			# Text sized for a desk is too small in the hand.
			get_tree().root.content_scale_factor = ui_scale()
		# On a phone or in a browser the option trades sharpness for frame
		# rate. Full detail on a phone draws the same world as on a desk, but
		# without the multisampling.
		_res_top = _sharpest()
		_res_scale = minf(_res_scale, _res_top)
		vp.msaa_3d = _multisampling()
		vp.scaling_3d_scale = render_scale()
	if world != null and world.atmosphere != null:
		world.atmosphere.apply(world.preset, q, lite, lite_tier() if lite else {})
	settings_changed.emit()


func _process(delta: float) -> void:
	if not get_tree().paused:
		clock += delta / maxf(Engine.time_scale, 0.05)
	# Nobody can know in advance how fast a given phone or browser draws
	# this: watch the frame rate and trade 3D sharpness for it when needed
	# (with full detail too: only sharpness gives, never what is in the game).
	if not (mobile or web) or is_harness() or args.has("noadapt") or get_tree().paused or delta > 0.25:
		return
	if _loading != null and _loading.visible:
		_settle = 3.0
	if _settle > 0.0:
		_settle -= delta
		_fps_time = 0.0
		_fps_frames = 0
		return
	_fps_time += delta
	_fps_frames += 1
	if _fps_time < 1.5:
		return
	var fps := _fps_frames / _fps_time
	_fps_time = 0.0
	_fps_frames = 0
	var next := sharper(_res_scale, fps, _res_top)
	if next < _res_scale and _res_scale > 1.0:
		# (That was more than this computer can: no further than here again.)
		_res_top = maxf(next, 1.0)
	if not is_equal_approx(next, _res_scale):
		_res_scale = next
		get_viewport().scaling_3d_scale = render_scale()
		get_viewport().msaa_3d = _multisampling()


## The share of the chosen sharpness to draw with next, when [param now] of it
## gave [param fps] frames a second: less when that is too slow, more again when
## there is time to spare, up to [param top]. What goes beyond the option's own
## (more than 1) is kept only as long as the picture still runs smoothly.
static func sharper(now: float, fps: float, top: float = 1.0) -> float:
	if fps < 18.0:
		# Far too slow: give a good deal at once rather than over seconds.
		return maxf(now * 0.75, 0.45)
	if fps < 26.0:
		return maxf(now * 0.86, 0.45)
	if fps < 48.0 and now > 1.0:
		return maxf(now / 1.08, 1.0)
	if fps > 52.0:
		return maxf(minf(now * 1.08, top), minf(now, 1.0))
	return now


## How far the sharpness may rise over the graphics option's: a computer that
## runs the game in a browser with time to spare draws every pixel of the
## screen; a phone's own option is its limit.
func _sharpest() -> float:
	return 1.0 if mobile or not web else 1.0 / minf(_base_scale(), 1.0)


## The edges are smoothed on a computer, in its browser as soon as it has shown
## that it draws every pixel with ease. On a phone they never are: its pixels
## are already fine, and in its browser it costs a whole extra pass.
func _multisampling() -> Viewport.MSAA:
	if mobile or int(settings["quality"]) == 0:
		return Viewport.MSAA_DISABLED
	if lite and render_scale() < 0.97:
		return Viewport.MSAA_DISABLED
	return Viewport.MSAA_2X


## How finely the 3D view is drawn (its scale on the screen's pixels): the
## graphics option's, on a phone or in a browser its tier's (see
## [constant LITE_TIERS]) unless Full detail is on, times what the frame rate
## has allowed there so far (see [method _process]).
func render_scale() -> float:
	return minf(_base_scale() * (_res_scale if mobile or web else 1.0), 1.0)


func _base_scale() -> float:
	return float(lite_tier()["scale"]) if lite else (0.8 if int(settings["quality"]) <= 0 else 1.0)


## Multiplier on damage the player takes, from the difficulty option.
func damage_taken_scale() -> float:
	return [0.55, 1.0, 1.5][clampi(int(settings.get("difficulty", 1)), 0, 2)]


# --- screens ---------------------------------------------------------------------

func _show_loading(text: String) -> void:
	if _loading == null:
		_loading = CanvasLayer.new()
		_loading.layer = 100
		var bg := ColorRect.new()
		bg.color = Color(0.03, 0.025, 0.02)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_loading.add_child(bg)
		var label := Label.new()
		label.name = "Label"
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", Ui.display())
		label.add_theme_font_size_override("font_size", 30)
		label.add_theme_color_override("font_color", Ui.GOLD)
		_loading.add_child(label)
		add_child(_loading)
	(_loading.get_node("Label") as Label).text = text
	_loading.visible = true


func _hide_loading() -> void:
	if _loading != null:
		_loading.visible = false


## Returns the shared city, building it on first use, lit for [param preset].
func acquire_world(preset: String) -> TroyWorld:
	if world == null:
		world = TroyWorld.new()
		world.build(preset, int(settings["quality"]))
	else:
		if world.get_parent() != null:
			world.get_parent().remove_child(world)
		world.set_preset(preset, int(settings["quality"]))
	return world


func _swap(next: Node) -> void:
	get_tree().paused = false
	Sfx.hush_voice()
	_settle = 3.0
	if world != null and world.get_parent() != null:
		world.get_parent().remove_child(world)
	if screen != null:
		screen.queue_free()
	screen = next
	main.add_child(next)


## Shows the main menu, on [param page] ("iliad", "odyssey", or "" for the
## first page).
func start_menu(page: String = "") -> void:
	menu_page = page
	_show_loading("Sing, O goddess...")
	await get_tree().process_frame
	await get_tree().process_frame
	_swap((load("res://src/ui/main_menu.gd") as GDScript).new())
	_hide_loading()


## Starts a mission by id (see [constant MISSIONS]). With [param from_mark]
## it starts again from that checkpoint (see Mission.resume_at); without,
## from the beginning, and any checkpoint is forgotten.
func start_mission(id: String, from_mark: String = "") -> void:
	if not MISSIONS.has(id):
		push_error("Game: unknown mission '%s'" % id)
		return
	resume_at = from_mark
	if from_mark == "":
		checkpoint = {}
	_show_loading("Returning to the last checkpoint..." if from_mark != "" else
		str(Data.mission(id).get("loading", "Raising the walls of Ilios...")))
	await get_tree().process_frame
	await get_tree().process_frame
	var m: Node = (load(MISSIONS[id]) as GDScript).new()
	_swap(m)
	# Two frames drawn under the cover, so what the mission warmed up (see
	# Blood.warm_up) is compiled before the player sees anything.
	await get_tree().process_frame
	await get_tree().process_frame
	_hide_loading()


## Leaves the game. A browser page cannot close itself, so there it returns to the menu.
func quit() -> void:
	save_settings()
	if web:
		start_menu()
	else:
		get_tree().quit()
