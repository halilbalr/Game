class_name Hud
extends CanvasLayer
## In-mission interface: health and stamina, objective and its marker,
## speech, prompts, the watchman's-eye meter, title cards and fades.

var player: Player
var battle: Battlefield
## The mission on screen; asked whether there is anything to skip.
var mission: Mission
var _skip: Label
var _card_tween: Tween
var _meter: float = -1.0
var _meter_label: String = ""
var _meter_tint: Color = SONG
var _meter_bad: bool = true
var _root: Control
## How dark it is behind the middle of what is said out of a scene.
const SHADE := 0.42
## Lines of a speech shown at a time while a scene is filmed.
const SCENE_LINES := 2
## The colour of the Sirens' song in its meter.
const SONG := Color(0.75, 0.6, 0.85)

var _bars: Control
var _objective: Label
var _objective_sub: Label
var _speaker: Label
var _speech: Label
## A soft dark breath behind what is said while he plays, so that it reads
## against sky, sand and sunlit stone alike.
var _speech_shade: TextureRect
var _toast_shade: TextureRect
var _card_shade: TextureRect
## Where speech stands out of a scene: the height of the screen it hangs
## from, and how far from it the name and the words are.
var _speech_home: Array = [1.0, 0.0, 0.0]
var _prompt: Label
var _weapon: Label
var _toast: Label
var _title: Label
## Where the title card's lines stand, from the middle of the screen.
const CARD_BOOK := -150.0
const CARD_TITLE := -110.0
const CARD_TEXT := -4.0
var _subtitle: Label
## The book a mission is told from, over its title.
var _book: Label
var _fade: ColorRect
var _vignette: ColorRect
var _vignette_mat: ShaderMaterial
## The unseen blow told at the edge of the picture (see [method _tell_unseen]).
var _blow := Vector3.ZERO
var _overlay: Control
var _boss: Soldier
var _marker: Variant = null
var _marker_label: String = ""
var _hurt: float = 0.0
var _speech_left: float = 0.0
var _speech_long: float = 0.0
## What is being said, whole, and in the pages a scene shows it in.
var _said: String = ""
var _pages: PackedStringArray = PackedStringArray()
var _toast_left: float = 0.0
## How long the notice has been in sight, and how long is enough to have read
## that it was there (s).
var _toast_seen: float = 0.0
const TOAST_TOLD := 1.0
var _detection: float = 0.0
var _alarm: float = -1.0
var _alarm_total: float = 1.0
var _stealth_visible: bool = false

## Words flashed when the player pulls off a move (see Player.feat).
const FEATS := {&"parry": "PARRIED", &"guard_broken": "GUARD BROKEN", &"riposte": "RIPOSTE", &"combo": "FOURTH BLOW",
	&"bash": "SHIELD BASH", &"takedown": "SILENCED", &"critical": "CRITICAL HIT", &"finisher": "FINISHING BLOW",
	&"aristeia": "ARISTEIA", &"evade": "EVADED", &"felled": "KNOCKED DOWN", &"swept": "LEGS TAKEN", &"slam": "THROWN BACK HARD"}

const VIGNETTE := "
shader_type canvas_item;
uniform float amount = 0.0;
uniform float low_health = 0.0;
// A blow coming from out of sight: which way (x right, y down) and how near.
uniform vec3 blow = vec3(0.0);
void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p * vec2(1.0, 0.8));
	float edge = smoothstep(0.28, 0.72, d);
	float pulse = 0.85 + 0.15 * sin(TIME * 5.0);
	float a = edge * (amount + low_health * pulse * 0.55);
	COLOR = vec4(0.45, 0.01, 0.01, clamp(a, 0.0, 0.85));
	if (blow.z > 0.0) {
		float way = dot(normalize(p + vec2(1e-4)), blow.xy);
		float glow = smoothstep(0.3, 0.62, length(p)) * smoothstep(0.55, 1.0, way) * blow.z;
		COLOR = mix(COLOR, vec4(1.0, 0.55, 0.14, 1.0), glow * 0.75);
	}
}
"


func _init() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VIGNETTE
	_vignette_mat.shader = sh
	_vignette.material = _vignette_mat
	_root.add_child(_vignette)

	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	_root.add_child(_bars)

	var phone := Game.phone
	_objective = Ui.label("", 24, Ui.PALE)
	# (Room on the left for the diamond that _draw_bars sets before it.)
	_objective.position = Vector2(72, 22) if phone else Vector2(80, 40)
	_objective.size = Vector2(900, 34)
	_root.add_child(_objective)
	_objective_sub = Ui.label("", 17, Ui.DIM, false)
	_objective_sub.position = Vector2(42, 60) if phone else Vector2(50, 76)
	_objective_sub.size = Vector2(900, 26)
	_root.add_child(_objective_sub)

	_speaker = Ui.label("", 22, Ui.GOLD)
	_speaker.add_theme_font_override("font", Ui.display())
	_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech = Ui.label("", 27, Ui.PALE)
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Game.mobile:
		# Thumbs and buttons own the bottom of a phone screen: speech goes up top.
		_speaker.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_speaker.position = Vector2(-450, 126) if phone else Vector2(-430, 192)
		_speaker.size = Vector2(900, 30) if phone else Vector2(860, 30)
		_speech.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_speech.position = Vector2(-450, 160) if phone else Vector2(-430, 224)
		_speech.size = Vector2(900, 130) if phone else Vector2(860, 130)
		_speech.add_theme_font_size_override("font_size", Ui.fs(24))
	else:
		_speaker.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_speaker.position = Vector2(-700, -238)
		_speaker.size = Vector2(1400, 30)
		_speech.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_speech.position = Vector2(-640, -204)
		_speech.size = Vector2(1280, 110)
	_speech_shade = TextureRect.new()
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	soft.gradient.colors = PackedColorArray([Color(0, 0, 0, SHADE), Color(0, 0, 0, SHADE * 0.7), Color(0, 0, 0, 0)])
	_speech_shade.texture = soft
	_speech_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_speech_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_speech_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_shade = _speech_shade.duplicate() as TextureRect
	_root.add_child(_speech_shade)
	_root.add_child(_toast_shade)
	_root.add_child(_speaker)
	_root.add_child(_speech)
	_speech_home = [_speech.anchor_top, _speaker.offset_top, _speech.offset_top]

	_prompt = Ui.label("", 22, Ui.PALE, false)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(-400, 70)
	_prompt.size = Vector2(800, 30)
	_root.add_child(_prompt)

	_weapon = Ui.label("", 20, Ui.DIM)
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon.size = Vector2(512, 30)
	if phone:
		# The top right is Pause and Skip, the bottom right the buttons: the
		# weapon is named along the bottom edge, between the thumbs.
		_weapon.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_weapon.position = Vector2(-270, -40)
		_weapon.size = Vector2(480, 30)
	elif Game.mobile:
		# Clear of the buttons: top right, left of the pause button.
		_weapon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_weapon.position = Vector2(-760, 46)
	else:
		_weapon.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_weapon.position = Vector2(-560, -84)
	_root.add_child(_weapon)

	_toast = Ui.label("", 21, Ui.PALE, false)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if phone:
		# The top of a phone screen belongs to speech: notices go between the thumbs.
		_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_toast.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_toast.position = Vector2(-270, -128)
		_toast.size = Vector2(480, 80)
	else:
		_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_toast.position = Vector2(-500, 150)
		_toast.size = Vector2(1000, 28)
	_root.add_child(_toast)
	# Read against white rock and against the night alike.
	for l: Label in [_objective, _objective_sub, _speech, _prompt, _weapon, _toast]:
		l.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.02, 0.75))
		l.add_theme_constant_override("outline_size", 5)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)

	_card_shade = _speech_shade.duplicate() as TextureRect
	_card_shade.modulate.a = 0.0
	_root.add_child(_card_shade)
	_title = Ui.label("", 68, Ui.GOLD)
	_title.set_anchors_preset(Control.PRESET_CENTER)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position = Vector2(-900, CARD_TITLE)
	_title.size = Vector2(1800, 90)
	_title.modulate.a = 0.0
	_root.add_child(_title)
	_book = Ui.label("", 22, Ui.PALE)
	_book.add_theme_font_override("font", Ui.display())
	_book.set_anchors_preset(Control.PRESET_CENTER)
	_book.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_book.position = Vector2(-900, CARD_BOOK)
	_book.size = Vector2(1800, 34)
	_book.modulate.a = 0.0
	_root.add_child(_book)
	_subtitle = Ui.label("", 26, Ui.PALE)
	_subtitle.set_anchors_preset(Control.PRESET_CENTER)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.position = Vector2(-620, CARD_TEXT)
	_subtitle.size = Vector2(1240, 220)
	_subtitle.modulate.a = 0.0
	_root.add_child(_subtitle)

	# On a touch screen the SKIP button is drawn by TouchControls instead.
	_skip = Ui.label("Enter   skip", 19, Ui.DIM, false)
	_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.position = Vector2(-348, -64)
	_skip.size = Vector2(300, 28)
	_skip.visible = false
	_root.add_child(_skip)


## Connects the HUD to the player and the battle it reports on.
func bind(p: Player, b: Battlefield) -> void:
	player = p
	battle = b
	player.damaged.connect(func(amount: float, blocked: bool) -> void:
		_hurt = clampf(_hurt + (0.12 if blocked else 0.25 + amount / 60.0), 0.0, 1.0))
	player.weapon_changed.connect(func(_id: String) -> void: _refresh_weapon())
	player.feat.connect(func(what: StringName) -> void:
		if FEATS.has(what):
			toast(FEATS[what], 1.1))
	_refresh_weapon()


func _refresh_weapon() -> void:
	var id := player.current_weapon()
	var w: Dictionary = Data.weapons.get(id, {})
	var text := str(w.get("name", ""))
	if id != "" and w.has("greek"):
		text += "  ·  " + str(w["greek"])
	if "spear" in player.weapons:
		text += "     spears %d" % player.spears
	if "bow" in player.weapons:
		text += "     arrows %d" % player.arrows
	_weapon.text = text


## Sets the objective line. [param marker] is a Vector3, a Node3D, or null.
func set_objective(text: String, marker: Variant = null, sub: String = "") -> void:
	if text != _objective.text and text != "":
		Sfx.play(&"objective", -8.0)
	if text != _objective.text and _toast_seen > TOAST_TOLD:
		# (What was said of the last thing to do is not said of the next.)
		_toast_left = 0.0
	_objective.text = text
	_objective_sub.text = sub
	_marker = marker
	_marker_label = ""


## Moves the marker to [param node]; the objective stays as it is.
func point_to(node: Node3D) -> void:
	_marker = node


## The objective line as shown.
func objective_text() -> String:
	return _objective.text


## Whether a line is on the screen.
func speaking() -> bool:
	return _speech_left > 0.0


## World position of the objective marker, or Vector3.INF when there is none.
func marker_position() -> Vector3:
	if _marker is Vector3:
		return _marker
	# (What it stood over may have gone since.)
	if is_instance_valid(_marker) and _marker is Node3D:
		return (_marker as Node3D).global_position
	return Vector3.INF


## Shows a line of speech for [param seconds].
func say(speaker: String, text: String, seconds: float) -> void:
	_speaker.text = speaker.to_upper()
	_speech.text = text
	_said = text
	_pages = PackedStringArray()
	_speech_left = seconds
	_speech_long = seconds


## Keeps speech off the faces while a scene is filmed: under the picture, in
## the letterbox's lower bar of [param bar] pixels, or at the picture's foot
## where the bar is too low for it (a phone's wide screen). Out of a scene it
## has its own place again.
func _place_speech(bar: float) -> void:
	_turn_speech(bar > 0.0)
	if bar <= 0.0:
		_stand(_speaker, _speech_home[0], _speech_home[1])
		_stand(_speech, _speech_home[0], _speech_home[2])
		return
	var name_height := _speaker.get_line_height() + 2.0
	var block := name_height + _speech.get_line_height() * clampi(_speech.get_line_count(), 1, SCENE_LINES)
	var top := -bar + (bar - block) * 0.5 if block + 8.0 <= bar else -bar - block - 10.0
	_stand(_speaker, 1.0, top)
	_stand(_speech, 1.0, top + name_height)


## A long speech in a scene is read as in a film: no more than
## [constant SCENE_LINES] lines at a time, the next page when the voice has
## come so far. Out of a scene the whole of it is shown.
func _turn_speech(filmed: bool) -> void:
	if _said == "":
		return
	if not filmed:
		if not _pages.is_empty():
			_pages = PackedStringArray()
			_speech.text = _said
		return
	if _pages.is_empty():
		_pages = _paged(_said)
	var spoken := (1.0 - _speech_left / _speech_long) * _said.length() if _speech_long > 0.0 else 0.0
	var page := 0
	var before := 0
	while page < _pages.size() - 1 and spoken >= before + _pages[page].length():
		before += _pages[page].length() + 1
		page += 1
	if _speech.text != _pages[page]:
		_speech.text = _pages[page]


## [param text] in as few pages as hold it, none over [constant SCENE_LINES]
## lines as the speech is set on this screen.
func _paged(text: String) -> PackedStringArray:
	_speech.text = text
	var n := maxi(ceili(_speech.get_line_count() / float(SCENE_LINES)), 1)
	for more in 3:
		var pages := pages_of(text, n + more)
		var fits := true
		for page in pages:
			_speech.text = page
			fits = fits and _speech.get_line_count() <= SCENE_LINES
		if fits or more == 2:
			return pages
	return PackedStringArray([text])


## [param text] parted between words into [param n] pages of about one length,
## where a sentence or a clause ends if one ends nearby: no page is left with
## the last word alone.
static func pages_of(text: String, n: int) -> PackedStringArray:
	var out := PackedStringArray()
	var from := 0
	for page in n - 1:
		var fair := (text.length() - from) / float(n - page)
		var best := -1
		var worst := INF
		var at := text.find(" ", from)
		while at >= 0:
			var off := absf(at - from - fair) / fair
			var end := text[at - 1] if at > 0 else ""
			var cost := off - (0.22 if end in [".", "!", "?"] else (0.14 if end in [",", ";", ":"] else 0.0))
			if cost < worst:
				worst = cost
				best = at
			at = text.find(" ", at + 1)
		if best < 0:
			break
		out.append(text.substr(from, best - from))
		from = best + 1
	out.append(text.substr(from))
	return out


## Sets a line of the interface [param top] pixels from the height
## [param anchor] of the screen (0 its top, 1 its foot).
func _stand(l: Label, anchor: float, top: float) -> void:
	if l.anchor_top == anchor and l.offset_top == top:
		return
	var height := l.size.y
	l.anchor_top = anchor
	l.anchor_bottom = anchor
	l.offset_top = top
	l.offset_bottom = top + height


## Clears any speech on screen.
func hush() -> void:
	_speech_left = 0.0


## A brief notice at the top of the screen.
func toast(text: String, seconds: float = 2.5) -> void:
	_toast.text = text
	_toast_left = seconds
	_toast_seen = 0.0


## Shows or hides the watchman's-eye meter.
func set_stealth(visible_now: bool, detection: float = 0.0, alarm_left: float = -1.0, alarm_total: float = 1.0) -> void:
	_stealth_visible = visible_now
	_detection = detection
	_alarm = alarm_left
	_alarm_total = alarm_total


## Shows a named bar at the top of the screen, 0 to 1 ([param value] < 0 hides
## it), in [param tint]; one that is bad for him ([param bad]) reddens as it
## fills.
func set_meter(label: String, value: float, tint: Color = SONG, bad: bool = true) -> void:
	_meter_label = label
	_meter = value
	_meter_tint = tint
	_meter_bad = bad


## Names a great enemy at the top of the screen (null to clear).
func set_boss(s: Soldier) -> void:
	_boss = s


## Fades the screen to black ([param alpha] 1) or back (0).
func fade(alpha: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, seconds)
	await tw.finished


## Sets the fade level at once.
func set_fade(alpha: float) -> void:
	_fade.color.a = alpha


## How dark the picture is faded: 0 clear, 1 black.
func darkness() -> float:
	return _fade.color.a


## Brings up a title with a few lines beneath it. It stays until
## [method hide_card]. With [param low] it stands at the foot of the picture,
## clear of whoever is in it.
func show_card(title: String, text: String, book: String = "", low: bool = false) -> void:
	_title.text = title
	_subtitle.text = text
	_book.text = book
	var down := 0.0
	if low:
		var half := _root.size.y * 0.5
		var words := _subtitle.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, _subtitle.size.x,
			_subtitle.get_theme_font_size("font_size"))
		# Above the lower bar of the letterbox.
		var bar := maxf((_root.size.y - _root.size.x / Cinema.SCOPE) * 0.5, _root.size.y * 0.04)
		down = maxf(half - bar - 18.0 - words.y * 1.15, 0.0)
	_book.position.y = CARD_BOOK + _root.size.y * 0.5 + down
	_title.position.y = CARD_TITLE + _root.size.y * 0.5 + down
	_subtitle.position.y = CARD_TEXT + _root.size.y * 0.5 + down
	# Gold letters over a sunlit hull are not read without it.
	var tall := _subtitle.position.y + _subtitle.get_line_height() * _subtitle.get_line_count() - _book.position.y
	_card_shade.size = Vector2(_subtitle.size.x * 1.35, tall * 1.7)
	_card_shade.position = Vector2(_subtitle.position.x + _subtitle.size.x * 0.5, _book.position.y + tall * 0.5) - _card_shade.size * 0.5
	if _card_tween != null:
		_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(_book, "modulate:a", 1.0, 0.8)
	_card_tween.parallel().tween_property(_card_shade, "modulate:a", 1.0, 1.2)
	_card_tween.parallel().tween_property(_title, "modulate:a", 1.0, 1.2)
	_card_tween.parallel().tween_property(_subtitle, "modulate:a", 1.0, 1.8)


## Fades the title card out over [param seconds].
func hide_card(seconds: float = 1.2) -> void:
	if _card_tween != null:
		_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(_title, "modulate:a", 0.0, seconds)
	_card_tween.parallel().tween_property(_subtitle, "modulate:a", 0.0, seconds)
	_card_tween.parallel().tween_property(_book, "modulate:a", 0.0, seconds)
	_card_tween.parallel().tween_property(_card_shade, "modulate:a", 0.0, seconds)
	await _card_tween.finished


## Shows the end-of-mission panel. [param buttons] maps label -> Callable.
func show_end(title: String, text: String, buttons: Dictionary, success: bool) -> void:
	if _overlay != null:
		_overlay.queue_free()
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	var width := 1100.0 if Game.phone else 900.0
	box.custom_minimum_size = Vector2(width, 0)
	centre.add_child(box)
	var t := Ui.label(title, 54, Ui.GOLD if success else Ui.BLOOD.lightened(0.25))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var body := Ui.label(text, 24, Ui.PALE)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(width, 0)
	box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var first: Button = null
	for label: String in buttons:
		var btn := Ui.button(label, 24)
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.custom_minimum_size = Vector2(260, 0)
		btn.pressed.connect(buttons[label])
		row.add_child(btn)
		if first == null:
			first = btn
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if first != null:
		first.grab_focus()


## A blow wound up at the hero by a man he cannot see glows at that edge of the
## picture, the stronger the nearer it is to falling.
func _tell_unseen(delta: float) -> void:
	var most := 0.0
	var where := Vector2.ZERO
	var show := float(Data.tune("combat.unseen_warning", 1.0))
	if show > 0.0 and player.is_alive() and player.control_enabled and mission != null and mission.battle != null:
		var view := player.camera.global_basis
		var size := get_viewport().get_visible_rect().size
		var half := atan(tan(deg_to_rad(player.camera.fov) * 0.5) * size.x / maxf(size.y, 1.0)) * 0.92
		for man in mission.battle.soldiers:
			if not is_instance_valid(man) or man.side == player.side:
				continue
			var near := (man as Soldier).aiming_at(player)
			if near > most:
				var at := Tactics.beyond_view(player.camera.global_position, view, (man as Soldier).eye_position(), half)
				if at != Vector2.ZERO:
					most = near
					where = at
	_blow.z = move_toward(_blow.z, most * show, delta * (9.0 if most > _blow.z else 4.0))
	if most > 0.0:
		_blow.x = where.x
		_blow.y = where.y
	_vignette_mat.set_shader_parameter("blow", _blow)


func _process(delta: float) -> void:
	# Counted in game time, so a line stays up through a pause.
	_speech_left = maxf(_speech_left - delta, 0.0)
	# In a scene there is the picture and what is said, and nothing else: a
	# notice waits till it is over.
	var bar := mission.cinema.bar_height() if mission != null and mission.cinema != null else 0.0
	if bar <= 0.0:
		_toast_left = maxf(_toast_left - delta, 0.0)
		_toast_seen += delta
	_objective.visible = bar <= 0.0
	_objective_sub.visible = bar <= 0.0
	_place_speech(bar)
	_speaker.visible = _speech_left > 0.0
	_speech.visible = _speech_left > 0.0
	_shade(_speech_shade, _speech, _speech.visible and bar <= 0.0)
	_toast.visible = _toast_left > 0.0 and not (mission != null and mission.cinema != null and mission.cinema.barred())
	_shade(_toast_shade, _toast, _toast.visible)
	_skip.visible = not Game.mobile and mission != null and mission.can_skip()
	# No weapon name over a scene: it is gear, not the story.
	_weapon.visible = bar <= 0.0 and not (mission != null and mission.can_skip())
	_hurt = maxf(_hurt - delta * 0.9, 0.0)
	if player != null:
		_vignette_mat.set_shader_parameter("amount", _hurt)
		_tell_unseen(delta)
		var frac := player.health / maxf(player.max_health, 1.0)
		_vignette_mat.set_shader_parameter("low_health", clampf((0.4 - frac) / 0.4, 0.0, 1.0) if player.is_alive() else 1.0)
		var focus := player.focus
		if player.takedown_target != null and player.control_enabled and not player.is_taking_down():
			_prompt.text = ("USE:  %s" if Game.mobile else "[E]  %s") % "Silent takedown"
		elif player.finish_target != null and player.control_enabled and not player.is_taking_down():
			_prompt.text = ("STRIKE:  %s" if Game.mobile else "[Strike]  %s") % "Finish him"
		elif focus != null and player.control_enabled and player.deed == &"":
			if Game.mobile:
				_prompt.text = ("Hold USE:  %s" if focus.hold_seconds > 0.0 else "USE:  %s") % focus.prompt
			else:
				_prompt.text = ("Hold [E]  %s" if focus.hold_seconds > 0.0 else "[E]  %s") % focus.prompt
		elif Game.web and not Game.mobile and not Game.free_look and player.control_enabled \
				and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused \
				and get_viewport().get_camera_3d() == player.camera and bar <= 0.0:
			_prompt.text = "Click to take control"
		else:
			_prompt.text = ""
	_bars.queue_redraw()


## Lays [param shade] behind the words of [param said] themselves, however many
## lines of them there are, while [param on].
func _shade(shade: TextureRect, said: Label, on: bool) -> void:
	shade.visible = on
	if not on:
		return
	var tall := said.get_line_height() * said.get_line_count()
	var wide := minf(said.get_theme_font("font").get_string_size(said.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		said.get_theme_font_size("font_size")).x, said.size.x)
	var low := said.size.y - tall * 0.5 if said.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM else tall * 0.5
	shade.size = Vector2(wide * 1.3 + 120.0, tall * 2.0 + 60.0)
	shade.position = said.position + Vector2(said.size.x * 0.5, low) - shade.size * 0.5


func _draw_bars() -> void:
	if player == null:
		return
	var vp := _bars.size
	# Between the film's bars there are no gauges, whoever's eyes we see through.
	var in_scene := mission != null and mission.cinema != null and mission.cinema.bar_height() > 0.0
	if _objective.text != "" and not in_scene:
		# Drawn rather than typed: the bundled faces have no diamond glyph.
		var d := _objective.position + Vector2(-20.0, _objective.size.y * 0.5 + 2.0)
		_bars.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -9), d + Vector2(8, 0), d + Vector2(0, 9), d + Vector2(-8, 0)]), Ui.GOLD)
	var hidden := not player.control_enabled and not player.is_alive()
	# A film shot is not the hero's eye: no aim point or gauges over a face.
	hidden = hidden or get_viewport().get_camera_3d() != player.camera or in_scene
	if not hidden:
		# Health and stamina: bottom left, or under the objective where thumbs do not cover them.
		var x := 48.0
		var y := vp.y - 78.0
		if Game.mobile:
			y = 100.0 if Game.phone else 122.0
		var w := 300.0
		_bars.draw_rect(Rect2(x - 2, y - 2, w + 4, 16), Color(0, 0, 0, 0.55))
		_bars.draw_rect(Rect2(x, y, w * clampf(player.health / player.max_health, 0.0, 1.0), 12), Color(0.62, 0.10, 0.07))
		_bars.draw_rect(Rect2(x - 2, y - 2, w + 4, 16), Ui.BRONZE, false, 1.5)
		_bars.draw_rect(Rect2(x - 2, y + 20, w * 0.8 + 4, 9), Color(0, 0, 0, 0.5))
		_bars.draw_rect(Rect2(x, y + 22, w * 0.8 * clampf(player.stamina / player.max_stamina, 0.0, 1.0), 5), Ui.GOLD)
		# Prowess: it fills in a fight, and a full meter is his day of glory. The
		# state is written out as well as shown in colour (see Prowess).
		var pm: Prowess = player.prowess
		_bars.draw_rect(Rect2(x - 2, y + 30, w * 0.8 + 4, 9), Color(0, 0, 0, 0.5))
		var fill := Color(0.95, 0.72, 0.25) if pm.active() else Color(0.56, 0.42, 0.2)
		_bars.draw_rect(Rect2(x, y + 32, w * 0.8 * clampf(pm.meter, 0.0, 1.0), 5), fill)
		if pm.active():
			# A dark backing, as the bars have, so the words read on any ground.
			_bars.draw_rect(Rect2(x + w * 0.8 + 8.0, y + 30.0, 104.0, 18.0), Color(0, 0, 0, 0.55))
			_bars.draw_string(Ui.display(), Vector2(x + w * 0.8 + 12.0, y + 44.0), "ARISTEIA", HORIZONTAL_ALIGNMENT_LEFT, -1,
				Ui.fs(15), Ui.GOLD)
		# Aim point; none while the hands are busy at something.
		var c := vp * 0.5
		if player.action == &"" and not player.is_taking_down():
			_bars.draw_circle(c, 2.6, Color(0, 0, 0, 0.5))
			_bars.draw_circle(c, 1.6, Color(1, 1, 1, 0.85))
		# Hold-to-use ring.
		if player.hold_progress > 0.0:
			_bars.draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * player.hold_progress, 40, Ui.GOLD, 4.0, true)
	# Objective marker.
	var target := marker_position()
	if target != Vector3.INF and not _marker is Vector3:
		target += Vector3(0, 2.2, 0)
	if target != Vector3.INF and player.camera != null and player.is_alive() and not in_scene:
		var cam := player.camera
		var dist := cam.global_position.distance_to(target)
		# Too close, or level with the lens (it cannot be projected there).
		if dist < 0.6 or absf((cam.global_transform.affine_inverse() * target).z) < 0.01:
			return
		var behind := cam.is_position_behind(target)
		var sp := cam.unproject_position(target)
		var margin := 60.0
		if behind:
			sp = vp - sp
			sp.y = vp.y - margin
		sp.x = clampf(sp.x, margin, vp.x - margin)
		sp.y = clampf(sp.y, margin + 60.0, vp.y - margin)
		var pts := PackedVector2Array([sp + Vector2(0, -9), sp + Vector2(8, 0), sp + Vector2(0, 9), sp + Vector2(-8, 0)])
		_bars.draw_colored_polygon(pts, Color(0.86, 0.68, 0.36, 0.9))
		_bars.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0, 0, 0, 0.7), 1.5)
		_word(Ui.sans(), sp + Vector2(-40, 30), "%d m" % int(dist), 80, 16, Color(0.93, 0.89, 0.80, 0.9))
	# Watchman's eye.
	if _stealth_visible and player.is_alive():
		var c := Vector2(vp.x * 0.5, 64.0)
		var open := clampf(_detection, 0.0, 1.0)
		var col := Ui.PALE.lerp(Ui.BLOOD.lightened(0.3), open)
		var pts := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			pts.append(c + Vector2(lerpf(-34.0, 34.0, t), -sin(t * PI) * (4.0 + 12.0 * open)))
		for i in 25:
			var t := 1.0 - i / 24.0
			pts.append(c + Vector2(lerpf(-34.0, 34.0, t), sin(t * PI) * (4.0 + 12.0 * open)))
		_bars.draw_polyline(pts, col, 2.0, true)
		_bars.draw_circle(c, 2.0 + 5.0 * open, col)
		var word := "UNSEEN"
		if _alarm >= 0.0:
			word = "SILENCE HIM"
		elif open > 0.45:
			word = "SUSPECTED"
		_word(Ui.display(), c + Vector2(-100, 42), word, 200, 16, col)
		if _alarm >= 0.0:
			var bw := 220.0
			_bars.draw_rect(Rect2(c.x - bw * 0.5, c.y + 52, bw, 6), Color(0, 0, 0, 0.6))
			_bars.draw_rect(Rect2(c.x - bw * 0.5, c.y + 52, bw * clampf(_alarm / _alarm_total, 0.0, 1.0), 6), Ui.BLOOD.lightened(0.2))
	# A named meter (the pull of the Sirens' song).
	if _meter >= 0.0 and not _meter_label.is_empty() and player.is_alive() and not in_scene:
		var bw := 420.0
		var bx := vp.x * 0.5 - bw * 0.5
		var by := 54.0
		_word(Ui.display(), Vector2(bx, by - 8), _meter_label, bw, 20, Ui.GOLD)
		_bars.draw_rect(Rect2(bx - 2, by, bw + 4, 12), Color(0, 0, 0, 0.6))
		_bars.draw_rect(Rect2(bx, by + 2, bw * clampf(_meter, 0.0, 1.0), 8), _meter_tint.lerp(Ui.BLOOD.lightened(0.2), _meter) if _meter_bad else _meter_tint)
		_bars.draw_rect(Rect2(bx - 2, by, bw + 4, 12), Ui.BRONZE, false, 1.5)
	# A great enemy's name and strength.
	if _boss != null and is_instance_valid(_boss) and _boss.is_alive() and not in_scene:
		var bw := 520.0
		var bx := vp.x * 0.5 - bw * 0.5
		var by := 112.0 if _stealth_visible else 54.0
		_word(Ui.display(), Vector2(bx, by - 8), _boss.display_name.to_upper(), bw, 22, Ui.GOLD)
		_bars.draw_rect(Rect2(bx - 2, by, bw + 4, 12), Color(0, 0, 0, 0.6))
		_bars.draw_rect(Rect2(bx, by + 2, bw * clampf(_boss.health / _boss.max_health, 0.0, 1.0), 8), Color(0.62, 0.10, 0.07))
		_bars.draw_rect(Rect2(bx - 2, by, bw + 4, 12), Ui.BRONZE, false, 1.5)


## Writes [param word] over the world, centred in [param wide] from
## [param at], with a dark edge so that it reads on any ground.
func _word(font: Font, at: Vector2, word: String, wide: float, size: int, color: Color) -> void:
	_bars.draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, wide, Ui.fs(size), 6, Color(0, 0, 0, 0.75 * color.a))
	_bars.draw_string(font, at, word, HORIZONTAL_ALIGNMENT_CENTER, wide, Ui.fs(size), color)
