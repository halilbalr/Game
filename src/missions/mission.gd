class_name Mission
extends Node3D
## Base for every playable episode. Owns the city, the battle, the player and
## the HUD, and gives mission scripts small awaitable steps: speak, wait,
## reach a place, clear a group of enemies.
##
## Subclasses set [member id], [member hero] and [member preset] in _init,
## place things in [method prepare] and tell the story in [method run].

## Where else round a man the film's camera may stand when his front is shut
## off: turned from it by these angles (radians), the nearest first.
const ROUND_HIM := [0.6, -0.6, 1.1, -1.1, 1.7, -1.7, 2.4, -2.4]

## Never emitted: a finished mission parks its script on this.
signal _never
## Emitted when a wait may have ended: its timer ran out, or the player skipped.
signal _wake

var id: String = ""
## False for the voyage: the mission builds its own world in [method build_stage].
var troy: bool = true
## False for a mission in which the hero is never filmed on his feet.
var has_double: bool = true
var hero: String = "odysseus"
var preset: String = "day"
var data: Dictionary = {}
var world: TroyWorld
var battle: Battlefield
var player: Player
var hud: Hud
## Gate id -> [GateDoors].
var gates: Dictionary = {}
var ended: bool = false
## True when a script drives the mission instead of a person (test harness).
var autoplay: bool = false
## On-screen controls; null on a desktop.
var touch: TouchControls
## How many of the story's shots are waiting to be done, and whether the
## screen was the story's and the controls the player's before the first.
var _shots: int = 0
var _before_shots: Array = [false, true]
## True while a title card fills the screen: the HUD and the touch controls
## stand down.
var cinematic: bool = false:
	set(on):
		cinematic = on
		# While the picture is not his own nobody strikes at the hero, and
		# he does not walk or strike.
		if player != null:
			player.staged = on
		if battle != null:
			battle.staging = on
## Music and ambience this mission will ask for, loaded behind the loading
## screen (see [method Sfx.preload_loops]).
var music: Array[StringName] = []
var ambience: Array[StringName] = []
## Outfits of everyone who will appear, sculpted behind the loading screen.
var outfits: Array[String] = []
var _scene: bool = false
## The checkpoint this mission was started from, or "": it plays itself
## quickly (as [member autoplay]) up to that mark, behind a dark cover, and
## hands over to the player there.
var resume_at: String = ""
var _cover: CanvasLayer
## True while a dialogue close-up put up by [method _frame_speaker] holds the
## controls back; however the shot ends, the scene's end clears it.
var _framed: bool = false
## The hero as the camera sees him; the lines filmed so far in this scene,
## the side of the talk they are filmed from (0 before the first), and who
## spoke last.
var double: HeroDouble
var _film_turn: int = 0
var _film_side: float = 0.0
var _film_last: Humanoid
## How much of the crew's lamp a scene takes: less where a hearth or a torch
## already lights the faces.
var lamp_share := 1.0
## Men the story had lower their shields to be filmed; they raise them after.
var _film_eased: Array[Humanoid] = []
## Followers of the hero who stand still to be filmed; they follow him after.
var _film_held: Array[Soldier] = []
## Bars, grade and the story's own camera (see Cinema).
var cinema: Cinema
var _skipping: bool = false
var _pause: PauseMenu
var _started_ms: int = 0
var _started_frame: int = 0
## Optional feats, key -> still held. Every key named in the mission data's
## "feats" table starts held and is lost by [method feat_fail]; "steady" is
## lost by the mission itself when the hero falls below half his health.
var feats: Dictionary = {}
## True while a line is spoken over pictures the mission chose itself (see
## [method speak_over]).
var _filmed: bool = false
## True on the moment a beat of [method rhythm] asks for Use (the bot reads it).
var rhythm_cue: bool = false


func _ready() -> void:
	resume_at = Game.resume_at
	Game.resume_at = ""
	# A clean start: nothing still held down from the screen before.
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"block",
			&"interact", &"attack", &"crouch"]:
		Input.action_release(action)
	autoplay = Game.args.has("autoplay") or resume_at != ""
	if resume_at != "":
		_put_up_cover()
	data = Data.mission(id)
	Sfx.music(&"")
	Sfx.ambience(&"")
	Sfx.preload_loops(music, ambience)
	Humanoid.warm(outfits)
	if troy:
		world = Game.acquire_world(preset)
		add_child(world)
		world.ensure_navigation()
	else:
		build_stage()
	battle = Battlefield.new()
	add_child(battle)
	battle.nav_ready = true
	var roles: Dictionary = Data.characters.get("roles", {})
	player = Player.new()
	player.battle = battle
	player.configure(hero, roles.get(hero, {}))
	add_child(player)
	battle.player = player
	# Faces near enough turn to watch the hero.
	Humanoid.watched = player.camera
	cinema = Cinema.new()
	cinema.battle = battle
	cinema.view = view_camera
	cinema.ground = lens_floor
	add_child(cinema)
	if has_double:
		double = HeroDouble.new()
		add_child(double)
		double.setup(player, hero)
	hud = Hud.new()
	add_child(hud)
	hud.bind(player, battle)
	hud.mission = self
	if Game.mobile:
		touch = TouchControls.new()
		touch.player = player
		touch.mission = self
		add_child(touch)
	_pause = PauseMenu.new()
	_pause.mission = self
	add_child(_pause)
	player.died.connect(_on_player_died)
	for key: String in (data.get("feats", {}) as Dictionary):
		feats[key] = true
	if feats.has("steady"):
		player.damaged.connect(func(_amount: float, _blocked: bool) -> void:
			if player.health < player.max_health * 0.5:
				feat_fail("steady"))
	for gate_id: String in (world.info["gates"] if troy else []):
		var doors := GateDoors.new()
		add_child(doors)
		doors.setup(world.gate(gate_id), true, false)
		gates[gate_id] = doors
	if not Game.is_harness() and not Game.mobile and not Game.web:
		# (A browser grants the pointer only on a click: see Player._unhandled_input.)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	prepare()
	_apply_debug_args()
	if troy or battle != null:
		Blood.warm_up(self, player.camera)
		Impact.warm_up(self, player.camera)
	_started_ms = Time.get_ticks_msec()
	_started_frame = Engine.get_physics_frames()
	_begin.call_deferred()


func _apply_debug_args() -> void:
	# Harness only: --at=x,y,z,yaw,pitch places the player; --pose=block|sword|dagger sets a stance;
	# --act=<kind> puts the hands to an action; --fp_strike=<kind> holds a blow.
	if Game.args.has("at"):
		var c: PackedStringArray = (Game.args["at"] as String).split(",")
		place_player(Vector3(float(c[0]), float(c[1]), float(c[2])), float(c[3]))
		player.set_pitch(float(c[4]))
	if Game.args.has("pause"):
		_pause.open.call_deferred()
	if Game.args.has("act"):
		# --act=fire|stake|bowl|wax|bound|cling: the hands at that, for screenshots.
		player.set_action.call_deferred(StringName(str(Game.args["act"])))
	if Game.args.has("bot"):
		var bot: Node = (load("res://src/debug/bot.gd") as GDScript).new()
		bot.set("mission", self)
		add_child(bot)
	if Game.args.has("god"):
		player.invulnerable = true
	# --noragdoll: every death plays the drawn fall (to compare, or to bench).
	Humanoid.ragdolls = not Game.args.has("noragdoll")
	if Game.args.has("die"):
		# Harness: --die=<seconds> kills the hero then (the defeat screen).
		get_tree().create_timer(float(Game.args["die"])).timeout.connect(func() -> void:
			player.call("_apply_damage", player.health + 1.0, false))
	match str(Game.args.get("pose", "")):
		"block":
			player.debug_block = true
		"sword":
			player.equip("sword")
		"dagger":
			player.equip("dagger")
		"bow":
			player.give_bow(int(Data.weapons.get("bow", {}).get("quiver", 12)))
	if Game.args.has("bloody"):
		# Harness: --bloody=0..1: a blade that has been at work, for screenshots.
		player.viewmodel.bloody(float(Game.args["bloody"]))
	if Game.args.has("fp_draw"):
		# Harness: --fp_draw=0..1 holds the bow drawn that far, for screenshots.
		player.debug_draw = float(Game.args["fp_draw"])
	if Game.args.has("fp_gallery"):
		# Harness: a picture of each blow of the hero's arm (src/debug/move_gallery.gd).
		var gallery: Node = (load("res://src/debug/move_gallery.gd") as GDScript).new()
		gallery.set("mission", self)
		add_child(gallery)
	if Game.args.has("fp_strike"):
		# Harness: --fp_strike=slash|thrust|stab: the hero's arm strikes and
		# holds the blow, for screenshots of the hand on the hilt mid-swing.
		var kind := StringName(str(Game.args["fp_strike"]))
		get_tree().create_timer(0.3).timeout.connect(func() -> void: player.viewmodel.attack(kind, 0.3, 0.15, 1e4))


func _begin() -> void:
	await get_tree().process_frame
	await run()


## Override (voyage missions): build the world the mission plays in.
func build_stage() -> void:
	pass


## Ground height at (x, z) where the mission is set.
func ground_y(x: float, z: float) -> float:
	return TroyLayout.height(x, z)


## What a film's camera is kept over at (x, z): the ground, but for a place with
## rock over it (a cave), which says its own floor.
func lens_floor(x: float, z: float) -> float:
	return ground_y(x, z)


## Override: place actors and props before the first frame.
func prepare() -> void:
	pass


## Override: the mission script.
func run() -> void:
	pass


# --- helpers for scripts -----------------------------------------------------------

## Names a point in the script. The harness can stop auto-play here with
## `--stop=<label>` so a screenshot shows the mission as it stands.
func mark(label: String) -> void:
	_trace("mark " + label)
	var stop_at := resume_at if resume_at != "" else str(Game.args.get("stop", ""))
	# A screenshot run (--shot) stops at its mark with or without --autoplay, so a
	# scene can be seen as the player sees it.
	if (autoplay or Game.args.has("shot")) and stop_at == label:
		autoplay = false
		if resume_at != "":
			resume_at = ""
			_take_down_cover()
			print("Mission %s: resumed at '%s'" % [id, label])
		else:
			Game.args["stopped"] = "1"
			print("Mission %s: stopped at '%s'" % [id, label])
	# Every named point the player reaches is a checkpoint.
	if not autoplay:
		Game.checkpoint = {"mission": id, "mark": label}


## Catching up to a checkpoint happens behind this: the world going by at
## speed is not something to watch.
func _put_up_cover() -> void:
	_cover = CanvasLayer.new()
	_cover.layer = 40
	var dark := ColorRect.new()
	dark.color = Color.BLACK
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(dark)
	var words := Ui.label("Returning to the last checkpoint...", 26, Ui.PALE)
	words.set_anchors_preset(Control.PRESET_CENTER)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.position = Vector2(-400, -20)
	words.size = Vector2(800, 40)
	dark.add_child(words)
	add_child(_cover)


func _take_down_cover() -> void:
	if _cover == null or not is_instance_valid(_cover):
		return
	var cover := _cover
	_cover = null
	if hud != null:
		hud.hush()
	var dark := cover.get_child(0) as ColorRect
	if not is_inside_tree():
		cover.queue_free()
		return
	var tw := create_tween()
	tw.tween_property(dark, "modulate:a", 0.0, 0.9)
	tw.tween_callback(cover.queue_free)


## Harness only (`--verbose`): logs each step of the script as it starts.
func _trace(what: String) -> void:
	if Game.args.has("verbose"):
		print("Mission %s @%.0fs: %s" % [id, (Engine.get_physics_frames() - _started_frame) / 60.0, what])


## Text from the mission data file. On a touch screen a "<key>_touch"
## entry, when present, replaces the one that names keys.
func text(key: String, fallback: String = "") -> String:
	var table: Dictionary = data.get("text", {})
	if Game.mobile and table.has(key + "_touch"):
		return str(table[key + "_touch"])
	return str(table.get(key, fallback))


## Puts the player at a point, facing [param yaw] radians.
func place_player(pos: Vector3, yaw: float) -> void:
	player.global_position = pos
	player.rotation.y = yaw
	player.velocity = Vector3.ZERO
	# His double with him, in the same moment: a line spoken now is filmed
	# where he is, not where he was.
	if double != null and double.visible:
		double.stand()
		double.figure.settle()


## Waits [param seconds] of game time. Inside a scene the wait ends at once
## if the player skips.
func wait(seconds: float) -> void:
	if ended:
		await _never
	if autoplay:
		seconds = minf(seconds, 0.05)
	if _skipping:
		seconds = 0.02
	var state := {"done": false}
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = maxf(seconds, 0.02)
	add_child(t)
	t.timeout.connect(func() -> void:
		state["done"] = true
		_wake.emit())
	t.start()
	while not state["done"] and not _skipping:
		await _wake
	t.queue_free()
	if ended:
		await _never


## Opens a stretch of story the player may skip whole: until
## [method scene_end], one press of Skip ends every line, wait and card.
## Keep anything the player must do outside it.
## [codeblock]
## scene_begin()
## await speak("helen_1")
## await speak("helen_2")
## scene_end()
## [/codeblock]
func scene_begin() -> void:
	_scene = true
	_skipping = false
	_film_turn = 0
	_film_side = 0.0
	_film_last = null
	cinema.bars(true)


## Closes the scene opened by [method scene_begin].
func scene_end() -> void:
	_scene = false
	_skipping = false
	cinema.bars(false)
	if cinema.auto:
		cut()
		cinema.blink()
	if _framed:
		_framed = false
		cinematic = false
	for h in _film_eased:
		if is_instance_valid(h):
			h.at_ease = false
	_film_eased.clear()
	for man in _film_held:
		if is_instance_valid(man):
			man.hold = false
	_film_held.clear()


## True while a press of Skip would do something.
func can_skip() -> bool:
	return _scene and not ended and not autoplay and not _skipping


## Skips to the end of the scene in progress.
func skip() -> void:
	if not can_skip():
		return
	_skipping = true
	Sfx.hush_voice()
	hud.hush()
	cut()
	_wake.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"skip") and can_skip() and not get_tree().paused:
		skip()
		get_viewport().set_input_as_handled()


## Shows the mission's title and introduction, read aloud, for at least
## [param seconds]; then clears it. Call inside a scene to make it skippable.
## With [param crane] the view comes down from high in the sky, over the
## place, into the hero's own eyes as the card ends.
## With [param pictures] the story opens under it: each is [from, look, to,
## look, share of the time], and may add a field of view and a node whose
## frame it is all in (a ship), cut one into the next, up from black and down
## to it again.
func card(seconds: float, crane: bool = false, pictures: Array = []) -> void:
	if autoplay:
		return
	cinematic = true
	var spoken: float = Sfx.speak(id, "text_intro") if not _skipping else 0.0
	hud.show_card(text("title"), text("intro"), book_line(), crane or not pictures.is_empty())
	var hold := maxf(seconds, spoken + 1.2)
	if crane and not _skipping:
		# The eye the crane comes down into: the player cannot turn it meanwhile.
		player.control_enabled = false
		var view := view_camera()
		var eye := view.global_transform
		var ahead := -eye.basis.z
		ahead.y = 0.0
		ahead = ahead.normalized()
		var high := eye.origin - ahead * 70.0 + Vector3(0, 48.0, 0)
		await cinema.shot(high, eye.origin + ahead * 60.0, eye.origin, eye.origin + ahead * 20.0, hold, 38.0, null,
			view.fov)
		player.control_enabled = true
	elif not pictures.is_empty() and not _skipping:
		hud.fade(0.0, 1.8)
		var whole := 0.0
		for p: Array in pictures:
			whole += float(p[4])
		for i in pictures.size():
			var p: Array = pictures[i]
			if i == pictures.size() - 1:
				get_tree().create_timer(maxf(hold * float(p[4]) / whole - 1.0, 0.1), false).timeout.connect(func() -> void:
					if cinema.is_rolling() and not cinema.auto and not ended:
						hud.fade(1.0, 0.9))
			await shot(p[0], p[1], p[2], p[3], hold * float(p[4]) / whole, float(p[5]) if p.size() > 5 else 42.0,
				p[6] if p.size() > 6 else null)
		cinematic = true
		hud.set_fade(1.0)
	else:
		await wait(hold)
	await hud.hide_card(0.3 if _skipping else 1.2)
	cinematic = false


## "THE ILIAD  ·  BOOK 3": the poem and the book this episode is told from
## (see [Campaign]), or "" outside both poems.
func book_line() -> String:
	var poem := Campaign.poem(Data.campaigns, Campaign.poem_of(Data.campaigns, id))
	if poem.is_empty():
		return ""
	var book := str(Campaign.entry(Data.campaigns, id).get("book", ""))
	var at := book.find(" ")
	var many := " and " in book or "-" in book
	return "%s  ·  %s %s" % [str(poem["title"]), "BOOKS" if many else "BOOK", book.substr(at + 1).to_upper()]


## The camera the player sees through when no shot is rolling: his own
## eyes, unless the mission shows him from outside (see SeaMission).
func view_camera() -> Camera3D:
	return player.camera


## Starts a shot (see [method shot]) and goes on at once, so that lines can
## be spoken over it; [method cut] ends it.
func roll(from: Vector3, look_from: Vector3, to: Vector3, look_to: Vector3, seconds: float, fov: float = 45.0,
		frame: Node3D = null) -> void:
	shot(from, look_from, to, look_to, seconds, fov, frame)


## Cuts back from a shot to the player's own view. (His double goes in the
## same moment: a frame later is a frame of his own neck.)
func cut() -> void:
	cinema.cut()
	if double != null:
		double.place()


## Holds the screen with a shot of the story's own camera (see
## [method Cinema.shot]), the player's view given back after. Inside a
## scene, Skip cuts it short; self-playing, it is passed over.
func shot(from: Vector3, look_from: Vector3, to: Vector3, look_to: Vector3, seconds: float, fov: float = 45.0,
		frame: Node3D = null, fov_to: float = -1.0) -> void:
	if autoplay or _skipping or ended:
		return
	# One shot may be started over another; what he had before the first of
	# them is his again after the last.
	if _shots == 0:
		_before_shots = [cinematic, player.control_enabled]
	_shots += 1
	cinematic = true
	player.control_enabled = false
	await cinema.shot(from, look_from, to, look_to, seconds, fov, frame, fov_to)
	_shots -= 1
	if _shots == 0:
		player.control_enabled = _before_shots[1]
		cinematic = _before_shots[0]


## Shows a line of speech and waits while it is read. [param voice] names
## the recording to play with it (see [method Sfx.speak]).
func say(speaker: String, line: String, seconds: float = 0.0, voice: String = "") -> void:
	if ended:
		await _never
	if _skipping:
		return
	var spoken: float = Sfx.speak(id, voice) if voice != "" and not autoplay else 0.0
	if spoken > 0.0:
		seconds = spoken + 0.4
	elif seconds <= 0.0:
		seconds = maxf(2.4, 1.3 + line.split(" ").size() * 0.34)
	var feeling := mood_of(voice, line)
	var me := hero_figure() if speaker != "" and _is_hero(speaker) else null
	var who := Humanoid.speak_as(speaker, seconds - 0.4 if spoken > 0.0 else seconds, spoken > 0.0, feeling, me, line)
	_frame_speaker(who, seconds + 0.25, feeling, voice)
	hud.say(speaker, line, seconds)
	await wait(seconds + 0.25)


## How long the line [param key] holds the screen: its recording's length
## with the pause after it, or [param fallback] seconds without one. A shot
## over a line lasts this long, or the view drops back to the hero's eyes
## while the line is still being read.
func _line_seconds(key: String, fallback: float) -> float:
	var path := "res://assets/audio/voice/%s/%s.wav" % [id, key]
	if not ResourceLoader.exists(path):
		return fallback
	var stream := load(path) as AudioStream
	return stream.get_length() + 0.7 if stream != null else fallback


## The mood a line is spoken in (see [FaceExpression]): the mission's
## "moods" entry for its key, or one guessed from its words.
func mood_of(key: String, line: String) -> StringName:
	var given := str((data.get("moods", {}) as Dictionary).get(key, ""))
	return StringName(given) if given != "" else FaceExpression.guess(line)


## The hero as the story's camera sees him (see [HeroDouble]), or null where
## he has no figure to film.
func hero_figure() -> Humanoid:
	if double != null and double.ready_to_film():
		return double.figure
	return null


func _is_hero(speaker: String) -> bool:
	return speaker.to_lower() == hero or speaker == player.display_name


## How high (m) the bowl of a helmet stands over the head in it.
const HELMET_BOWL := 0.07


## What a figure is to [Coverage]: where his head is, how big he is, which
## way he faces, and how much higher his helmet comes.
func _cast(h: Humanoid) -> Dictionary:
	var s := maxf(h.global_basis.get_scale().x, 0.5)
	var ahead := -h.global_basis.z
	ahead.y = 0.0
	return {"head": h.head_position(), "scale": s, "ahead": ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD,
		"hat": HELMET_BOWL if h.wears_helmet() else 0.0}


## How much more (radians) it counts against a listener to stand one metre
## further off than another.
const FURTHER := 0.08


## Whom [param who] speaks to: the hero, for anyone near him; for the hero,
## whoever spoke last, else the one he looks at, and of two the nearer.
func _hearer(who: Humanoid) -> Humanoid:
	var me := hero_figure()
	if who != me:
		var room := 12.0 * maxf(who.global_basis.get_scale().x, 1.0)
		return me if me != null and who.global_position.distance_to(player.global_position) < room else null
	if is_instance_valid(_film_last) and _film_last != me and _film_last.is_visible_in_tree() \
			and _film_last.global_position.distance_to(player.global_position) < 12.0:
		return _film_last
	var best: Humanoid = null
	var best_a := INF
	for h in Humanoid.everyone:
		if not is_instance_valid(h) or h == me or not h.is_visible_in_tree() or not h.can_listen():
			continue
		var to := h.global_position - player.global_position
		to.y = 0.0
		if to.length() < 0.6 or to.length() > 10.0:
			continue
		var a := (-player.global_basis.z).angle_to(to)
		if a < 0.5 and a + to.length() * FURTHER < best_a:
			best_a = a + to.length() * FURTHER
			best = h
	return best


## True when nothing stands between the camera at [param from] and a face:
## no wall, and nobody but the two in the picture.
func _in_view(from: Vector3, head: Vector3, pair: Array) -> bool:
	var q := PhysicsRayQueryParameters3D.create(head.move_toward(from, 0.25), from, 1)
	q.exclude = [player.get_rid()]
	if not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return false
	for h in Humanoid.everyone:
		if not is_instance_valid(h) or h in pair or not h.is_visible_in_tree():
			continue
		# (One taken away in this moment is in the tree till it is over.)
		if h.is_queued_for_deletion() or h.get_parent().is_queued_for_deletion():
			continue
		if h.global_position.distance_to(from) > 12.0:
			continue
		if Coverage.in_the_way(from, head, h.head_position()):
			return false
		if h.has_shield():
			var disc := h.shield_disc()
			if disc[1] > 0.0 and Coverage.hides(disc[0], disc[1] + SHIELD_ROOM, from, head):
				return false
	return true


## Leads the hero from [param from] to [param to] in [param seconds], for the
## story's camera to follow: he walks there, facing the way he goes. Goes on
## at once.
func walk_hero(from: Vector3, to: Vector3, seconds: float) -> void:
	place_player(from, yaw_to(from, to))
	if autoplay or _skipping or double == null:
		place_player(to, yaw_to(from, to))
		return
	double.pace = from.distance_to(to) / seconds
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var at := from.lerp(to, 1.0 if _skipping else k)
		at.y = ground_y(at.x, at.z) + 0.05
		player.global_position = at
		player.velocity = Vector3.ZERO, 0.0, 1.0, seconds)
	tw.tween_callback(func() -> void: double.pace = 0.0)


## Sets the hero down face to face with [param with] for a scene,
## [param apart] metres off and on the side he came from. Call it as the
## scene begins: the cut to the film hides the step.
func stage_hero(with: Node3D, apart: float = 1.7) -> void:
	var dir := player.global_position - with.global_position
	dir.y = 0.0
	if dir.length() < 0.9:
		dir = -with.global_basis.z
	var at := with.global_position + dir.normalized() * apart
	at.y = ground_y(at.x, at.z) + 0.05
	place_player(at, yaw_to(at, with.global_position))
	if double != null and double.ready_to_film():
		# The next picture is planned from where he stands now.
		double.stand()


## In a scene, a line spoken by someone who can be seen is filmed: cut into
## the pictures [Coverage] plans for it, the hero in them as others see him
## (see [HeroDouble]). A line nobody present speaks (the poet's, a god's) is
## told over the hero himself. The mission's "shots" entry for the line may
## say otherwise: "eyes" keeps the player's own, a kind and a name, as
## "close:Andromache", whom to see while it is told; a kind alone, "close",
## how to see the speaker himself, in one picture.
func _frame_speaker(who: Humanoid, seconds: float, feeling: StringName, key: String) -> void:
	if _filmed or not _scene or autoplay or _skipping or (cinema.is_rolling() and not cinema.auto):
		return
	var given := str((data.get("shots", {}) as Dictionary).get(key, ""))
	if given == "eyes" or (who == null and given == "" and (player.action != &"" or hero_figure() == null)):
		return
	var parts: Array = []
	var hearer: Humanoid = null
	if who == null:
		who = Humanoid.find_speaker(given.get_slice(":", 1)) if ":" in given else hero_figure()
		if who == null:
			return
		if who.look.get("shield", "none") != "none" and not who.at_ease:
			who.at_ease = true
			_film_eased.append(who)
		parts = [[StringName(given.get_slice(":", 0)), 1.0]] if given != "" else Coverage.over_hero(seconds)
		hearer = _hearer(who) if ":" in given else null
		if given == "" or hearer == null:
			who.hear(feeling, seconds)
	else:
		if who != hero_figure() and who.head_position().distance_to(player.global_position) > 22.0 * maxf(who.global_basis.get_scale().x, 1.0):
			return
		hearer = _hearer(who)
		if given != "" and not ":" in given:
			parts = [[StringName(given), 1.0]]
	if double != null and double.ready_to_film() and not double.visible:
		double.stand()
		double.figure.settle()
	for h: Humanoid in [who, hearer]:
		# One just told to sit is filmed where he sits, not where he stood.
		if h != null and h.stance in Humanoid.SETTLED:
			h.settle()
	var speaker := _cast(who)
	var other := _cast(hearer) if hearer != null else {}
	var apart := INF
	if hearer != null:
		var gap: Vector3 = other["head"] - speaker["head"]
		apart = Vector2(gap.x, gap.z).length()
		_turn_to(who, hearer)
		_turn_to(hearer, who)
		who.addressing = hearer
	for h: Humanoid in [who, hearer]:
		var man := h.get_parent() as Soldier if h != null else null
		if man != null and man.leader != null and not man.hold:
			man.hold = true
			_film_held.append(man)
	var giant := float(speaker["scale"]) > 1.6 * float(other.get("scale", 1.0))
	if parts.is_empty():
		parts = Coverage.plan(_film_turn, seconds, feeling, apart, giant)
	if _film_side == 0.0:
		_film_side = _best_side(speaker, other, [who, hearer])
	var pictures: Array = []
	for part: Array in parts:
		var picture := _picture(part[0], who, hearer, speaker, other)
		if not picture.is_empty():
			picture["seconds"] = maxf(seconds * float(part[1]), 1.2)
			pictures.append(picture)
			_trace("film %s: %s as %s, %.1f s; %s at %s, hearer %s at %s, side %.0f" % [key, part[0], picture["kind"], picture["seconds"],
				who.look.get("id", "?"), speaker["head"], hearer.look.get("id", "?") if hearer != null else "-", other.get("head", ""), _film_side])
	_film_turn += 1
	_film_last = who
	if pictures.is_empty():
		return
	if not cinema.is_rolling():
		cinema.blink()
	cinematic = true
	_framed = true
	cinema.lamp = float((Data.tune("cinema.lamp", {}) as Dictionary).get(preset, 0.3)) * lamp_share
	cinema.sequence(pictures)
	if double != null:
		double.place()


## The picture of [param kind], or the nearest thing to it that can be
## taken from where the camera may stand; {} when none can.
func _picture(kind: StringName, who: Humanoid, hearer: Humanoid, speaker: Dictionary, other: Dictionary) -> Dictionary:
	var kinds: Array[StringName] = [kind]
	for k: StringName in [&"close", &"medium"]:
		if not k in kinds:
			kinds.append(k)
	var spare := {}
	for k in kinds:
		if other.is_empty() and k in [&"two", &"over", &"react"]:
			continue
		for side: float in [_film_side, -_film_side]:
			if side != _film_side and k in [&"two", &"over"]:
				continue
			var shot := Coverage.frame(k, speaker, other, side)
			var seen: Vector3 = other["head"] if k == &"react" else speaker["head"]
			if not _in_view(shot["from"], seen, [who, hearer]) or not _in_view(shot["to"], seen, [who, hearer]):
				continue
			if k == &"two" and not _in_view(shot["from"], other["head"], [who, hearer]):
				continue
			var subject := hearer if k == &"react" else who
			shot["kind"] = k
			shot["with"] = [who, hearer]
			shot["follow"] = subject
			shot["carry"] = hearer if k in [&"over", &"low"] and hearer != null else subject
			if k in [&"close", &"react"]:
				# So near that the hand is out of the picture: so is the spear.
				if not subject.shaft().is_empty():
					shot["bare"] = subject
			elif _spear_crosses(who, shot, seen, speaker, other, SPEAR_SWAY):
				if spare.is_empty():
					spare = shot
				continue
			var facing := who if subject == hearer else hearer
			if facing != null and _spear_crosses(facing, shot, seen, other if facing == hearer else speaker,
					speaker if facing == hearer else other):
				if spare.is_empty():
					spare = shot
				continue
			if _shield_hides(shot, seen, [who, hearer], speaker):
				if spare.is_empty():
					spare = shot
				continue
			return shot
	# Shut in from the front (a tree, a wall, a crowd, a shield): from wherever
	# round him there is a clear view, as little off his face as may be. Then
	# the best there was, and last a view with something before him.
	var ahead: Vector3 = speaker["ahead"]
	if not other.is_empty():
		ahead = other["head"] - speaker["head"]
	for free: bool in [true, false]:
		for turn: float in ROUND_HIM:
			var turned := speaker.duplicate()
			turned["ahead"] = Vector3(ahead.x, 0.0, ahead.z).normalized().rotated(Vector3.UP, turn)
			for k: StringName in [&"close", &"medium"]:
				var shot := Coverage.frame(k, turned, {}, _film_side)
				if not _in_view(shot["from"], speaker["head"], [who, hearer]) or not _in_view(shot["to"], speaker["head"], [who, hearer]):
					continue
				if free and not _face_is_clear(k, shot, who, speaker, hearer, other, SPEAR_SWAY * 0.6):
					continue
				shot["kind"] = k
				shot["follow"] = who
				shot["carry"] = who
				if k == &"close" and not who.shaft().is_empty():
					shot["bare"] = who
				return shot
		if not spare.is_empty():
			return spare
	return {}


## How far (m) a bystander's shield is kept from the line to a face.
const SHIELD_ROOM := 0.15
## How far (m) a speaker's own spear is kept from it: it sways with his hand
## as he speaks.
const SPEAR_SWAY := 0.16


## True when the spear in [param man]'s hand comes before the face at
## [param seen] in [param shot]: as he holds it now, or as he will to speak or
## listen. [param own] is [param man] as [method _cast] has him, [param other]
## the one he faces, {} for nobody.
func _spear_crosses(man: Humanoid, shot: Dictionary, seen: Vector3, own: Dictionary, other: Dictionary, room: float = 0.13) -> bool:
	var head: Vector3 = own["head"]
	var ahead: Vector3 = own["ahead"] if other.is_empty() else (other["head"] as Vector3) - head
	ahead.y = 0.0
	for shaft: Array[Vector3] in [man.shaft(), man.eased_shaft(head, ahead.normalized())]:
		if not shaft.is_empty() and (Coverage.crosses(shaft[0], shaft[1], shot["from"], seen, room) \
				or Coverage.crosses(shaft[0], shaft[1], shot["to"], seen, room)):
			return true
	return false


## True when a shield on the arm of either of [param pair] comes between the
## camera of [param shot] and the face at [param head]. The first of them is
## [param speaker], as [method _cast] has him.
func _shield_hides(shot: Dictionary, head: Vector3, pair: Array, speaker: Dictionary) -> bool:
	for h: Humanoid in pair:
		if h == null or not h.has_shield():
			continue
		# The speaker lowers his as he begins.
		var disc := h.eased_shield(speaker["head"], speaker["ahead"]) if h == pair[0] else h.shield_disc()
		if disc[1] <= 0.0:
			continue
		for end: String in ["from", "to"]:
			if Coverage.hides(disc[0], disc[1], shot[end], head):
				return true
	return false


## The side of the line between two people with the better room for a camera,
## and neither spear nor shield before the speaker's face.
func _best_side(speaker: Dictionary, other: Dictionary, pair: Array) -> float:
	var fair := 0.0
	for side: float in [1.0, -1.0]:
		var close := Coverage.frame(&"close", speaker, other, side)
		var wide := Coverage.frame(&"two" if not other.is_empty() else &"medium", speaker, other, side)
		if not (_in_view(close["from"], speaker["head"], pair) and _in_view(wide["from"], speaker["head"], pair)):
			continue
		var over := Coverage.frame(&"over" if not other.is_empty() else &"medium", speaker, other, side)
		var medium := Coverage.frame(&"medium", speaker, other, side)
		if not _spear_crosses(pair[0], medium, speaker["head"], speaker, other, SPEAR_SWAY) \
				and (pair[1] == null or not _spear_crosses(pair[1], close, speaker["head"], other, speaker)) \
				and not _shield_hides(over, speaker["head"], pair, speaker):
			return side
		if fair == 0.0:
			fair = side
	return fair if fair != 0.0 else 1.0


## In a scene people turn to whom they speak with: [param who], standing with
## his face well away from [param other], comes round to him.
func _turn_to(who: Humanoid, other: Humanoid) -> void:
	var body: Node3D = player if who == hero_figure() else who.get_parent_node_3d()
	if body == null or not (body is Soldier or body == player) or not who.is_standing():
		return
	if body is Soldier and ((body as Soldier).yielded or (body as Soldier).has_goal or (body as Soldier).velocity.length() > 0.3):
		return
	var to := other.global_position - who.global_position
	var turn := wrapf(atan2(-to.x, -to.z) - body.rotation.y, -PI, PI)
	if absf(turn) < 0.35:
		return
	var tw := create_tween()
	tw.tween_property(body, "rotation:y", body.rotation.y + turn, 0.35 + 0.25 * absf(turn)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Speaks a line from the mission data: "lines": {"key": ["Speaker", "Text"]}.
## The voice is assets/audio/voice/<mission>/<key>.wav when it exists.
func speak(key: String) -> void:
	var lines: Dictionary = data.get("lines", {})
	if not lines.has(key):
		push_warning("Mission %s: no line '%s'" % [id, key])
		return
	var entry: Array = lines[key]
	_trace("speak " + key)
	await say(str(entry[0]), str(entry[1]), 0.0, key)


## Speaks a line over pictures of the mission's own (see [method film]), each
## holding the share of it that its "seconds" asks for; the last stays until
## the next picture or the scene's end.
func speak_over(key: String, pictures: Array) -> void:
	var whole := 0.0
	for p: Dictionary in pictures:
		whole += float(p["seconds"])
	var line := _line_seconds(key, whole)
	for p: Dictionary in pictures:
		p["seconds"] = maxf(float(p["seconds"]) * line / maxf(whole, 0.1), 0.6)
	film(pictures)
	_filmed = true
	await speak(key)
	_filmed = false


## Cuts to [param pictures] (see [method Cinema.sequence]), one after another;
## goes on at once. Inside a scene only: its end gives the view back.
func film(pictures: Array) -> void:
	if autoplay or _skipping or ended or not _scene or pictures.is_empty():
		return
	if not cinema.is_rolling():
		cinema.blink()
	cinematic = true
	_framed = true
	cinema.lamp = float((Data.tune("cinema.lamp", {}) as Dictionary).get(preset, 0.3)) * lamp_share
	cinema.sequence(pictures)
	if double != null:
		double.place()


## One picture for [method film]: the camera going from [param from] to
## [param to] over [param seconds], looking from [param look_from] to
## [param look_to]. [param more] may add "follow" and "carry" (whose steps the
## look and the camera go with), "focus" (the distance held sharp) and "fov_to".
static func pic(from: Vector3, look_from: Vector3, to: Vector3, look_to: Vector3, seconds: float, fov: float = 42.0,
		more: Dictionary = {}) -> Dictionary:
	var out := {"from": from, "look_from": look_from, "to": to, "look_to": look_to, "seconds": seconds, "fov": fov}
	out.merge(more)
	return out


## A picture of [param who] in the way of [Coverage] ([param kind]: close,
## medium, two, over, low, hero), with [param other] the one he faces, from
## [param side] (1 or -1), or from the other side when from this one a spear
## or a shield is before his face. For figures that no line of theirs is filming.
func portrait(kind: StringName, who: Humanoid, seconds: float, side: float = 1.0, other: Humanoid = null) -> Dictionary:
	var own := _cast(who)
	var facing := _cast(other) if other != null else {}
	# He lowers what he holds to be looked at.
	if not who.at_ease:
		who.at_ease = true
		_film_eased.append(who)
	var out := Coverage.frame(kind, own, facing, side)
	# First with room to spare about the spears, then with just enough.
	for way: Vector2 in [Vector2(side, SPEAR_SWAY), Vector2(-side, SPEAR_SWAY), Vector2(side, SPEAR_SWAY * 0.6), Vector2(-side, SPEAR_SWAY * 0.6)]:
		var shot := Coverage.frame(kind, own, facing, way.x)
		if _face_is_clear(kind, shot, who, own, other, facing, way.y):
			out = shot
			break
	if kind == &"close" and not who.shaft().is_empty():
		out["bare"] = who
	out["seconds"] = seconds
	out["follow"] = who
	out["carry"] = other if kind == &"over" and other != null else who
	return out


## True when nothing either of them holds is before [param who]'s face in
## [param shot]: neither spear within [param room] metres (his own is left out
## of a close picture), nor a shield.
func _face_is_clear(kind: StringName, shot: Dictionary, who: Humanoid, own: Dictionary, other: Humanoid, facing: Dictionary, room: float) -> bool:
	var head: Vector3 = own["head"]
	if kind != &"close" and _spear_crosses(who, shot, head, own, facing, room):
		return false
	if other != null and _spear_crosses(other, shot, head, facing, own, room):
		return false
	return not _shield_hides(shot, head, [who, other], own)


## Speaks [param key] while the scene goes on: [param state]["done"] turns
## true once it has been read.
func _speak_flag(key: String, state: Dictionary) -> void:
	await speak(key)
	state["done"] = true


## Cuts to black and brings up [param picture], a shot that starts with
## [method roll], so the hero's own view never shows between two shots.
func _next(picture: Callable) -> void:
	hud.set_fade(1.0)
	cut()
	picture.call()
	hud.fade(0.0, 0.6)


## Sets the objective from the mission data: "objectives": {"key": "Text"}.
func objective(key: String, marker: Variant = null) -> void:
	var objectives: Dictionary = data.get("objectives", {})
	hud.set_objective(str(objectives.get(key, key)), marker, str(objectives.get(key + "_sub", "")))


## Waits until [param condition] returns true.
func until(condition: Callable, poll: float = 0.15) -> void:
	while not condition.call():
		if ended:
			await _never
		var t := Timer.new()
		t.one_shot = true
		t.wait_time = poll
		add_child(t)
		t.start()
		await t.timeout
		t.queue_free()
	if ended:
		await _never


## Waits until the player stands within [param radius] of [param pos].
func reach(pos: Vector3, radius: float = 3.0) -> void:
	_trace("reach %s within %.0f m" % [str(pos.round()), radius])
	if autoplay:
		await wait(0.1)
		place_player(pos + Vector3(0, 0.3, 0), player.rotation.y)
		await wait(0.1)
		return
	await until(func() -> bool:
		var d := player.global_position - pos
		return Vector2(d.x, d.z).length() <= radius and absf(d.y) < 4.0)


## Waits until every soldier in [param group] is dead. Left alone by them for
## a while with some still alive, the hero is shown where the nearest is.
func all_dead(group: Array) -> void:
	_trace("all_dead (%d)" % group.size())
	if autoplay:
		for s: Soldier in group:
			if is_instance_valid(s) and s.is_alive():
				s.kill()
				await wait(0.02)
	const POLL := 0.2
	var alone := [0.0]
	# (Whether he has been shown one, and whom.)
	var shown: Array = [false, null]
	await until(func() -> bool:
		var left := nearest_living(group, player.global_position)
		# Once he has been shown one, the marker goes from him who falls to the
		# next: over a dead man it would keep the hero from those who still fight.
		if shown[0] and not (is_instance_valid(shown[1]) and (shown[1] as Soldier).is_alive()):
			shown[0] = left != null
			shown[1] = left
			hud.point_to(left)
		if left == null:
			return true
		if left.global_position.distance_to(player.global_position) < float(Data.tune("objective.far_from", 18.0)):
			alone[0] = 0.0
		else:
			# The fight has left him, and somebody of it still lives: there.
			alone[0] += POLL
			if alone[0] >= float(Data.tune("objective.point_out_after", 8.0)):
				shown[0] = true
				shown[1] = left
				hud.point_to(left)
		return false, POLL)


## The one of [param group] who lives and stands nearest to [param from], or
## null when they are all dead.
static func nearest_living(group: Array, from: Vector3) -> Soldier:
	var best: Soldier = null
	for s: Variant in group:
		if not is_instance_valid(s) or not (s as Soldier).is_alive():
			continue
		var man := s as Soldier
		if best == null or from.distance_squared_to(man.global_position) < from.distance_squared_to(best.global_position):
			best = man
	return best


## Waits until the player uses [param item].
func used(item: Interactable) -> void:
	if autoplay:
		await wait(0.1)
		if ended:
			await _never
		if Handwork.has(item.action) and player.is_alive():
			# (The deed is done as at a press; the use comes when his hands get
			# there, as for anyone.)
			player.use.call_deferred(item, item.hold_seconds > 0.0)
		else:
			item.interact(player)
			return
	await item.used
	if ended:
		await _never


## How long his hands take to be free for a deed after the press (s): what he
## holds goes down first (see [method Player.perform]).
const HANDS_UP := 0.2


## Has [param who] do the deed [param kind] (see [method Humanoid.perform]) in
## the scene now playing, and goes on when it is done: at once when the scene is
## skipped, so see to it that things are where the deed leaves them.
func act_out(who: Humanoid, kind: StringName, at: Node3D = null, thing: Node3D = null) -> void:
	if autoplay or _skipping or ended or not is_instance_valid(who):
		return
	who.perform(kind, at, thing)
	await wait(Handwork.seconds(kind) - 0.03)
	if is_instance_valid(who) and who.deed == kind and _skipping:
		who.end_deed()


## Adds something the player can use at a world position. [param action] is
## what his hands do then (see [member Interactable.action]), to
## [param hands_at] where that is another node than this one.
func add_interactable(pos: Vector3, prompt: String, hold: float = 0.0, radius: float = 2.6, focus_height: float = 0.0,
		action: StringName = &"", hands_at: Node3D = null) -> Interactable:
	var it := Interactable.new()
	it.action = action
	it.hands_at = hands_at
	it.prompt = prompt
	it.hold_seconds = hold
	it.radius = radius
	it.focus_height = focus_height
	add_child(it)
	it.global_position = pos
	return it


## Spawns a soldier (see [method Battlefield.spawn]).
func spawn(role_id: String, pos: Vector3, yaw: float = 0.0, opts: Dictionary = {}) -> Soldier:
	return battle.spawn(role_id, pos, yaw, opts)


## Spawns [param count] soldiers scattered round a point. Roles are picked in turn.
func spawn_group(roles: Array, count: int, centre: Vector3, spread: float, yaw: float, opts: Dictionary = {},
		exact: bool = false) -> Array[Soldier]:
	var out: Array[Soldier] = []
	# Phones thin a crowd, but not a number the story names ([param exact]).
	if count > 3 and not exact:
		count = maxi(3, roundi(count * Game.crowd_scale()))
	for i in count:
		var a := TAU * i / maxf(count, 1.0) + randf() * 0.8
		var r := spread * sqrt((i + 1.0) / count)
		var p := centre + Vector3(cos(a) * r, 0.0, sin(a) * r)
		p.y = ground_y(p.x, p.z) + 0.1 if absf(ground_y(p.x, p.z) - centre.y) < 3.0 else centre.y
		var s := spawn(str(roles[i % roles.size()]), p, yaw + randf_range(-0.3, 0.3), opts)
		if s != null:
			out.append(s)
	return out


## Yaw (radians) that faces from one point toward another.
static func yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))


# --- endings ----------------------------------------------------------------------

func _on_player_died() -> void:
	if ended:
		return
	await get_tree().create_timer(1.6).timeout
	fail(text("death_title", "You have fallen"), text("death_text", ""), "text_death_text")


## Ends the mission in defeat. [param voice] names the narration to read.
func fail(title: String, body: String, voice: String = "") -> void:
	if ended:
		return
	ended = true
	_wake.emit()
	player.control_enabled = false
	Sfx.music(&"lament")
	if voice != "" and not autoplay:
		Sfx.speak(id, voice)
	_report("MISSION FAILED (%s)" % title)
	hud.show_end(title, body, end_choices(), false)
	if autoplay or Game.args.has("bot"):
		get_tree().quit(1)


## Ends the mission in victory. [param voice] names the narrated recording
## read over the ending (see [method Sfx.speak]); it must match the body shown.
func complete(title: String, body: String, voice: String = "text_end_text") -> void:
	if ended:
		return
	ended = true
	Game.checkpoint = {}
	_wake.emit()
	player.control_enabled = false
	player.invulnerable = true
	Sfx.music(&"lament")
	if not autoplay:
		Sfx.speak(id, voice)
	_report("MISSION COMPLETE")
	var score := feats_score(feats)
	Game.tell(id, score.x, score.y)
	hud.show_end(title, body + feats_text(), victory_choices(), true)
	if autoplay or Game.args.has("bot"):
		get_tree().quit(0)


## What a victory offers: the next episode of the same poem first, when
## there is one; then its page in the menu, or this one again.
func victory_choices() -> Dictionary:
	var out := {}
	var next := Campaign.next_after(Data.campaigns, id)
	if next != "":
		out["Next: " + str(Campaign.entry(Data.campaigns, next)["name"]).capitalize()] = Game.start_mission.bind(next)
	out["Continue"] = Game.start_menu.bind(Campaign.poem_of(Data.campaigns, id))
	out["Play again"] = retry
	return out


## Loses an optional feat (see [member feats]).
func feat_fail(key: String) -> void:
	if feats.get(key, false):
		feats[key] = false
		_trace("feat lost: " + key)


## How many feats are still held, out of how many.
static func feats_score(held: Dictionary) -> Vector2i:
	var n := 0
	for key: String in held:
		if held[key]:
			n += 1
	return Vector2i(n, held.size())


## The feats as lines for the end card ("" when the mission has none).
func feats_text() -> String:
	if feats.is_empty():
		return ""
	var names: Dictionary = data.get("feats", {})
	var score := feats_score(feats)
	var out := "\n\nFEATS  %d of %d" % [score.x, score.y]
	for key: String in feats:
		out += "\n%s: %s" % [str(names.get(key, key)), "done" if feats[key] else "missed"]
	return out


## A beat of effort, [param beats] times: after a rest the hero's breath is the
## cue, and Use must be pressed within the window. Pressed early, or not at
## all, the beat is lost and comes again. The objective shows the count.
## [param each] is called with the count at every one that is met.
func rhythm(label: String, beats: int, marker: Variant = null, rest: float = 0.9, window: float = 0.7,
		each: Callable = Callable()) -> void:
	var done := 0
	while done < beats and not ended and not autoplay:
		hud.set_objective(label, marker, "%d of %d" % [done, beats])
		var early := false
		var t := 0.0
		while t < rest:
			await get_tree().process_frame
			t += get_process_delta_time()
			if Input.is_action_just_pressed(&"interact"):
				early = true
		if early:
			hud.toast("Too soon. Wait for the breath.", 1.4)
			continue
		rhythm_cue = true
		Sfx.play(&"effort", -2.0)
		var hit := false
		t = 0.0
		while t < window and not ended:
			await get_tree().process_frame
			t += get_process_delta_time()
			if Input.is_action_just_pressed(&"interact"):
				hit = true
				break
		rhythm_cue = false
		if hit:
			done += 1
			Sfx.play(&"rope", -6.0)
			if player.viewmodel != null:
				player.viewmodel.progress = float(done) / beats
			if each.is_valid():
				each.call(done)
		else:
			hud.toast("Too slow.", 1.2)
	hud.set_objective("")


func _report(what: String) -> void:
	print("Figures: %d ms sculpting parts this session" % Humanoid.build_ms)
	print("%s: %s after %.1f s wall, %.0f s game time, kills %d, health %.0f" % [what, id,
		(Time.get_ticks_msec() - _started_ms) * 0.001, (Engine.get_physics_frames() - _started_frame) / 60.0,
		player.kills, player.health])
	if not feats.is_empty():
		var score := feats_score(feats)
		print("Feats: %s %d of %d %s" % [id, score.x, score.y, str(feats)])


## What a defeat offers: the last checkpoint first, when there is one in
## this mission; then starting over, or the menu.
func end_choices() -> Dictionary:
	var out := {}
	if str(Game.checkpoint.get("mission", "")) == id:
		out["From the last checkpoint"] = retry_checkpoint
	out["Start over"] = retry
	out["Main menu"] = Game.start_menu
	return out


## Starts this mission again from the last checkpoint reached in it.
func retry_checkpoint() -> void:
	Game.start_mission(id, str(Game.checkpoint.get("mark", "")))


## Restarts this mission from the beginning.
func retry() -> void:
	Game.start_mission(id)
