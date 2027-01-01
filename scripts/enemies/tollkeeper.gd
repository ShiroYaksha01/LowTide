extends "res://scripts/enemies/enemy.gd"
## The Tollkeeper (docs/COMBAT_DESIGN.md): the drowned warden of the market's toll hall. It
## kneels in the dark in the middle of its hall; stepping in drops the gate and wakes it.
##
## The fight is a loop of read, dodge, punish. Every blow names where it will land before it
## lands. While it acts its lantern is shuttered and a swing only chips the armour; after a blow
## it is winded, the shutters hang open and a swing bites four times as deep. Hacking at the armour
## fills nothing but its patience: four chips and it whirls its anchor round itself.
##
## Its art comes from tools/make_boss_art.py.

## Counted in chips. A swing takes one from the armour and four from the open lantern.
const MAX_HEALTH := 240
const OPEN_DAMAGE := 4
## One flare is worth four swings, for the oil of three.
const FLARE_SWINGS := 4
## Swings into the open lantern before it goes down on its knees. Chips do not count.
const HITS_TO_STAGGER := 18
## Swings into the shuttered armour before it answers with the whirl.
const PATIENCE := 4
const CameraFrame = preload("res://scripts/world/camera_frame.gd")
const BellRack = preload("res://scripts/world/bell_rack.gd")
const UNSHADED := preload("res://resources/fx_unshaded.tres")
const SHEET := preload("res://sprite/enemies/tollkeeper.png")
const GLOW_SHEET := preload("res://sprite/enemies/tollkeeper_glow.png")
const ANCHOR := preload("res://sprite/enemies/tollkeeper_anchor.png")
const CHAIN := preload("res://sprite/enemies/tollkeeper_chain.png")
const WAVE := preload("res://sprite/enemies/tollkeeper_wave.png")
const BELL := preload("res://sprite/enemies/tollkeeper_bell.png")
const EMBER := preload("res://sprite/enemies/tollkeeper_ember.png")
const FIRE := preload("res://sprite/enemies/tollkeeper_fire.png")
const GATE := preload("res://sprite/props/portcullis.png")
const ZOOM := 2.0
## The sheet is one clip a row, eight frames wide, with the warden's feet at FEET.
const FEET := Vector2(112.0, 186.0)
const COLUMNS := 8
## Each clip's frames, in the sheet's own order. tools/make_boss_art.py prints this list.
const CLIPS: Dictionary[StringName, int] = {
	&"sleep": 4, &"wake": 5, &"idle": 6, &"walk": 8, &"slam_up": 4, &"slam": 5, &"throw_wind": 4, &"throw": 4,
	&"leap_wind": 4, &"leap": 4, &"land": 3, &"whirl_wind": 4, &"whirl": 6, &"ember_wind": 4, &"ember": 4,
	&"toll_wind": 3, &"toll": 4, &"winded": 4, &"stagger": 5, &"roar": 5, &"death": 7,
}
const WALK_SPEED := 95.0
## It stops walking this close to the player.
const STANDOFF := 170.0
## How near the hall's walls its feet may come.
const WALL_ROOM := 110.0
const WAVE_SPEED := 340.0
const WAVE_HEIGHT := 30.0
## A shockwave swells this long before it can hurt, so leaving the marked ground is enough and
## the jump that follows can be seen coming.
const WAVE_SWELL := 0.32
const THROW_REACH := 620.0
const THROW_RADIUS: float = 30.0
const LEAP_TIME := 0.8
const LEAP_HEIGHT := 230.0
const CRASH_REACH := 85.0
const SLAM_REACH := 130.0
## The second phase's slam comes twice, this far apart.
const SLAM_STEP := 110.0
const WHIRL_REACH := 200.0
const WHIRL_TIME := 0.6
const EMBER_GAP := 130.0
const EMBER_FLIGHT := 0.85
const EMBER_BURN := 1.3
const EMBER_RADIUS := 30.0
const TOLL_STROKES := 3
const TOLL_BEAT := 0.75
const SKY := 820.0
const SKYFALLS := 3
const BELL_FALL := 700.0
const BELL_WARNING := 0.8
## Bells that come down together. Three posts apart, so there is always a lane between them.
const BELL_PAIRS: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 4), Vector2i(2, 5)]
## The punish window after an attack. Longer than a heal, so a clean dodge can pay for one.
const RECOVER_TIME := 1.3
## The long attacks leave it longer winded.
const LONG_RECOVER_TIME := 1.9
## Everything that is about to hurt is marked in this one colour, on the floor, before it lands.
const TELL := Color("#ff7a5c")
## The warden's tone against the hall: a shape in the dark, awake, and in its rage.
const ASLEEP := Color(0.3, 0.33, 0.42)
const AWAKE := Color(0.8, 0.84, 0.92)
const RAGING := Color(1.0, 0.84, 0.8)
## Seconds between its footfalls, and between the cries a flurry of blows can draw from it.
const STRIDE := 0.36
const CRY_GAP := 1.1
const STONE_SPARK := Color("#9fd4dc")

enum State { SLEEP, INTRO, IDLE, SLAM_UP, SLAM, THROW_WIND, THROW, LEAP_WIND, LEAP, LAND, WHIRL_WIND, WHIRL,
		EMBER_WIND, EMBER, TOLL_WIND, TOLL, HAUL, DROP_WIND, DROP, RECOVER, STAGGER, ROAR, DYING }
## The wind-ups it grunts through, so a blow can be heard coming as well as seen.
const HEAVES: Array[State] = [State.SLAM_UP, State.THROW_WIND, State.LEAP_WIND, State.WHIRL_WIND, State.EMBER_WIND,
		State.TOLL_WIND]
## What each attack opens with, how far from the player it is worth using, how often it is
## picked, and whether it waits for the second phase.
const ATTACKS: Array[Dictionary] = [
	{"wind": State.SLAM_UP, "near": 0.0, "far": 330.0, "weight": 3, "late": false},
	{"wind": State.WHIRL_WIND, "near": 0.0, "far": 190.0, "weight": 2, "late": false},
	{"wind": State.THROW_WIND, "near": 200.0, "far": 9000.0, "weight": 3, "late": false},
	{"wind": State.LEAP_WIND, "near": 180.0, "far": 9000.0, "weight": 3, "late": false},
	{"wind": State.EMBER_WIND, "near": 240.0, "far": 9000.0, "weight": 2, "late": false},
	{"wind": State.TOLL_WIND, "near": 0.0, "far": 9000.0, "weight": 2, "late": true},
	{"wind": State.HAUL, "near": 0.0, "far": 9000.0, "weight": 2, "late": true},
]


## One coal from the lantern: thrown, then burning where it fell.
class Coal:
	var from: Vector2
	var to_x: float
	## Seconds until it leaves the lantern, then in the air, then on the floor.
	var wait: float
	var flight := 0.0
	var burn := EMBER_BURN


## Stepping east of this starts the fight. The hall lies past the Floodgate and the Archive door:
## R4's puzzle is required progress and this fight is not.
@export var trigger_x := 3640.0
@export var arena_left := 3420.0
@export var arena_right := 4780.0
@export var rack: BellRack

var state: State = State.SLEEP
var enraged := false
## Ground shockwaves: x position, direction of travel and age.
var waves: Array[Vector3] = []
## Falling bells: x position, warning time left, height above the floor.
var bells: Array[Vector3] = []
var coals: Array[Coal] = []
var anchor_x := 0.0

var _direction := -1.0
var _timer := 0.0
var _span := 1.0
var _floor := 0.0
var _hits := 0
var _pestered := 0
var _last_attack := -1
var _repeats := 0
var _walking := false
var _stride_wait := 0.0
var _cry_wait := 0.0
var _anchor_struck := false
var _slam_at := 0.0
var _slams_left := 0
var _leap_from := 0.0
var _leap_to := 0.0
var _throw_time := 0.0
var _throw_to: float = 0.0
var _strokes := 0
var _pairs: Array[Vector2i] = []
var _falls_left := 0
var _long := false
## Whether the whirl caught the player: standing in it must not buy the opening after it.
var _landed := false
var _initial_position: Vector2
var _initial_direction: float
var _body: Sprite2D
var _glow: Sprite2D
var _marks: Node2D
var _gate: StaticBody2D
var _gate_fall: Tween
## How far down the gate is, 0 to 1.
var _shut := 0.0
var _arena_shot: CameraFrame
var _hud: CanvasLayer
var _bar: Control
var _card: VBoxContainer
var _bar_lag := 0.0


func _ready() -> void:
	if WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED):
		set_physics_process(false)
		queue_free()
		return
	# Wide enough that every blow it winds up can be read across the hall.
	ember_height = -84.0
	ember_size = 11.0
	super._ready()
	health = MAX_HEALTH
	_bar_lag = health
	_initial_position = position
	_initial_direction = _direction
	_floor = position.y
	_add_box(Vector2(104.0, 178.0), Vector2(0.0, -89.0))
	_body = _add_figure(SHEET)
	_glow = _add_figure(GLOW_SHEET)
	# Its own fire would bleach it, so it is drawn unlit, in the hall's tones.
	_body.material = UNSHADED
	_glow.material = UNSHADED
	_marks = Node2D.new()
	_marks.name = "Marks"
	_marks.top_level = true
	_marks.z_index = 3
	_marks.material = UNSHADED
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_add_gate()
	_add_arena_shot()
	_add_hud()
	_pose()


func _add_figure(sheet: Texture2D) -> Sprite2D:
	var figure := Sprite2D.new()
	figure.texture = sheet
	figure.hframes = COLUMNS
	figure.vframes = CLIPS.size()
	figure.centered = false
	figure.offset = -FEET
	add_child(figure)
	return figure


## Starts an action and its clock. Public so tests can ask for a particular attack.
func begin(next: State) -> void:
	var previous: State = state
	state = next
	_arena_shot.active = true
	# Enraged, it recovers much faster but still shows its wind-up: the fight speeds up
	# without becoming unreadable.
	var haste := 0.75 if enraged else 1.0
	var wind := 0.86 if enraged else 1.0
	if next in HEAVES:
		Sound.play(&"boss_heave", position)
	match next:
		State.INTRO:
			_timer = 2.8
		State.IDLE:
			_timer = 0.55 * haste
			if previous == State.RECOVER or previous == State.STAGGER:
				Sound.play(&"boss_breath", position)
			_long = false
		State.SLAM_UP:
			# The follow-up steps in, so its marker already lies ahead.
			var again := previous == State.SLAM
			_timer = 0.55 if again else 0.8 * wind
			_slam_at = _inside(position.x + (SLAM_STEP * _direction if again else 0.0))
		State.SLAM:
			_timer = 0.42 * haste
			if previous != State.SLAM_UP:
				_slam_at = position.x
			position.x = _slam_at
			_strike()
		State.THROW_WIND:
			_timer = 0.7 * wind
			_aim_throw()
		State.THROW:
			if previous != State.THROW_WIND:
				_aim_throw()
			_throw_time = 1.7 * haste
			_timer = _throw_time
			anchor_x = position.x
			_anchor_struck = false
			Sound.play(&"boss_throw", position)
		State.LEAP_WIND:
			_timer = 0.7 * wind
			_aim_leap()
		State.LEAP:
			_timer = LEAP_TIME
			_leap_from = position.x
			Sound.play(&"boss_leap", position)
		State.LAND:
			_timer = 0.4 * haste
		State.WHIRL_WIND:
			_timer = 0.65 * wind
			_pestered = 0
		State.WHIRL:
			_timer = WHIRL_TIME
			Sound.play(&"boss_whirl", position)
			Juice.shake(6.0)
		State.EMBER_WIND:
			_timer = 0.75 * wind
			_aim_coals()
		State.EMBER:
			_timer = 1.1
			Sound.play(&"boss_coals", position)
			_long = true
		State.TOLL_WIND:
			_timer = 0.8 * wind
		State.TOLL:
			_timer = TOLL_BEAT * TOLL_STROKES
			_strokes = 0
			_long = true
			_pairs = BELL_PAIRS.duplicate()
			_pairs.shuffle()
		State.HAUL:
			_timer = 0.5
			_long = true
			Sound.play(&"boss_haul", position)
			if previous != State.LAND:
				_falls_left = SKYFALLS
		State.DROP_WIND:
			_timer = 0.8
		State.DROP:
			_timer = 0.2
			Sound.play(&"boss_leap", position)
		State.RECOVER:
			_timer = (LONG_RECOVER_TIME if _long else RECOVER_TIME) * (0.78 if enraged else 1.0) * (0.5 if _landed else 1.0)
			_landed = false
			Sound.play(&"boss_open", position)
		State.STAGGER:
			_timer = 2.4
			Sound.play(&"boss_stagger", position)
			_hits = 0
			_falls_left = 0
			_pestered = 0
		State.ROAR:
			_timer = 1.5
			enraged = true
			Sound.play(&"boss_roar")
			Sound.enrage()
			_hits = 0
			_falls_left = 0
			waves.clear()
			bells.clear()
			coals.clear()
			_shove()
		State.DYING:
			_timer = 3.2
	_span = _timer


## Its shutters are open and its fire bare: after a blow, on its knees, or spitting coals.
func is_open() -> bool:
	return state in [State.RECOVER, State.STAGGER, State.EMBER]


## Its open lantern is also the player's heal budget: one oil a swing, three oil a flame. The
## armour has none to give.
func take_slash(_attacker: Node2D) -> void:
	if not _can_be_struck():
		return
	if is_open():
		Health.add_oil()
	_take_swings(1)


func take_flare(_flare: Node2D) -> void:
	if _can_be_struck():
		_take_swings(FLARE_SWINGS)


func _can_be_struck() -> bool:
	return state not in [State.SLEEP, State.INTRO, State.HAUL, State.DROP_WIND, State.DROP, State.ROAR, State.DYING]


func _take_swings(swings: int) -> void:
	var open := is_open()
	health -= swings * (OPEN_DAMAGE if open else 1)
	if not open:
		_pestered += swings
	elif state != State.STAGGER:
		_hits += swings
	Sound.play(&"boss_hit" if open else &"clank", position)
	if open and _cry_wait == 0.0:
		_cry_wait = CRY_GAP
		Sound.play(&"boss_hurt", position)
	# A bite flashes and showers gold; a chip only rings the iron.
	_flash_left = 0.12 if open else 0.05
	Juice.impact(position + Vector2(_direction * 14.0, -76.0), 1.3 if open else 0.5,
			Juice.DEFAULT_SPARK if open else Color("#b8c8d6"), _direction)
	if health <= 0:
		_die()
	elif not enraged and health * 2 <= MAX_HEALTH:
		# A leap interrupted here never runs its landing code, so put it back on the floor.
		position.y = _floor
		begin(State.ROAR)
	elif _hits >= HITS_TO_STAGGER and state not in [State.LEAP, State.STAGGER]:
		begin(State.STAGGER)


## Everything else applies its own damage, inside its floor marker.
func _hurts_on_touch() -> bool:
	return state in [State.LEAP, State.DROP]


func _behave(delta: float) -> void:
	var player := _target()
	if player == null:
		return
	_timer = maxf(_timer - delta, 0.0)
	_bar_lag = move_toward(_bar_lag, health, 40.0 * delta)
	_bar.queue_redraw()
	# Respawning takes the player out of the hall; the warden must not go on without them.
	if state not in [State.SLEEP, State.DYING] and not _in_arena(player):
		_sleep()
		return
	_arena_shot.focus.x = (player.position.x + position.x) * 0.5
	_move_waves(delta, player)
	_move_bells(delta, player)
	_move_coals(delta, player)
	_walking = false
	_cry_wait = maxf(_cry_wait - delta, 0.0)
	_stride_wait = maxf(_stride_wait - delta, 0.0)
	match state:
		State.SLEEP:
			if _steps_in(player):
				_wake()
		State.INTRO:
			_face(player)
			if _timer < 1.7:
				Juice.shake(3.0)
				if not _card.visible:
					_card.show()
					Sound.play(&"boss_roar")
			if _timer == 0.0:
				_card.hide()
				begin(State.IDLE)
		State.IDLE:
			_face(player)
			if absf(player.position.x - position.x) > STANDOFF:
				_walking = true
				if _stride_wait == 0.0:
					_stride_wait = STRIDE * (0.75 if enraged else 1.0)
					Sound.play(&"boss_step", position)
				position.x = _inside(position.x + _direction * WALK_SPEED * (1.35 if enraged else 1.0) * delta)
			if _pestered >= PATIENCE:
				begin(State.WHIRL_WIND)
			elif _timer == 0.0:
				_choose(player)
		State.SLAM_UP:
			position.x = move_toward(position.x, _slam_at, SLAM_STEP * delta / 0.4)
			if _timer == 0.0:
				begin(State.SLAM)
		State.SLAM:
			if _timer == 0.0:
				if _slams_left > 0:
					_slams_left -= 1
					_face(player)
					begin(State.SLAM_UP)
				else:
					begin(State.RECOVER)
		State.LAND:
			if _timer == 0.0:
				begin(State.HAUL if _falls_left > 0 else State.RECOVER)
		State.RECOVER, State.STAGGER:
			if _timer == 0.0:
				begin(State.IDLE)
		State.THROW_WIND:
			if _timer == 0.0:
				begin(State.THROW)
		State.THROW:
			anchor_x = lerpf(position.x, _throw_to, sin(PI * (1.0 - _timer / _throw_time)))
			if not _anchor_struck and _timer <= _throw_time * 0.5:
				_anchor_struck = true
				Sound.play(&"boss_anchor", Vector2(anchor_x, _floor))
			# Low enough to jump.
			if absf(player.position.x - anchor_x) <= THROW_RADIUS and player.position.y > _floor - 34.0:
				Health.damage(player, anchor_x - _direction)
			if _timer == 0.0:
				begin(State.RECOVER)
		State.LEAP_WIND:
			if _timer == 0.0:
				begin(State.LEAP)
		State.LEAP:
			var done := 1.0 - _timer / LEAP_TIME
			position = Vector2(lerpf(_leap_from, _leap_to, done), _floor - sin(PI * done) * LEAP_HEIGHT)
			if _timer == 0.0:
				_crash(player)
				_shake_bells()
		State.WHIRL_WIND:
			if _timer == 0.0:
				begin(State.WHIRL)
		State.WHIRL:
			var zone := marked_zone()
			# Too high to jump: it is there to clear the ground around the warden.
			if player.position.x >= zone.x and player.position.x <= zone.y and player.position.y > _floor - 120.0:
				if Health.damage(player, position.x):
					_landed = true
			if _timer == 0.0:
				begin(State.RECOVER)
		State.EMBER_WIND:
			_face(player)
			if _timer == 0.0:
				begin(State.EMBER)
		State.EMBER:
			if _timer == 0.0:
				begin(State.RECOVER)
		State.TOLL_WIND:
			if _timer == 0.0:
				begin(State.TOLL)
		State.TOLL:
			if _strokes < TOLL_STROKES and _span - _timer >= _strokes * TOLL_BEAT + 0.12:
				_ring()
			if _timer == 0.0:
				begin(State.RECOVER)
		State.HAUL:
			position.y = _floor - SKY * pow(1.0 - _timer / _span, 2.0)
			if _timer == 0.0:
				_falls_left -= 1
				begin(State.DROP_WIND)
		State.DROP_WIND:
			# It hunts from above, then commits: the last half second is a promise.
			if _timer > 0.5:
				_aim_leap()
			position.x = _leap_to
			if _timer == 0.0:
				begin(State.DROP)
		State.DROP:
			position.y = _floor - SKY * _timer / _span
			if _timer == 0.0:
				_crash(player)
		State.ROAR:
			Juice.shake(5.0)
			if _timer == 0.0:
				begin(State.IDLE)
	var fire := 0.25 if state == State.SLEEP else 1.35 if is_open() else 1.0
	ember.energy = move_toward(ember.energy, fire, 2.0 * delta)
	_pose()


func _wake() -> void:
	begin(State.INTRO)
	Sound.play(&"boss_wake", position)
	# The active checkpoint lamp is NOT touched here. Overwriting it meant a player who
	# walked into the arena, left, took the ferry to R2 and pressed Reset respawned back in
	# R4, which breaks the recovery contract in LT-018 and LT-052.
	_gate.get_child(0).set_deferred(&"disabled", false)
	_move_gate(1.0, 0.22)
	_gate_fall.tween_callback(Juice.shake.bind(9.0))
	_gate_fall.tween_callback(Sound.play.bind(&"gate_slam"))
	# The music answers its roar.
	Sound.start_fight(1.1)
	_hud.show()


func _move_gate(to: float, seconds: float) -> void:
	if _gate_fall != null:
		_gate_fall.kill()
	_gate_fall = _gate.create_tween()
	_gate_fall.tween_method(func(at: float) -> void:
		_shut = at
		_gate.queue_redraw()
	, _shut, to, seconds)


## Picks an attack that suits the range and the phase. It never uses the same one three times
## running, nor a long one twice, so the fight cannot be answered by counting, only by watching.
func _choose(player: CharacterBody2D) -> void:
	_face(player)
	var gap := absf(player.position.x - position.x)
	var open: Array[int] = []
	for index in ATTACKS.size():
		var attack := ATTACKS[index]
		if attack["late"] and not enraged or gap < attack["near"] or gap > attack["far"]:
			continue
		if index == _last_attack and _repeats >= (1 if attack["late"] else 2):
			continue
		for chance in attack["weight"]:
			open.append(index)
	var pick: int = open.pick_random()
	_repeats = _repeats + 1 if pick == _last_attack else 1
	_last_attack = pick
	_slams_left = 1 if enraged else 0
	begin(ATTACKS[pick]["wind"])


func _inside(x: float) -> float:
	return clampf(x, arena_left + WALL_ROOM, arena_right - WALL_ROOM)


## The leap is committed at the wind-up, so its marker is honest and the player can walk off it.
func _aim_leap() -> void:
	var player := _target()
	_leap_to = _inside(player.position.x if player != null else position.x)


func _aim_throw() -> void:
	_throw_to = clampf(position.x + _direction * THROW_REACH, arena_left, arena_right)


## A row of coals round the spot where the player stands, with ground to stand on between them.
func _aim_coals() -> void:
	var player := _target()
	var reach := 3 if enraged else 2
	for step in range(-reach, reach + 1):
		var x := player.position.x + step * EMBER_GAP
		if x < arena_left + EMBER_RADIUS or x > arena_right - EMBER_RADIUS:
			continue
		var coal := Coal.new()
		coal.from = Vector2(position.x, _floor - 90.0)
		coal.to_x = x
		# Together with the wind-up, and one after another.
		coal.wait = _timer + 0.06 * (step + reach)
		coals.append(coal)


func _slam_zone() -> Vector2:
	var near_edge: float = _slam_at - 20.0 * _direction
	var far_edge: float = _slam_at + (SLAM_REACH + 55.0) * _direction
	return Vector2(minf(near_edge, far_edge), maxf(near_edge, far_edge))


## The second phase opens by throwing the player clear instead of catching them standing in
## it: a turn they could not have read should not cost a flame.
func _shove() -> void:
	var player := _target()
	if player == null:
		return
	# The player's own knockback, which locks their movement for the moment it takes; setting
	# velocity here would be overwritten by their next input frame.
	player.call(&"take_hit", position.x)
	Juice.impact(position + Vector2(0.0, -80.0), 3.0, Color("#ffd594"))


func _face(player: CharacterBody2D) -> void:
	_direction = 1.0 if player.position.x > position.x else -1.0


func _strike() -> void:
	var player := _target()
	if player == null:
		return
	var at := position.x + _direction * SLAM_REACH
	Juice.impact(Vector2(at, _floor - 6.0), 2.2, STONE_SPARK)
	Sound.play(&"boss_slam", position)
	var zone: Vector2 = _slam_zone()
	if player.position.x >= zone.x and player.position.x <= zone.y and player.position.y > _floor - 110.0:
		Health.damage(player, position.x)
	_send_waves(at, 30.0)
	_shake_bells()


func _crash(player: CharacterBody2D) -> void:
	position.y = _floor
	Juice.impact(position + Vector2(0.0, -6.0), 2.5, STONE_SPARK)
	Sound.play(&"boss_slam", position)
	if absf(player.position.x - position.x) < CRASH_REACH and player.position.y > _floor - 90.0:
		Health.damage(player, position.x)
	_send_waves(position.x, 70.0)
	begin(State.LAND)


func _send_waves(at: float, apart: float) -> void:
	Sound.play(&"boss_wave", Vector2(at, _floor))
	waves.append_array([Vector3(at - apart, -1.0, 0.0), Vector3(at + apart, 1.0, 0.0)])


## One stroke of the toll: the anchor rings on the floor, and the rafters answer.
func _ring() -> void:
	Sound.play(&"boss_bell", position)
	_drop_pair(_pairs[_strokes])
	_strokes += 1
	Juice.impact(position + Vector2(_direction * 68.0, -6.0), 1.6, Juice.DEFAULT_SPARK)
	Juice.shake(8.0)
	_send_waves(position.x, 60.0)


## In the second phase a heavy blow shakes a pair of bells loose, from the places they hang
## rather than onto the player's head.
func _shake_bells() -> void:
	if not enraged:
		return
	var hung := BELL_PAIRS.filter(func(pair: Vector2i) -> bool: return rack.is_hung(pair.x) and rack.is_hung(pair.y))
	if not hung.is_empty():
		_drop_pair(hung.pick_random())


func _drop_pair(pair: Vector2i) -> void:
	for post in [pair.x, pair.y]:
		if not rack.is_hung(post):
			continue
		rack.loosen(post, BELL_WARNING)
		bells.append(Vector3(rack.post_x(post), BELL_WARNING, _floor - rack.mouth_y()))


func _move_waves(delta: float, player: CharacterBody2D) -> void:
	for index in range(waves.size() - 1, -1, -1):
		waves[index].x += waves[index].y * WAVE_SPEED * delta
		waves[index].z += delta
		if waves[index].x < arena_left or waves[index].x > arena_right:
			waves.remove_at(index)
		elif waves[index].z >= WAVE_SWELL and absf(player.position.x - waves[index].x) < 28.0 \
				and player.position.y > _floor - WAVE_HEIGHT:
			Health.damage(player, waves[index].x)


func _move_bells(delta: float, player: CharacterBody2D) -> void:
	for index in range(bells.size() - 1, -1, -1):
		var bell := bells[index]
		if bell.y > 0.0:
			bell.y -= delta
		else:
			bell.z -= BELL_FALL * delta
		bells[index] = bell
		var height := _floor - bell.z
		if bell.y <= 0.0 and absf(player.position.x - bell.x) < 30.0 \
				and height > player.position.y - 76.0 and height < player.position.y + 20.0:
			Health.damage(player, bell.x)
		if bell.z <= 0.0:
			bells.remove_at(index)
			Sound.play(&"bell_fall", Vector2(bell.x, _floor))
			Juice.impact(Vector2(bell.x, _floor - 6.0), 0.9, Color("#c9a25c"))


func _move_coals(delta: float, player: CharacterBody2D) -> void:
	for index in range(coals.size() - 1, -1, -1):
		var coal := coals[index]
		if coal.wait > 0.0:
			coal.wait -= delta
			# A warden knocked out of its wind-up throws nothing.
			if state not in [State.EMBER_WIND, State.EMBER]:
				coals.remove_at(index)
			continue
		if coal.flight < EMBER_FLIGHT:
			coal.flight += delta
			if coal.flight >= EMBER_FLIGHT:
				Sound.play(&"flare_burst", Vector2(coal.to_x, _floor), -7.0)
				Juice.shake(3.0)
			continue
		coal.burn -= delta
		if absf(player.position.x - coal.to_x) < EMBER_RADIUS and player.position.y > _floor - 40.0:
			Health.damage(player, coal.to_x)
		if coal.burn <= 0.0:
			coals.remove_at(index)


func _die() -> void:
	begin(State.DYING)
	Sound.play(&"boss_fall")
	# Nothing plays until its name has been read.
	Sound.end_fight(_span + 6.0)
	position.y = _floor
	collision_layer = 0
	collision_mask = 0
	waves.clear()
	bells.clear()
	coals.clear()
	_hud.hide()
	_marks.queue_redraw()
	_gate.get_child(0).set_deferred(&"disabled", true)
	_move_gate(0.0, 1.6)
	WorldState.set_flag(Ids.R4_TOLLKEEPER_DEFEATED)
	WorldState.gain_ability(Ids.LANTERN_DASH)
	defeated.emit()


## The long collapse: the fire goes out of it, and then it goes out itself.
func _process(delta: float) -> void:
	if state != State.DYING:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	var before := int(_timer / 0.3)
	_timer = maxf(_timer - delta, 0.0)
	_pose()
	_body.modulate.a = clampf(_timer / 0.8, 0.0, 1.0)
	_glow.modulate.a = _body.modulate.a
	ember.energy = 1.6 * _timer / _span
	if int(_timer / 0.3) != before and _timer > 0.9:
		Juice.impact(position + Vector2(randf_range(-60.0, 60.0), randf_range(-150.0, -20.0)), 1.8, Color("#ffd594"))
	if _timer == 0.0:
		var key: String = InputPrompts.keyboard_hint(&"sprint")
		var title := BigTitle.stand(get_parent(), "ELITE FELLED", "LANTERN DASH  -  TAP %s" % key.to_upper(), _floor)
		title.hold(_arena_shot)
		Sound.play(&"elite_felled")
		queue_free()


func _add_gate() -> void:
	_gate = StaticBody2D.new()
	_gate.name = "ArenaGate"
	_gate.top_level = true
	_gate.collision_layer = 1
	_gate.collision_mask = 0
	_gate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(18.0, 210.0)
	shape.shape = box
	shape.position.y = -105.0
	shape.disabled = true
	_gate.add_child(shape)
	_gate.draw.connect(_draw_gate)
	add_child(_gate)
	_gate.global_position = Vector2(arena_left - 22.0, _floor)


## It slides out of the lintel, so only what has come down is drawn.
func _draw_gate() -> void:
	var size := GATE.get_size()
	var shown := roundf(size.y * _shut)
	_gate.draw_texture_rect_region(GATE, Rect2(-size.x, -size.y * 2.0, size.x * 2.0, shown * 2.0),
			Rect2(0.0, size.y - shown, size.x, shown))


## While the warden is awake the camera holds a wide shot between the two of them, up to where
## the bells hang and never past the hall's own walls.
func _add_arena_shot() -> void:
	_arena_shot = CameraFrame.new()
	_arena_shot.name = "ArenaShot"
	_arena_shot.top_level = true
	_arena_shot.active = false
	_arena_shot.area = Rect2(arena_left, _floor - 600.0, arena_right - arena_left, 620.0)
	_arena_shot.focus = Vector2((arena_left + arena_right) * 0.5, _floor - 226.0)
	add_child(_arena_shot)
	_arena_shot.global_position = Vector2.ZERO


## The name card of the entrance and the health bar across the bottom of the screen.
func _add_hud() -> void:
	_hud = CanvasLayer.new()
	_card = VBoxContainer.new()
	_bar = Control.new()
	_hud.layer = 9
	_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_card.offset_top = 120.0
	for part: Array in [["THE TOLLKEEPER", 52, "#f2e3bd"], ["Warden of the Drowned Market", 20, "#9fd4dc"]]:
		var label := Label.new()
		label.text = part[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", part[1])
		label.add_theme_color_override(&"font_color", Color(part[2]))
		label.add_theme_color_override(&"font_outline_color", Color("#05090d"))
		label.add_theme_constant_override(&"outline_size", 10)
		_card.add_child(label)
	_hud.add_child(_card)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_top = -60.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_hud.add_child(_bar)
	add_child(_hud)
	_card.hide()
	_hud.hide()


func _draw_bar() -> void:
	var width := _bar.size.x * 0.5
	var at := Vector2((_bar.size.x - width) * 0.5, 22.0)
	_bar.draw_string(_bar.get_theme_default_font(), at + Vector2(0.0, -8.0), "The Tollkeeper",
			HORIZONTAL_ALIGNMENT_CENTER, width, 18, Color("#f2e3bd"))
	_bar.draw_rect(Rect2(at - Vector2(3.0, 3.0), Vector2(width + 6.0, 16.0)), Color("#05090d"))
	_bar.draw_rect(Rect2(at, Vector2(width * maxf(_bar_lag, 0.0) / MAX_HEALTH, 10.0)), Color("#f2c98a"))
	_bar.draw_rect(Rect2(at, Vector2(width * maxi(health, 0) / MAX_HEALTH, 10.0)), Color("#d9573f"))
	_bar.draw_rect(Rect2(at + Vector2(width * 0.5, 0.0), Vector2(2.0, 10.0)), Color("#f2e3bd"))


## The clip for what it is doing, and how far through it is. A wind-up reaches its last pose
## early and holds it, trembling, so the blow is read from the pose as well as from the floor.
func _pose() -> void:
	var gone := 1.0 - _timer / _span
	var elapsed := _span - _timer
	match state:
		State.SLEEP:
			_show(&"sleep", _clock * 1.6)
		State.INTRO:
			if elapsed < 1.1:
				_show(&"wake", minf(elapsed / 1.1 * 5.0, 4.0))
			else:
				_show_roar()
		State.IDLE:
			_show(&"walk" if _walking else &"idle", _clock * (11.0 if _walking else 7.0))
		State.SLAM_UP:
			_show(&"slam_up", minf(gone * 5.0, 3.0))
		State.SLAM:
			_show(&"slam", minf(elapsed / 0.06, 4.0))
		State.THROW_WIND:
			_show(&"throw_wind", minf(gone * 5.0, 3.0))
		State.THROW:
			_show(&"throw", minf(elapsed / 0.07, 3.0))
		State.LEAP_WIND:
			_show(&"leap_wind", minf(gone * 5.0, 3.0))
		State.LEAP:
			_show(&"leap", minf(gone * 4.0, 3.0))
		State.HAUL:
			_show(&"leap", minf(gone * 4.0, 1.0))
		State.DROP_WIND, State.DROP:
			_show(&"leap", 3.0)
		State.LAND:
			_show(&"land", minf(elapsed / 0.07, 2.0))
		State.WHIRL_WIND:
			_show(&"whirl_wind", minf(gone * 5.0, 3.0))
		State.WHIRL:
			_show(&"whirl", elapsed * 20.0)
		State.EMBER_WIND:
			_show(&"ember_wind", minf(gone * 5.0, 3.0))
		State.EMBER:
			_show(&"ember", 1.0 + fmod(elapsed * 14.0, 3.0))
		State.TOLL_WIND:
			_show(&"toll_wind", minf(gone * 4.0, 2.0))
		State.TOLL:
			_show(&"toll", minf(fmod(elapsed, TOLL_BEAT) / TOLL_BEAT * 7.0, 3.0))
		State.RECOVER:
			_show(&"winded", elapsed * 5.0)
		State.STAGGER:
			_show(&"stagger", 0.0 if elapsed < 0.1 else 1.0 + fmod(elapsed * 4.0, 4.0))
		State.ROAR:
			_show_roar()
		State.DYING:
			_show(&"death", minf(gone * 9.0, 6.0))
	var tremble := Vector2.ZERO
	if state in [State.SLAM_UP, State.THROW_WIND, State.LEAP_WIND, State.WHIRL_WIND, State.EMBER_WIND, State.ROAR]:
		tremble.x = signf(sin(_clock * 55.0)) * ZOOM
	elif state == State.DYING:
		tremble.x = randf_range(-3.0, 3.0)
	for figure: Sprite2D in [_body, _glow]:
		figure.position = tremble
		figure.scale = Vector2(ZOOM * _direction, ZOOM)
	# Overbright while wounded, so a hit that counted is obvious.
	var tone := ASLEEP.lerp(RAGING if enraged else AWAKE, clampf((ember.energy - 0.25) / 0.75, 0.0, 1.0))
	_body.self_modulate = Color(4.0, 4.0, 4.0) if _flash_left > 0.0 else tone
	_marks.queue_redraw()


func _show_roar() -> void:
	_show(&"roar", 1.0 + fmod(_clock * 12.0, 4.0))


func _show(clip: StringName, at: float) -> void:
	var frame := CLIPS.keys().find(clip) * COLUMNS + int(at) % CLIPS[clip]
	_body.frame = frame
	_glow.frame = frame


## The stretch of floor the coming blow will cover, in world x as (left, right), or ZERO while
## nothing is wound up. It is the span the blow actually covers, so the marker cannot lie to the
## player. Public: the tests hold it to that. Coals and bells carry their own marks.
func marked_zone() -> Vector2:
	match state:
		State.SLAM_UP:
			return _slam_zone()
		State.WHIRL_WIND, State.WHIRL:
			return Vector2(position.x - WHIRL_REACH, position.x + WHIRL_REACH)
		State.LEAP_WIND, State.DROP_WIND:
			return Vector2(_leap_to - CRASH_REACH, _leap_to + CRASH_REACH)
		State.THROW_WIND:
			return Vector2(minf(position.x, _throw_to) - THROW_RADIUS,
					maxf(position.x, _throw_to) + THROW_RADIUS)
	return Vector2.ZERO


## Paints that ground, so a hit taken is a read missed, not a surprise.
func _draw_tell() -> void:
	var zone := marked_zone()
	if zone == Vector2.ZERO or state == State.WHIRL:
		return
	var grow := 1.0 - _timer / _span
	# A low band must be jumped; a tall one must be left.
	var height := 14.0 if state == State.THROW_WIND else 56.0 * grow
	for step in 4:
		var tall := snappedf(height * (4 - step) / 4.0, ZOOM)
		_marks.draw_rect(Rect2(zone.x, _floor - tall, zone.y - zone.x, tall), Color(TELL, 0.05 + 0.06 * grow))
	_marks.draw_rect(Rect2(zone.x, _floor - 2.0, zone.y - zone.x, 4.0), Color(TELL, 0.55 + 0.45 * grow))
	# The edges are the lines to get behind, so draw them as lines.
	for edge: float in [zone.x, zone.y - 4.0]:
		_marks.draw_rect(Rect2(edge, _floor - height, 4.0, height), Color(TELL, 0.3 + 0.6 * grow))


## Everything loose in the hall, in the room's own coordinates and unlit, so it can be seen
## coming whatever the light.
func _draw_marks() -> void:
	_draw_tell()
	match state:
		State.THROW:
			var at := Vector2(anchor_x, _floor - 34.0)
			_draw_chain(position + Vector2(_direction * 116.0, -118.0), at)
			_stamp(ANCHOR, 0, 1, Vector2(22.0, 36.0), at, _direction)
		State.HAUL:
			_draw_chain(position + Vector2(_direction * 16.0, -250.0), Vector2(position.x + _direction * 16.0, _floor - SKY))
	for wave in waves:
		_stamp(WAVE, int(_clock * 12.0) % 4, 4, Vector2(24.0, 32.0), Vector2(wave.x, _floor + 2.0), wave.y,
				1.0, clampf(wave.z / WAVE_SWELL, 0.25, 1.0))
	for bell in bells:
		if bell.y > 0.0:
			# Where it is about to land.
			_marks.draw_rect(Rect2(bell.x - 30.0, _floor - 2.0, 60.0, 4.0), Color(TELL, 0.5 + 0.4 * sin(_clock * 20.0)))
		else:
			_stamp(BELL, 0, 1, Vector2(16.0, 34.0), Vector2(bell.x, _floor - bell.z))
	for coal in coals:
		if coal.flight < EMBER_FLIGHT:
			var near := clampf(1.0 - coal.wait, 0.0, 1.0)
			_marks.draw_rect(Rect2(coal.to_x - EMBER_RADIUS, _floor - 2.0, EMBER_RADIUS * 2.0, 4.0), Color(TELL, 0.3 + 0.6 * near))
			if coal.wait <= 0.0:
				var t := coal.flight / EMBER_FLIGHT
				var at := coal.from.lerp(Vector2(coal.to_x, _floor - 8.0), t) - Vector2(0.0, sin(PI * t) * 190.0)
				_stamp(EMBER, int(_clock * 14.0) % 2, 2, Vector2(8.0, 8.0), at)
		else:
			_stamp(FIRE, int(_clock * 11.0 + coal.to_x) % 4, 4, Vector2(16.0, 28.0), Vector2(coal.to_x, _floor + 2.0),
					1.0, minf(1.0, coal.burn / 0.3))


## One frame of a strip, its pivot at a spot in the room.
func _stamp(strip: Texture2D, frame: int, frames: int, pivot: Vector2, at: Vector2, facing := 1.0, alpha := 1.0,
		grown := 1.0) -> void:
	var size := Vector2(strip.get_width() / float(frames), strip.get_height())
	_marks.draw_set_transform(at, 0.0, Vector2(ZOOM * facing, ZOOM) * grown)
	_marks.draw_texture_rect_region(strip, Rect2(-pivot, size), Rect2(Vector2(size.x * frame, 0.0), size), Color(1.0, 1.0, 1.0, alpha))
	_marks.draw_set_transform(Vector2.ZERO)


func _draw_chain(from: Vector2, to: Vector2) -> void:
	var size := CHAIN.get_size()
	_marks.draw_set_transform(from, from.angle_to_point(to), Vector2(ZOOM, ZOOM))
	var length := from.distance_to(to) / ZOOM
	var at := 0.0
	while at < length:
		_marks.draw_texture(CHAIN, Vector2(at, -size.y * 0.5))
		at += size.x
	_marks.draw_set_transform(Vector2.ZERO)


## Stepping onto the hall's floor is what starts the fight.
func _steps_in(player: CharacterBody2D) -> bool:
	return player.position.x > trigger_x and player.position.x < arena_right \
			and player.position.y > _floor - 60.0


## Whether the player is still in the hall. Horizontal only, so no jump can end the fight.
func _in_arena(player: CharacterBody2D) -> bool:
	return player.position.x > arena_left - 90.0 and player.position.x < arena_right + 90.0


## Puts the encounter back as it was found, so leaving and returning starts a clean fight
## rather than one the player has already chipped away at from outside.
func _sleep() -> void:
	state = State.SLEEP
	_arena_shot.active = false
	health = MAX_HEALTH
	_bar_lag = health
	enraged = false
	_hits = 0
	_pestered = 0
	_repeats = 0
	_last_attack = -1
	_falls_left = 0
	_landed = false
	_timer = 0.0
	_span = 1.0
	_flash_left = 0.0
	position = _initial_position
	_direction = _initial_direction
	waves.clear()
	bells.clear()
	coals.clear()
	_hud.hide()
	_card.hide()
	_move_gate(0.0, 0.4)
	_gate.get_child(0).set_deferred(&"disabled", true)
	_bar.queue_redraw()
	_pose()
