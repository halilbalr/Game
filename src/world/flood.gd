class_name Flood
extends Node
## The Scamander in its anger (Iliad 21.234-271): the water rises on the hero,
## the stream takes hold of him, and great waves come down on him one at a
## time. A wave is heard far up the river bed and seen before it arrives; met
## behind the shield, facing it, it breaks on him; otherwise it takes him off
## his feet and rolls him down the river.
##
## [codeblock]
## var flood := Flood.new()
## add_child(flood)
## flood.setup(player, battle, tuning)
## await flood.swell(0.5, 4.0)
## var met: bool = await flood.wave()
## flood.ebb(6.0)
## [/codeblock]

## Emitted as a wave reaches him: true when he met it behind his shield.
signal broke(met: bool)

const DEBRIS := 7
## How much of the picture the mud takes with his eyes under it, and how fast
## it clears again (a second).
const UNDER := 0.97
const CLEARS := 3.5

var player: Player
var battle: Battlefield
var lens: LensWater
## Its numbers (a mission's "tuning"): see [method _n].
var tune: Dictionary = {}
## How hard the stream pulls, 0 to 1 (see "current" and "undertow").
var pull: float = 0.0
## Seconds until the wave under way reaches him; negative when none is.
var due: float = -1.0
var _river: River
var _tint: ColorRect
var _floating: Array[Node3D] = []


## Its number [param key] from the mission's table: rise (m), wave_height (m),
## wave_speed (m/s), wave_from (m up the river it is first seen), current
## and undertow (m/s, down the river and back to the middle of it),
## undertow_until (m: deeper than this it lets him
## up again, so that it never carries him under), wave_hurt, wave_down (s), wave_push (m/s), wave_facing (how squarely he
## must face it, as a cosine), wave_stamina.
func _n(key: String, fallback: float) -> float:
	return float(tune.get(key, fallback))


func setup(p: Player, b: Battlefield, numbers: Dictionary) -> void:
	player = p
	battle = b
	tune = numbers
	_river = River.here
	lens = LensWater.new()
	add_child(lens)
	var over := CanvasLayer.new()
	over.layer = 4
	add_child(over)
	_tint = ColorRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color(0.13, 0.095, 0.05, 0.0)
	over.add_child(_tint)


## The water rises by [param metres] over [param seconds].
func swell(metres: float, seconds: float) -> void:
	var z := player.global_position.z
	_river.widen(metres + 0.2, z + 70.0, z - 70.0)
	_strew()
	var tw := create_tween().set_parallel()
	tw.tween_property(_river, "rise", metres, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_river, "fury", 1.0, seconds)
	tw.tween_property(self, "pull", 1.0, seconds)
	await tw.finished


## The river gives him up, and falls back into its bed.
func ebb(seconds: float) -> void:
	due = -1.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_river, "rise", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_river, "fury", 0.0, seconds)
	tw.tween_property(self, "pull", 0.0, seconds * 0.4)
	tw.tween_method(func(h: float) -> void: _river.bore = Vector4(_river.bore.x, h, _river.bore.z, _river.bore.w), _river.bore.y, 0.0, 0.6)


## One great wave, down the river and over him. Returns true when he met it.
func wave() -> bool:
	var speed := _n("wave_speed", 9.5)
	var from := _n("wave_from", 46.0)
	var height := _n("wave_height", 1.05)
	var crest := player.global_position.z + from
	var state := {"met": false, "hit": false, "roared": false}
	due = from / speed
	var spray := Impact.crest_spray(self, _n("spray_wide", 16.0), River.downstream(crest))
	while _river != null and is_inside_tree():
		var dt := get_physics_process_delta_time()
		crest -= speed * dt
		var ahead := crest - player.global_position.z
		var up := clampf((from - ahead) / 12.0, 0.0, 1.0)
		if state["hit"]:
			up *= clampf(1.0 + (ahead + 14.0) / 24.0, 0.0, 1.0)
		_river.bore = Vector4(crest, height * up, 7.0, 2.4)
		spray.global_position = _river.crest_at(TroyLayout.scamander_x(crest))
		spray.amount_ratio = up
		due = ahead / speed if ahead > 0.0 else -1.0
		# The roar of it is at its height as it breaks (3.1 s into the sound).
		if not state["roared"] and due < 3.1:
			state["roared"] = true
			Sfx.play_at(&"flood", player.global_position + Vector3(0.0, 0.5, 6.0), 3.0)
		if not state["hit"] and ahead < 0.9:
			state["hit"] = true
			state["met"] = _meet()
			broke.emit(state["met"])
		if ahead < -44.0 or up <= 0.0 and state["hit"]:
			break
		await get_tree().physics_frame
	if _river != null:
		_river.bore = Vector4(0.0, 0.0, 7.0, 2.4)
	# What it has thrown falls first. (Left in the middle of it, there is no tree
	# to wait in, and the spray goes with the flood.)
	spray.emitting = false
	if is_inside_tree():
		get_tree().create_timer(spray.lifetime).timeout.connect(spray.queue_free)
	return state["met"]


## The wave is on him. True when he is behind his shield and facing it.
func _meet() -> bool:
	var at := player.global_position
	if River.depth_at(at) < 0.25 or not player.is_alive():
		return true
	var upstream := -River.downstream(at.z)
	var facing := (-player.global_basis.z).dot(upstream)
	var met := player.blocking and facing > _n("wave_facing", 0.45)
	var down := River.downstream(at.z)
	for i in 4:
		Impact.splash(battle, at + upstream * 0.6 + upstream.cross(Vector3.UP) * (i - 1.5) * 0.5, 1.5)
	if met:
		lens.splash(0.7)
		player.stamina = maxf(player.stamina - _n("wave_stamina", 18.0), 0.0)
		player.jar(0.45)
		player.velocity += down * 2.6
		Sfx.play(&"block", -2.0)
	else:
		lens.splash(1.0)
		player.bowl_over(down * _n("wave_push", 6.5), _n("wave_down", 1.5), _n("wave_hurt", 16.0) * Game.damage_taken_scale())
	Sfx.play(&"wade", 0.0)
	return met


func _physics_process(_delta: float) -> void:
	if player == null or _river == null:
		return
	var at := player.global_position
	var deep := player.wading
	if pull <= 0.0 or deep <= 0.1 or player.staged:
		player.carried = Vector3.ZERO
	else:
		# Down the river, and off the banks toward the middle of it.
		var hold := clampf(deep / 0.9, 0.0, 1.0) * pull
		var out := at.x - TroyLayout.scamander_x(at.z)
		var braced := 0.45 if player.blocking else 1.0
		player.carried = River.downstream(at.z) * _n("current", 1.3) * hold * braced \
			+ Vector3(-signf(out), 0.0, 0.0) * _n("undertow", 0.7) * hold * clampf(absf(out) / 5.0, 0.0, 1.0) \
			* (1.0 if deep < _n("undertow_until", 1.15) else -0.6)


func _process(delta: float) -> void:
	if player == null or _river == null:
		return
	# His eyes under the water: brown, and nothing to be seen in it.
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var under := _river.level_at(eye.z) + _river.wave_at(eye.z) - eye.y if River.depth_at(eye) > 0.0 else -1.0
	var k := clampf(under / 0.12 + 0.3, 0.0, 1.0) if under > -0.03 else 0.0
	if k > 0.0 and _tint.color.a <= 0.0:
		lens.splash(1.0)
	# It closes over them at once, and runs off them more slowly.
	_tint.color.a = maxf(k * UNDER, move_toward(_tint.color.a, 0.0, delta * CLEARS))


## Branches and planks torn loose, coming down with the water.
func _strew() -> void:
	if not _floating.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in DEBRIS:
		var gb := GeoBuilder.new()
		gb.chunk_size = 0.0
		var long := rng.randf_range(1.2, 3.4)
		var thick := rng.randf_range(0.06, 0.15)
		gb.cylinder(&"wood", Vector3(0, -long * 0.5, 0), thick, thick * 0.6, long, 8, Color(0.7, 0.62, 0.5))
		for k in 3:
			var twig := Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(0.5, 1.1) * (1.0 if k % 2 == 0 else -1.0)), Vector3(0, rng.randf_range(-0.2, 0.4) * long, 0))
			gb.box(&"wood", twig.translated_local(Vector3(0, long * 0.14, 0)), Vector3(thick * 0.45, long * 0.28, thick * 0.45), Color(0.62, 0.55, 0.45), false, 0)
		var log := MeshInstance3D.new()
		log.mesh = gb.build_mesh(Mats.all_local())
		add_child(log)
		var z := player.global_position.z + 12.0 + i * 9.0
		log.global_basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3(0, 0, 1), PI * 0.5 + rng.randf_range(-0.12, 0.12))
		log.global_position = Vector3(TroyLayout.scamander_x(z) + rng.randf_range(-7.0, 7.0), _river.level_at(z) - thick * 0.4, z)
		_river.bear(log)
		_floating.append(log)


func _exit_tree() -> void:
	if _river != null and is_instance_valid(_river):
		_river.calm()
	if is_instance_valid(player):
		player.carried = Vector3.ZERO
