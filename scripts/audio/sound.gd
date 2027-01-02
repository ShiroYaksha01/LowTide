extends Node
## Autoload "Sound": music, ambience and effects. It only listens; it never changes the game.
## Each room has its own music and ambience, and they cross-fade on the way through the door. Effects are
## asked for by name: Sound.play(&"jump", at). Files: tools/mix_sfx.py, mix_audio.py and make_audio.py. Notes: docs/AUDIO.md.

## Every effect that is really started, for tests and captions.
signal played(cue: StringName)

const DIR := "res://assets/audio/"
const SETTINGS := "user://sound.cfg"
## [music, ambience] of every scene that has any. Practice scenes are silent.
const SCENES := {
	"res://scenes/ui/title_menu.tscn": [&"title", &"harbour"],
	"res://scenes/rooms/r1_shallows_tutorial.tscn": [&"cellar", &"cellar_air"],
	"res://scenes/rooms/r2_shallows_hub.tscn": [&"dock", &"dock_air"],
	"res://scenes/rooms/r3_flooded_street.tscn": [&"street", &"street_air"],
	"res://scenes/rooms/r4_market_entrance.tscn": [&"market", &"bazaar_air"],
	"res://scenes/rooms/r5_sunken_archive.tscn": [&"archive", &"deep"],
}
## [loudness in dB, how far the pitch wanders, how many takes there are]
const CUES := {
	&"step": [-10.2, 0.08, 6], &"jump": [-5.3, 0.06, 3], &"land": [-3.6, 0.06, 3], &"land_hard": [-4.1, 0.03, 2],
	&"dash": [-8.5, 0.05, 3], &"slash": [-6.6, 0.07, 6], &"hit": [-1.8, 0.06, 5], &"kill": [-3.2, 0.05, 3],
	&"clank": [1.6, 0.08, 4], &"hurt": [-4.1, 0.04, 3], &"death": [-5.0, 0, 1], &"wake": [-10.6, 0, 1],
	&"heal": [-9.3, 0, 1], &"heal_charge": [-19.1, 0.03, 1], &"oil_low": [-3.9, 0.03, 1], &"flare": [2.5, 0.03, 2],
	&"flare_burst": [1.5, 0.03, 3], &"splash": [-2.4, 0.07, 3], &"surface": [-3.5, 0.06, 2],
	&"swim": [-14.4, 0.08, 4], &"shove": [-11.2, 0.08, 3], &"switch": [-0.3, 0.03, 2], &"winch": [-3.2, 0.03, 1],
	&"gate_open": [-5.0, 0, 1], &"gate_slam": [-1.4, 0, 1], &"door": [-10.8, 0.03, 2],
	&"door_locked": [-1.8, 0.03, 2], &"tide_rise": [-2.6, 0, 1], &"tide_drain": [-4.6, 0, 1],
	&"refuse": [-4.3, 0, 1], &"chest": [-6.1, 0, 1], &"pickup": [-11.0, 0, 1], &"page": [-5.5, 0, 1],
	&"ability": [-7.2, 0, 1], &"lamp": [-4.3, 0.03, 2], &"checkpoint": [-7.4, 0, 1], &"solved": [-7.1, 0, 1],
	&"arrive": [-14.8, 0, 1], &"heart": [-4.7, 0, 1], &"flutter": [-5.3, 0.08, 1], &"dive": [-7.1, 0.06, 2],
	&"skitter": [-16.1, 0.12, 4], &"sentry": [-4.1, 0.03, 1], &"sentry_charge": [-7.1, 0.03, 1],
	&"sentry_open": [-9.4, 0.03, 1], &"boss_wake": [-3.3, 0, 1], &"boss_roar": [-0.4, 0.03, 2],
	&"boss_heave": [-4.1, 0.06, 4], &"boss_step": [-2.0, 0.06, 4], &"boss_slam": [0.7, 0.04, 3],
	&"boss_wave": [-7.8, 0.03, 2], &"boss_throw": [-1.3, 0.03, 1], &"boss_anchor": [-0.3, 0.03, 1],
	&"boss_whirl": [-2.1, 0.03, 1], &"boss_coals": [1.1, 0.03, 1], &"boss_bell": [-1.8, 0.03, 3],
	&"bell_fall": [-1.1, 0.07, 2], &"boss_hit": [-4.1, 0.05, 4], &"boss_hurt": [-5.3, 0.05, 3],
	&"boss_open": [-8.6, 0.03, 1], &"boss_breath": [-7.6, 0.06, 3], &"boss_stagger": [0.4, 0, 1],
	&"boss_leap": [-5.2, 0.03, 1], &"boss_haul": [-3.5, 0.03, 1], &"boss_fall": [-0.3, 0, 1],
	&"you_died": [0.5, 0, 1], &"elite_felled": [-0.4, 0, 1], &"ui_move": [-12.8, 0, 1], &"ui_pick": [-15.2, 0, 1],
}
const UI_CUES: Array[StringName] = [&"ui_move", &"ui_pick", &"you_died", &"elite_felled"]
## Blows so heavy that the music flinches from them: how much of it goes, for a moment.
const PUNCH := {
	&"hurt": 0.25, &"gate_slam": 0.35, &"boss_roar": 0.35, &"boss_slam": 0.25, &"boss_bell": 0.2, &"boss_stagger": 0.25,
}
## It gives way this fast, which is still a slope and not a cut, and comes back this slowly.
const PUNCH_DROP := 0.12
const PUNCH_TIME := 1.2
## On the last flame the player hears their own heart.
const HEART_GAP := 1.05
const NOWHERE := Vector2.INF
## Heard at full strength near the middle of the view, and not at all from this far off it.
const EARSHOT := 1500.0
## The same cue twice in less than this is one sound, however many things asked for it.
const REPEAT_GAP := 0.045
## The old music sinks away first and the new one rises out of it, so two tunes never argue.
const MUSIC_OUT := 3.5
const MUSIC_IN := 5.0
const MUSIC_WAIT := 1.6
## The fight cuts in faster, under the gate and the roar.
const FIGHT_OUT := 1.6
const FIGHT_IN := 1.0
const AIR_FADE := 2.5
## A death takes the music and the air away, and waking brings them back.
const HUSH_TIME := 1.0
const WAKE_TIME := 2.5
const PAUSED_MUSIC := 0.4
const MUSIC_DB := -1.5
const AMBIENCE_DB := -3.5
## Water this deep over the feet has closed over the hood.
const HEAD_UNDER := 66.0
const OPEN_AIR_HZ := 20000.0
const UNDERWATER_HZ := 620.0
## Each default plays at the original mix level (0 dB).
const DEFAULT_VOLUMES: Dictionary[StringName, int] = {&"Master": 100, &"Music": 80, &"Sound": 80}
const FIGHT: Array[StringName] = [&"boss", &"boss_rage"]


## One looping piece, and how far it is faded in.
class Voice:
	var track: StringName
	var player: AudioStreamPlayer
	var level := 0.0
	var goal := 1.0
	var seconds := MUSIC_IN
	## Runs unheard for this long before it starts to rise.
	var wait := 0.0


var fighting := false

var _streams: Dictionary[StringName, Array] = {}
var _last_played: Dictionary[StringName, float] = {}
## Seconds the game has run, blows' freezes not counted.
var _clock := 0.0
## Where each piece was left, so coming back to a room does not start it over.
var _places: Dictionary[StringName, float] = {}
var _scene_id := 0
var _scene_path := ""
var _music: Voice
var _air: Voice
var _deep: Voice
var _leaving: Array[Voice] = []
var _punch := 0.0
var _dip := 0.0
var _heart_wait := 0.0
## 1 is normal. A death silences the world and the pause menu turns the music down; both keep their place.
var _hush := 1.0
var _duck := 1.0
## Seconds of silence before the next piece.
var _hold_music := 0.0
var _volumes: Dictionary[StringName, int] = DEFAULT_VOLUMES.duplicate()
var _last_audible: Dictionary[StringName, int] = _volumes.duplicate()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for cue: StringName in CUES:
		var takes: Array = []
		var count: int = CUES[cue][2]
		for take in count:
			takes.append(load(DIR + "sfx/%s.ogg" % (cue if count == 1 else StringName("%s_%d" % [cue, take + 1]))))
		_streams[cue] = takes
	_deep = _start(&"submerged", _loop("ambience/submerged"), &"Ambience", AMBIENCE_DB)
	_deep.goal = 0.0
	RoomTransitions.transition_completed.connect(_on_arrival)
	_load_volumes()


## Plays an effect, from a place in the room or, without one, from everywhere.
func play(cue: StringName, at := NOWHERE, extra_db := 0.0, pitch := 1.0) -> void:
	if _clock - _last_played.get(cue, -1.0) < REPEAT_GAP:
		return
	_last_played[cue] = _clock
	played.emit(cue)
	_punch = maxf(_punch, PUNCH.get(cue, 0.0))
	var mix: Array = CUES[cue]
	var stream: AudioStream = _streams[cue].pick_random()
	var bus := &"UI" if cue in UI_CUES else &"SFX"
	var rate := pitch * randf_range(1.0 - mix[1], 1.0 + mix[1])
	if at == NOWHERE:
		var flat := AudioStreamPlayer.new()
		flat.stream = stream
		flat.bus = bus
		flat.volume_db = mix[0] + extra_db
		flat.pitch_scale = rate
		flat.finished.connect(flat.queue_free)
		add_child(flat)
		flat.play()
		return
	var placed := AudioStreamPlayer2D.new()
	placed.stream = stream
	placed.bus = bus
	placed.volume_db = mix[0] + extra_db
	placed.pitch_scale = rate
	placed.max_distance = EARSHOT
	placed.panning_strength = 0.6
	placed.finished.connect(placed.queue_free)
	add_child(placed)
	placed.global_position = at
	placed.play()


## The room's music dies away, and this many seconds later the fight's begins.
func start_fight(silence: float) -> void:
	fighting = true
	_cross_to(&"", FIGHT_OUT)
	_hold_music = silence


## The second phase has its own music. The roar covers the change.
func enrage() -> void:
	if fighting:
		_hold_music = 0.0
		_cross_to(&"boss_rage", FIGHT_OUT)


## The room's own music returns after a silence of this many seconds.
func end_fight(silence: float) -> void:
	if not fighting:
		return
	fighting = false
	_cross_to(&"")
	_hold_music = silence


func music_track() -> StringName:
	return _music.track if _music != null else &""


func ambience_track() -> StringName:
	return _air.track if _air != null else &""


func volume(kind: StringName) -> int:
	return _volumes[kind]


func last_audible(kind: StringName) -> int:
	return _last_audible[kind]


## Preview a drag live. Dragging to zero keeps the level from before the drag for unmute.
func set_volume(kind: StringName, percent: int, preview: bool = false) -> void:
	_volumes[kind] = clampi(percent, 0, 100)
	_apply_volumes()
	if preview:
		return
	if volume(kind) > 0:
		_last_audible[kind] = volume(kind)
	var file: ConfigFile = ConfigFile.new()
	file.set_value("volume", "steps", 100)
	for each: StringName in _volumes:
		file.set_value("volume", each, _volumes[each])
		file.set_value("unmuted", each, _last_audible[each])
	var error: Error = file.save(SETTINGS)
	if error != OK:
		push_error("Could not save sound settings: %s" % error_string(error))


func _load_volumes() -> void:
	var file: ConfigFile = ConfigFile.new()
	# No file yet is the normal first run.
	if file.load(SETTINGS) == OK:
		_read_volumes(file)
	_apply_volumes()


func _read_volumes(file: ConfigFile) -> void:
	# Before the sliders, saves stored integer steps from zero to ten.
	var legacy: bool = file.get_value("volume", "steps", 10) == 10
	for kind: StringName in _volumes:
		var value: int = DEFAULT_VOLUMES[kind]
		if file.has_section_key("volume", kind):
			value = file.get_value("volume", kind)
			if legacy:
				value *= 10
		_volumes[kind] = clampi(value, 0, 100)
		_last_audible[kind] = volume(kind) if volume(kind) > 0 else clampi(
				file.get_value("unmuted", kind, DEFAULT_VOLUMES[kind]), 1, 100)


func _apply_volumes() -> void:
	for pair: Array in [[&"Master", &"Master"], [&"Music", &"Music"], [&"World", &"Sound"], [&"UI", &"Sound"]]:
		var bus: int = AudioServer.get_bus_index(pair[0])
		var share: float = volume(pair[1]) / float(DEFAULT_VOLUMES[pair[1]])
		AudioServer.set_bus_mute(bus, share == 0.0)
		# Squared, so each step sounds like the same step.
		AudioServer.set_bus_volume_linear(bus, maxf(share * share, 0.0001))


func _process(delta: float) -> void:
	_clock += delta / Engine.time_scale
	# A room hitch must not swallow a fade.
	delta = minf(delta, 0.05)
	var scene := get_tree().current_scene
	if scene != null and scene.get_instance_id() != _scene_id:
		_enter(scene)
	if _hold_music > 0.0:
		_hold_music -= delta
		if _hold_music <= 0.0:
			_cross_to(&"boss" if fighting else _room_track(0))
	if Respawn.is_dying():
		_hush = move_toward(_hush, 0.0, delta / HUSH_TIME)
	else:
		_hush = move_toward(_hush, 1.0, delta / WAKE_TIME)
	_duck = move_toward(_duck, PAUSED_MUSIC if get_tree().paused else 1.0, 3.0 * delta)
	_punch = move_toward(_punch, 0.0, delta / PUNCH_TIME)
	_dip = move_toward(_dip, _punch, delta / PUNCH_DROP)
	_beat_heart(delta)
	var under := _head_is_under()
	_deep.goal = 1.0 if under else 0.0
	_deep.seconds = 0.35
	_muffle(under, delta)
	for voice: Voice in [_music, _air, _deep] + _leaving:
		if voice != null:
			_fade(voice, delta)
	for voice: Voice in _leaving.duplicate():
		if voice.level <= 0.0:
			_places[voice.track] = voice.player.get_playback_position()
			voice.player.queue_free()
			_leaving.erase(voice)


func _fade(voice: Voice, delta: float) -> void:
	if voice.wait > 0.0:
		voice.wait -= delta
		return
	voice.level = move_toward(voice.level, voice.goal, delta / voice.seconds)
	var loud := sin(voice.level * PI * 0.5) * _hush
	if voice == _music:
		loud *= _duck * (1.0 - _dip)
	voice.player.volume_linear = loud * db_to_linear(voice.player.get_meta(&"db"))


func _enter(scene: Node) -> void:
	_scene_id = scene.get_instance_id()
	_scene_path = scene.scene_file_path
	fighting = false
	_hold_music = 0.0
	_cross_to(_room_track(0))
	var air := _room_track(1)
	if air == ambience_track():
		return
	_leave(_air, AIR_FADE)
	_air = null
	if not air.is_empty():
		_air = _start(air, _loop("ambience/" + air), &"Ambience", AMBIENCE_DB)
		_air.seconds = AIR_FADE


func _room_track(part: int) -> StringName:
	return SCENES[_scene_path][part] if SCENES.has(_scene_path) else &""


func _cross_to(track: StringName, out := MUSIC_OUT) -> void:
	if track == music_track():
		return
	var after_another := _music != null
	_leave(_music, out)
	_music = null
	if track.is_empty():
		return
	_music = _start(track, _loop("music/" + track), &"Music", MUSIC_DB)
	_music.seconds = FIGHT_IN if track in FIGHT else MUSIC_IN
	if after_another and _music.level == 0.0 and not track in FIGHT:
		_music.wait = MUSIC_WAIT


func _leave(voice: Voice, seconds: float) -> void:
	if voice != null:
		voice.goal = 0.0
		# Nothing heard is left to fade after a death.
		voice.seconds = maxf(seconds * _hush, 0.05)
		_leaving.append(voice)


func _start(track: StringName, stream: AudioStream, bus: StringName, db: float) -> Voice:
	# Back before it had gone: pick the same one up again.
	for old: Voice in _leaving:
		if old.track == track:
			_leaving.erase(old)
			old.goal = 1.0
			return old
	var voice := Voice.new()
	voice.track = track
	voice.player = AudioStreamPlayer.new()
	voice.player.stream = stream
	voice.player.bus = bus
	voice.player.volume_linear = 0.0
	voice.player.set_meta(&"db", db)
	add_child(voice.player)
	# A fight always starts from its first bar.
	voice.player.play(0.0 if track in FIGHT else _places.get(track, 0.0))
	return voice


func _loop(path: String) -> AudioStreamOggVorbis:
	var stream: AudioStreamOggVorbis = load(DIR + path + ".ogg")
	stream.loop = true
	return stream


func _beat_heart(delta: float) -> void:
	_heart_wait = maxf(_heart_wait - delta, 0.0)
	if Health.flames == 1 and _heart_wait == 0.0 and not get_tree().paused and not Respawn.is_respawning() \
			and get_tree().current_scene is TransitionRoom:
		_heart_wait = HEART_GAP
		play(&"heart")


func _head_is_under() -> bool:
	var room := get_tree().current_scene as TransitionRoom
	return room != null and room.player != null and room.player.is_inside_tree() \
			and room.player.call(&"get_water_depth") > HEAD_UNDER


## Under water everything but the menus loses its edge.
func _muffle(under: bool, delta: float) -> void:
	for bus: StringName in [&"Music", &"World"]:
		var index := AudioServer.get_bus_index(bus)
		var low_pass: AudioEffectLowPassFilter = AudioServer.get_bus_effect(index, 0)
		var target := UNDERWATER_HZ if under else OPEN_AIR_HZ
		# In octaves, as the ear hears it.
		low_pass.cutoff_hz = pow(2.0, move_toward(log(low_pass.cutoff_hz) / log(2.0), log(target) / log(2.0), 18.0 * delta))
		AudioServer.set_bus_effect_enabled(index, 0, low_pass.cutoff_hz < OPEN_AIR_HZ * 0.99)


func _on_arrival(room_id: StringName, spawn_id: StringName, _room: TransitionRoom) -> void:
	# Waking at a lamp is no arrival. Every other way in is a door, or the ferry.
	if not String(spawn_id).begins_with("from_"):
		return
	if (room_id == Ids.R2 and spawn_id == Ids.SPAWN_FROM_R4) or (room_id == Ids.R4 and spawn_id == Ids.SPAWN_FROM_R2):
		play(&"surface")
	elif spawn_id != Ids.SPAWN_FROM_R1:
		# R1's door has already been heard: it swings open before the player goes through.
		play(&"door")
